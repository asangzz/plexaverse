import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plexaverse/core/platform/notifications_service.dart';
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
      'register() never asks the OS and sends nothing before permission',
      () async {
        final ProviderContainer c = container();
        await c.read(pushRegistrationProvider.notifier).register();
        expect(repo.registered, isEmpty);
        expect(await push.permission(), PushPermission.notDetermined);
      },
    );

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
