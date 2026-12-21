import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/plan/plan_refusal.dart';
import 'package:plexaverse/features/compose/application/write_chat_controller.dart';
import 'package:plexaverse/features/compose/data/write_chat_repositories.dart';
import 'package:plexaverse/features/compose/domain/compose_repository.dart';
import 'package:plexaverse/features/compose/domain/write_chat_models.dart';
import 'package:plexaverse/features/compose/domain/write_chat_repository.dart';
import 'package:plexaverse/features/compose/domain/write_chat_rules.dart';

/// The fake, recording what was sent and failing on demand.
class _Repo extends FakeWriteChatRepository {
  final List<String> calls = <String>[];
  ChatPostToSave? saved;
  WriteDayRef? draftDay;
  Object? failDraft;
  bool question = false;

  @override
  Future<DraftAnswer> writeDraft({
    String? ideaKey,
    String? structureId,
    String? notes,
    WriteDayRef? day,
  }) async {
    calls.add('draft:$ideaKey:$structureId:$notes');
    draftDay = day;
    if (failDraft != null) throw failDraft!;
    if (question) {
      question = false;
      return const DraftQuestion('When did it happen?');
    }
    return super.writeDraft(
      ideaKey: ideaKey,
      structureId: structureId,
      notes: notes,
      day: day,
    );
  }

  @override
  Future<ShapePick?> recommendShape({String? ideaKey, String? notes}) async {
    calls.add('shape:$ideaKey');
    return super.recommendShape(ideaKey: ideaKey, notes: notes);
  }

  @override
  Future<({String url, String? thumbUrl})> uploadImage(String dataUri) async {
    calls.add('upload');
    return super.uploadImage(dataUri);
  }

  @override
  Future<String> savePost(ChatPostToSave post) async {
    saved = post;
    return super.savePost(post);
  }

  @override
  Future<void> setFirstComment(String postId, String text) async {
    calls.add('comment:$postId');
  }
}

