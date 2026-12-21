import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/core/ui/motion/app_haptics.dart';
import 'package:plexaverse/features/guides/data/seen_guides_repositories.dart';
import 'package:plexaverse/features/guides/presentation/widgets/app_settings_rows.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:plexaverse/core/router/auth_gate.dart';

/// The web's lib/haptics.ts rules: a tick on main buttons and tabs, Plexa's
/// reply only within 10 s of the user's tap and once per 1.2 s, and a
/// per-phone switch that silences all of it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final List<String> calls = <String>[];

  setUp(() {
    calls.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (
          MethodCall c,
        ) async {
          if (c.method == 'HapticFeedback.vibrate') {
            calls.add(c.arguments as String);
          }
          return null;
        });
  });

  test('a reply ticks only within 10 s of a tap, once per 1.2 s', () {
    AppHaptics.resetForTest(enabled: true);
    final DateTime t0 = DateTime(2026, 12, 21, 10);
    withClock(Clock.fixed(t0), AppHaptics.reply);
    expect(calls, isEmpty, reason: 'no tap yet');

    withClock(Clock.fixed(t0), AppHaptics.tap);
    expect(calls, <String>['HapticFeedbackType.selectionClick']);
    withClock(
      Clock.fixed(t0.add(const Duration(seconds: 1))),
      AppHaptics.reply,
    );
    withClock(
      Clock.fixed(t0.add(const Duration(milliseconds: 1500))),
      AppHaptics.reply,
    );
    expect(calls, hasLength(2), reason: 'the second is inside the gap');
    withClock(
      Clock.fixed(t0.add(const Duration(seconds: 3))),
      AppHaptics.reply,
    );
    expect(calls, hasLength(3));
    withClock(
      Clock.fixed(t0.add(const Duration(seconds: 11))),
      AppHaptics.reply,
    );
    expect(calls, hasLength(3), reason: 'too long after the tap');
  });

  test('off is silent, stored on the phone, and read back', () async {
    AppHaptics.resetForTest();
    await AppHaptics.restore();
    expect(AppHaptics.enabled, isTrue, reason: 'on by default');
    await AppHaptics.setEnabled(enabled: false);
    calls.clear();
    AppHaptics.tap();
    AppHaptics.success();
    expect(calls, isEmpty);

    AppHaptics.resetForTest();
    await AppHaptics.restore();
    expect(AppHaptics.enabled, isFalse);
    await AppHaptics.setEnabled(enabled: true);
    expect(calls, hasLength(1), reason: 'turning it on: feel what it is');
  });

  testWidgets('the main button ticks; a disabled one does not', (
    WidgetTester tester,
  ) async {
    AppHaptics.resetForTest(enabled: true);
    int pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              PrimaryButton(label: 'Go', onPressed: () => pressed++),
              const PrimaryButton(label: 'Off', onPressed: null),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.tap(find.text('Off'));
    await tester.pump();
    expect(pressed, 1);
    expect(calls, <String>['HapticFeedbackType.selectionClick']);
  });

  testWidgets('Settings: the Vibration switch and Product guides Replay', (
    WidgetTester tester,
  ) async {
    AppHaptics.resetForTest();
    final FakeSeenGuidesRepository repo = FakeSeenGuidesRepository(<String>{
      'planner-v3',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          seenGuidesRepositoryProvider.overrideWithValue(repo),
          authGateProvider.overrideWith(
            (Ref ref) async => const AuthGate(signedIn: true),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[VibrationSettingRow(), ProductGuidesSection()],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vibration'), findsOneWidget);
    expect(find.text('Product guides'), findsOneWidget);

    await tester.tap(find.byType(LandingSwitch));
    await tester.pumpAndSettle();
    expect(AppHaptics.enabled, isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AppHaptics.prefKey), isFalse);

    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    expect(await repo.fetch(), isEmpty);
    expect(
      find.text('Guides reset. They’ll show again as you open each page.'),
      findsOneWidget,
    );
  });
}
