import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/profile/data/profile_repositories.dart';
import 'package:plexaverse/features/profile/domain/public_profile.dart';
import 'package:plexaverse/features/profile/presentation/widgets/page_extras_card.dart';

/// Edit my page → "More on your page" (the web's PageExtrasCard): the
/// `public_profile_extras` consent with its results and LinkedIn link.
void main() {
  test('the buttons follow the web\'s rule', () {
    const PageExtrasSettings off = PageExtrasSettings();
    const PageExtrasSettings on = PageExtrasSettings(on: true);
    const PageExtrasSettings stale = PageExtrasSettings(stale: true);
    expect(
      extrasActions(ticked: true, published: true, extras: off),
      <ExtrasAction>[ExtrasAction.save],
    );
    expect(
      extrasActions(ticked: false, published: true, extras: on),
      <ExtrasAction>[ExtrasAction.remove],
    );
    expect(
      extrasActions(ticked: true, published: false, extras: on),
      <ExtrasAction>[ExtrasAction.remove],
    );
    expect(
      extrasActions(ticked: false, published: true, extras: stale),
      <ExtrasAction>[ExtrasAction.removeStale],
    );
    expect(showExtrasCard(false, off), isFalse);
    expect(showExtrasCard(false, stale), isTrue);
    expect(
      extrasConsentWords('riya'),
      startsWith(
        'Also show on my public page at plexaverse.com/riya, for '
        'anyone on the internet',
      ),
    );
  });

  Future<FakeProfileRepository> pump(
    WidgetTester tester, {
    bool published = true,
    PageExtrasSettings? extras,
  }) async {
    final FakeProfileRepository repo = FakeProfileRepository(
      latency: Duration.zero,
      handle: published ? 'priya-sharma' : null,
    );
    repo.extras = extras ?? const PageExtrasSettings();
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PageExtrasCard(
                handle: published ? 'priya-sharma' : null,
                published: published,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('unticked until ticked; a yes sends the results and the link', (
    WidgetTester tester,
  ) async {
    final FakeProfileRepository repo = await pump(tester);
    expect(find.text('More on your page'), findsOneWidget);
    expect(find.text('Show them on my page'), findsNothing);
    await tester.tap(find.text(extrasToggleLabel));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '9');
    await tester.pump();
    expect(
      find.text('A result needs both a figure and a line, or it is left out.'),
      findsOneWidget,
    );
    final PrimaryButton button = tester.widget<PrimaryButton>(
      find.widgetWithText(PrimaryButton, 'Show them on my page'),
    );
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(1), 'Analysts trained');
    await tester.pump();
    await tester.tap(find.text('Show them on my page'));
    await tester.pumpAndSettle();
    expect(repo.writes, <String>['extras:true']);
    expect(repo.extras.results.single.figure, '9');
    expect(find.text('Saved. Your page shows them now.'), findsOneWidget);
    expect(find.text('Save these'), findsOneWidget);
  });

  testWidgets('removing them withdraws the yes', (WidgetTester tester) async {
    final FakeProfileRepository repo = await pump(
      tester,
      extras: const PageExtrasSettings(on: true),
    );
    await tester.tap(find.text(extrasToggleLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove them from my page'));
    await tester.pumpAndSettle();
    expect(repo.writes, <String>['extras:false']);
    expect(
      find.text('Removed from your page. Your results and link are deleted.'),
      findsOneWidget,
    );
  });

  testWidgets('an offline page with no yes shows no card', (
    WidgetTester tester,
  ) async {
    await pump(tester, published: false);
    expect(find.text('More on your page'), findsNothing);
  });
}
