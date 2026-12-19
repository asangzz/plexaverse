import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/calendar/data/calendar_repositories.dart';
import 'package:plexaverse/features/calendar/domain/calendar_month.dart';
import 'package:plexaverse/features/calendar/domain/calendar_post.dart';
import 'package:plexaverse/features/calendar/domain/calendar_repository.dart';
import 'package:plexaverse/features/calendar/presentation/pages/calendar_page.dart';

/// The Calendar on the Landing kit: the title and its counts, the month pager
/// and Today, and the pick-a-day path from a pending post.
void main() {
  Future<void> pumpCalendar(
    WidgetTester tester,
    _Repo repo, {
    Size size = const Size(402, 874),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calendarRepositoryProvider.overrideWithValue(repo),
          envProvider.overrideWithValue(Env.mock),
        ],
        child: const MaterialApp(home: CalendarPage()),
      ),
    );
    // The repository answers on the next microtask; a few frames let the
    // skeleton give way to the page.
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Finder iconButton(String label) => find.byWidgetPredicate(
    (Widget w) => w is LandingIconButton && w.label == label,
  );

  testWidgets('shows the title, the counts, the month and Today', (
    WidgetTester tester,
  ) async {
    await pumpCalendar(tester, _Repo());

    final DateTime now = DateTime.now();
    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('1 scheduled · 1 pending'), findsOneWidget);
    expect(find.text(DateFormat('MMMM y').format(now)), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(iconButton('Previous month'), findsOneWidget);
    expect(iconButton('Next month'), findsOneWidget);
  });

  testWidgets('Next month pages forward and Today comes back', (
    WidgetTester tester,
  ) async {
    await pumpCalendar(tester, _Repo());

    final DateTime now = DateTime.now();
    final String thisMonth = DateFormat('MMMM y').format(now);
    final String nextMonth = DateFormat(
      'MMMM y',
    ).format(DateTime(now.year, now.month + 1));

    await tester.tap(iconButton('Next month'));
    await tester.pump();
    expect(find.text(nextMonth), findsOneWidget);
    expect(find.text(thisMonth), findsNothing);

    await tester.tap(find.text('Today'));
    await tester.pump();
    expect(find.text(thisMonth), findsOneWidget);
  });

  testWidgets('a pending post arms pick-a-day, and Cancel disarms it', (
    WidgetTester tester,
  ) async {
    await pumpCalendar(tester, _Repo());

    expect(find.text('Pending posts'), findsOneWidget);
    expect(find.text('Drafts'), findsOneWidget);

    final Finder card = find.text('A draft that needs a day');
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.tap(card);
    // The notice and the grid scroll into view, starting the next frame.
    await tester.pumpAndSettle();

    expect(find.text('Pick a day for this post'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Pick a day for this post'), findsNothing);
  });

  testWidgets('a day opens its sheet, and a pending post can be put on it', (
    WidgetTester tester,
  ) async {
    // The narrowest phone: the sheets are where a long row would overflow.
    await pumpCalendar(tester, _Repo(), size: const Size(375, 667));

    final DateTime now = DateTime.now();
    final String cellLabel = DateFormat('EEEE d MMMM').format(now);
    final Finder today = find.byWidgetPredicate(
      (Widget w) =>
          w is LandingPressable &&
          (w.semanticLabel ?? '').startsWith('$cellLabel, today'),
    );
    await tester.ensureVisible(today);
    await tester.pumpAndSettle();
    await tester.tap(today);
    await tester.pumpAndSettle();

    final Finder sheet = find.byType(LandingSheet);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text(DateFormat('EEEE, MMMM d').format(now)),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('1 scheduled')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('A post on the grid')),
      findsOneWidget,
    );
    expect(find.text('Move to another day'), findsOneWidget);

    await tester.tap(find.text('Schedule a pending post here'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a pending post'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: sheet,
        matching: find.text('A draft that needs a day'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Schedule post'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(LandingSheet), findsNothing);
  });
}

/// One post on today, one draft with no day. Everything else on the contract
/// is irrelevant to this screen's first paint.
class _Repo implements CalendarRepository {
  @override
  Future<CalendarBuckets> fetchBuckets({DateTime? from, DateTime? to}) async {
    final DateTime now = DateTime.now();
    return CalendarBuckets(
      scheduled: <CalendarPost>[
        CalendarPost(
          id: 's1',
          title: 'A post on the grid',
          status: CalendarPostStatus.scheduled,
          scheduledFor: DateTime(now.year, now.month, now.day, 9),
        ),
      ],
      pending: const <CalendarPost>[
        CalendarPost(id: 'd1', title: 'A draft that needs a day'),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
