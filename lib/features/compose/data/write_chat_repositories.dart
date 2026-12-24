import 'package:dio/dio.dart'
    show DioException, FormData, MultipartFile, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/compose_repository.dart' show ComposeFailure;
import '../domain/write_chat_models.dart';
import '../domain/write_chat_repository.dart';

/// The app's twins of the web's chat Write routes. Paths are local to this
/// slice (the server's `/api/mobile/v1/write/**` and `/structures/**`).
abstract final class _Paths {
  static const String ideas = '/write/ideas';
  static const String shape = '/write/shape';
  static const String draft = '/write/draft';
  static const String rewrite = '/write/rewrite';
  static const String card = '/write/card';
  static const String timing = '/write/timing';
  static const String firstComment = '/write/first-comment';
  static const String structures = '/structures';
  static const String steal = '/structures/steal';
}

/// Dio-backed [WriteChatRepository].
class ApiWriteChatRepository implements WriteChatRepository {
  const ApiWriteChatRepository(this._client);

  final DioClient _client;

  /// Every wire failure as one [ComposeFailure] (the plan gate first: its 402
  /// carries the details the generic mapping drops).
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
      final Object? inner = e.error;
      if (refusal != null) {
        throw ComposeFailure(
          refusal.displayMessage(),
          refusal: refusal,
          code: inner is Failure ? inner.errorCode : null,
        );
      }
      if (inner is Failure) {
        throw ComposeFailure(
          inner.message ?? 'Something went wrong. Try again.',
          code: inner.errorCode,
        );
      }
      throw const ComposeFailure('Could not reach Plexaverse. Try again.');
    } on ComposeFailure {
      rethrow;
    } on Object {
      throw const ComposeFailure('Something went wrong. Try again.');
    }
  }

  Map<String, dynamic> _body(Response<Map<String, dynamic>> r, String what) {
    final Map<String, dynamic>? data = r.data;
    if (data == null) throw StateError('$what returned no body');
    return data;
  }

  Map<String, dynamic>? _dayQuery(WriteDayRef? day) => day == null
      ? null
      : <String, dynamic>{
          'weekNumber': '${day.weekNumber}',
          'dayIndex': '${day.dayIndex}',
          if (day.season != null) 'season': '${day.season}',
        };

  @override
  Future<WriteIdeas> fetchIdeas(WriteDayRef? day) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(
          _Paths.ideas,
          queryParameters: _dayQuery(day),
        );
    return WriteIdeas.fromJson(_body(r, 'write/ideas'));
  });

  @override
  Future<WriteStructures> fetchStructures() => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(_Paths.structures);
    return WriteStructures.fromJson(_body(r, 'structures'));
  });

  @override
  Future<ShapePick?> recommendShape({String? ideaKey, String? notes}) =>
      _guard(() async {
        final Response<Map<String, dynamic>> r = await _client
            .post<Map<String, dynamic>>(
              _Paths.shape,
              data: <String, dynamic>{'ideaKey': ?ideaKey, 'notes': ?notes},
            );
        return ShapePick.read(_body(r, 'write/shape')['pick']);
      });

  @override
  Future<DraftAnswer> writeDraft({
    String? ideaKey,
    String? structureId,
    String? notes,
    WriteDayRef? day,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          _Paths.draft,
          data: <String, dynamic>{
            'ideaKey': ?ideaKey,
            'structureId': ?structureId,
            'notes': ?notes,
            ...?day?.toJson(),
          },
        );
    return DraftAnswer.fromJson(_body(r, 'write/draft'));
  });

  @override
  Future<RewriteResult> rewrite({
    required String text,
    required String instruction,
    String? ideaKey,
    String? notes,
    PostStyle? style,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          _Paths.rewrite,
          data: <String, dynamic>{
            'text': text,
            'instruction': instruction,
            'ideaKey': ?ideaKey,
            'notes': ?notes,
            'style': ?style?.name,
          },
        );
    return RewriteResult.fromJson(_body(r, 'write/rewrite'));
  });

  @override
  Future<String> makeCard({
    required String content,
    String? title,
    String? ideaKey,
    int variant = 0,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          _Paths.card,
          data: <String, dynamic>{
            'content': content,
            'title': ?title,
            'ideaKey': ?ideaKey,
            if (variant > 0) 'variant': variant,
          },
        );
    final Object? url = _body(r, 'write/card')['imageUrl'];
    if (url is! String || url.isEmpty) throw StateError('write/card: no image');
    return url;
  });

  @override
  Future<WriteTiming> fetchTiming(WriteDayRef? day) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(
          _Paths.timing,
          queryParameters: _dayQuery(day),
        );
    return WriteTiming.fromJson(_body(r, 'write/timing'));
  });

  @override
  Future<StealResult> stealFromText(String text) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          _Paths.steal,
          data: <String, dynamic>{'text': text},
        );
    return StealResult.fromJson(_body(r, 'structures/steal'));
  });

  @override
  Future<StealResult> stealFromScreenshot(List<int> bytes, String filename) =>
      _guard(() async {
        final Response<Map<String, dynamic>> r = await _client
            .sendMultipart<Map<String, dynamic>>(
              _Paths.steal,
              FormData.fromMap(<String, dynamic>{
                'file': MultipartFile.fromBytes(bytes, filename: filename),
              }),
            );
        return StealResult.fromJson(_body(r, 'structures/steal'));
      });

  @override
  Future<WriteStructure> saveOwnStructure(Map<String, dynamic> draft) =>
      _guard(() async {
        final Response<Map<String, dynamic>> r = await _client
            .post<Map<String, dynamic>>(
              _Paths.structures,
              data: <String, dynamic>{'structure': draft},
            );
        final Object? s = _body(r, 'structures')['structure'];
        if (s is! Map<String, dynamic>) throw StateError('structures: none');
        return WriteStructure.fromJson(s);
      });

  @override
  Future<({String url, String? thumbUrl})> uploadImage(String dataUri) =>
      _guard(() async {
        final Response<Map<String, dynamic>> r = await _client
            .sendMultipart<Map<String, dynamic>>(
              ApiPaths.uploadImage,
              FormData.fromMap(<String, dynamic>{'base64': dataUri}),
            );
        final Map<String, dynamic> b = _body(r, 'upload/image');
        final Object? url = b['url'];
        if (url is! String || url.isEmpty) {
          throw const ComposeFailure(
            'Failed to upload the image. Please try again.',
          );
        }
        final Object? thumb = b['thumbUrl'];
        return (url: url, thumbUrl: thumb is String ? thumb : null);
      });

  @override
  Future<String> savePost(ChatPostToSave post) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.posts,
          data: <String, dynamic>{
            'content': post.content,
            'status': post.status,
            'title': ?post.title,
            'accountId': ?post.accountId,
            'imageUrl': ?post.imageUrl,
            'imageThumbUrl': ?post.imageThumbUrl,
            'scheduledFor': ?post.scheduledFor,
            'substanceIds': post.substanceIds,
            'ideaKey': ?post.ideaKey,
            'aiWritten': post.aiWritten,
            if (post.aiEdited) 'aiEdited': true,
            'planSlot': ?post.planSlot,
          },
        );
    final Object? id = _body(r, 'posts')['id'];
    if (id is! String || id.isEmpty) throw StateError('posts: no id');
    return id;
  });

  @override
  Future<void> setFirstComment(String postId, String text) => _guard(() async {
    await _client.put<Map<String, dynamic>>(
      _Paths.firstComment,
      data: <String, dynamic>{'postId': postId, 'text': text},
    );
  });
}

