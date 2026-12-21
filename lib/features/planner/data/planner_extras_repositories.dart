import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/planner_extras.dart';

/// Paths of the planner's hand-off routes on the mobile API.
abstract final class PlannerExtrasPaths {
  static const String firstComment = '/write/first-comment';
  static const String hooks = '/ai/hooks';
  static const String mcpConnection = '/user/mcp-connection';
}

/// The one refusal mapping: the plan gate's 402 (details kept for the plan
/// sheet), else the server's code and sentence.
PlannerActionFailure plannerExtrasFailure(Object e) {
  if (e is PlannerActionFailure) return e;
  if (e is! DioException) return const PlannerActionFailure(code: 'FAILED');
  final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
  if (refusal != null) {
    return PlannerActionFailure(
      code: refusal.isLimit ? 'LIMIT_REACHED' : 'NOT_ENTITLED',
      message: refusal.displayMessage(),
      refusal: refusal,
    );
  }
  final Object? failure = e.error;
  final String? message = failure is Failure ? failure.message : null;
  return PlannerActionFailure(
    code: failure is Failure ? failure.errorCode : null,
    message: message != null && message.isNotEmpty ? message : null,
  );
}

class ApiPlannerExtrasRepository implements PlannerExtrasRepository {
  const ApiPlannerExtrasRepository(this._client);

  final DioClient _client;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw plannerExtrasFailure(e);
    }
  }

  Map<String, dynamic> _target(FirstCommentTarget kind, String id) =>
      <String, dynamic>{
        kind == FirstCommentTarget.article ? 'articleId' : 'postId': id,
      };

  FirstCommentView _view(Map<String, dynamic>? data) {
    if (data == null) throw const PlannerActionFailure(code: 'FAILED');
    return FirstCommentView.fromJson(data);
  }

  @override
  Future<FirstCommentView> firstComment(FirstCommentTarget kind, String id) =>
      _call(() async {
        final response = await _client.get<Map<String, dynamic>>(
          PlannerExtrasPaths.firstComment,
          queryParameters: _target(kind, id),
        );
        return _view(response.data);
      });

  @override
  Future<FirstCommentView> draftFirstComment(
    FirstCommentTarget kind,
    String id, {
    bool force = false,
  }) => _call(() async {
    final response = await _client.post<Map<String, dynamic>>(
      PlannerExtrasPaths.firstComment,
      data: <String, dynamic>{..._target(kind, id), if (force) 'force': true},
    );
    return _view(response.data);
  });

  @override
  Future<FirstCommentView> saveFirstComment(
    FirstCommentTarget kind,
    String id,
    String text,
  ) => _call(() async {
    final response = await _client.put<Map<String, dynamic>>(
      PlannerExtrasPaths.firstComment,
      data: <String, dynamic>{..._target(kind, id), 'text': text},
    );
    return _view(response.data);
  });

  @override
  Future<List<HookOption>> hooks(String postId) => _call(() async {
    final response = await _client.post<Map<String, dynamic>>(
      PlannerExtrasPaths.hooks,
      data: <String, dynamic>{'postId': postId},
    );
    return <HookOption>[
      for (final Object? h
          in (response.data?['hooks'] as List<Object?>? ?? const <Object?>[]))
        if (h is Map<String, dynamic>) HookOption.fromJson(h),
    ].where((HookOption h) => h.text.trim().isNotEmpty).toList();
  });

  @override
  Future<HookApplied> applyHook(String postId, String hook) => _call(() async {
    final response = await _client.patch<Map<String, dynamic>>(
      PlannerExtrasPaths.hooks,
      data: <String, dynamic>{'postId': postId, 'hook': hook},
    );
    final Map<String, dynamic> data =
        response.data ?? const <String, dynamic>{};
    final Object? review = data['review'];
    return HookApplied(
      content: data['content'] as String? ?? '',
      reviewErrors: <String>[
        if (review is Map<String, dynamic>)
          for (final Object? e
              in (review['errors'] as List<Object?>? ?? const <Object?>[]))
            if (e is Map<String, dynamic> && e['message'] is String)
              e['message'] as String,
      ],
    );
  });

  @override
  Future<McpConnection> mcpConnection() => _call(() async {
    final response = await _client.get<Map<String, dynamic>>(
      PlannerExtrasPaths.mcpConnection,
    );
    return McpConnection.fromJson(response.data ?? const <String, dynamic>{});
  });

  @override
  Future<int> disconnectMcp() => _call(() async {
    final response = await _client.delete<Map<String, dynamic>>(
      PlannerExtrasPaths.mcpConnection,
    );
    return (response.data?['revoked'] as num?)?.toInt() ?? 0;
  });
}

