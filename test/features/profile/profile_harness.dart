import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/platform/file_picking.dart';
import 'package:plexaverse/core/platform/image_sharing.dart';
import 'package:plexaverse/core/platform/link_opening.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/contest/application/contest_controllers.dart';
import 'package:plexaverse/features/contest/domain/contest_consistency.dart';
import 'package:plexaverse/features/home/application/connections_controller.dart';
import 'package:plexaverse/features/home/domain/connection_summary.dart';
import 'package:plexaverse/features/persona/application/persona_controller.dart';
import 'package:plexaverse/features/persona/domain/persona_entities.dart';
import 'package:plexaverse/features/preferences/application/preferences_controller.dart';
import 'package:plexaverse/features/preferences/data/preferences_repositories.dart';
import 'package:plexaverse/features/preferences/domain/preferences_repository.dart';
import 'package:plexaverse/features/pricing/application/billing_state_controller.dart';
import 'package:plexaverse/features/pricing/data/pricing_repositories.dart';
import 'package:plexaverse/features/pricing/domain/pricing_repository.dart';
import 'package:plexaverse/features/profile/data/profile_repositories.dart';
import 'package:plexaverse/features/profile/domain/public_profile.dart';
import 'package:plexaverse/features/profile/presentation/pages/profile_page.dart';
import 'package:plexaverse/features/settings/application/settings_controllers.dart';
import 'package:plexaverse/features/settings/domain/settings_entities.dart';

/// The Profile page's world for a widget test: every read it draws, from
/// fakes a test scripts, inside a router that knows /settings and /pricing.
class ProfileWorld {
  ProfileWorld({
    FakeProfileRepository? profile,
    this.prefs = const UserPreferences(
      exists: true,
      onboardingCompleted: true,
      profession: 'Data analyst',
      headline: 'I turn messy data into decisions',
      summary: 'Six years of dashboards that people actually open.',
      skills: <String>['SQL', 'Power BI'],
    ),
    this.followers,
    this.connections = 312,
    this.autopay = const AutopayStatus(),
    this.subscription = const SubscriptionState(
      entitled: true,
      entitlementReason: 'recent_purchase',
    ),
    this.billing = const BillingState(
      isIndia: true,
      stateCode: '27',
      stateName: 'Maharashtra',
    ),
    this.consistency = const ConsistencyView(state: ConsistencyState.off),
    this.picks = const <FilePickResult>[],
  }) : profile = profile ?? FakeProfileRepository(latency: Duration.zero);

  final FakeProfileRepository profile;
  final UserPreferences prefs;
  final int? followers;
  final int? connections;
  AutopayStatus autopay;
  final SubscriptionState subscription;
  final BillingState billing;
  final ConsistencyView consistency;

  /// What the document picker hands back, one per pick.
  final List<FilePickResult> picks;

  late final PrefsFake prefsRepo = PrefsFake(prefs, profile);
  late final BillingFake pricing = BillingFake(this);
  final Opener opener = Opener();
  final Sharing sharing = Sharing();
  final List<String> clipboard = <String>[];
  int accountReads = 0;

  /// Makes the autopay read fail from the next read on.
  bool autopayFails = false;
}