/// In-memory [WriteChatRepository] for the `mock` flavor: obviously sample
/// material, so every step of the chat can be walked without a backend.
class FakeWriteChatRepository implements WriteChatRepository {
  FakeWriteChatRepository();

  int _saved = 0;

  static const String _pixel =
      'data:image/png;base64,'
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

  static const List<WriteStructure> _library = <WriteStructure>[
    WriteStructure(
      id: 'sample-teach',
      name: 'Three steps I use every week',
      role: StructureRole.teach,
      hookLabel: 'List',
      sequence: 'Promise → Step 1 → Step 2 → Step 3 → Question',
      lengthLine: 'Short',
      sourceLine: 'Sample structure',
      badge: 'Library',
    ),
    WriteStructure(
      id: 'sample-story',
      name: 'I stopped doing X. Nobody noticed.',
      role: StructureRole.story,
      hookLabel: 'Surprise',
      sequence: 'Surprise → Story → Lesson → Question',
      lengthLine: 'Medium',
      sourceLine: 'Sample structure',
      badge: 'Library',
    ),
    WriteStructure(
      id: 'sample-opinion',
      name: 'Unpopular opinion, with one reason',
      role: StructureRole.opinion,
      hookLabel: 'Claim',
      sequence: 'Claim → Reason → Example → Question',
      lengthLine: 'Short',
      sourceLine: 'Sample structure',
      badge: 'Library',
    ),
  ];

  /// A topic for the reader: written at once, with no shape to pick.
  static const WriteIdea _sampleTopic = WriteIdea(
    key: 'bank:sample-topic',
    source: IdeaSource.audienceBank,
    label: 'Sample topic: when a chart needs no legend',
    proof: 'Sample: people who read more charts than they make',
    steps: <String>['The problem', 'What helps', 'One step', 'A question'],
  );

