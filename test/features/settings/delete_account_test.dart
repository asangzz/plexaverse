import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/auth/application/google_link_controller.dart';
import 'package:plexaverse/features/auth/domain/auth_repository.dart';
import 'package:plexaverse/features/pricing/domain/autopay.dart';
import 'package:plexaverse/features/settings/application/privacy_controller.dart';
import 'package:plexaverse/features/settings/data/settings_repositories.dart';
import 'package:plexaverse/features/settings/domain/settings_repository.dart';
import 'package:plexaverse/features/settings/presentation/pages/settings_page.dart';

/// "Delete my account" from the Settings home, and the password the delete
/// sheet asks for.
///
/// Two defects from the split into sub-pages: nothing on the home held the
/// autoDispose erasure controller open, so it was torn down while the sheet
/// was up and the erasure never ran; and the Google sign-in status was only
/// fetched on the Account page, so a password account opening the sheet from
/// anywhere else was allowed to confirm with no password.

class _Settings extends FakeSettingsRepository {
  final List<String> deletes = <String>[];

  @override
  Future<List<String>> deleteAccount({required String password}) async {
    deletes.add(password);
    return const <String>[];
  }
}

class _GoogleLink extends GoogleLinkController {
  _GoogleLink(this._answer);

  final Future<GoogleLinkStatus?> Function() _answer;

  @override
  Future<GoogleLinkStatus?> build() => _answer();
}

void main() {
  group('loadHasPassword', () {
    Future<bool?> load(
      Future<GoogleLinkStatus?> Function() answer, {
      Duration timeout = const Duration(seconds: 4),
    }) async {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          envProvider.overrideWithValue(Env.mock),
          googleLinkControllerProvider.overrideWith(() => _GoogleLink(answer)),
        ],
      );
      addTearDown(container.dispose);
      final ProviderSubscription<bool> hold = container.listen(
        privacyControllerProvider,
        (_, _) {},
      );
      addTearDown(hold.close);
      return container
          .read(privacyControllerProvider.notifier)
          .loadHasPassword(timeout: timeout);
    }

    test('fetches the status when nothing has read it yet', () async {
      expect(
        await load(
          () async => const GoogleLinkStatus(
            linked: false,
            canUnlink: false,
            hasPassword: true,
          ),
        ),
        isTrue,
      );
      expect(
        await load(
          () async => const GoogleLinkStatus(
            linked: true,
            canUnlink: false,
            hasPassword: false,
          ),
        ),
        isFalse,
      );
    });

    test('a failed or unknown status is null, never false', () async {
      expect(await load(() async => null), isNull);
      expect(await load(() async => throw StateError('down')), isNull);
    });

    test('a status read that hangs gives up and answers null', () async {
      expect(
        await load(
          () => Completer<GoogleLinkStatus?>().future,
          timeout: const Duration(milliseconds: 20),
        ),
        isNull,
      );
    });
  });

  group('planShortLine (the web\'s, on the account card and the Plan row)', () {
    test('says the UPI AutoPay row in a few words', () {
      expect(
        planShortLine(
          AutopayStatus(
            rail: 'token',
            canStop: true,
            inTrial: true,
            trialEndsAt: DateTime.utc(2026, 12, 8, 6),
          ),
        ),
        'Free until 8 Dec',
      );
      expect(
        planShortLine(
          AutopayStatus(
            rail: 'token',
            canStop: true,
            accessUntil: DateTime.utc(2027, 1, 9, 6),
          ),
        ),
        'Paid until 9 Jan',
      );
      expect(
        planShortLine(const AutopayStatus(rail: 'token', canStop: true)),
        'UPI AutoPay on',
      );
      expect(planShortLine(const AutopayStatus(rail: 'token')), 'AutoPay off');
    });

    test('shows nothing without a UPI AutoPay row', () {
      expect(planShortLine(null), isNull);
      expect(planShortLine(const AutopayStatus()), isNull);
    });
  });

  group('linkedinValue', () {
    test('the brand\'s account: LinkedIn, Reconnect or Connect', () {
      const LinkedinAccount ok = LinkedinAccount(
        id: 'a',
        needsReconnect: false,
      );
      const LinkedinAccount dead = LinkedinAccount(
        id: 'b',
        needsReconnect: true,
      );
      expect(linkedinValue(null, isCompany: false), isNull);
      expect(linkedinValue(<LinkedinAccount>[], isCompany: false), 'Connect');
      expect(
        linkedinValue(<LinkedinAccount>[ok], isCompany: false),
        'LinkedIn',
      );
      expect(
        linkedinValue(<LinkedinAccount>[dead], isCompany: false),
        'Reconnect',
      );
      expect(linkedinValue(<LinkedinAccount>[ok], isCompany: true), 'Connect');
    });
  });

  test('Profile details shows the profession, trimmed, or nothing', () {
    expect(professionValue('  Data analyst '), 'Data analyst');
    expect(professionValue('   '), isNull);
    expect(professionValue(null), isNull);
  });

  testWidgets('the home\'s link opens Delete your account, which deletes a '
      'password account with its password', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(402, 874) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final _Settings settings = _Settings();
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const SettingsPage()),
        GoRoute(
          path: '/settings/privacy',
          builder: (_, GoRouterState state) => SettingsPrivacyPage(
            section: state.uri.queryParameters['section'],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          envProvider.overrideWithValue(Env.mock),
          settingsRepositoryProvider.overrideWithValue(settings),
          googleLinkControllerProvider.overrideWith(
            () => _GoogleLink(
              () async => const GoogleLinkStatus(
                linked: false,
                canUnlink: false,
                hasPassword: true,
              ),
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    final Finder link = find.text('Delete my account');
    await tester.dragUntilVisible(
      link,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pump();
    await tester.tap(link);
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // The web's link lands on the privacy screen's "Delete your account"
    // (/settings/privacy#delete-account); nothing is asked yet.
    expect(find.text('Delete your account'), findsOneWidget);
    expect(find.text('Delete your account?'), findsNothing);
    final Finder button = find.text('Delete my account');
    await tester.dragUntilVisible(
      button,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
    await tester.pump();
    await tester.tap(button);
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    expect(find.text('Delete your account?'), findsOneWidget);
    // Known to have a password: the field says so, not "if you sign in
    // with one".
    expect(find.text('Enter your password'), findsOneWidget);

    // The sheet's two fields are the last two on screen.
    final Finder fields = find.byType(EditableText);
    final int n = fields.evaluate().length;
    await tester.enterText(fields.at(n - 2), 'DELETE MY ACCOUNT');
    await tester.pump();
    // The phrase alone is not enough for a password account.
    await tester.tap(find.text('Delete').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(settings.deletes, isEmpty);
    expect(find.text('Delete your account?'), findsOneWidget);

    await tester.enterText(fields.at(n - 1), 'hunter22');
    await tester.pump();
    await tester.tap(find.text('Delete').last);
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    // The erasure ran: the controller survived the sheet.
    expect(settings.deletes, <String>['hunter22']);
    expect(tester.takeException(), isNull);
  });
}
