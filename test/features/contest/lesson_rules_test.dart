import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/contest/domain/lesson_rules.dart';
import 'package:plexaverse/features/contest/presentation/widgets/lesson/part_intro.dart';

const LessonRules _rules = LessonRules(
  contestId: 'c1',
  byBand: <String, int>{'B1': 12},
  wrongSet: -4,
  wrongOwn: -2,
  dayComplete: 50,
  streakBonusPerDay: 10,
  streakBonusCapDays: 20,
  dayReward: 50,
  timezone: 'Asia/Kolkata',
);

void main() {
  group('the round’s lesson rules (the web’s lesson-screen.ts)', () {
    test('read from the server’s object; anything else is null', () {
      final LessonRules? r = LessonRules.fromJson(<String, dynamic>{
        'contestId': 'c1',
        'byBand': <String, dynamic>{'B1': 12, 'C1': 14},
        'wrongSet': -4,
        'dayReward': 50,
        'timezone': 'Asia/Kolkata',
      });
      expect(r!.byBand, <String, int>{'B1': 12, 'C1': 14});
      expect(r.wrongSet, -4);
      expect(r.wrongOwn, isNull);
      expect(r.timezone, 'Asia/Kolkata');
      expect(LessonRules.fromJson(null), isNull);
      expect(LessonRules.fromJson(<String, dynamic>{'byBand': 1}), isNull);
    });

    test('the day ends at the round’s midnight, named only when known', () {
      expect(byDayEnd('Asia/Kolkata'), 'by 12:00 am IST');
      expect(untilDayEnd('Asia/Kolkata'), 'until 12:00 am IST');
      expect(byDayEnd(null), 'before the day ends');
      expect(
        dayEndLabel('Europe/Lisbon', now: DateTime.utc(2026, 12, 22)),
        '12:00 am GMT',
      );
      expect(
        dayEndLabel('America/New_York', now: DateTime.utc(2026, 12, 22)),
        '12:00 am GMT-5',
      );
      expect(
        dayEndLabel('Asia/Kathmandu', now: DateTime.utc(2026, 12, 22)),
        '12:00 am GMT+5:45',
      );
      expect(untilDayEnd('Not/AZone'), 'until the day ends');
    });

    test('finishing adds the reachable bonus and the day credit', () {
      expect(
        finishUpTo(
          _rules,
          finishBonus: (points: 20, minCorrect: 9),
          rightSoFar: 5,
          left: 5,
          streakAfter: 3,
        ),
        20 + 50 + 30,
      );
      // The bonus is out of reach: only the day credit, capped at 20 days.
      expect(
        finishUpTo(
          _rules,
          finishBonus: (points: 20, minCorrect: 9),
          rightSoFar: 2,
          left: 3,
          streakAfter: 40,
        ),
        50 + 200,
      );
      expect(
        finishUpTo(
          null,
          finishBonus: null,
          rightSoFar: 0,
          left: 1,
          streakAfter: 1,
        ),
        isNull,
      );
    });

    test('the "Lesson finished" line names the rule only when it is what '
        'was paid', () {
      expect(
        dayCreditLine(_rules, 220, 17),
        '50, plus 10 for each of 17 days in a row',
      );
      expect(dayCreditLine(_rules, 50, 0), '50 for finishing');
      expect(dayCreditLine(_rules, 99, 17), 'For finishing today’s lesson');
      expect(dayCreditLine(null, 220, 17), 'For finishing today’s lesson');
    });
  });

  testWidgets('a part’s start screen says what an answer pays and when the '
      'day ends', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PartIntro(
          part: 1,
          parts: 3,
          size: 5,
          total: 15,
          level: null,
          done: const [],
          paused: false,
          setOnly: false,
          ownInPart: 2,
          streak: 4,
          onStart: () {},
          onQuit: () {},
          onSkip: null,
          skipping: false,
          right: 12,
          wrongSet: -4,
          wrongOwn: -2,
          timezone: 'Asia/Kolkata',
        ),
      ),
    );
    expect(find.textContaining('A right answer: +12 XP.'), findsOneWidget);
    expect(
      find.textContaining('A wrong first try: −4 XP, or −2 XP'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Finish all 3 parts by 12:00 am IST to make it 5 days in a row.',
      ),
      findsOneWidget,
    );
  });
}
