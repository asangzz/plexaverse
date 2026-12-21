import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/business_english_repositories.dart';
import '../domain/business_english_repository.dart';
import '../domain/coach_state.dart';
import '../domain/practice.dart';

part 'business_english_controllers.g.dart';

/// `GET /business-english` — the page's overview. Re-read after a call, a
/// consent and any refusal that means it went stale.
@riverpod
class PracticeOverviewController extends _$PracticeOverviewController {
  @override
  Future<PracticeOverview> build() =>
      ref.watch(businessEnglishRepositoryProvider).fetchOverview();
}

/// The in-context `voice_practice` consent ("I agree — let’s talk").
@riverpod
class VoiceConsentController extends _$VoiceConsentController {
  @override
  AsyncValue<void> build() => const AsyncData<void>(null);

  Future<void> agree() async {
    if (state.isLoading) return;
    state = const AsyncLoading<void>();
    try {
      await ref.read(businessEnglishRepositoryProvider).grantVoiceConsent();
      state = const AsyncData<void>(null);
      ref.invalidate(practiceOverviewControllerProvider);
    } on Object catch (e, st) {
      state = AsyncError<void>(e, st);
    }
  }
}

/// Which scenario is picked. UI-only.
@riverpod
class PracticeScenarioSelection extends _$PracticeScenarioSelection {
  @override
  String build() => defaultScenarioId;

  void select(String id) => state = id;
}

enum CallStatus { idle, connecting, live, ending, ended, error }

@immutable
class VoiceCallState {
  const VoiceCallState({
    this.status = CallStatus.idle,
    this.coach = const CoachState(),
    this.error,
    this.muted = false,
    this.endsAt,
    this.now,
    this.summary,
    this.scenario = defaultScenarioId,
  });

  final CallStatus status;
  final CoachState coach;
  final BusinessEnglishFailure? error;
  final bool muted;
  final DateTime? endsAt;
  final DateTime? now;
  final PracticeSession? summary;
  final String scenario;

  bool get onCall =>
      status == CallStatus.connecting ||
      status == CallStatus.live ||
      status == CallStatus.ending;

  /// Seconds left on the clock, once the server has set the end.
  int? get secondsLeft {
    final DateTime? end = endsAt;
    if (end == null) return null;
    final int s = (end.difference(now ?? DateTime.now()).inMilliseconds / 1000)
        .ceil();
    return s < 0 ? 0 : s;
  }

  VoiceCallState copyWith({
    CallStatus? status,
    CoachState? coach,
    BusinessEnglishFailure? error,
    bool clearError = false,
    bool? muted,
    DateTime? endsAt,
    DateTime? now,
    PracticeSession? summary,
    bool clearSummary = false,
    String? scenario,
  }) => VoiceCallState(
    status: status ?? this.status,
    coach: coach ?? this.coach,
    error: clearError ? null : (error ?? this.error),
    muted: muted ?? this.muted,
    endsAt: endsAt ?? this.endsAt,
    now: now ?? this.now,
    summary: clearSummary ? null : (summary ?? this.summary),
    scenario: scenario ?? this.scenario,
  );
}

/// Plexa is asked to wrap up this many seconds before the limit.
const int wrapUpAtSeconds = 25;

/// Give up on a call whose connection has not come up after this long.
const Duration connectTimeout = Duration(seconds: 15);

/// One live voice call — the web's useRealtimeCoach. Owns the engine (mic,
/// peer connection, data channel) and tears it down exactly once however the
/// call ends: End call, the time limit, a dropped network, or leaving the page
/// (the provider is disposed, which reports the call to the server; the
/// server's own 5-minute cut-off closes it regardless).
@riverpod
class VoiceCallController extends _$VoiceCallController {
  VoiceCallEngine? _engine;
  final List<StreamSubscription<Object?>> _subs =
      <StreamSubscription<Object?>>[];
  Timer? _clock;
  Timer? _connectTimer;
  String? _sessionId;
  bool _connected = false;
  bool _ending = false;
  bool _wrapUpSent = false;

  /// Read once: `ref` may not be used while the provider is disposing, and
  /// [_leave] runs then.
  late BusinessEnglishRepository _repo;

  /// A copy of the coach state that outlives `state` for [_leave].
  CoachState _coach = const CoachState();

  @override
  VoiceCallState build() {
    _repo = ref.read(businessEnglishRepositoryProvider);
    ref.onDispose(_leave);
    return const VoiceCallState();
  }

  void _set(VoiceCallState next) {
    _coach = next.coach;
    if (ref.mounted) state = next;
  }

  void _send(Map<String, dynamic> event) => _engine?.send(event);

