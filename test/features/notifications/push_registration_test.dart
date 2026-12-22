import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plexaverse/core/platform/notifications_service.dart';
import 'package:plexaverse/core/router/app_router.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/core/storage/app_database.dart';
import 'package:plexaverse/core/ui/widgets/in_app_notification_overlay.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/notifications/application/push_registration.dart';
import 'package:plexaverse/features/notifications/data/notification_repositories.dart';
import 'package:plexaverse/features/notifications/presentation/widgets/push_alerts_card.dart';
import 'package:plexaverse/features/notifications/presentation/widgets/push_setting_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Push on the app (22 Dec 2026): the token reaches the server only after
/// the user allowed notifications and while this phone's switch is on;
/// switching off forgets this install; a tapped push carries the notice's
/// web link in `data.link`; the Settings switch and the inbox's "Get instant
/// alerts" card drive the same controller.
void main() {
  late _RecordingRepo repo;
  late NotificationsService push;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'Plexaverse',
      packageName: 'com.plexaverse.app',
      version: '2.4.0',
      buildNumber: '1',
      buildSignature: '',
    );
    repo = _RecordingRepo();
    push = NotificationsService.fake();
  });

  ProviderContainer container() {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        notificationsServiceProvider.overrideWithValue(push),
        notificationRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('PushRegistration', () {
    test(
      'register() asks the OS itself when never asked, then sends the token',
      () async {
        final ProviderContainer c = container();
        await c.read(pushRegistrationProvider.notifier).register();
        expect(await push.permission(), PushPermission.granted);
        expect(repo.registered, <String>[NotificationsService.fakeToken]);
      },
    );

    test(
      'with the switch off, register() asks nothing and sends nothing',
      () async {
        await PushPreference.set(on: false);
        final ProviderContainer c = container();
        await c.read(pushRegistrationProvider.notifier).register();
        expect(repo.registered, isEmpty);
        expect(await push.permission(), PushPermission.notDetermined);
        expect(await PushPreference.asked(), isFalse);
      },
    );

    test(
      'register() shows the OS prompt once per install, then never again',
      () async {
        final ProviderContainer c = container();
        await c.read(pushRegistrationProvider.notifier).register();
        expect(await PushPreference.asked(), isTrue);
        expect(repo.registered, <String>[NotificationsService.fakeToken]);
      },
    );

    test('already asked and not allowed: register() asks nothing', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PushPreference.askedKey: true,
      });
      final ProviderContainer c = container();
      await c.read(pushRegistrationProvider.notifier).register();
      expect(repo.registered, isEmpty);
      expect(await push.permission(), PushPermission.notDetermined);
    });

    test(
      'enable() asks, then registers the token with platform + version',
      () async {
        final ProviderContainer c = container();
        final PushPermission result = await c
            .read(pushRegistrationProvider.notifier)
            .enable();
        expect(result, PushPermission.granted);
        expect(repo.registered, <String>[NotificationsService.fakeToken]);
        expect(repo.appVersions, <String?>['2.4.0']);
        expect(repo.platforms.single, anyOf('ios', 'android'));
      },
    );

    test(
      'allowed and on → a later register() (sign-in) sends the token again',
      () async {
        final ProviderContainer c = container();
        await c.read(pushRegistrationProvider.notifier).enable();
        await c.read(pushRegistrationProvider.notifier).register();
        expect(repo.registered, hasLength(2));
      },
    );

    test(
      'disable() forgets this install and register() then stays silent',
      () async {
        final ProviderContainer c = container();
        final PushRegistration reg = c.read(pushRegistrationProvider.notifier);
        await reg.enable();
        await reg.disable();
        expect(repo.unregistered, <String>[NotificationsService.fakeToken]);
        expect(await PushPreference.isOn(), isFalse);
        await reg.register();
        expect(repo.registered, hasLength(1));
      },
    );

    test(
      'a failing server (503 NOT_READY) never throws out of enable()',
      () async {
        repo.fail = true;
        final ProviderContainer c = container();
        expect(
          await c.read(pushRegistrationProvider.notifier).enable(),
          PushPermission.granted,
        );
      },
    );

    test('sign-out unregisters, and a failure there is swallowed', () async {
      final ProviderContainer c = container();
      await c.read(pushRegistrationProvider.notifier).enable();
      repo.fail = true;
      await c.read(pushRegistrationProvider.notifier).unregister();
    });
  });

  group('the push payload', () {
    test('data.link is the link (legacy data.route still read)', () {
      PushMessage m(Map<String, String> data) =>
          PushMessage(id: '1', title: 'T', body: 'B', data: data);
      expect(pushLinkOf(m(<String, String>{'link': '/levels'})), '/levels');
      expect(pushLinkOf(m(<String, String>{'route': '/posts'})), '/posts');
      expect(pushLinkOf(m(<String, String>{'link': ''})), isNull);
      expect(
        ApiNotificationRepository.fromPush(
          m(<String, String>{'link': '/planner', 'type': 'success'}),
        ).route,
        '/planner',
      );
    });
  });

  group('PushSettingController', () {
    test(
      'reads off until allowed; on after set(true); off after set(false)',
      () async {
        final ProviderContainer c = container();
        PushSetting s = await c.read(pushSettingControllerProvider.future);
        expect(s.on, isFalse);
        s = await c
            .read(pushSettingControllerProvider.notifier)
            .set(enabled: true);
        expect(s.on, isTrue);
        s = await c
            .read(pushSettingControllerProvider.notifier)
            .set(enabled: false);
        expect(s.on, isFalse);
        expect(repo.unregistered, hasLength(1));
      },
    );

    test('a build without push reads unavailable', () async {
      push = NotificationsService.unavailable();
      final ProviderContainer c = container();
      final PushSetting s = await c.read(pushSettingControllerProvider.future);
      expect(s.unavailable, isTrue);
      expect(s.on, isFalse);
    });
  });

  group('widgets', () {
    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsServiceProvider.overrideWithValue(push),
            notificationRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            home: Scaffold(
              backgroundColor: LandingColors.black,
              body: ListView(children: <Widget>[child]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      '"Get instant alerts": Enable turns push on and the card goes',
      (WidgetTester tester) async {
        await pump(tester, const PushAlertsCard());
        expect(find.text('Get instant alerts'), findsOneWidget);
        await tester.tap(find.text('Enable'));
        await tester.pumpAndSettle();
        expect(repo.registered, <String>[NotificationsService.fakeToken]);
        expect(find.text('Get instant alerts'), findsNothing);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('"Not now" puts the card away', (WidgetTester tester) async {
      await pump(tester, const PushAlertsCard());
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(find.text('Get instant alerts'), findsNothing);
      expect(repo.registered, isEmpty);
    });

    testWidgets(
      'Settings → Notifications switch, and Unavailable without push',
      (WidgetTester tester) async {
        await pump(tester, const PushSettingRow());
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.textContaining(kPushLine), findsOneWidget);
        await tester.tap(find.byType(LandingSwitch));
        await tester.pumpAndSettle();
        expect(repo.registered, hasLength(1));
      },
    );

    testWidgets('a build without push says Unavailable', (
      WidgetTester tester,
    ) async {
      push = NotificationsService.unavailable();
      await pump(tester, const PushSettingRow());
      expect(find.text('Unavailable'), findsOneWidget);
      await pump(tester, const PushAlertsCard());
      expect(find.text('Get instant alerts'), findsNothing);
    });
  });

  group('a tapped push', () {
    late AppDatabase db;
    late GoRouter router;

    Future<ProviderContainer> mount(WidgetTester tester) async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      Widget page(String name) => Scaffold(body: Text(name));
      router = GoRouter(
        initialLocation: '/',
        routes: <RouteBase>[
          GoRoute(path: '/', builder: (_, _) => page('splash')),
          GoRoute(path: '/unlock', builder: (_, _) => page('unlock')),
          GoRoute(path: '/home', builder: (_, _) => page('home')),
          GoRoute(
            path: ZaveRoutes.discoverPeople,
            builder: (_, _) => page('people'),
          ),
          GoRoute(
            path: ZaveRoutes.notifications,
            builder: (_, _) => page('inbox'),
          ),
        ],
      );
      final ProviderContainer c = ProviderContainer(
        overrides: [
          notificationsServiceProvider.overrideWithValue(push),
          notificationRepositoryProvider.overrideWithValue(repo),
          appDatabaseProvider.overrideWithValue(db),
          appRouterProvider.overrideWithValue(router),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      addTearDown(() async {
        c.dispose();
        await tester.runAsync(db.close);
      });
      return c;
    }

    PushMessage tapped(String link) => PushMessage(
      id: 'm1',
      title: 'Someone commented',
      body: 'Open it',
      data: <String, String>{'link': link},
    );

    testWidgets('waits past the splash and the unlock, then opens its screen', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await mount(tester);
      final Future<void> opening = c
          .read(pushRegistrationProvider.notifier)
          .openFromTap(tapped('/discover/people'));
      await tester.pumpAndSettle();
      expect(find.text('splash'), findsOneWidget);
      router.go('/unlock');
      await tester.pumpAndSettle();
      expect(find.text('unlock'), findsOneWidget);
      router.go('/home');
      await tester.pumpAndSettle();
      await opening;
      await tester.pumpAndSettle();
      expect(find.text('people'), findsOneWidget);
      // Taken to it — no banner repeating the notice on top.
      expect(c.read(inAppNotificationControllerProvider), isNull);
    });

    testWidgets('a push with no link the app knows opens the inbox', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await mount(tester);
      router.go('/home');
      await tester.pumpAndSettle();
      await c.read(pushRegistrationProvider.notifier).openFromTap(tapped(''));
      await tester.pumpAndSettle();
      expect(find.text('inbox'), findsOneWidget);
    });
  });

  test(
    'a session that ended without Log out drops the token locally',
    () async {
      final _CountingPush counting = _CountingPush();
      final ProviderContainer c = ProviderContainer(
        overrides: [
          notificationsServiceProvider.overrideWithValue(counting),
          notificationRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(c.dispose);
      await c.read(pushRegistrationProvider.notifier).forgetLocally();
      expect(counting.deleted, 1);
      expect(repo.unregistered, isEmpty);
    },
  );
}

class _CountingPush extends NotificationsService {
  _CountingPush() : super.fake();
  int deleted = 0;

  @override
  Future<void> deleteToken() async => deleted++;
}

class _RecordingRepo extends MockNotificationRepository {
  final List<String> registered = <String>[];
  final List<String> platforms = <String>[];
  final List<String?> appVersions = <String?>[];
  final List<String> unregistered = <String>[];
  bool fail = false;

  @override
  Future<void> registerDevice(
    String token, {
    String platform = 'android',
    String? appVersion,
  }) async {
    if (fail) throw StateError('NOT_READY');
    registered.add(token);
    platforms.add(platform);
    appVersions.add(appVersion);
  }

  @override
  Future<void> unregisterDevice(String token) async {
    if (fail) throw StateError('NOT_READY');
    unregistered.add(token);
  }
}
