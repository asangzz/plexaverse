import 'package:dio/dio.dart' show DioException, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/business_english_repository.dart';
import '../domain/coach_state.dart';
import '../domain/practice.dart';
import 'voice_call_engines.dart';

/// Dio-backed [BusinessEnglishRepository]. [DioClient] unwraps the envelope;
/// every failure leaves here as a [BusinessEnglishFailure].
class ApiBusinessEnglishRepository implements BusinessEnglishRepository {
  const ApiBusinessEnglishRepository(this._client);

  final DioClient _client;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
      final Object? inner = e.error;
      final String? code = inner is Failure ? inner.errorCode : null;
      if (refusal != null) {
        return Future<T>.error(
          BusinessEnglishFailure(
            refusal.displayMessage(),
            code: code,
            refusal: refusal,
          ),
        );
      }
      if (inner is Failure) {
        return Future<T>.error(
          BusinessEnglishFailure(
            inner.message ?? _defaultMessage(inner),
            code: code,
          ),
        );
      }
      return Future<T>.error(
        const BusinessEnglishFailure('Could not reach Plexaverse. Try again.'),
      );
    } on BusinessEnglishFailure {
      rethrow;
    } on Object {
      return Future<T>.error(
        const BusinessEnglishFailure('Something went wrong. Try again.'),
      );
    }
  }

  static String _defaultMessage(Failure failure) => switch (failure) {
    NetworkFailure() => 'No connection. Check your network and try again.',
    TimeoutFailure() => 'That took longer than expected. Try again.',
    AuthFailure() => 'Your session expired. Sign in again.',
    NotFoundFailure() => 'That call is no longer available.',
    ValidationFailure() => 'The call could not be set up. Try again.',
    ClientFailure() => 'That request was rejected.',
    ServerFailure() => 'Plexa could not pick up just now.',
    UnknownFailure() => 'Something went wrong. Try again.',
  };

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) {
    final Map<String, dynamic>? data = r.data;
    if (data == null) {
      throw const BusinessEnglishFailure('Nothing came back. Try again.');
    }
    return data;
  }

  @override
  Future<PracticeOverview> fetchOverview() => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(ApiPaths.businessEnglish);
    return PracticeOverview.fromJson(_data(r));
  });

  @override
  Future<void> grantVoiceConsent() => _guard(() async {
    await _client.patch<Map<String, dynamic>>(
      ApiPaths.userConsent,
      data: <String, dynamic>{
        'purpose': 'voice_practice',
        'granted': true,
        // The card on this page is where the user agreed.
        'source': 'in_context',
      },
    );
  });

  @override
  Future<StartedCall> startCall({
    required String sdpOffer,
    required String scenario,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.businessEnglishSession,
          data: <String, dynamic>{'sdp': sdpOffer, 'scenario': scenario},
        );
    return StartedCall.fromJson(_data(r));
  });

  @override
  Future<PracticeSession> endCall({
    required String sessionId,
    required List<PracticeUpgrade> upgrades,
    required RealtimeUsage usage,
    required bool connected,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> r = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.businessEnglishEnd(sessionId),
          data: <String, dynamic>{
            'upgrades': <Map<String, dynamic>>[
              for (final PracticeUpgrade u in upgrades) u.toJson(),
            ],
            'usage': usage.toJson(),
            'connected': connected,
          },
        );
    return PracticeSession.fromJson(_data(r));
  });
}

/// In-memory [BusinessEnglishRepository] for the `mock` flavor. Sample data,
/// plainly so.
class FakeBusinessEnglishRepository implements BusinessEnglishRepository {
  FakeBusinessEnglishRepository();

  bool _consented = false;
  int _used = 1;
  final List<PracticeSession> _recent = <PracticeSession>[
    PracticeSession(
      id: 'mock-session-1',
      scenario: 'standup',
      status: 'ended',
      startedAt: DateTime.now()
          .subtract(const Duration(hours: 3))
          .toIso8601String(),
      durationSeconds: 262,
      upgrades: const <PracticeUpgrade>[
        PracticeUpgrade(
          said: 'Yesterday I have finished the report.',
          better: 'Yesterday I finished the report.',
          why: 'A finished time in the past takes the simple past.',
          kind: 'grammar',
        ),
        PracticeUpgrade(
          said: 'I am blocked because of the API thing.',
          better: 'I am blocked on the payments API.',
          why: 'Name the blocker so someone can unblock it.',
          kind: 'clarity',
        ),
      ],
    ),
  ];

  @override
  Future<PracticeOverview> fetchOverview() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return PracticeOverview(
      configured: true,
      consented: _consented,
      usedToday: _used,
      recent: List<PracticeSession>.of(_recent),
    );
  }

  @override
  Future<void> grantVoiceConsent() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _consented = true;
  }

  @override
  Future<StartedCall> startCall({
    required String sdpOffer,
    required String scenario,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (_used >= 3) {
      throw const BusinessEnglishFailure(
        "You've used today's 3 practice sessions. Come back tomorrow.",
        code: 'LIMIT_REACHED',
      );
    }
    _used++;
    return StartedCall(
      sessionId: 'mock-session-${_recent.length + 1}',
      sdp: 'v=0 mock-answer',
      endsAt: DateTime.now()
          .add(const Duration(minutes: 5))
          .toUtc()
          .toIso8601String(),
    );
  }

  @override
  Future<PracticeSession> endCall({
    required String sessionId,
    required List<PracticeUpgrade> upgrades,
    required RealtimeUsage usage,
    required bool connected,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final PracticeSession s = PracticeSession(
      id: sessionId,
      scenario: 'catch_up',
      status: 'ended',
      startedAt: DateTime.now().toIso8601String(),
      durationSeconds: 95,
      upgrades: upgrades,
    );
    _recent.insert(0, s);
    return s;
  }
}

/// Mock ↔ real switch on `useFakeBackend`, as the other slices.
final Provider<BusinessEnglishRepository> businessEnglishRepositoryProvider =
    Provider<BusinessEnglishRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeBusinessEnglishRepository();
      return ApiBusinessEnglishRepository(ref.watch(dioClientProvider));
    });

/// Makes a fresh [VoiceCallEngine] per call. The mock flavor gets a scripted
/// one (no microphone, no network); tests override it.
final Provider<VoiceCallEngine Function()> voiceCallEngineFactoryProvider =
    Provider<VoiceCallEngine Function()>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      if (useFake && !kReleaseMode) return ScriptedVoiceCallEngine.new;
      return WebRtcVoiceCallEngine.new;
    });
