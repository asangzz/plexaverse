import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/calendar/data/calendar_repositories.dart';
import 'package:plexaverse/features/calendar/domain/calendar_repository.dart';
import 'package:plexaverse/features/calendar/domain/post_schedule.dart';
import 'package:plexaverse/features/calendar/presentation/pages/schedules_page.dart';
import 'package:plexaverse/features/calendar/presentation/widgets/time_slot_picker.dart';

/// Schedules on the Landing kit, at the narrowest phone: the title and the
/// web's line, a schedule's row, the create sheet and the delete confirm.
void main() {
  Future<void> pumpSchedules(WidgetTester tester, _Repo repo) async {
    tester.view.physicalSize = const Size(375, 667) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calendarRepositoryProvider.overrideWithValue(repo),
          envProvider.overrideWithValue(Env.mock),
        ],
        child: const MaterialApp(home: SchedulesPage()),
      ),
    );
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('shows the schedule, and opens the create sheet', (
    WidgetTester tester,
  ) async {
    await pumpSchedules(tester, _Repo());

    expect(find.text('Schedules'), findsOneWidget);
    expect(find.text('1 schedule · 1 active'), findsOneWidget);
    expect(
      find.text('Configure when AI generates your posts.'),
      findsOneWidget,
    );
    expect(find.text('Test account'), findsOneWidget);
    // The device's own rendering of 09:00 (intl may put a narrow space
    // before AM), from the same formatter the card uses.
    final String nine = TimeSlotPicker.format(
      const TimeOfDay(hour: 9, minute: 0),
    );
    expect(find.text('Weekdays · $nine'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);

    await tester.tap(find.text('Add schedule'));
    await tester.pumpAndSettle();
    expect(find.byType(LandingSheet), findsOneWidget);
    expect(find.text('No specific topic'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(LandingSheet), findsNothing);
  });

  testWidgets('Delete asks first, and Keep keeps it', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    await pumpSchedules(tester, repo);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this schedule?'), findsOneWidget);

    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this schedule?'), findsNothing);
    expect(repo.deleted, isEmpty);
  });

  testWidgets('no LinkedIn account: the notice, and Add is off', (
    WidgetTester tester,
  ) async {
    await pumpSchedules(tester, _Repo(accounts: const <CalendarAccount>[]));

    expect(find.text('LinkedIn account required'), findsOneWidget);
    final PrimaryButton add = tester.widget<PrimaryButton>(
      find.widgetWithText(PrimaryButton, 'Add schedule'),
    );
    expect(add.onPressed, isNull);
  });
}

class _Repo implements CalendarRepository {
  _Repo({
    this.accounts = const <CalendarAccount>[
      CalendarAccount(id: 'a1', profileName: 'Test account'),
    ],
  });

  final List<CalendarAccount> accounts;
  final List<String> deleted = <String>[];

  @override
  Future<List<PostSchedule>> fetchSchedules() async => const <PostSchedule>[
    PostSchedule(
      id: 's1',
      linkedinAccountId: 'a1',
      dayOfWeek: <int>[1, 2, 3, 4, 5],
      linkedinAccount: CalendarAccount(id: 'a1', profileName: 'Test account'),
    ),
  ];

  @override
  Future<List<CalendarAccount>> fetchAccounts() async => accounts;

  @override
  Future<List<ScheduleTopic>> fetchTopics() async => const <ScheduleTopic>[];

  @override
  Future<void> deleteSchedule(String id) async => deleted.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
