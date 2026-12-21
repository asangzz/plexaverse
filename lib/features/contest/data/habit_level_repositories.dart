import 'dart:typed_data';

import 'package:dio/dio.dart'
    show DioException, DioMediaType, FormData, MultipartFile, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../domain/contest_failures.dart';
import '../domain/contest_path.dart';
import '../domain/habit_level_repository.dart';
import 'contest_repositories.dart';

export '../domain/habit_level_repository.dart';

/// The longest LinkedIn export the server reads (10 MB).
const int kMaxReachExportBytes = 10 * 1024 * 1024;

/// The largest screenshot the server reads (8 MB) — the import's and the
/// steal's alike.
const int kMaxHabitImageBytes = 8 * 1024 * 1024;

/// Dio-backed [HabitLevelRepository]. The flags travel on the settle calls
/// as on the path, so a lock is decided on the layout this build draws.
class ApiHabitLevelRepository implements HabitLevelRepository {
  const ApiHabitLevelRepository(this._client);

  final DioClient _client;

  static const Map<String, dynamic> _layout = <String, dynamic>{
    'setupLevels': '1',
    'laraLevels': '1',
  };

  static String _taskPath(HabitKind kind) => switch (kind) {
    HabitKind.stories => ApiPaths.contestTaskStories,
    HabitKind.steal => ApiPaths.contestTaskSteal,
    HabitKind.numbersImport => ApiPaths.contestTaskImport,
  };

  static Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw ApiContestRepository.refusalOf(e);
    }
  }

  static Map<String, dynamic> _body(Response<Map<String, dynamic>> r) {
    final Map<String, dynamic>? data = r.data;
    if (data == null) throw const ContestUnavailable();
    return data;
  }

  static Map<String, dynamic> _inner(Map<String, dynamic> data, String key) {
    final Object? inner = data[key];
    if (inner is! Map<String, dynamic>) throw const ContestUnavailable();
    return inner;
  }

  static DioMediaType _typeOf(String filename) {
    final String n = filename.toLowerCase();
    if (n.endsWith('.xlsx')) {
      return DioMediaType(
        'application',
        'vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    }
    return ApiContestRepository.imageTypeOf(filename);
  }

  @override
  Future<HabitLevelView> fetchHabit(HabitKind kind) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(_taskPath(kind), queryParameters: _layout);
    return HabitLevelView.fromJson(_inner(_body(r), 'view'));
  });

  @override
  Future<HabitSettleResult> settleHabit(HabitKind kind) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(_taskPath(kind), queryParameters: _layout);
    return HabitSettleResult.fromJson(_inner(_body(r), 'result'));
  });

  @override
  Future<void> addStory({required String text, required String kind}) =>
      _call(() async {
        await _client.post<Map<String, dynamic>>(
          ApiPaths.substance,
          data: <String, dynamic>{
            'text': text,
            'kind': kind,
            'source': 'weekly_chat',
          },
        );
      });

  @override
  Future<StealResult> stealStructure({
    String? text,
    Uint8List? image,
    String? filename,
  }) async {
    if (image != null && image.length > kMaxHabitImageBytes) {
      throw const ContestTooLarge('That image is larger than 8 MB.');
    }
    return _call(() async {
      final Response<Map<String, dynamic>> r;
      if (image != null) {
        final String name = filename ?? 'post.jpg';
        r = await _client.sendMultipart<Map<String, dynamic>>(
          ApiPaths.structuresSteal,
          FormData.fromMap(<String, dynamic>{
            'file': MultipartFile.fromBytes(
              image,
              filename: name,
              contentType: ApiContestRepository.imageTypeOf(name),
            ),
          }),
        );
      } else {
        r = await _client.post<Map<String, dynamic>>(
          ApiPaths.structuresSteal,
          data: <String, dynamic>{'text': text ?? ''},
        );
      }
      return StealResult.fromJson(_body(r));
    });
  }

  @override
  Future<void> saveStructure(Map<String, dynamic> structure) => _call(() async {
    await _client.post<Map<String, dynamic>>(
      ApiPaths.structures,
      data: <String, dynamic>{'structure': structure},
    );
  });

  @override
  Future<ReachImportStatus> fetchImportStatus() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.reachImport);
    return ReachImportStatus.fromJson(_body(r));
  });

  @override
  Future<ReachImportResult> importNumbers({
    required Uint8List bytes,
    required String filename,
    String? postId,
  }) async {
    final bool xlsx = filename.toLowerCase().endsWith('.xlsx');
    if (bytes.length > (xlsx ? kMaxReachExportBytes : kMaxHabitImageBytes)) {
      throw ContestTooLarge(
        xlsx
            ? 'That file is larger than 10 MB.'
            : 'That image is larger than 8 MB.',
      );
    }
    return _call(() async {
      final Response<Map<String, dynamic>> r = await _client
          .sendMultipart<Map<String, dynamic>>(
            ApiPaths.reachImport,
            FormData.fromMap(<String, dynamic>{
              'file': MultipartFile.fromBytes(
                bytes,
                filename: filename,
                contentType: _typeOf(filename),
              ),
              'postId': ?postId,
            }),
          );
      return ReachImportResult.fromJson(_body(r));
    });
  }

  @override
  Future<FirstCommentView> fetchFirstComment({
    String? postId,
    String? article,
  }) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(
          ApiPaths.contestTaskFirstComment,
          queryParameters: <String, dynamic>{
            'postId': ?postId,
            'article': ?article,
            ..._layout,
          },
        );
    return FirstCommentView.fromJson(_inner(_body(r), 'view'));
  });

  @override
  Future<FirstCommentResult> markFirstCommentPosted(String occurrence) =>
      _call(() async {
        final Response<Map<String, dynamic>> r = await _client
            .post<Map<String, dynamic>>(
              ApiPaths.contestTaskFirstComment,
              queryParameters: _layout,
              data: <String, dynamic>{'occurrence': occurrence},
            );
        return FirstCommentResult.fromJson(_inner(_body(r), 'result'));
      });

  @override
  Future<String?> draftFirstComment(String postId) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.writeFirstComment,
          data: <String, dynamic>{'postId': postId},
        );
    final Object? c = _body(r)['firstComment'];
    return c is String && c.trim().isNotEmpty ? c : null;
  });

  @override
  Future<MyRevokedClaims> fetchAppeals() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.contestAppeals);
    return MyRevokedClaims.fromJson(_body(r));
  });

  @override
  Future<void> fileAppeal({required String taskId, required String message}) =>
      _call(() async {
        await _client.post<Map<String, dynamic>>(
          ApiPaths.contestAppeals,
          data: <String, dynamic>{'taskId': taskId, 'message': message},
        );
      });
}

