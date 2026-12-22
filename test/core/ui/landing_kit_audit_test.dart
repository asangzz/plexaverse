import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';

/// The kit measured against the boards' CSS (kit audit, 21 Dec 2026).
Widget _host(Widget child, {double width = 390}) => MaterialApp(
  home: Scaffold(
    backgroundColor: LandingColors.black,
    body: Center(
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  group('LandingField', () {
    testWidgets('is the boards\' 52px glass field', (WidgetTester t) async {
      await t.pumpWidget(_host(const LandingField(label: 'Email address')));
      final Size s = t.getSize(find.byType(TextField));
      expect(s.height, 52);
      final InputDecorator d = t.widget(find.byType(InputDecorator));
      final OutlineInputBorder edge =
          d.decoration.enabledBorder! as OutlineInputBorder;
      expect(edge.borderSide.color, LandingColors.glassLine);
      expect(d.decoration.fillColor, LandingColors.glass);
    });

    testWidgets('draws the leading icon and a suffix control', (
      WidgetTester t,
    ) async {
      bool tapped = false;
      await t.pumpWidget(
        _host(
          LandingField(
            label: 'Email address',
            icon: LandingIcons.mail,
            suffix: LandingIconButton(
              glyph: LandingIcons.copy,
              label: 'Copy',
              tone: LandingIconButtonTone.ghost,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );
      expect(find.byType(LandingIcon), findsNWidgets(2));
      await t.tap(find.bySemanticsLabel('Copy'));
      expect(tapped, isTrue);
      expect(t.getSize(find.byType(TextField)).height, 52);
    });

    testWidgets('an error turns the edge red and says why', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        _host(const LandingField(label: 'Password', error: 'Too short')),
      );
      final InputDecorator d = t.widget(find.byType(InputDecorator));
      final OutlineInputBorder edge =
          d.decoration.enabledBorder! as OutlineInputBorder;
      expect(edge.borderSide.color, LandingColors.red);
      expect(find.text('Too short'), findsOneWidget);
    });

    testWidgets('a link field turns off autocorrect and suggestions '
        '(the web\'s spellCheck={false})', (WidgetTester t) async {
      await t.pumpWidget(
        _host(
          const LandingField(
            label: 'Link',
            hideLabel: true,
            autocorrect: false,
            enableSuggestions: false,
          ),
        ),
      );
      final TextField f = t.widget<TextField>(find.byType(TextField));
      expect(f.autocorrect, isFalse);
      expect(f.enableSuggestions, isFalse);
      await t.pumpWidget(_host(const LandingField(label: 'Name')));
      expect(t.widget<TextField>(find.byType(TextField)).autocorrect, isTrue);
    });

    testWidgets('a password keeps its eye', (WidgetTester t) async {
      await t.pumpWidget(
        _host(const LandingField(label: 'Password', obscure: true)),
      );
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Show password'));
      await t.pump();
      expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
    });
  });

  group('buttons', () {
    testWidgets('a working button fades to 0.6, a disabled one to 0.5', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        _host(
          const Column(
            children: <Widget>[
              PrimaryButton(label: 'Signing in…', onPressed: null, busy: true),
              PrimaryButton(label: 'Continue', onPressed: null),
            ],
          ),
        ),
      );
      final List<AnimatedOpacity> o = t
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .toList();
      expect(o[0].opacity, 0.6);
      expect(o[1].opacity, 0.5);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('xl is the pinned bar\'s 54px', (WidgetTester t) async {
      await t.pumpWidget(
        _host(
          PrimaryButton(
            label: 'Continue',
            onPressed: () {},
            size: LandingButtonSize.xl,
            expand: true,
          ),
        ),
      );
      expect(t.getSize(find.byType(AnimatedContainer)).height, 54);
    });

    testWidgets('a text link is a 44px link that taps', (WidgetTester t) async {
      final SemanticsHandle h = t.ensureSemantics();
      int taps = 0;
      await t.pumpWidget(
        _host(
          Align(
            alignment: Alignment.centerLeft,
            child: LandingTextLink(
              label: 'Choose what we tell you',
              onPressed: () => taps++,
            ),
          ),
        ),
      );
      expect(
        t.getSemantics(find.byType(LandingTextLink)),
        matchesSemantics(
          label: 'Choose what we tell you',
          isLink: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(t.getSize(find.byType(LandingTextLink)).height, 44);
      await t.tap(find.byType(LandingTextLink));
      expect(taps, 1);
      h.dispose();
    });
  });

  group('surfaces', () {
    testWidgets('a chip fits a narrow column and an unbounded row', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        _host(
          const LandingChip(
            label: 'A very long status that would not fit on a phone',
            dot: LandingColors.live,
          ),
          width: 120,
        ),
      );
      expect(t.takeException(), isNull);
      await t.pumpWidget(
        _host(
          const SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: <Widget>[LandingChip(label: 'Saved')]),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('a card title is a heading', (WidgetTester t) async {
      final SemanticsHandle h = t.ensureSemantics();
      await t.pumpWidget(_host(const LandingCardTitle(title: 'Your week')));
      expect(
        t.getSemantics(find.text('Your week')),
        matchesSemantics(label: 'Your week', isHeader: true),
      );
      h.dispose();
    });

    testWidgets('a note and a dashed box draw', (WidgetTester t) async {
      await t.pumpWidget(
        _host(
          const Column(
            children: <Widget>[
              LandingNote(
                title: 'Cannot reach Plexaverse.',
                body: 'Check your connection and try again.',
                glyph: LandingIcons.alert,
                glyphColor: LandingColors.red,
              ),
              LandingDashedBox(
                padding: EdgeInsets.all(16),
                child: Text('Add a photo'),
              ),
              LandingLabel.small('Level 3'),
              LandingLabel.meta('Day 17 of 1000'),
            ],
          ),
        ),
      );
      expect(find.text('Cannot reach Plexaverse.'), findsOneWidget);
      expect(find.text('Add a photo'), findsOneWidget);
      expect(find.text('Level 3'), findsOneWidget);
    });
  });

  group('sheet', () {
    testWidgets('the web\'s sheet: a visible close X, action first', (
      WidgetTester t,
    ) async {
      bool? answer;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    answer = await showLandingConfirm(
                      context,
                      title: 'Stop autopay?',
                      confirmLabel: 'Stop autopay',
                      cancelLabel: 'Keep autopay',
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final double primaryY = t.getTopLeft(find.text('Stop autopay')).dy;
      final double ghostY = t.getTopLeft(find.text('Keep autopay')).dy;
      expect(primaryY, lessThan(ghostY));
      // The web's dialog.tsx header: pt-6 + the title block's pt-2 → 32,
      // and the 44px glass close X at the right, pulled up 4px (-mt-1).
      final double sheetTop = t.getTopLeft(find.byType(LandingSheet)).dy;
      expect(t.getTopLeft(find.text('Stop autopay?')).dy - sheetTop, 32);
      final Finder close = find.byType(LandingIconButton);
      expect(close, findsOneWidget);
      expect(t.getSize(close), const Size(44, 44));
      expect(t.getTopLeft(close).dy - sheetTop, 20);
      // The sheet's actions are the boards' 52px, sized or not.
      expect(
        t
            .getSize(
              find
                  .ancestor(
                    of: find.text('Stop autopay'),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .height,
        52,
      );
      expect(
        t
            .getSize(
              find
                  .ancestor(
                    of: find.text('Keep autopay'),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .height,
        52,
      );
      await t.tap(find.bySemanticsLabel('Close'));
      await t.pumpAndSettle();
      expect(find.text('Stop autopay?'), findsNothing);
      expect(answer, isFalse);
    });
  });

  group('shell', () {
    testWidgets('the mark and the word go to Levels', (WidgetTester t) async {
      int home = 0;
      await t.pumpWidget(
        _host(LandingAppHeader(onBell: () {}, onHome: () => home++)),
      );
      await t.tap(find.bySemanticsLabel('Plexaverse — go to Levels'));
      expect(home, 1);
    });

    testWidgets('the menu draws a skeleton card while the account loads', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          home: LandingMenuDrawer(
            entries: const <LandingMenuEntry>[],
            onSelect: (_) {},
            onSignOut: () {},
            profileLoading: true,
            onProfile: () {},
          ),
        ),
      );
      expect(find.byType(LandingSkeleton), findsNWidgets(2));
      expect(find.bySemanticsLabel('Your profile'), findsOneWidget);
    });
  });
}
