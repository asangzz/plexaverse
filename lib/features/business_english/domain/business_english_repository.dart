import '../../../core/plan/plan_refusal.dart';
import 'coach_state.dart';
import 'practice.dart';

/// A refused or failed voice-practice request, in words the page can show.
class BusinessEnglishFailure implements Exception {
  const BusinessEnglishFailure(this.message, {this.code, this.refusal});

  final String message;

  /// The server's envelope code (CONSENT_REQUIRED, LIMIT_REACHED, …).
  final String? code;

  /// Set for the plan gate (no plan, or today's calls used up).
  final PlanRefusal? refusal;

  /// A refusal that means the page's overview is out of date: consent went
  /// stale, the day's calls ran out, or the plan lapsed.
  bool get staleOverview =>
      code == 'CONSENT_REQUIRED' ||
      code == 'LIMIT_REACHED' ||
      code == 'INSUFFICIENT_XP';

  @override
  String toString() => 'BusinessEnglishFailure($code): $message';
}

/// The seam to `/mobile/v1/business-english/**` and the consent ledger.
abstract class BusinessEnglishRepository {
  /// `GET /business-english`.
  Future<PracticeOverview> fetchOverview();

  /// `PATCH /user/consent {purpose: 'voice_practice', granted: true,
  /// source: 'in_context'}` — the card on this page is where it is asked.
  Future<void> grantVoiceConsent();

  /// `POST /business-english/session {sdp, scenario}`.
  Future<StartedCall> startCall({
    required String sdpOffer,
    required String scenario,
  });

  /// `POST /business-english/session/:id/end`. Idempotent.
  Future<PracticeSession> endCall({
    required String sessionId,
    required List<PracticeUpgrade> upgrades,
    required RealtimeUsage usage,
    required bool connected,
  });
}

/// The state of the call's peer connection, as the controller needs it.
enum VoiceLink { connecting, connected, failed, closed }

/// A microphone or WebRTC failure before the call is up.
class VoiceEngineException implements Exception {
  const VoiceEngineException(this.message);
  final String message;
  @override
  String toString() => 'VoiceEngineException: $message';
}

/// One WebRTC call: the microphone, the peer connection to OpenAI and its
/// `oai-events` data channel. The app never holds an OpenAI credential — the
/// offer goes to our server, which answers with OpenAI's SDP.
abstract class VoiceCallEngine {
  /// Opens the microphone and the peer connection and returns the SDP offer.
  /// Throws [VoiceEngineException] when the microphone is refused or missing.
  Future<String> open();

  /// Applies OpenAI's SDP answer.
  Future<void> accept(String sdpAnswer);

  /// Realtime server events, decoded.
  Stream<Map<String, dynamic>> get events;

  /// The peer connection's state.
  Stream<VoiceLink> get link;

  /// The data channel opened — Plexa may be asked to speak first.
  Stream<void> get channelOpen;

  void send(Map<String, dynamic> event);

  void setMuted(bool muted);

  /// Stops the microphone and closes everything. Safe to call twice.
  Future<void> close();
}
