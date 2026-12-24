import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/domain/plan_slot.dart';
import 'package:plexaverse/features/planner/presentation/month/month_model.dart';

/// The month view's pure rules, ported from the web's `month-model.ts` and
/// `day-card-state.ts` (LandingPlanner).
void main() {
  // Week 1 starts on Sunday 29 Nov 2026.
  final DateTime anchor = DateTime(2026, 11, 29);
  const PlannerMonth december = PlannerMonth(2026, 12);

  group('the month and its weeks', () {
    test('the anchor is week 1’s Sunday, from the server’s week number', () {
      expect(
        journeyAnchorFor(currentWeekNumber: 4, today: DateTime(2026, 12, 21)),
        anchor,
      );
    });

    test('a week runs Sunday to Saturday, the Sunday at index 6', () {
      final List<DateTime> dates = weekDatesFor(1, anchor);
      expect(dates[6], DateTime(2026, 11, 29));
      expect(dates[0], DateTime(2026, 11, 30));
      expect(dates[5], DateTime(2026, 12, 5));
    });

    test('December 2026 touches five planner weeks', () {
      final List<MonthWeek> weeks = monthWeeks(december, anchor);
      expect(weeks.map((MonthWeek w) => w.weekNumber), <int>[1, 2, 3, 4, 5]);
      expect(weeks.first.position, 0);
      final (DateTime a, DateTime b) = clipToMonth(weeks.first, december);
      expect(rangeLabel(a, b), '1–5 Dec');
      expect(rangeLabel(weeks[1].sunday, weeks[1].saturday), '6–12 Dec');
    });

    test('a month before the journey has no weeks', () {
      expect(monthWeeks(const PlannerMonth(2026, 10), anchor), isEmpty);
    });

    test('a linked week outside this month opens its own month', () {
      final DateTime today = DateTime(2026, 12, 21);
      expect(initialMonth(today, null, anchor), december);
      expect(initialMonth(today, 3, anchor), december);
      expect(initialMonth(today, 7, anchor), const PlannerMonth(2027, 1));
    });
  });

  group('words', () {
    test('days, times and counts read as the web’s', () {
      expect(dayMonth(DateTime(2026, 12, 16)), 'Wed 16 Dec');
      expect(timeLabel('09:00'), '9:00');
      expect(timeLabel(null), '9:00');
      expect(dayTime(DateTime(2026, 12, 16), '18:30'), 'Wed 16 Dec, 18:30');
      expect(thousands(1380), '1,380');
      expect(thousands(999), '999');
      expect(wordCount('one two\nthree  four'), 4);
    });

    test('the heading counts posts and newsletters', () {
      final MonthWeek w = monthWeeks(december, anchor)[1];
      final List<MonthDay> days = weekDays(w, null);
      expect(monthSummary(days), '3 posts and 1 newsletter');
    });
  });

  group('how a pool day is written', () {
    PlanSlot slot(Map<String, dynamic>? idea) =>
        PlanSlot.fromJson(<String, dynamic>{
          'day': 'Monday',
          'kind': 'post',
          'writtenAs': 'slay',
          'idea': idea,
        });
    MonthDay on(int index, PlanSlot? s) {
      final MonthWeek w = monthWeeks(december, anchor)[2];
      return MonthDay(
        week: w,
        slotIndex: index,
        date: w.dates[index],
        kind: MonthDayKind.post,
        slot: s,
        plan: null,
      );
    }

    test('a bank topic is for readers, under any source the server sends', () {
      for (final String source in <String>['structure', 'audience_bank']) {
        final PlanSlot s = slot(<String, dynamic>{
          'key': 'bank:t1',
          'source': source,
          'label': 'When a chart needs no legend',
        });
        expect(s.ideaSource, 'audience_bank');
        expect(ideaSourceChip[s.ideaSource], 'For your readers');
        expect(roleAndFormat(on(0, s)), 'For readers');
      }
    });

    test('the user’s own story is SLAY; their field is for readers', () {
      final PlanSlot story = slot(<String, dynamic>{
        'key': 'substance:1',
        'source': 'story_bank',
        'label': 'The slow report',
      });
      expect(roleAndFormat(on(2, story)), 'SLAY');
      expect(roleAndFormat(on(2, slot(null))), 'For readers');
      expect(
        roleAndFormat(
          on(
            0,
            slot(<String, dynamic>{
              'key': 'structure:1',
              'source': 'structure',
              'label': 'A shape',
            }),
          ),
        ),
        'For readers',
      );
    });

    test('a week not planned yet: Wednesday is the story day', () {
      expect(roleAndFormat(on(0, null)), 'For readers');
      expect(roleAndFormat(on(2, null)), 'SLAY');
      expect(roleAndFormat(on(4, null)), 'For readers');
    });
  });

  group('a post day’s state', () {
    final MonthWeek week3 = monthWeeks(december, anchor)[2];
    WeekPlan plan(PlanSlot monday) => WeekPlan(
      id: 'w3',
      weekNumber: 3,
      season: 1,
      posts: <PlanSlot>[
        monday,
        for (int i = 1; i < 7; i++) const PlanSlot(day: 'x', rawKind: 'rest'),
      ],
    );
    MonthDay monday(PlanSlot slot) => MonthDay(
      week: week3,
      slotIndex: 0,
      date: week3.dates[0],
      kind: MonthDayKind.post,
      slot: slot,
      plan: plan(slot),
    );
    // Sunday 13 Dec, before Monday's post time.
    final DateTime now = DateTime(2026, 12, 13, 8);

    test('a written post this week waits for its Approve', () {
      final MonthStateResult r = monthDayState(
        monday(
          const PlanSlot(
            day: 'Monday',
            rawKind: 'post',
            status: SlotStatus.generated,
            postId: 'p1',
          ),
        ),
        currentWeekNumber: 3,
        preferredTime: '09:00',
        now: now,
      );
      expect(r.state, MonthState.ready);
      expect(r.action, DayAction.approve);
      expect(isReadyToApprove(r), isTrue);
    });

    test('held wins over ready', () {
      final MonthStateResult r = monthDayState(
        monday(
          const PlanSlot(
            day: 'Monday',
            rawKind: 'post',
            status: SlotStatus.generated,
            postId: 'p1',
          ),
        ),
        currentWeekNumber: 3,
        preferredTime: '09:00',
        now: now,
        held: true,
      );
      expect(r.state, MonthState.held);
      expect(isReadyToApprove(r), isFalse);
    });

    test('past its time on its day it is late, and publishes', () {
      final MonthStateResult r = monthDayState(
        monday(
          const PlanSlot(
            day: 'Monday',
            rawKind: 'post',
            status: SlotStatus.generated,
            postId: 'p1',
          ),
        ),
        currentWeekNumber: 3,
        preferredTime: '09:00',
        now: DateTime(2026, 12, 14, 10),
      );
      expect(r.state, MonthState.late);
      expect(r.action, DayAction.publish);
    });

    test('a planned day is written; a writing one waits', () {
      const PlanSlot planned = PlanSlot(day: 'Monday', rawKind: 'post');
      expect(
        monthDayState(
          monday(planned),
          currentWeekNumber: 3,
          preferredTime: null,
          now: now,
        ).action,
        DayAction.write,
      );
      expect(
        monthDayState(
          monday(planned),
          currentWeekNumber: 3,
          preferredTime: null,
          now: now,
          working: true,
        ).state,
        MonthState.writing,
      );
    });

    test('a past week: posted, or it did not go out', () {
      expect(
        monthDayState(
          monday(
            const PlanSlot(
              day: 'Monday',
              rawKind: 'post',
              status: SlotStatus.published,
              postId: 'p1',
            ),
          ),
          currentWeekNumber: 4,
          preferredTime: null,
          now: now,
        ).state,
        MonthState.posted,
      );
      expect(
        monthDayState(
          monday(
            const PlanSlot(
              day: 'Monday',
              rawKind: 'post',
              status: SlotStatus.generated,
              postId: 'p1',
            ),
          ),
          currentWeekNumber: 4,
          preferredTime: null,
          now: now,
        ).state,
        MonthState.failed,
      );
    });

    test('a day with no plan: no plan behind, written in its week ahead', () {
      final MonthDay unplanned = MonthDay(
        week: week3,
        slotIndex: 0,
        date: week3.dates[0],
        kind: MonthDayKind.post,
        slot: null,
        plan: null,
      );
      expect(
        monthDayState(
          unplanned,
          currentWeekNumber: 4,
          preferredTime: null,
          now: now,
        ).state,
        MonthState.noplan,
      );
      expect(
        monthDayState(
          unplanned,
          currentWeekNumber: 3,
          preferredTime: null,
          now: now,
        ).state,
        MonthState.unplanned,
      );
      expect(monthChipLabel(MonthState.unplanned), 'Written in its week');
      expect(stateWords(MonthState.held), 'held, fix it first');
    });
  });

  group('the week tabs’ lens', () {
    test(
      'it holds on a week, then glides in the last step before the next',
      () {
        final List<double> anchors = weekAnchors(<int>[0, 3, 6], 10);
        expect(anchors, <double>[0, 3, 6]);
        expect(lensPosition(0, anchors), 0);
        expect(lensPosition(1.5, anchors), 0);
        expect(lensPosition(2.5, anchors), closeTo(0.5, 1e-9));
        expect(lensPosition(3, anchors), 1);
        expect(lensPosition(9, anchors), 2);
      },
    );

    test('weeks the row cannot scroll to keep places of their own', () {
      final List<double> anchors = weekAnchors(<int>[0, 3, 6, 9], 5);
      expect(anchors.first, 0);
      expect(anchors.last, 5);
      expect(anchors[1] < anchors[2], isTrue);
      expect(anchors[2] < anchors[3], isTrue);
    });
  });

  test('the preview cuts at a word after about three lines', () {
    final ({String text, bool truncated}) short = previewLines('One line.');
    expect(short.truncated, isFalse);
    final ({String text, bool truncated}) long = previewLines(
      List<String>.filled(40, 'word').join(' '),
    );
    expect(long.truncated, isTrue);
    expect(long.text.endsWith('word'), isTrue);
  });
}
