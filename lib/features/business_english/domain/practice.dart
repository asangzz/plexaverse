import 'package:freezed_annotation/freezed_annotation.dart';

part 'practice.freezed.dart';
part 'practice.g.dart';

/// Business English voice practice — the web's `/business-english`
/// (CLAUDE.md §6c there). A live spoken call with Plexa over WebRTC, on
/// OpenAI's Realtime API; the server holds the OpenAI key and hangs up at five
/// minutes. These are the wire shapes of `/mobile/v1/business-english/**`.

/// One phrase Plexa suggested the user improve (`note_upgrade`).
@freezed
abstract class PracticeUpgrade with _$PracticeUpgrade {
  const factory PracticeUpgrade({
    required String said,
    required String better,
    @Default('') String why,

    /// grammar | phrasing | vocabulary | tone | clarity.
    @Default('phrasing') String kind,
  }) = _PracticeUpgrade;

  factory PracticeUpgrade.fromJson(Map<String, dynamic> json) =>
      _$PracticeUpgradeFromJson(json);
}

/// A finished (or failed) call, as the phrasebook and the summary read it.
@freezed
abstract class PracticeSession with _$PracticeSession {
  const factory PracticeSession({
    required String id,
    required String scenario,
    required String status,
    required String startedAt,
    int? durationSeconds,
    @Default(<PracticeUpgrade>[]) List<PracticeUpgrade> upgrades,
  }) = _PracticeSession;

  factory PracticeSession.fromJson(Map<String, dynamic> json) =>
      _$PracticeSessionFromJson(json);
}

/// Everything the page needs before a call.
@freezed
abstract class PracticeOverview with _$PracticeOverview {
  const PracticeOverview._();

  const factory PracticeOverview({
    /// The server has an OpenAI key. False → "not switched on yet".
    @Default(false) bool configured,

    /// The `voice_practice` consent is current.
    @Default(false) bool consented,

    /// The plan covers a call. Read as `== false` only (a server that predates
    /// the field must not lock everyone out) — hence the default true.
    @Default(true) bool entitled,
    String? upgradeUrl,
    @Default(300) int sessionMaxSeconds,
    @Default(3) int dailyLimit,
    @Default(0) int usedToday,

    /// When a call frees up, if the user is at the limit (ISO-8601).
    String? nextSlotAt,
    @Default(<PracticeSession>[]) List<PracticeSession> recent,
  }) = _PracticeOverview;

  factory PracticeOverview.fromJson(Map<String, dynamic> json) =>
      _$PracticeOverviewFromJson(json);

  bool get atLimit => usedToday >= dailyLimit;
  int get callsLeft => (dailyLimit - usedToday).clamp(0, dailyLimit);
}

/// The server's answer to a call offer.
@freezed
abstract class StartedCall with _$StartedCall {
  const factory StartedCall({
    required String sessionId,

    /// OpenAI's SDP answer.
    required String sdp,
    required String endsAt,
    @Default(300) int maxSeconds,
  }) = _StartedCall;

  factory StartedCall.fromJson(Map<String, dynamic> json) =>
      _$StartedCallFromJson(json);
}

/// One practice scenario — the web's `SCENARIOS` (lib/business-english.ts),
/// word for word. The server reads only the id.
class PracticeScenario {
  const PracticeScenario(this.id, this.label, this.blurb);

  final String id;
  final String label;
  final String blurb;
}

const List<PracticeScenario> practiceScenarios = <PracticeScenario>[
  PracticeScenario(
    'catch_up',
    'Just chat',
    'Catch up about your week, like you would with a friend.',
  ),
  PracticeScenario(
    'standup',
    'Team stand-up',
    'Give a crisp update: done, next, blocked.',
  ),
  PracticeScenario(
    'client_call',
    'Client call',
    'Tell a client their project is running late.',
  ),
  PracticeScenario(
    'interview',
    'Job interview',
    '"So, tell me about yourself."',
  ),
  PracticeScenario(
    'raise',
    'Ask for a raise',
    'Make the case to your manager.',
  ),
  PracticeScenario(
    'networking',
    'Networking',
    'Small talk at a conference coffee break.',
  ),
];

/// The web's `callsLeftLine` (components/profile/account/format.ts) without
/// its full stop: "2 calls left today", "No calls left today".
String callsLeftLabel(PracticeOverview o) {
  final int left = o.callsLeft;
  if (left == 0) return 'No calls left today';
  return '$left ${left == 1 ? 'call' : 'calls'} left today';
}

const String defaultScenarioId = 'catch_up';

PracticeScenario scenarioOf(String? id) => practiceScenarios.firstWhere(
  (PracticeScenario s) => s.id == id,
  orElse: () => practiceScenarios.first,
);
