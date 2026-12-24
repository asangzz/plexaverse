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
  WriteIdea? plan;
  bool ownWords = false;
  bool noShapes = false;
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
    if (ownWords) {
      return const DraftWritten(
        WriteDraft(content: 'Their story.', posterTitle: 'THE SLOW REPORT'),
      );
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
  Future<WriteIdeas> fetchIdeas(WriteDayRef? day) async {
    calls.add('ideas');
    final WriteIdeas i = await super.fetchIdeas(day);
    return plan == null
        ? i
        : WriteIdeas(
            ideas: i.ideas,
            planned: WritePlannedDay(weekday: 'Monday', idea: plan),
          );
  }

  @override
  Future<WriteStructures> fetchStructures() {
    calls.add('structures');
    if (noShapes) throw const ComposeFailure('offline');
    return super.fetchStructures();
  }

  @override
  Future<String> makeCard({
    required String content,
    String? title,
    String? ideaKey,
    int variant = 0,
  }) {
    calls.add('card:$ideaKey:$variant');
    return super.makeCard(content: content, title: title, ideaKey: ideaKey);
  }

  @override
  Future<RewriteResult> rewrite({
    required String text,
    required String instruction,
    String? ideaKey,
    String? notes,
    PostStyle? style,
  }) {
    calls.add('rewrite:$ideaKey:${style?.name}');
    return super.rewrite(text: text, instruction: instruction);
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

      chat(today).pickIdea(read(today).ideas!.ideas[1]);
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
      expect(repo.calls, contains('card:null:0'));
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
    // The user's own story, on its day under its headline.
    expect(repo.saved?.planSlot, <String, dynamic>{
      'weekNumber': 3,
      'dayIndex': 2,
      'season': 1,
      'idea': <String, dynamic>{
        'key': 'own_words',
        'source': 'story_this_week',
        'label': 'SAMPLE: THE SLOW REPORT',
        'chosen': true,
      },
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

  group('a topic for the reader (the audience bank)', () {
    const WriteIdea topic = WriteIdea(
      key: 'bank:sample-topic',
      source: IdeaSource.audienceBank,
      label: 'Sample topic: when a chart needs no legend',
    );

    Future<void> open(WriteChatDay d) async {
      final ProviderSubscription<WriteChatState> sub = c.listen(
        writeChatControllerProvider(d),
        (_, _) {},
      );
      addTearDown(sub.close);
      await _until(() => read(d).ideas != null);
    }

    test(
      'is written at once, and its poster, rewrite and save name it',
      () async {
        await open(today);
        final WriteIdea first = read(today).ideas!.ideas.first;
        expect(first.source, IdeaSource.audienceBank);
        chat(today).pickIdea(first);
        expect(read(today).step, ChatStep.writing, reason: 'no shape to pick');
        await _until(() => read(today).step == ChatStep.draft);
        expect(repo.calls, <String>[
          'ideas',
          'draft:bank:sample-topic:null:null',
        ]);
        expect(read(today).draft?.style, PostStyle.audience);

        chat(today).send('Make it shorter');
        await _until(() => read(today).changes.isNotEmpty);
        expect(repo.calls.last, 'rewrite:bank:sample-topic:audience');
        expect(
          read(today).draft?.style,
          PostStyle.audience,
          reason: 'a server that does not say leaves it as it was',
        );

        chat(today).toImage();
        await _until(() => read(today).image != null);
        expect(repo.calls, contains('card:bank:sample-topic:0'));
        await chat(today).makeCard(explicit: true, another: true);
        expect(repo.calls.last, 'card:bank:sample-topic:1');
        await chat(today).save(approve: false);
        expect(repo.saved?.ideaKey, 'bank:sample-topic');

        // The topic is used up: another post starts from a fresh list.
        repo.calls.clear();
        chat(today).restart();
        expect(read(today).ideasLoading, isTrue);
        expect(read(today).ideas, isNull);
        await _until(() => read(today).ideas != null);
        expect(repo.calls, <String>['ideas']);
        expect(read(today).step, ChatStep.topic);
      },
    );

    test('shapes that could not be read are asked for again', () async {
      await open(today);
      repo.noShapes = true;
      chat(today).sendTopic('Something');
      await _until(() => read(today).structures != null);
      expect(read(today).structures!.all, isEmpty);
      repo.noShapes = false;
      repo.failDraft = const ComposeFailure('Plexa couldn’t write the post.');
      chat(today).writeSelected();
      await _until(() => read(today).structures!.all.isNotEmpty);
      expect(read(today).structures!.all, isNotEmpty);
    });

    test('the user’s own words are their story on that day', () async {
      const WriteChatDay monday = (week: 5, day: 0, season: 1);
      repo
        ..plan = topic
        ..ownWords = true;
      await open(monday);
      chat(monday).otherTopic();
      chat(monday).sendTopic('Our report was slow last week');
      await _until(() => read(monday).step == ChatStep.draft);
      chat(monday).toImage();
      chat(monday).textOnly();
      await chat(monday).save(approve: false);
      expect(repo.saved?.planSlot?['idea'], <String, dynamic>{
        'key': 'own_words',
        'source': 'story_this_week',
        'label': 'THE SLOW REPORT',
        'chosen': true,
      });
      expect(repo.saved?.ideaKey, isNull);
    });

    test('planned for a day, it goes back on that day as itself', () async {
      const WriteChatDay monday = (week: 5, day: 0, season: 1);
      repo.plan = topic;
      await open(monday);
      chat(monday).keepPlan();
      await _until(() => read(monday).step == ChatStep.draft);
      chat(monday).toImage();
      chat(monday).textOnly();
      await chat(monday).save(approve: false);
      expect(repo.saved?.planSlot?['idea'], <String, dynamic>{
        'key': 'bank:sample-topic',
        'source': 'audience_bank',
        'label': 'Sample topic: when a chart needs no legend',
        'chosen': true,
      });
    });

    test(
      'a failed write offers the shapes instead of a line that never ends',
      () async {
        await open(today);
        repo.failDraft = const ComposeFailure('Plexa couldn’t write the post.');
        chat(today).pickIdea(read(today).ideas!.ideas.first);
        await _until(() => read(today).structures != null);
        expect(read(today).step, ChatStep.structure);
        expect(read(today).writeFailed, isNotNull);
        expect(read(today).structures!.library, isNotEmpty);
      },
    );

    test('"Nothing this week": the topic Plexa took is named', () async {
      await open(today);
      final WriteChatState s = WriteChatState()
        ..topicText = 'Nothing happened this week'
        ..draft = const WriteDraft(
          content: 'x',
          style: PostStyle.audience,
          idea: topic,
        );
      expect(s.writtenFrom, '“${topic.label}”');
      s.draft = const WriteDraft(content: 'x');
      expect(s.writtenFrom, 'your words');
    });
  });
}