/// Waits for the fakes' delays, bounded so a broken flow fails, not hangs.
Future<void> _until(bool Function() done) async {
  final DateTime end = DateTime.now().add(const Duration(seconds: 10));
  while (!done() && DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late _Repo repo;
  late ProviderContainer c;
  const WriteChatDay today = (week: null, day: null, season: null);

  ProviderContainer make() => ProviderContainer(
    overrides: <Override>[writeChatRepositoryProvider.overrideWithValue(repo)],
  );

  setUp(() {
    repo = _Repo();
    c = make();
    addTearDown(c.dispose);
  });

  WriteChatState read(WriteChatDay d) => c.read(writeChatControllerProvider(d));
  WriteChatController chat(WriteChatDay d) =>
      c.read(writeChatControllerProvider(d).notifier);

  test(
    'topic → shape recommended → write → draft, then image, time, approve',
    () async {
      final ProviderSubscription<WriteChatState> sub = c.listen(
        writeChatControllerProvider(today),
        (_, _) {},
      );
      addTearDown(sub.close);
      await _until(() => read(today).ideas != null);
      expect(read(today).ideas?.ideas, isNotEmpty);

      chat(today).pickIdea(read(today).ideas!.ideas.first);
      expect(read(today).step, ChatStep.structure);
      await _until(() => read(today).pick != null);
      expect(read(today).pick?.structureId, 'sample-story');
      expect(read(today).selectedId, 'sample-story');

      chat(today).writeSelected();
      expect(read(today).step, ChatStep.writing);
      await _until(() => read(today).step == ChatStep.draft);
      final WriteChatState s = read(today);
      expect(s.step, ChatStep.draft);
      expect(s.structureName, 'I stopped doing X. Nobody noticed.');
      expect(s.firstComment, isNotEmpty);
      expect(
        repo.calls,
        contains('draft:substance:sample-1:sample-story:null'),
      );

      chat(today).toImage();
      await _until(() => read(today).image != null);
      expect(
        read(today).image,
        isA<ChatCardImage>(),
        reason: 'the card is drawn on arrival',
      );
      chat(today).toTiming();
      await _until(() => read(today).timingId != null);
      expect(read(today).timingId, 'planner');
      chat(today).toFinal();
      await chat(today).save(approve: true, accountId: 'acc');
      expect(read(today).step, ChatStep.saved);
      expect(
        repo.calls,
        containsAllInOrder(<String>['upload', 'comment:mock-chat-post-1']),
      );
      expect(repo.saved?.status, 'approved');
      expect(repo.saved?.scheduledFor, isNotNull);
      expect(repo.saved?.substanceIds, <String>['sample-1']);
      expect(repo.saved?.aiWritten, isTrue);
      expect(repo.saved?.aiEdited, isFalse);
      expect(repo.saved?.planSlot, isNull);
      expect(read(today).saved?.line, startsWith('Approved. It goes out at'));
    },
  );

  test('a planner day skips the shape and saves its plan slot', () async {
    const WriteChatDay day = (week: 3, day: 2, season: 1);
    final ProviderSubscription<WriteChatState> sub = c.listen(
      writeChatControllerProvider(day),
      (_, _) {},
    );
    addTearDown(sub.close);
    await _until(() => read(day).ideas != null);
    expect(read(day).ideas?.planned?.weekday, 'Wednesday');
    chat(day).keepPlan();
    expect(read(day).step, ChatStep.writing);
    await _until(() => read(day).step == ChatStep.draft);
    expect(read(day).step, ChatStep.draft);
    expect(repo.calls.where((String x) => x.startsWith('shape')), isEmpty);
    expect(repo.draftDay?.weekNumber, 3);
    chat(day).toImage();
    chat(day).textOnly();
    await chat(day).save(approve: false);
    expect(repo.saved?.status, 'draft');
    expect(repo.saved?.planSlot, <String, dynamic>{
      'weekNumber': 3,
      'dayIndex': 2,
      'season': 1,
    });
    expect(repo.calls, isNot(contains('upload')));
    expect(
      read(day).saved?.line,
      'Saved as a draft. It’s in Posts whenever you want it.',
    );
  });

  test(
    'a question is answered in the composer, then written with the answer',
    () async {
      final ProviderSubscription<WriteChatState> sub = c.listen(
        writeChatControllerProvider(today),
        (_, _) {},
      );
      addTearDown(sub.close);
      await _until(() => read(today).ideas != null);
      repo.question = true;
      chat(today).sendTopic('A client call went badly');
      chat(today).selectStructure('sample-teach');
      chat(today).writeSelected();
      await _until(() => read(today).step == ChatStep.question);
      expect(read(today).step, ChatStep.question);
      expect(read(today).composerMode, 'answer');
      chat(today).send('Last Tuesday');
      await _until(() => read(today).step == ChatStep.draft);
      expect(read(today).step, ChatStep.draft);
      expect(
        repo.calls.last,
        contains('A client call went badly\nLast Tuesday'),
      );
    },
  );

  test('a refused write opens the sheet and is not a failure line', () async {
    final ProviderSubscription<WriteChatState> sub = c.listen(
      writeChatControllerProvider(today),
      (_, _) {},
    );
    addTearDown(sub.close);
    await _until(() => read(today).ideas != null);
    repo.failDraft = const ComposeFailure(
      'Limit',
      refusal: PlanRefusal(
        kind: PlanRefusalKind.limitReached,
        message: 'Limit',
        key: 'ai_generate_post',
      ),
    );
    chat(today).sendTopic('Something');
    chat(today).writeSelected();
    await _until(() => read(today).refusal != null);
    expect(read(today).refusal?.isLimit, isTrue);
    expect(read(today).writeFailed, isNull);
    expect(read(today).step, ChatStep.structure);
  });

  test('a failed write says it was not counted', () async {
    final ProviderSubscription<WriteChatState> sub = c.listen(
      writeChatControllerProvider(today),
      (_, _) {},
    );
    addTearDown(sub.close);
    await _until(() => read(today).ideas != null);
    repo.failDraft = const ComposeFailure('Plexa couldn’t write the post.');
    chat(today).sendTopic('Something');
    chat(today).writeSelected();
    await _until(() => read(today).writeFailed != null);
    expect(read(today).writeFailed, 'Plexa couldn’t write the post.');
  });

  test(
    'a rewrite marks its changes and edits mark the post as edited',
    () async {
      final ProviderSubscription<WriteChatState> sub = c.listen(
        writeChatControllerProvider(today),
        (_, _) {},
      );
      addTearDown(sub.close);
      await _until(() => read(today).ideas != null);
      chat(today).sendTopic('Something');
      chat(today).writeSelected();
      await _until(() => read(today).step == ChatStep.draft);
      chat(today).send('Make it shorter');
      await _until(() => read(today).changes.isNotEmpty);
      expect(read(today).changes, isNotEmpty);
      expect(
        read(today).turns.last.text,
        startsWith('Done. I changed one place'),
      );
      chat(today).startEditing();
      chat(today).editContent('${read(today).content}\nOne more line.');
      chat(today).doneEditing();
      chat(today).toImage();
      chat(today).textOnly();
      await chat(today).save(approve: false);
      expect(repo.saved?.aiEdited, isTrue);
    },
  );
}
