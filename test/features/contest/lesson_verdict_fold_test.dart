import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/contest/presentation/widgets/lesson/lesson_shell.dart';

/// Large text (LandingLessonLargeText; the web's `VerdictSheet`): a verdict
/// card taller than 60% of the screen offers "Show the question", which
/// folds it to "Show the answer" and Continue.
void main() {
  Future<void> pump(WidgetTester tester, {required String explain}) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: LessonVerdictSheet(
              verdict: LessonVerdict(
                correct: false,
                explain: explain,
                solution: 'Could you send it by Friday?',
              ),
              figure: null,
              note: null,
              last: false,
              onContinue: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a short card does not fold', (WidgetTester tester) async {
    await pump(tester, explain: 'It asks rather than tells.');
    expect(find.text('Show the question'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a tall card folds and unfolds', (WidgetTester tester) async {
    await pump(
      tester,
      explain: List<String>.filled(
        60,
        'A request phrased as a question sounds polite.',
      ).join(' '),
    );
    expect(find.text('Show the question'), findsOneWidget);
    await tester.tap(find.text('Show the question'));
    await tester.pumpAndSettle();
    expect(find.text('Show the answer'), findsOneWidget);
    expect(find.text('Not quite'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Show the answer'));
    await tester.pumpAndSettle();
    expect(find.text('Not quite'), findsOneWidget);
  });
}
