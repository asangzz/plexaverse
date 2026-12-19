import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/persona/presentation/pages/persona_page.dart';

/// The Persona screen in the Landing kit, on the mock flavour's fake data:
/// the title, both tabs, and the chat's send.
void main() {
  Future<void> pumpPersona(
    WidgetTester tester, {
    Size size = const Size(402, 874),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[envProvider.overrideWithValue(Env.mock)],
        child: const MaterialApp(home: PersonaPage()),
      ),
    );
    // The fake answers after 300 ms; the skeleton loops, so pump past it in
    // steps instead of settling.
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('renders the title, the subtitle and the persona tab', (
    WidgetTester tester,
  ) async {
    await pumpPersona(tester);

    // The title and its tab.
    expect(find.text('Your Persona'), findsNWidgets(2));
    expect(
      find.text(
        'Everything Plexa knows about you, and what it has to write from.',
      ),
      findsOneWidget,
    );
    expect(find.text('Talk to Plexa'), findsOneWidget);
    expect(find.text("Who you're writing for"), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches between the two tabs', (WidgetTester tester) async {
    await pumpPersona(tester);

    await tester.tap(find.text('Talk to Plexa'));
    await tester.pump();

    expect(
      find.text('Free — it never counts against your plan.'),
      findsOneWidget,
    );
    expect(find.text("Who you're writing for"), findsNothing);
    expect(find.text('Send'), findsOneWidget);

    // Back to the persona: the tab is the second "Your Persona" on screen.
    await tester.tap(find.text('Your Persona').last);
    await tester.pump();

    expect(find.text("Who you're writing for"), findsOneWidget);
    expect(
      find.text('Free — it never counts against your plan.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sends a message to Plexa and shows it in the conversation', (
    WidgetTester tester,
  ) async {
    await pumpPersona(tester);

    await tester.tap(find.text('Talk to Plexa'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'We shipped the new rota.');
    await tester.tap(find.text('Send'));
    await tester.pump();

    expect(find.text('We shipped the new rota.'), findsOneWidget);

    // The fake replies after 900 ms.
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.bySemanticsLabel(RegExp('^Plexa said')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Every block of the persona tab, built by scrolling, at the narrowest phone
  // and the widest: an overflow is a function of width.
  for (final Size size in const <Size>[Size(375, 667), Size(430, 932)]) {
    testWidgets('lays out every block at ${size.width.toInt()}px', (
      WidgetTester tester,
    ) async {
      await pumpPersona(tester, size: size);

      await tester.scrollUntilVisible(
        find.text('Your material'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Your material'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Talk to Plexa'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Talk to Plexa'));
      await tester.pump();
      expect(find.text('Send'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