/// In-memory [HabitLevelRepository] for the mock flavor and the tests: it
/// plays the server's rules (two stories settle Sunday; a saved structure
/// settles Tuesday; an import that matched a post settles Saturday).
class FakeHabitLevelRepository implements HabitLevelRepository {
  FakeHabitLevelRepository({this.latency = const Duration(milliseconds: 300)});

  final Duration latency;

  int _stories = 0;
  bool _stolen = false;
  bool _imported = false;
  final Map<HabitKind, int> _paid = <HabitKind, int>{};
  final Set<String> _posted = <String>{};
  final List<RevokedClaim> _claims = <RevokedClaim>[
    RevokedClaim(
      taskId: 'fake-revoked-1',
      kind: 'feed_comments',
      kindLabel: 'Post 10 valuable comments',
      occurrence: '2026-12-15',
      reason: 'Two of the links were not your comments.',
      pointsDeducted: 150,
      revokedAt: '2026-12-16T10:00:00.000Z',
      appealBy: '2026-12-31T10:00:00.000Z',
      canAppeal: true,
    ),
  ];

  static const Map<HabitKind, int> _points = <HabitKind, int>{
    HabitKind.stories: 50,
    HabitKind.steal: 50,
    HabitKind.numbersImport: 50,
  };

  Future<T> _answer<T>(T Function() read) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return read();
  }

  NodeProgressView _progress(HabitKind kind) => switch (kind) {
    HabitKind.stories => (done: _stories.clamp(0, 2), required: 2),
    HabitKind.steal => (done: _stolen ? 1 : 0, required: 1),
    HabitKind.numbersImport => (done: _imported ? 1 : 0, required: 1),
  };

  HabitLevelView _view(HabitKind kind) {
    final NodeProgressView p = _progress(kind);
    return HabitLevelView(
      kind: kind.wire,
      status: _paid.containsKey(kind) ? HabitStatus.done : HabitStatus.open,
      points: _points[kind]!,
      pointsApplied: _paid[kind],
      progress: NodeProgress(done: p.done, required: p.required),
    );
  }

  @override
  Future<HabitLevelView> fetchHabit(HabitKind kind) =>
      _answer(() => _view(kind));

  @override
  Future<HabitSettleResult> settleHabit(HabitKind kind) => _answer(() {
    final NodeProgressView p = _progress(kind);
    if (_paid.containsKey(kind)) {
      return HabitSettleResult(view: _view(kind));
    }
    if (p.done < p.required) {
      throw const ContestNotOpen('That level is not finished yet.');
    }
    _paid[kind] = _points[kind]!;
    return HabitSettleResult(view: _view(kind), pointsApplied: _points[kind]!);
  });

  @override
  Future<void> addStory({required String text, required String kind}) =>
      _answer(() {
        if (text.trim().isEmpty) throw const ContestInvalid('Write it first.');
        _stories++;
      });

  @override
  Future<StealResult> stealStructure({
    String? text,
    Uint8List? image,
    String? filename,
  }) => _answer(() {
    final Map<String, dynamic> raw = <String, dynamic>{
      'name': 'Before and after',
      'hookType': 'contrast',
      'hookLine': 'A number before and a number after, in the first line',
      'hookLabel': 'Contrast hook',
      'steps': <Map<String, String>>[
        <String, String>{
          'kind': 'hook',
          'label': 'The turn',
          'guide': 'Where you were, and where you are now',
        },
        <String, String>{
          'kind': 'story',
          'label': 'What changed',
          'guide': 'The one decision that moved it',
        },
        <String, String>{
          'kind': 'lesson',
          'label': 'The lesson',
          'guide': 'What the reader can do tomorrow',
        },
      ],
      'lengthBand': 'medium',
      'approxWords': 180,
      'approxLines': 12,
      'lengthLine': 'About 180 words, 12 short lines',
      'whyItWorked': 'The first line makes a promise the rest keeps.',
    };
    return StealResult.fromJson(<String, dynamic>{
      'family': 'story',
      'draft': raw,
      'match': null,
    });
  });

  @override
  Future<void> saveStructure(Map<String, dynamic> structure) =>
      _answer(() => _stolen = true);

  @override
  Future<ReachImportStatus> fetchImportStatus() =>
      _answer(() => const ReachImportStatus());

  @override
  Future<ReachImportResult> importNumbers({
    required Uint8List bytes,
    required String filename,
    String? postId,
  }) => _answer(() {
    _imported = true;
    return const ReachImportResult(matched: 3, unmatched: 2, followers: 1240);
  });

  @override
  Future<FirstCommentView> fetchFirstComment({
    String? postId,
    String? article,
  }) => _answer(() {
    final String occurrence = postId != null
        ? 'post:$postId'
        : 'article:${article ?? ''}';
    return FirstCommentView(
      status: _posted.contains(occurrence)
          ? HabitStatus.done
          : HabitStatus.open,
      target: postId != null ? 'post' : 'article',
      occurrence: occurrence,
      postId: postId,
      article: article,
      title: 'What a failed launch taught me about pricing',
      comment:
          'The part I left out of the post: we nearly kept the old price. '
          'What would you have done?',
      openUrl: 'https://www.linkedin.com/feed/',
    );
  });

  @override
  Future<FirstCommentResult> markFirstCommentPosted(String occurrence) =>
      _answer(() {
        final bool already = !_posted.add(occurrence);
        return FirstCommentResult(
          alreadyDone: already,
          view: FirstCommentView(
            status: HabitStatus.done,
            occurrence: occurrence,
          ),
        );
      });

  @override
  Future<String?> draftFirstComment(String postId) => _answer(
    () => 'One thing I did not say in the post: it took three tries.',
  );

  @override
  Future<MyRevokedClaims> fetchAppeals() =>
      _answer(() => MyRevokedClaims(claims: List<RevokedClaim>.of(_claims)));

  @override
  Future<void> fileAppeal({required String taskId, required String message}) =>
      _answer(() {
        final int i = _claims.indexWhere(
          (RevokedClaim c) => c.taskId == taskId,
        );
        if (i < 0) throw const ContestInvalid('That claim is not yours.');
        if (!_claims[i].canAppeal) {
          throw const ContestConflict('This claim was already appealed.');
        }
        _claims[i] = _claims[i].copyWith(
          canAppeal: false,
          appeal: AppealRecord(
            message: message,
            at: DateTime.now().toUtc().toIso8601String(),
            respondBy: DateTime.now()
                .toUtc()
                .add(const Duration(days: 15))
                .toIso8601String(),
          ),
        );
      });
}

typedef NodeProgressView = ({int done, int required});

final Provider<HabitLevelRepository> habitLevelRepositoryProvider =
    Provider<HabitLevelRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      if (useFake && !kReleaseMode) return FakeHabitLevelRepository();
      return ApiHabitLevelRepository(ref.watch(dioClientProvider));
    });