  Future<void> _teardown() async {
    _connectTimer?.cancel();
    _connectTimer = null;
    _clock?.cancel();
    _clock = null;
    for (final StreamSubscription<Object?> s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    final VoiceCallEngine? engine = _engine;
    _engine = null;
    await engine?.close();
  }

  Future<void> start(String scenario) async {
    if (_engine != null || _ending) return;
    _connected = false;
    _wrapUpSent = false;
    _sessionId = null;
    _set(VoiceCallState(status: CallStatus.connecting, scenario: scenario));

    final VoiceCallEngine engine = ref.read(voiceCallEngineFactoryProvider)();
    _engine = engine;
    _subs
      ..add(engine.events.listen(_onEvent))
      ..add(engine.link.listen(_onLink))
      // Plexa speaks first: the session instructions say how to open.
      ..add(
        engine.channelOpen.listen(
          (_) => _send(<String, dynamic>{'type': 'response.create'}),
        ),
      );

    final String offer;
    try {
      offer = await engine.open();
    } on VoiceEngineException catch (e) {
      await _teardown();
      _set(
        state.copyWith(
          status: CallStatus.error,
          error: BusinessEnglishFailure(e.message),
        ),
      );
      return;
    }
    if (!ref.mounted || _engine != engine) return;

    final StartedCall started;
    try {
      started = await _repo.startCall(sdpOffer: offer, scenario: scenario);
    } on BusinessEnglishFailure catch (e) {
      await _teardown();
      _set(state.copyWith(status: CallStatus.error, error: e));
      if (e.staleOverview && ref.mounted) {
        ref.invalidate(practiceOverviewControllerProvider);
      }
      return;
    }
    _sessionId = started.sessionId;
    if (!ref.mounted || _engine != engine) {
      // Left the page while the server was answering.
      await _report(started.sessionId);
      return;
    }

    _set(
      state.copyWith(
        endsAt: DateTime.tryParse(started.endsAt)?.toLocal(),
        now: DateTime.now(),
      ),
    );
    try {
      await engine.accept(started.sdp);
    } on Object {
      await end();
      _set(
        state.copyWith(
          status: CallStatus.error,
          error: const BusinessEnglishFailure(
            'Could not start the call. Check your connection and try again.',
          ),
        ),
      );
      return;
    }
    _connectTimer = Timer(connectTimeout, () {
      if (!_connected) unawaited(end());
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _onLink(VoiceLink link) {
    switch (link) {
      case VoiceLink.connected:
        _connected = true;
        _connectTimer?.cancel();
        _set(state.copyWith(status: CallStatus.live, now: DateTime.now()));
      case VoiceLink.failed:
        unawaited(end());
      case VoiceLink.connecting:
      case VoiceLink.closed:
        break;
    }
  }

  void _onEvent(Map<String, dynamic> event) {
    final CoachStep step = applyRealtimeEvent(state.coach, event);
    _set(state.copyWith(coach: step.state));
    step.send.forEach(_send);
  }

  /// The clock: asks Plexa to wrap up near the end, and ends the call at the
  /// limit. The server hangs up shortly after anyway.
  void _tick() {
    final DateTime t = DateTime.now();
    _set(state.copyWith(now: t));
    final int? left = state.secondsLeft;
    if (left == null) return;
    if (left <= 0) {
      unawaited(end());
    } else if (left <= wrapUpAtSeconds &&
        !_wrapUpSent &&
        !state.coach.userSpeaking &&
        !state.coach.coachSpeaking) {
      _wrapUpSent = true;
      _send(<String, dynamic>{
        'type': 'response.create',
        'response': <String, dynamic>{
          'instructions':
              'The call ends in about twenty seconds. Wrap up warmly in one '
              'or two sentences: name the one upgrade worth remembering from '
              'today, then say goodbye.',
        },
      });
    }
  }

  Future<PracticeSession?> _report(String sessionId) async {
    try {
      return await _repo.endCall(
        sessionId: sessionId,
        upgrades: _coach.upgrades,
        usage: _coach.usage,
        connected: _connected,
      );
    } on Object {
      return null;
    }
  }

  /// End call — also the time limit and a failed connection.
  Future<void> end() async {
    if (_ending) return;
    _ending = true;
    final String? sessionId = _sessionId;
    await _teardown();
    final CoachState coach = state.coach.copyWith(
      userSpeaking: false,
      coachSpeaking: false,
    );
    if (sessionId == null) {
      _set(state.copyWith(status: CallStatus.idle, coach: coach, muted: false));
      _ending = false;
      return;
    }
    _set(state.copyWith(status: CallStatus.ending, coach: coach, muted: false));
    final PracticeSession? summary = await _report(sessionId);
    _sessionId = null;
    _ending = false;
    if (!ref.mounted) return;
    _set(
      state.copyWith(
        status: CallStatus.ended,
        summary: summary,
        clearSummary: summary == null,
      ),
    );
    ref.invalidate(practiceOverviewControllerProvider);
  }

  void toggleMute() {
    final VoiceCallEngine? engine = _engine;
    if (engine == null || state.status != CallStatus.live) return;
    final bool muted = !state.muted;
    engine.setMuted(muted);
    _set(state.copyWith(muted: muted));
  }

  void clearError() => _set(state.copyWith(clearError: true));

  /// Leaving the page mid-call: close the connection (which stops the audio
  /// and the billing) and report the session, fire and forget.
  void _leave() {
    final String? sessionId = _sessionId;
    final BusinessEnglishRepository repo = _repo;
    final CoachState coach = _coach;
    final bool connected = _connected;
    unawaited(_teardown());
    if (sessionId == null || _ending) return;
    _sessionId = null;
    unawaited(
      repo
          .endCall(
            sessionId: sessionId,
            upgrades: coach.upgrades,
            usage: coach.usage,
            connected: connected,
          )
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }
}