/// In-memory hand-offs for the `mock` flavor: obviously sample text.
class FakePlannerExtrasRepository implements PlannerExtrasRepository {
  FakePlannerExtrasRepository();

  final Map<String, String> _comments = <String, String>{};
  bool _connected = false;

  static const String _server = 'https://www.plexaverse.com/api/mcp';

  FirstCommentView _view(FirstCommentTarget kind, String id) =>
      FirstCommentView(
        kind: kind,
        id: id,
        firstComment: _comments['${kind.name}:$id'],
        openUrl: kind == FirstCommentTarget.post
            ? 'https://www.linkedin.com/feed/'
            : null,
      );

  @override
  Future<FirstCommentView> firstComment(
    FirstCommentTarget kind,
    String id,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _view(kind, id);
  }

  @override
  Future<FirstCommentView> draftFirstComment(
    FirstCommentTarget kind,
    String id, {
    bool force = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final String key = '${kind.name}:$id';
    if (force || _comments[key] == null) {
      _comments[key] =
          'Sample first comment: the one-page checklist I use for this, '
          'step by step. Which step would you add?';
    }
    return _view(kind, id);
  }

  @override
  Future<FirstCommentView> saveFirstComment(
    FirstCommentTarget kind,
    String id,
    String text,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final String key = '${kind.name}:$id';
    if (text.trim().isEmpty) {
      _comments.remove(key);
    } else {
      _comments[key] = text.trim();
    }
    return _view(kind, id);
  }

  @override
  Future<List<HookOption>> hooks(String postId) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return const <HookOption>[
      HookOption(
        text: 'Sample: I nearly skipped this step.',
        angle: 'a confession',
      ),
      HookOption(text: 'Sample: Nobody tells you this part.', angle: 'a gap'),
      HookOption(text: 'Sample: 3 weeks. 1 change.', angle: 'a number'),
      HookOption(text: 'Sample: My manager was right.', angle: 'a turn'),
      HookOption(
        text: 'Sample: Stop writing long briefs.',
        angle: 'a challenge',
      ),
    ];
  }

  @override
  Future<HookApplied> applyHook(String postId, String hook) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return HookApplied(content: '$hook\n\nSample body of the post.');
  }

  @override
  Future<McpConnection> mcpConnection() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return McpConnection(
      connected: _connected,
      serverUrl: _server,
      connections: _connected
          ? <McpClientConnection>[
              McpClientConnection(
                clientName: 'ChatGPT (sample)',
                connectedAt: DateTime.now().subtract(const Duration(days: 2)),
                canWrite: true,
              ),
            ]
          : const <McpClientConnection>[],
    );
  }

  /// Mock only: pretend ChatGPT finished connecting.
  void connectForMock() => _connected = true;

  @override
  Future<int> disconnectMcp() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final int n = _connected ? 1 : 0;
    _connected = false;
    return n;
  }
}

/// Mock ↔ real switch on `useFakeBackend`, as the planner repository.
final Provider<PlannerExtrasRepository> plannerExtrasRepositoryProvider =
    Provider<PlannerExtrasRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakePlannerExtrasRepository();
      return ApiPlannerExtrasRepository(ref.watch(dioClientProvider));
    });