/// Pumps the Profile page at a phone's width with [world]'s reads.
Future<ProfileWorld> pumpProfile(
  WidgetTester tester,
  ProfileWorld world, {
  bool accountNeverLoads = false,
  bool editPdf = false,
}) async {
  tester.view.physicalSize = const Size(1170, 5000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        world.clipboard.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final GoRouter router = GoRouter(
    initialLocation: ZaveRoutes.profile,
    routes: <RouteBase>[
      GoRoute(
        path: ZaveRoutes.profile,
        builder: (BuildContext c, GoRouterState s) =>
            Scaffold(body: ProfilePage(editPdf: editPdf)),
      ),
      GoRoute(
        path: ZaveRoutes.settingsBilling,
        builder: (BuildContext c, GoRouterState s) =>
            const Scaffold(body: Text('Plan & billing page')),
      ),
      GoRoute(
        path: ZaveRoutes.settings,
        builder: (BuildContext c, GoRouterState s) =>
            const Scaffold(body: Text('Settings page')),
      ),
      GoRoute(
        path: ZaveRoutes.pricing,
        builder: (BuildContext c, GoRouterState s) =>
            const Scaffold(body: Text('Plans page')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      // As the app runs (bootstrap.dart): a failed read is not retried on
      // its own.
      retry: (int retryCount, Object error) => null,
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        profileRepositoryProvider.overrideWithValue(world.profile),
        preferencesRepositoryProvider.overrideWithValue(world.prefsRepo),
        preferencesControllerProvider.overrideWith(TestPrefsController.new),
        pricingRepositoryProvider.overrideWithValue(world.pricing),
        linkOpeningProvider.overrideWithValue(world.opener),
        imageSharingProvider.overrideWithValue(world.sharing),
        filePickingProvider.overrideWithValue(Picker(world.picks)),
        accountSnapshotProvider.overrideWith((Ref ref) {
          world.accountReads++;
          if (accountNeverLoads) return Completer<AccountSnapshot>().future;
          return Future<AccountSnapshot>.value(
            AccountSnapshot(
              user: const AccountIdentity(id: 'u1', name: 'Asha Rao'),
              subscription: world.subscription,
            ),
          );
        }),
        personaControllerProvider.overrideWith(
          () => TestPersona(world.followers),
        ),
        connectionSummaryProvider.overrideWith(
          (Ref ref) async => ConnectionSummary(
            reading: world.connections == null
                ? null
                : ConnectionReading(count: world.connections!),
          ),
        ),
        billingStateProvider.overrideWith((Ref ref) async => world.billing),
        contestConsistencyProvider.overrideWith(
          (Ref ref) async => world.consistency,
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await settle(tester);
  return world;
}

/// Lets the zero-latency fakes answer and the sheets finish moving.
Future<void> settle(WidgetTester tester, {int ms = 600}) async {
  for (int i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Taps the visible widget with [text], scrolling it into view first.
Future<void> tapText(WidgetTester tester, String text) async {
  final Finder f = find.text(text).hitTestable();
  final Finder target = f.evaluate().isEmpty ? find.text(text).last : f.first;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

/// The preferences: the world's row, patched as the server does — by key.
class PrefsFake implements PreferencesRepository {
  PrefsFake(this.row, this.profile);

  UserPreferences row;
  final FakeProfileRepository profile;
  final List<Map<String, dynamic>> patches = <Map<String, dynamic>>[];

  /// The next patch fails.
  bool failNext = false;

  @override
  Future<UserPreferences> fetch() async => row;

  @override
  Future<UserPreferences> patch(Map<String, dynamic> patch) async {
    patches.add(patch);
    if (failNext) {
      failNext = false;
      throw const PreferencesUnavailable();
    }
    row = UserPreferences.fromJson(<String, dynamic>{
      ...row.toJson(),
      ...patch,
      'exists': true,
    });
    // The experience lives on the same row; the profile read sees it too.
    final Object? positions = patch['positions'];
    if (positions is List) {
      profile.positions
        ..clear()
        ..addAll(<ProfilePosition>[
          for (final Object? p in positions)
            ProfilePosition(Map<String, dynamic>.from(p! as Map)),
        ]);
    }
    return row;
  }
}

/// The preferences, read straight from the repository (no session gate).
class TestPrefsController extends PreferencesController {
  @override
  Future<UserPreferences> build() =>
      ref.watch(preferencesRepositoryProvider).fetch();
}

/// The persona, carrying only the follower count a test gives it.
class TestPersona extends PersonaController {
  TestPersona(this.followers);

  final int? followers;

  @override
  Future<PersonaSnapshot> build() async => PersonaSnapshot(
    identity: const PersonaIdentity(name: 'Asha Rao'),
    followers: followers == null ? null : FollowerReading(count: followers!),
  );
}

/// UPI AutoPay as the world says it is; a stop answers at once.
class BillingFake extends FakePricingRepository {
  BillingFake(this.world);

  final ProfileWorld world;
  int stops = 0;
  int statusReads = 0;

  @override
  Future<AutopayStatus> fetchAutopayStatus() async {
    statusReads++;
    if (world.autopayFails) throw Exception('offline');
    return world.autopay;
  }

  @override
  Future<StopAutopayResult> stopAutopay() async {
    stops++;
    world.autopay = AutopayStatus(
      rail: 'token',
      tokenStatus: 'cancelled',
      stopped: true,
      accessUntil: world.autopay.accessUntil,
    );
    return const StopAutopayResult(revokeConfirmed: true);
  }
}

class Picker implements FilePickingService {
  Picker(List<FilePickResult> picks) : _picks = List<FilePickResult>.of(picks);

  final List<FilePickResult> _picks;
  final List<List<String>> asked = <List<String>>[];

  @override
  Future<FilePickResult> pick({required List<String> extensions}) async {
    asked.add(extensions);
    return _picks.isEmpty ? const FilePickCancelled() : _picks.removeAt(0);
  }
}

class Opener implements LinkOpeningService {
  final List<String> opened = <String>[];

  @override
  Future<LinkOpenResult> open(String url) async {
    opened.add(url);
    return const LinkOpened();
  }
}

class Sharing implements ImageSharingService {
  final List<(String, Uint8List)> files = <(String, Uint8List)>[];

  @override
  Future<ShareResult> shareBytesFile({
    required Uint8List bytes,
    required String fileName,
    String? text,
  }) async {
    files.add((fileName, bytes));
    return const ShareSucceeded();
  }

  @override
  Future<ShareResult> shareTextFile({
    required String contents,
    required String fileName,
    String? text,
  }) => throw UnimplementedError();

  @override
  Future<ShareResult> shareImageUrl({
    required String url,
    required String fileName,
    String? text,
  }) => throw UnimplementedError();

  @override
  Future<ShareResult> shareWidgetPng({
    required GlobalKey boundaryKey,
    required String fileName,
    required double targetWidth,
    String? text,
  }) => throw UnimplementedError();
}

/// A PDF of [size] bytes named [name].
PickedFile pdf(String name, {int size = 2048}) =>
    PickedFile(bytes: Uint8List(size), name: name);
