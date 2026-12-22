import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/tour_anchor.dart';
import 'package:plexaverse/features/guides/application/page_tour_controller.dart';
import 'package:plexaverse/features/guides/data/seen_guides_repositories.dart';
import 'package:plexaverse/features/guides/domain/page_tours.dart';
import 'package:plexaverse/features/guides/presentation/widgets/page_tour_host.dart';
import 'package:plexaverse/core/router/auth_gate.dart';

import '../../support/no_material_fallback.dart';

/// Page tours (the web's `GuideProvider` + `SpotlightTour`): the first visit
/// plays the tour once, 700 ms after the page settles; Skip tour and Done
/// record it; a step whose anchor is never painted is skipped; a tap on the
/// dim does nothing.
void main() {
  late FakeSeenGuidesRepository repo;

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Set<String>? seen,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repo = FakeSeenGuidesRepository(seen);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        seenGuidesRepositoryProvider.overrideWithValue(repo),
        authGateProvider.overrideWith(
          (Ref ref) async => const AuthGate(signedIn: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: PageTourHost(
            tourKey: 'connections-v1',
            child: Scaffold(
              body: Column(
                children: <Widget>[
                  SizedBox(height: 80),
                  TourAnchor(
                    id: 'connection-card',
                    child: SizedBox(width: 200, height: 120),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  test('every tour has steps and a unique key; copy keeps the rules', () {
    expect(pageTours.map((PageTour t) => t.key).toSet(), hasLength(6));
    for (final PageTour t in pageTours) {
      expect(t.steps, isNotEmpty);
      for (final TourStep s in t.steps) {
        final String words = '${s.title} ${s.body}'.toLowerCase();
        expect(words.contains('!'), isFalse, reason: s.title);
        for (final String banned in <String>['contest', 'season', '100-day']) {
          expect(words.contains(banned), isFalse, reason: s.title);
        }
      }
    }
  });

  testWidgets('plays once, 700 ms in; a missing anchor is skipped; Done '
      'records it', (WidgetTester tester) async {
    final ProviderContainer c = await pump(tester);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('1 of 3 · Connections'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.text('1 of 3 · Connections'), findsOneWidget);
    expect(find.text('Grow the right network'), findsOneWidget);
    // Drawn in the root overlay: its text must still sit in a Material.
    expect(textsWithoutMaterial(tester), isEmpty);

    // A tap on the dim does nothing.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.text('1 of 3 · Connections'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 of 3 · Connections'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    // Step 3's anchor is not on this page: skipped after 1.5 s, and as the
    // last step that ends the tour, recorded.
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('of 3 · Connections'), findsNothing);
    expect(c.read(activeTourProvider), isNull);
    expect(await repo.fetch(), contains('connections-v1'));
  });

  testWidgets('Skip tour records it too, and it does not start again', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pump(tester);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.tap(find.text('Skip tour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1 of 3 · Connections'), findsNothing);
    expect(await repo.fetch(), contains('connections-v1'));
    expect(c.read(seenGuidesProvider).value, contains('connections-v1'));
  });

  testWidgets('a tour already seen never starts', (WidgetTester tester) async {
    await pump(tester, seen: <String>{'connections-v1'});
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('· Connections'), findsNothing);
  });

  testWidgets('Replay clears the record so it plays again', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pump(
      tester,
      seen: <String>{'connections-v1', 'planner-v3'},
    );
    await tester.pump(const Duration(seconds: 1));
    await c.read(seenGuidesProvider.notifier).replayAll();
    expect(await repo.fetch(), isEmpty);
    expect(c.read(seenGuidesProvider).value, isEmpty);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('1 of 3 · Connections'), findsOneWidget);
    c.read(activeTourProvider.notifier).close();
    await tester.pump();
  });
}
