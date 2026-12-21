import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/guides/domain/linkedin_guides.dart';
import 'package:plexaverse/features/guides/presentation/widgets/guide_player.dart';
import 'package:plexaverse/features/guides/presentation/widgets/watch_how.dart';

/// The "Watch how" guides: the data mirrors the web's `lib/linkedin-guides.ts`,
/// every guide is offered on a screen (the web's `linkedin-guides-placed`
/// test), and the player plays, pauses, steps and ends.
void main() {
  group('the guides', () {
    test('all 14, each with steps, a computer-only one saying why', () {
      expect(linkedinGuides, hasLength(14));
      expect(
        linkedinGuides.map((Guide g) => g.id).toSet(),
        GuideId.values.toSet(),
      );
      for (final Guide g in linkedinGuides) {
        expect(g.computer, isNotEmpty, reason: g.title);
        if (g.phone == null) {
          expect(g.phoneNote, isNotNull, reason: g.title);
        } else {
          expect(g.phone, isNotEmpty, reason: g.title);
        }
      }
    });

    test(
      'a phone with no steps shows the computer\'s; durations read m:ss',
      () {
        final Guide pdf = guideById(GuideId.profilePdf);
        expect(guideSteps(pdf, GuideDevice.phone), same(pdf.computer));
        expect(guideDuration(5), '0:16');
        expect(guideDuration(6), '0:19');
        expect(guideDuration(4), '0:13');
      },
    );

    test('every guide is offered somewhere outside the library', () {
      // A guide nobody can open quietly rots. These five belong to screens
      // the app does not have yet (Discover, the numbers import, the first
      // comment level, the profile steps' Featured, the CV upload); until
      // they exist, the library is where they are offered.
      const Set<GuideId> libraryOnly = <GuideId>{
        GuideId.discoverComment,
        GuideId.exportNumbers,
        GuideId.firstComment,
        GuideId.featuredGuide,
        GuideId.profilePdf,
      };
      final String text = Directory('lib/features')
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (File f) =>
                f.path.endsWith('.dart') && !f.path.contains('/guides/'),
          )
          .map((File f) => f.readAsStringSync())
          .join('\n');
      for (final GuideId id in GuideId.values) {
        final bool placed = text.contains('guide: GuideId.${id.name}');
        expect(
          placed,
          !libraryOnly.contains(id),
          reason: libraryOnly.contains(id)
              ? '${id.name} is placed now: take it off libraryOnly'
              : '${id.name} is offered on no screen',
        );
      }
    });
  });

  group('the player', () {
    Future<void> open(WidgetTester tester, GuideId id) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: WatchHow(guide: id)),
          ),
        ),
      );
      await tester.tap(find.byType(WatchHow));
      // Not pumpAndSettle: the player plays, so it would run to the end.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('the card says what plays and for how long', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: WatchHow(guide: GuideId.comment)),
        ),
      );
      expect(find.text('Watch how · 0:16'), findsOneWidget);
      expect(find.text('How to post your comment'), findsOneWidget);
    });

    testWidgets('plays on its own, step by step, to the end', (
      WidgetTester tester,
    ) async {
      await open(tester, GuideId.comment);
      expect(find.byType(GuidePlayer), findsOneWidget);
      expect(find.text('Step 1 of 5'), findsOneWidget);
      expect(find.text('Copy your comment'), findsOneWidget);

      await tester.pump(guideStepDuration);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Step 2 of 5'), findsOneWidget);

      // Paused, the clock stands still.
      await tester.tap(find.bySemanticsLabel('Pause'));
      await tester.pump();
      await tester.pump(guideStepDuration * 2);
      expect(find.text('Step 2 of 5'), findsOneWidget);

      for (int i = 0; i < 4; i++) {
        await tester.tap(
          find.bySemanticsLabel(RegExp(r'^(Next step|Finish)$')),
        );
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('That’s all 5 steps'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('Watch again'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Step 1 of 5'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Close the guide'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(GuidePlayer), findsNothing);
    });

    testWidgets('the device toggle switches to the computer\'s steps', (
      WidgetTester tester,
    ) async {
      await open(tester, GuideId.connectNote);
      expect(find.text('Phone'), findsOneWidget);
      await tester.tap(find.text('Computer'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Step 1 of 6'), findsOneWidget);
      expect(
        find.textContaining('opens LinkedIn in a new tab'),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('Close the guide'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('a computer-only guide says why, with no toggle', (
      WidgetTester tester,
    ) async {
      await open(tester, GuideId.publishArticle);
      expect(find.text('Computer'), findsNothing);
      expect(find.textContaining('works best on a computer'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close the guide'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('with reduced motion it does not play on its own', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            disableAnimations: true,
          ),
          child: MaterialApp(
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showGuidePlayer(context, GuideId.headline),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.pump(guideStepDuration * 2);
      expect(find.text('Step 1 of 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
    });

    testWidgets('every scene of every guide draws without an error', (
      WidgetTester tester,
    ) async {
      for (final Guide g in linkedinGuides) {
        await open(tester, g.id);
        final int n = guideSteps(g, GuideDevice.phone).length;
        for (int i = 0; i < n - 1; i++) {
          await tester.tap(find.bySemanticsLabel('Next step'));
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull, reason: '${g.id} step $i');
        }
        if (g.phone != null) {
          await tester.tap(find.text('Computer'));
          await tester.pump(const Duration(milliseconds: 400));
          for (int i = 0; i < g.computer.length - 1; i++) {
            await tester.tap(find.bySemanticsLabel('Next step'));
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull, reason: '${g.id} pc $i');
          }
        }
        await tester.tap(find.bySemanticsLabel('Close the guide'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }
    });
  });
}
