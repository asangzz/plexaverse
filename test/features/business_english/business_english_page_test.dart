import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/business_english/data/business_english_repositories.dart';
import 'package:plexaverse/features/business_english/domain/business_english_repository.dart';
import 'package:plexaverse/features/business_english/domain/coach_state.dart';
import 'package:plexaverse/features/business_english/domain/practice.dart';
import 'package:plexaverse/features/business_english/presentation/pages/business_english_page.dart';

class _Repo implements BusinessEnglishRepository {
  _Repo({this.consented = true, this.usedToday = 0, this.startError});

  bool consented;
  int usedToday;
  BusinessEnglishFailure? startError;
  int consentCalls = 0;
  String? startedScenario;
  final List<({String id, int upgrades, bool connected})> ended =
      <({String id, int upgrades, bool connected})>[];

  @override
  Future<PracticeOverview> fetchOverview() async => PracticeOverview(
    configured: true,
    consented: consented,
    usedToday: usedToday,
  );

  @override
  Future<void> grantVoiceConsent() async {
    consentCalls++;
    consented = true;
  }

  @override
  Future<StartedCall> startCall({
    required String sdpOffer,
    required String scenario,
  }) async {
    if (startError != null) throw startError!;
    startedScenario = scenario;
    return StartedCall(
      sessionId: 's1',
      sdp: 'v=0 answer',
      endsAt: DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
    );
  }

  @override
  Future<PracticeSession> endCall({
    required String sessionId,
    required List<PracticeUpgrade> upgrades,
    required RealtimeUsage usage,
    required bool connected,
  }) async {
    ended.add((id: sessionId, upgrades: upgrades.length, connected: connected));
    return PracticeSession(
      id: sessionId,
      scenario: 'interview',
      status: 'ended',
      startedAt: DateTime.now().toIso8601String(),
      durationSeconds: 61,
      upgrades: upgrades,
    );
  }
}

class _Engine implements VoiceCallEngine {
  _Engine({this.micError});

  final String? micError;
  final StreamController<Map<String, dynamic>> ev =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<VoiceLink> ln =
      StreamController<VoiceLink>.broadcast();
  final StreamController<void> op = StreamController<void>.broadcast();
  final List<Map<String, dynamic>> sent = <Map<String, dynamic>>[];
  bool closed = false;
  bool? muted;

  @override
  Stream<Map<String, dynamic>> get events => ev.stream;
  @override
  Stream<VoiceLink> get link => ln.stream;
  @override
  Stream<void> get channelOpen => op.stream;

  @override
  Future<String> open() async {
    if (micError != null) throw VoiceEngineException(micError!);
    return 'v=0 offer';
  }

  @override
  Future<void> accept(String sdpAnswer) async {}

  @override
  void send(Map<String, dynamic> event) => sent.add(event);

  @override
  void setMuted(bool m) => muted = m;

  @override
  Future<void> close() async => closed = true;
}

Future<void> _pump(
  WidgetTester tester,
  _Repo repo,
  List<_Engine> engines, {
  String? micError,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        businessEnglishRepositoryProvider.overrideWithValue(repo),
        voiceCallEngineFactoryProvider.overrideWithValue(() {
          final _Engine e = _Engine(micError: micError);
          engines.add(e);
          return e;
        }),
      ],
      child: const MaterialApp(home: BusinessEnglishPage()),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('consent is asked on the page, in context', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo(consented: false);
    await _pump(tester, repo, <_Engine>[]);
    expect(find.text('Before you talk'), findsOneWidget);
    expect(find.text('Start talking'), findsNothing);
    await _tap(tester, 'I agree — let’s talk');
    await tester.pump();
    expect(repo.consentCalls, 1);
    expect(find.text('Start talking'), findsOneWidget);
  });

  testWidgets('a call: offer, Plexa first, an upgrade, End call, summary', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    final List<_Engine> engines = <_Engine>[];
    await _pump(tester, repo, engines);
    expect(find.text('0 / 3'), findsOneWidget);

    await _tap(tester, 'Job interview');
    await _tap(tester, 'Start talking');
    expect(repo.startedScenario, 'interview');
    final _Engine engine = engines.single;

    engine.ln.add(VoiceLink.connected);
    engine.op.add(null);
    await tester.pump();
    expect(engine.sent.first['type'], 'response.create');
    expect(find.text('Your turn'), findsOneWidget);

    engine.ev.add(<String, dynamic>{
      'type': 'response.function_call_arguments.done',
      'name': 'note_upgrade',
      'call_id': 'c1',
      'arguments':
          '{"said":"I has five years","better":"I have five years","kind":"grammar"}',
    });
    await tester.pump();
    expect(find.text('I have five years'), findsOneWidget);
    expect(find.text('Upgrades this call · 1'), findsOneWidget);

    await _tap(tester, 'Mute');
    expect(engine.muted, isTrue);

    await _tap(tester, 'End call');
    await tester.pump();
    expect(engine.closed, isTrue);
    expect(repo.ended.single, (id: 's1', upgrades: 1, connected: true));
    expect(find.text('Nice work.'), findsOneWidget);
    expect(find.text('Talk again'), findsOneWidget);
  });

  testWidgets('a used-up day disables the call and says so', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _Repo(usedToday: 3), <_Engine>[]);
    expect(find.textContaining('That’s today’s 3 calls.'), findsOneWidget);
  });

  testWidgets('a refused microphone is said, and nothing is started', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    await _pump(
      tester,
      repo,
      <_Engine>[],
      micError: 'Microphone access is blocked.',
    );
    await _tap(tester, 'Start talking');
    expect(find.text('Microphone access is blocked.'), findsOneWidget);
    expect(repo.startedScenario, isNull);
  });

  testWidgets('a server refusal is shown on the page', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo(
      startError: const BusinessEnglishFailure(
        'Plexa could not pick up just now.',
        code: 'UPSTREAM_FAILED',
      ),
    );
    final List<_Engine> engines = <_Engine>[];
    await _pump(tester, repo, engines);
    await _tap(tester, 'Start talking');
    expect(find.text('Plexa could not pick up just now.'), findsOneWidget);
    expect(engines.single.closed, isTrue);
  });
}
