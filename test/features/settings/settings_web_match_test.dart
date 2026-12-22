import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/preferences/domain/user_preferences.dart';
import 'package:plexaverse/features/pricing/application/billing_state_controller.dart';
import 'package:plexaverse/features/pricing/domain/billing_state.dart';
import 'package:plexaverse/features/settings/domain/time_zones.dart';
import 'package:plexaverse/features/settings/presentation/pages/settings_page.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/settings/presentation/widgets/approval_channel_section.dart';
import 'package:plexaverse/features/settings/presentation/widgets/cadence_section.dart';
import 'package:plexaverse/features/settings/presentation/widgets/settings_page_kit.dart';

/// Settings as the live web draws it ("web jaisa hi rakho sab", 22 Dec 2026):
/// the privacy screen's sections and order (components/settings/
/// PrivacyDataPanel.tsx), the home's links into it, the App screen without
/// the mission time (AppSettings.tsx), and "Use this device's time zone".

Future<void> _settle(WidgetTester tester, [int frames = 10]) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<GoRouter> _pump(
  WidgetTester tester,
  String initial, {
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = const Size(402, 874) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    initialLocation: initial,
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => const SettingsPage()),
      // Stand-ins that print where the home sent them.
      for (final String path in <String>[
        '/settings/profile',
        '/settings/posting',
        '/settings/app',
      ])
        GoRoute(
          path: path,
          builder: (_, GoRouterState state) =>
              Scaffold(body: Text('at ${state.uri}')),
        ),
      GoRoute(
        path: '/settings/privacy',
        builder: (_, GoRouterState state) =>
            SettingsPrivacyPage(section: state.uri.queryParameters['section']),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        envProvider.overrideWithValue(Env.mock),
        ...overrides,
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await _settle(tester);
  return router;
}

void main() {
  group('deviceTimeZone (the web\'s "Use this device\'s time zone")', () {
    final DateTime winter = DateTime.utc(2026, 1, 15);

    test('names the one zone an abbreviation and offset fit', () {
      expect(
        deviceTimeZone(
          abbreviation: 'IST',
          offset: const Duration(hours: 5, minutes: 30),
          at: winter,
        ),
        'Asia/Kolkata',
      );
      expect(
        deviceTimeZone(
          abbreviation: 'JST',
          offset: const Duration(hours: 9),
          at: winter,
        ),
        'Asia/Tokyo',
      );
    });

    test('offers nothing when several zones fit, or none', () {
      expect(
        deviceTimeZone(
          abbreviation: 'EST',
          offset: const Duration(hours: -5),
          at: winter,
        ),
        isNull,
      );
      expect(
        deviceTimeZone(abbreviation: '', offset: Duration.zero, at: winter),
        isNull,
      );
      expect(
        deviceTimeZone(
          abbreviation: 'XYZ',
          offset: const Duration(hours: 3),
          at: winter,
        ),
        isNull,
      );
    });

    test('a saved alias of the same zone counts as the same', () {
      expect(
        sameTimeZoneNow(
          'Asia/Calcutta',
          abbreviation: 'IST',
          offset: const Duration(hours: 5, minutes: 30),
          at: winter,
        ),
        isTrue,
      );
      expect(
        sameTimeZoneNow(
          'Europe/London',
          abbreviation: 'IST',
          offset: const Duration(hours: 5, minutes: 30),
          at: winter,
        ),
        isFalse,
      );
    });
  });

  testWidgets('Your data & consent: the web\'s five sections, in its order', (
    WidgetTester tester,
  ) async {
    await _pump(tester, '/settings/privacy');
    const List<String> order = <String>[
      'Your data & consent',
      'Download your data',
      'Nominate someone',
      'Raise a concern',
      'Delete your account',
    ];
    double last = double.negativeInfinity;
    for (final String title in order) {
      final Finder f = find.text(title, skipOffstage: false);
      expect(f, findsWidgets, reason: title);
      final double y = tester.getTopLeft(f.first).dy;
      expect(y, greaterThan(last), reason: '$title out of order');
      last = y;
    }
    expect(find.text('Your rights', skipOffstage: false), findsNothing);
    expect(
      find.textContaining('We respond within 30 days', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('the home: GST details shows no value; Download my data opens '
      'the privacy screen', (WidgetTester tester) async {
    await _pump(
      tester,
      '/',
      overrides: <Override>[
        billingStateProvider.overrideWith(
          (_) async => const BillingState(
            stateCode: '27',
            stateName: 'Maharashtra',
            isIndia: true,
          ),
        ),
      ],
    );
    // A State on record is not shown beside GST details, as on the web.
    final Finder gst = find.widgetWithText(
      SettingsNavRow,
      'GST details',
      skipOffstage: false,
    );
    expect(gst, findsOneWidget);
    expect(tester.widget<SettingsNavRow>(gst).value, isNull);
    expect(find.text('Maharashtra', skipOffstage: false), findsNothing);

    final Finder row = find.text('Download my data');
    await tester.dragUntilVisible(
      row,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pump();
    await tester.tap(row);
    await _settle(tester);
    expect(find.text('Download your data'), findsOneWidget);
    // Nothing was downloaded on the way: the export sheet is not open.
    expect(find.text('Your data'), findsNothing);
  });

  testWidgets('the home\'s rows open their screen at the web\'s section '
      '(#voice, #comment-topics, #timezone)', (WidgetTester tester) async {
    final GoRouter router = await _pump(tester, '/');
    for (final (String row, String at) in <(String, String)>[
      ('Your voice', '/settings/profile?section=voice'),
      ('Comment topics', '/settings/posting?section=comment-topics'),
      ('Time zone', '/settings/app?section=timezone'),
    ]) {
      final Finder f = find.text(row);
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await _settle(tester, 4);
      expect(find.text('at $at'), findsOneWidget);
      router.pop();
      await _settle(tester);
    }
  });

  testWidgets('App: Time zone only — no Daily mission time (the web dropped '
      'it)', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[envProvider.overrideWithValue(Env.mock)],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CadenceSection(
                preferences: UserPreferences(timezone: 'Asia/Kolkata'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Time zone'), findsOneWidget);
    expect(find.text('Asia/Kolkata'), findsOneWidget);
    expect(find.text('Daily mission time'), findsNothing);
    expect(find.textContaining('mission'), findsNothing);
  });

  Future<void> pumpBody(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[envProvider.overrideWithValue(Env.mock)],
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Approvals: WhatsApp and Slack only; an old Email reads as '
      'Slack (the web\'s ApprovalsSection)', (WidgetTester tester) async {
    await pumpBody(
      tester,
      const ApprovalChannelSection(
        preferences: UserPreferences(approvalChannel: 'email'),
      ),
    );
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Slack'), findsOneWidget);
    expect(find.text('Email'), findsNothing);
    expect(
      tester
          .widget<LandingPressable>(
            find.ancestor(
              of: find.text('Slack'),
              matching: find.byType(LandingPressable),
            ),
          )
          .selected,
      isTrue,
    );
    // Past the fake backend's latency for the connection reads.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Auto-post: off asks "Pause auto-post?" first, with the web\'s '
      'words', (WidgetTester tester) async {
    await pumpBody(
      tester,
      const AutoPostSection(
        preferences: UserPreferences(autoPostEnabled: true),
      ),
    );
    expect(
      find.text(
        'Plexa writes each planned post the day before and sends it to you '
        'for approval. Off stops it writing (and spending on AI) until you '
        'turn it back on.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(LandingSwitch));
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('Pause auto-post?'), findsOneWidget);
    expect(find.text('Yes, pause'), findsOneWidget);
    expect(find.text('Keep it on'), findsOneWidget);
  });
}