  @override
  Future<WriteIdeas> fetchIdeas(WriteDayRef? day) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    const WriteIdea sample = WriteIdea(
      key: 'substance:sample-1',
      source: IdeaSource.storyBank,
      label: 'Sample story: a slow report you made fast',
      proof: 'Sample item · added for the demo',
    );
    return WriteIdeas(
      ideas: const <WriteIdea>[
        _sampleTopic,
        sample,
        WriteIdea(
          key: 'experience:sample',
          source: IdeaSource.experience,
          label: 'Sample: what your first role taught you',
          proof: 'From a sample profile',
        ),
      ],
      planned: day == null
          ? null
          : const WritePlannedDay(weekday: 'Wednesday', idea: sample),
    );
  }

  @override
  Future<WriteStructures> fetchStructures() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return const WriteStructures(
      familyLabel: 'sample field',
      library: _library,
    );
  }

  @override
  Future<ShapePick?> recommendShape({String? ideaKey, String? notes}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return const ShapePick(
      structureId: 'sample-story',
      reason:
          'Sample reason: your topic is something you changed, so this shape opens on the surprise.',
    );
  }

  static const String _sampleTopicText =
      'Sample post: your chart has five colours and one legend.\n\n'
      'Every colour sends the reader away from the line and back again.\n\n'
      'Names at the end of each line answer that in one look.\n\n'
      'Open your last chart and write each name beside its line.\n\n'
      'Which chart do you still have to explain out loud?';

  static const String _sampleText =
      'Sample post: our weekly report took 40 seconds to load last month.\n\n'
      'The lesson: how fast a report opens is part of what it says.\n\n'
      'Try this: take out every chart nobody clicked this week.\n\n'
      'What is the slowest report you still send?';

  @override
  Future<DraftAnswer> writeDraft({
    String? ideaKey,
    String? structureId,
    String? notes,
    WriteDayRef? day,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (ideaKey == _sampleTopic.key) {
      return const DraftWritten(
        WriteDraft(
          content: _sampleTopicText,
          style: PostStyle.audience,
          posterTitle: 'SAMPLE: NO LEGEND',
          idea: _sampleTopic,
        ),
      );
    }
    return const DraftWritten(
      WriteDraft(
        content: _sampleText,
        posterTitle: 'SAMPLE: THE SLOW REPORT',
        firstComment: 'Sample first comment: the three charts I kept.',
        substanceIds: <String>['sample-1'],
      ),
    );
  }

  @override
  Future<RewriteResult> rewrite({
    required String text,
    required String instruction,
    String? ideaKey,
    String? notes,
    PostStyle? style,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    const String opening = 'Sample rewrite: ';
    return RewriteResult(
      content: '$opening$text',
      changes: const <ChangedSpan>[ChangedSpan(0, opening.length)],
    );
  }

  @override
  Future<String> makeCard({
    required String content,
    String? title,
    String? ideaKey,
    int variant = 0,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return _pixel;
  }

  @override
  Future<WriteTiming> fetchTiming(WriteDayRef? day) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final DateTime now = DateTime.now();
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final DateTime a = now.add(const Duration(hours: 1));
    final DateTime b = now.add(const Duration(hours: 4, minutes: 30));
    final DateTime c = now.add(const Duration(hours: 6));
    final String iso =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return WriteTiming(
      dateIso: iso,
      timezone: 'Asia/Kolkata',
      options: <TimingOption>[
        TimingOption(
          id: 'planner',
          at: a.toUtc().toIso8601String(),
          localTime: hm(a),
          recommended: true,
          reason: 'Sample reason: your planner slot.',
        ),
        TimingOption(
          id: 'later',
          at: b.toUtc().toIso8601String(),
          localTime: hm(b),
          reason: 'Sample reason: later today.',
        ),
        TimingOption(
          id: 'evening',
          at: c.toUtc().toIso8601String(),
          localTime: hm(c),
          reason: 'Sample reason: this evening.',
        ),
      ],
    );
  }

  @override
  Future<StealResult> stealFromText(String text) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return const StealResult(
      draft: <String, dynamic>{'name': 'Sample stolen shape'},
      match: null,
    );
  }

  @override
  Future<StealResult> stealFromScreenshot(List<int> bytes, String filename) =>
      stealFromText('');

  @override
  Future<WriteStructure> saveOwnStructure(Map<String, dynamic> draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const WriteStructure(
      id: 'sample-own',
      name: 'Sample stolen shape',
      sequence: 'Hook → Story → Lesson → Question',
      own: true,
    );
  }

  @override
  Future<({String url, String? thumbUrl})> uploadImage(String dataUri) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return (
      url: 'https://picsum.photos/seed/plexa-upload/1200/1500',
      thumbUrl: 'https://picsum.photos/seed/plexa-upload/240/300',
    );
  }

  @override
  Future<String> savePost(ChatPostToSave post) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _saved += 1;
    return 'mock-chat-post-$_saved';
  }

  @override
  Future<void> setFirstComment(String postId, String text) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

/// Mock ↔ real switch on `useFakeBackend`, as the other slices do.
final Provider<WriteChatRepository> writeChatRepositoryProvider =
    Provider<WriteChatRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeWriteChatRepository();
      return ApiWriteChatRepository(ref.watch(dioClientProvider));
    });
