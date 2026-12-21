import 'package:dio/dio.dart' show DioException, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/discover.dart';
import 'fake_discover_repository.dart';

export 'fake_discover_repository.dart';

/// Dio-backed [DiscoverRepository] — the web's `/api/mobile/v1/discover/**`.
///
/// [DioClient] unwraps the envelope, so each body is the web's own. A refusal
/// is read by its CODE; a plan refusal on the draft is rethrown as the core
/// [PlanRefusal] so the screen shows the one plan sheet every AI feature does.
class ApiDiscoverRepository implements DiscoverRepository {
  const ApiDiscoverRepository(this._client);

  final DioClient _client;

  @override
  Future<DiscoverMembership> fetchMembership() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.discoverMembership);
    return DiscoverMembership.fromJson(_body(r));
  });

  @override
  Future<DiscoverMembership> join({bool adult = false, String? linkedinUrl}) =>
      _call(() async {
        final Response<Map<String, dynamic>> r = await _client
            .post<Map<String, dynamic>>(
              ApiPaths.discoverMembership,
              // A literal true, and only when ticked.
              data: <String, dynamic>{
                if (adult) 'adult': true,
                if (linkedinUrl != null && linkedinUrl.trim().isNotEmpty)
                  'linkedinUrl': linkedinUrl.trim(),
              },
            );
        return DiscoverMembership.fromJson(_body(r));
      });

  @override
  Future<DiscoverMembership> leave() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .delete<Map<String, dynamic>>(ApiPaths.discoverMembership);
    return DiscoverMembership.fromJson(_body(r));
  });

  @override
  Future<DiscoverMembership> updateSettings({
    bool? notifyComments,
    String? linkedinUrl,
    bool clearLinkedinUrl = false,
  }) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .patch<Map<String, dynamic>>(
          ApiPaths.discoverMembership,
          data: <String, dynamic>{
            'notifyComments': ?notifyComments,
            if (clearLinkedinUrl)
              'linkedinUrl': null
            else if (linkedinUrl != null)
              'linkedinUrl': linkedinUrl.trim(),
          },
        );
    return DiscoverMembership.fromJson(_body(r));
  });

  @override
  Future<void> declareAdult() => _call(() async {
    await _client.post<Map<String, dynamic>>(
      ApiPaths.userAdult,
      data: <String, dynamic>{'confirm': true},
    );
  });

  @override
  Future<DiscoverFeedPage> fetchFeed({String? before}) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(
          ApiPaths.discoverFeed,
          queryParameters: <String, dynamic>{'before': ?before},
        );
    return DiscoverFeedPage.fromJson(_body(r));
  });

  @override
  Future<List<DiscoverPerson>> fetchPeople() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.discoverPeople);
    final Object? list = _body(r)['people'];
    return <DiscoverPerson>[
      if (list is List)
        for (final Object? p in list)
          if (p is Map) DiscoverPerson.fromJson(Map<String, dynamic>.from(p)),
    ];
  });

  @override
  Future<DiscoverMemberPage> fetchMember(String key) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(
          '${ApiPaths.discoverMember}/${Uri.encodeComponent(key)}',
        );
    return DiscoverMemberPage.fromJson(_body(r));
  });

  @override
  Future<bool> setFollowing(String key, {required bool follow}) =>
      _call(() async {
        final Map<String, dynamic> body = <String, dynamic>{'key': key};
        final Response<Map<String, dynamic>> r = follow
            ? await _client.post<Map<String, dynamic>>(
                ApiPaths.discoverFollow,
                data: body,
              )
            : await _client.delete<Map<String, dynamic>>(
                ApiPaths.discoverFollow,
                data: body,
              );
        return _body(r)['following'] == true;
      });

  @override
  Future<bool> setHidden(String key, {required bool hide}) => _call(() async {
    final Map<String, dynamic> body = <String, dynamic>{'key': key};
    final Response<Map<String, dynamic>> r = hide
        ? await _client.post<Map<String, dynamic>>(
            ApiPaths.discoverHide,
            data: body,
          )
        : await _client.delete<Map<String, dynamic>>(
            ApiPaths.discoverHide,
            data: body,
          );
    return _body(r)['hidden'] == true;
  });

  @override
  Future<void> reportPost(String postId, String reason) => _call(() async {
    await _client.post<Map<String, dynamic>>(
      ApiPaths.discoverReport,
      data: <String, dynamic>{'postId': postId, 'reason': reason},
    );
  });

  @override
  Future<String> draftComment(
    String postId, {
    required DiscoverAngle angle,
    String? avoid,
  }) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.discoverDraft,
          data: <String, dynamic>{
            'postId': postId,
            'angle': angle.wire,
            if (avoid != null && avoid.trim().isNotEmpty) 'avoid': avoid,
          },
        );
    final Object? c = _body(r)['comment'];
    if (c is! String || c.trim().isEmpty) throw const DiscoverUnavailable();
    return c;
  });

  @override
  Future<DiscoverClaimResult> claimComment(String postId) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.discoverComments,
          data: <String, dynamic>{'postId': postId},
        );
    return DiscoverClaimResult.fromJson(_body(r));
  });

  @override
  Future<void> reportMissing(String commentId) => _call(() async {
    await _client.post<Map<String, dynamic>>(
      '${ApiPaths.discoverComments}/${Uri.encodeComponent(commentId)}/missing',
    );
  });

  @override
  Future<DiscoverActivity> fetchActivity() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.discoverActivity);
    return DiscoverActivity.fromJson(_body(r));
  });

  // ── The seam ─────────────────────────────────────────────────────────────

  static Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DiscoverFailure {
      rethrow;
    } on DioException catch (e) {
      final PlanRefusal? plan = PlanRefusal.fromDioException(e);
      if (plan != null) throw plan;
      throw _mapped(e);
    }
  }

  static Map<String, dynamic> _body(Response<Map<String, dynamic>> r) {
    final Map<String, dynamic>? data = r.data;
    if (data == null) throw const DiscoverUnavailable();
    return data;
  }

  static DiscoverFailure _mapped(DioException e) {
    final Object? error = e.error;
    final Failure? failure = error is Failure ? error : null;
    final String? said = failure?.message?.trim();
    final String? message = said == null || said.isEmpty ? null : said;
    return switch (failure?.errorCode) {
      'ADULT_REQUIRED' =>
        message == null
            ? const DiscoverAdultRequired()
            : DiscoverAdultRequired(message),
      'NOT_MEMBER' =>
        message == null
            ? const DiscoverNotMember()
            : DiscoverNotMember(message),
      'NOT_FOUND' =>
        message == null ? const DiscoverNotFound() : DiscoverNotFound(message),
      'SELF' || 'VALIDATION_FAILED' || 'CONFLICT' => DiscoverRefused(
        message ?? 'That did not come through. Try again.',
      ),
      _ => DiscoverUnavailable(switch (failure) {
        NetworkFailure() => 'No connection. Check your network and try again.',
        AuthFailure() => 'Your session expired. Sign in again.',
        _ => message ?? 'That did not come through. Try again.',
      }),
    };
  }
}

/// Mock ↔ real switch on `useFakeBackend`. A release build can never resolve
/// the fake.
final Provider<DiscoverRepository> discoverRepositoryProvider =
    Provider<DiscoverRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeDiscoverRepository();
      return ApiDiscoverRepository(ref.watch(dioClientProvider));
    });
