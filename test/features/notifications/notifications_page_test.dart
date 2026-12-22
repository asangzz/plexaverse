import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/platform/link_opening.dart';
import 'package:plexaverse/core/storage/app_database.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/notifications/application/notification_controllers.dart';
import 'package:plexaverse/features/notifications/domain/notification_models.dart';
import 'package:plexaverse/features/notifications/presentation/notification_drawer.dart';
import 'package:plexaverse/features/notifications/presentation/notification_visuals.dart';
import 'package:plexaverse/features/notifications/presentation/pages/notifications_page.dart';

/// The notifications page on the Landing kit (LandingNotifications,
/// LandingNotifEmpty, LandingNotifStates1–3): Updates and Activity, the
/// button on a notice that needs doing, opening a notice, Mark all read, and
/// the loading, empty and failed states.
void main() {
  final DateTime now = DateTime.now();

  NotificationsTableData row(
    int id, {
    required String title,
    String body = '',
    String type = 'general',
    String? route,
    bool read = false,
    Duration age = const Duration(minutes: 5),
  }) => NotificationsTableData(
    id: id,
    remoteId: 'r$id',
    title: title,
    body: body,
    type: type,
    payload: route,
    isRead: read,
    receivedAt: now.subtract(age),
  );

  final List<NotificationsTableData> inbox = <NotificationsTableData>[
    row(
      1,
      title: 'Your post didn’t go out',
      body: 'LinkedIn asked you to sign in again.',
      type: 'post_failed',
      route: '/accounts',
    ),
    row(2, title: 'Your post is live', type: 'post_published', route: '/posts'),
    row(
      3,
      title: 'Your week is planned',
      route: '/planner',
      read: true,
      age: const Duration(days: 2),
    ),
    row(4, title: 'An older notice', read: true, age: const Duration(days: 12)),
  ];

  late _ReadsLog reads;
  final _FakeLinkOpening opened = _FakeLinkOpening();
  setUp(opened.urls.clear);

  Future<void> pumpPage(
    WidgetTester tester,
    Stream<List<NotificationsTableData>> Function() stream, {
    Size size = const Size(402, 874),
    Map<String, NoticeStatus> statuses = const <String, NoticeStatus>{},
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    reads = _ReadsLog();

    final GoRouter router = GoRouter(
      initialLocation: '/notifications',
      routes: <RouteBase>[
        GoRoute(
          path: '/notifications',
          builder: (_, _) => const NotificationsPage(),
        ),
        for (final String path in <String>[
          '/posts',
          '/accounts',
          '/settings',
          '/planner',
          '/contest',
          '/contest/lesson',
          '/discover/activity',
          '/contest/appeals',
          '/settings/billing',
        ])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(body: Text('page $path')),
          ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationInboxProvider.overrideWith((Ref ref) => stream()),
          notificationReadsProvider.overrideWith(() => _FakeReads(reads)),
          linkOpeningProvider.overrideWithValue(opened),
          noticeStatusesProvider.overrideWith(() => _Statuses(statuses)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    for (int i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('Updates holds the new and last week’s read; Activity the read', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester, () => Stream.value(inbox));

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Updates · 2 new'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Your post didn’t go out'), findsOneWidget);
    expect(find.text('Your post is live'), findsOneWidget);
    expect(find.text('Your week is planned'), findsOneWidget);
    expect(find.text('An older notice'), findsNothing);
    expect(find.text('New'), findsNWidgets(2));
    expect(find.textContaining('Posts ·'), findsWidgets);
    expect(find.textContaining('· read'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pump();
    expect(find.text('An older notice'), findsOneWidget);
    expect(find.text('Your week is planned'), findsOneWidget);
    expect(find.text('Your post is live'), findsNothing);
    expect(find.text('New'), findsNothing);
  });

  testWidgets('a notice that needs doing carries its button, which opens it', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester, () => Stream.value(inbox));

    expect(find.text('Reconnect LinkedIn'), findsOneWidget);
    // An ordinary notice has no button: the card itself opens it.
    expect(find.text('Open'), findsNothing);

    await tester.tap(find.text('Reconnect LinkedIn'));
    await tester.pumpAndSettle();
    expect(find.text('page /accounts'), findsOneWidget);
    expect(reads.markedRead, <int>[1]);
  });

  testWidgets('a done notice says so in place of its button', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      () => Stream.value(inbox),
      statuses: const <String, NoticeStatus>{
        'r1': NoticeStatus(outcomeKind: 'reconnected'),
      },
    );
    expect(find.text('Reconnect LinkedIn'), findsNothing);
    expect(
      find.textContaining(': LinkedIn is connected again.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a notice whose time passed is not new and files under '
      'Activity', (WidgetTester tester) async {
    await pumpPage(
      tester,
      () => Stream.value(inbox),
      statuses: const <String, NoticeStatus>{
        'r1': NoticeStatus(timePassed: true),
      },
    );
    expect(find.text('Updates · 1 new'), findsOneWidget);
    expect(find.text('Your post didn’t go out'), findsNothing);
    await tester.tap(find.text('Activity'));
    await tester.pump();
    expect(find.text('Your post didn’t go out'), findsOneWidget);
    expect(find.text('Time passed'), findsOneWidget);
  });

  test('the outcome line follows the web', () {
    final DateTime today = DateTime(2026, 12, 21, 15);
    expect(
      noticeOutcomeRest(
        NoticeStatus(
          outcomeKind: 'published',
          outcomeAt: DateTime(2026, 12, 21, 14, 5),
        ),
        today,
      ),
      ': LinkedIn published it at 2:05 pm.',
    );
    expect(
      noticeOutcomeRest(const NoticeStatus(outcomeKind: 'published'), today),
      ': LinkedIn published it.',
    );
  });

  test('the feed’s outcome and time passed parse off the server row', () {
    final AppNotification n = AppNotification.fromJson(<String, dynamic>{
      'id': 'x',
      'title': 'Approve your post',
      'message': '',
      'link': '/posts/p1',
      'isRead': true,
      'type': 'task',
      'createdAt': '2026-12-20T08:00:00.000Z',
      'timePassed': true,
      'outcome': <String, dynamic>{
        'kind': 'published',
        'at': '2026-12-20T09:01:00.000Z',
      },
    });
    expect(n.timePassed, isTrue);
    expect(n.outcomeKind, 'published');
    expect(n.outcomeAt, DateTime.utc(2026, 12, 20, 9, 1));
  });

  testWidgets('tapping a notice reads it and opens where it points', (
    WidgetTester tester,
  ) async {
    await pumpPage(tester, () => Stream.value(inbox));

    await tester.tap(find.text('Your post is live'));
    await tester.pumpAndSettle();
    expect(find.text('page /posts'), findsOneWidget);
    expect(reads.markedRead, <int>[2]);
  });

  group('a server link the app does not have', () {
    testWidgets('/levels/lesson opens the app’s lesson', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        () => Stream.value(<NotificationsTableData>[
          row(7, title: 'Today’s lesson is waiting', route: '/levels/lesson'),
        ]),
      );

      await tester.tap(find.text('Today’s lesson is waiting'));
      await tester.pumpAndSettle();
      expect(find.text('page /contest/lesson'), findsOneWidget);
      expect(reads.markedRead, <int>[7]);
      expect(opened.urls, isEmpty);
    });

    testWidgets('Discover opens the app’s Activity', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        () => Stream.value(<NotificationsTableData>[
          row(8, title: 'A learner commented', route: '/discover/activity'),
        ]),
      );

      await tester.tap(find.text('A learner commented'));
      await tester.pumpAndSettle();
      expect(find.text('page /discover/activity'), findsOneWidget);
      expect(opened.urls, isEmpty);
      expect(reads.markedRead, <int>[8]);
    });

    testWidgets('the appeal button opens the removed claim in the app', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        () => Stream.value(<NotificationsTableData>[
          row(
            9,
            title: 'A level was removed',
            type: 'warning',
            route: '/levels/appeals',
          ),
        ]),
      );

      await tester.tap(find.text('See why and appeal'));
      await tester.pumpAndSettle();
      expect(find.text('page /contest/appeals'), findsOneWidget);
      expect(opened.urls, isEmpty);
      expect(reads.markedRead, <int>[9]);
    });

    testWidgets('a money notice opens Plan & billing', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        () => Stream.value(<NotificationsTableData>[
          row(11, title: 'Invoice PX/2627/000001', route: '/settings'),
        ]),
      );

      await tester.tap(find.text('Invoice PX/2627/000001'));
      await tester.pumpAndSettle();
      expect(find.text('page /settings/billing'), findsOneWidget);
      expect(reads.markedRead, <int>[11]);
    });

    testWidgets('an unknown link only marks the notice read', (
      WidgetTester tester,
    ) async {
      await pumpPage(
        tester,
        () => Stream.value(<NotificationsTableData>[
          row(10, title: 'Something new', route: '/some/deep/page'),
        ]),
      );

      await tester.tap(find.text('Something new'));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.textContaining('not found'), findsNothing);
      expect(opened.urls, isEmpty);
      expect(reads.markedRead, <int>[10]);
    });
  });

  testWidgets('Mark all read reads everything', (WidgetTester tester) async {
    await pumpPage(tester, () => Stream.value(inbox));

    await tester.tap(find.text('Mark all read'));
    await tester.pump();
    expect(reads.markedAll, 1);
  });

  testWidgets('an empty inbox says what will show, and links to Settings', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      () => Stream.value(const <NotificationsTableData>[]),
      size: const Size(375, 667),
    );

    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Nothing needs you right now'), findsOneWidget);
    expect(find.text('No updates yet'), findsOneWidget);
    expect(find.text('Clear all'), findsNothing);

    await tester.ensureVisible(find.text('Choose what we tell you'));
    await tester.pump();
    await tester.tap(find.text('Choose what we tell you'));
    await tester.pumpAndSettle();
    expect(find.text('page /settings'), findsOneWidget);
  });

  testWidgets('a failed read says so and offers Try again', (
    WidgetTester tester,
  ) async {
    await pumpPage(
      tester,
      () => Stream<List<NotificationsTableData>>.error(StateError('offline')),
    );

    expect(find.text('Couldn’t load your notifications'), findsOneWidget);
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('while loading, the list is held and said once', (
    WidgetTester tester,
  ) async {
    final StreamController<List<NotificationsTableData>> never =
        StreamController<List<NotificationsTableData>>();
    addTearDown(never.close);
    await pumpPage(tester, () => never.stream);

    expect(find.text('Loading your notifications'), findsOneWidget);
    expect(find.text('Activity'), findsNothing);
  });

  testWidgets('the drawer draws the same rows', (WidgetTester tester) async {
    reads = _ReadsLog();
    final GlobalKey<ScaffoldState> scaffold = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationInboxProvider.overrideWith(
            (Ref ref) => Stream.value(inbox),
          ),
          notificationReadsProvider.overrideWith(() => _FakeReads(reads)),
        ],
        child: MaterialApp(
          home: Scaffold(
            key: scaffold,
            endDrawer: const NotificationDrawer(),
            body: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    scaffold.currentState!.openEndDrawer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.text('Clear all'), findsOneWidget);
    expect(find.text('Your post is live'), findsOneWidget);

    await tester.tap(find.text('Your post is live'));
    await tester.pump();
    expect(reads.markedRead, <int>[2]);
  });

  group('how a notice is said', () {
    test('category by route', () {
      expect(notificationCategory(route: '/posts/abc', title: 'x'), 'Posts');
      expect(notificationCategory(route: '/accounts', title: 'x'), 'Posts');
      expect(
        notificationCategory(route: '/levels/lesson', title: 'x'),
        'Levels',
      );
      expect(notificationCategory(route: '/pricing', title: 'x'), 'Money');
      expect(
        notificationCategory(route: '/settings', title: 'Your AutoPay debit'),
        'Money',
      );
      expect(notificationCategory(route: '/settings', title: 'x'), 'Settings');
      // A public page (a new follower) is "Your page"; none of ours is.
      expect(notificationCategory(route: '/ana-k', title: 'x'), 'Your page');
      expect(notificationCategory(route: '/planner', title: 'x'), 'Posts');
      expect(notificationCategory(route: '/journey/x', title: 'x'), isNull);
      expect(notificationCategory(route: null, title: 'x'), isNull);
      // Routes the web's notificationDisplay leaves uncategorised.
      for (final String route in <String>[
        '/roadmap',
        '/odyssey',
        '/analytics',
        '/posts',
        '/schedule',
        // Reserved on the web (RESERVED_HANDLES), so never someone's page.
        '/write',
        '/reach',
        '/leaderboard',
        '/plexaverse-team',
      ]) {
        expect(notificationCategory(route: route, title: 'x'), isNull);
      }
    });

    test('the first day carries "Start Level 1" while it lasts', () {
      final NotificationAction? start = notificationAction(
        route: '/levels',
        type: 'info',
        title: kFirstDayTitle,
      );
      expect(start?.label, 'Start Level 1');
      expect(start?.primary, isTrue);
      expect(
        notificationAction(
          route: '/levels',
          type: 'info',
          title: kFirstDayTitle,
          timePassed: true,
        ),
        isNull,
      );
    });

    test('a button only on a notice that needs doing', () {
      expect(
        notificationAction(
          route: '/accounts',
          type: 'post_failed',
          title: 'x',
        )?.primary,
        isTrue,
      );
      expect(
        notificationAction(
          route: '/posts/abc',
          type: 'post_failed',
          title: 'x',
        )?.label,
        'Open the post',
      );
      expect(
        notificationAction(
          route: '/posts/abc',
          type: 'post_published',
          title: 'x',
        ),
        isNull,
      );
    });

    test('the server types that need doing get the button and the colour', () {
      // What the server actually sends (notification-templates.ts): an
      // expiring LinkedIn sign-in is a warning, a post that failed an error,
      // a lesson to do a task, everything else info / success.
      expect(
        notificationAction(
          route: '/accounts',
          type: 'warning',
          title: 'Reconnect LinkedIn',
        )?.label,
        'Reconnect LinkedIn',
      );
      expect(
        notificationAction(
          route: '/posts/abc',
          type: 'error',
          title: 'Your post didn’t go out',
        )?.label,
        'Open the post',
      );
      expect(
        notificationAction(
          route: '/levels/appeals',
          type: 'warning',
          title: 'A level was removed',
        )?.label,
        'See why and appeal',
      );
      for (final String calm in <String>['info', 'success', 'task']) {
        expect(
          notificationAction(route: '/planner', type: calm, title: 'x'),
          isNull,
          reason: calm,
        );
      }
      expect(notificationNeedsAction('error'), isTrue);
      expect(notificationNeedsAction('warning'), isTrue);
      expect(notificationNeedsAction('post_failed'), isTrue);
      expect(notificationNeedsAction('info'), isFalse);
      expect(notificationDotColor('error'), LandingColors.red);
      expect(notificationDotColor('post_failed'), LandingColors.red);
      expect(notificationDotColor('warning'), LandingColors.xp);
      expect(notificationDotColor('task'), LandingColors.xp);
      expect(notificationDotColor('info'), LandingColors.live);
      expect(notificationDotColor('success'), LandingColors.live);
    });

    test('the time: today as the clock, any other day with its date', () {
      final DateTime today = DateTime(2026, 11, 24, 15);
      expect(notificationTime(DateTime(2026, 11, 24, 8), today), '8:00 am');
      expect(
        notificationTime(DateTime(2026, 11, 23, 21, 1), today),
        'Mon 23 Nov, 9:01 pm',
      );
      expect(
        notificationMeta('Posts', '8:00 am', read: true),
        'Posts · 8:00 am · read',
      );
      expect(notificationMeta(null, '8:00 am'), '8:00 am');
    });
  });
}

/// What the page asked of [NotificationReads]. A fresh notifier per build
/// (a provider may not reuse one), all writing to the same log.
class _FakeLinkOpening implements LinkOpeningService {
  final List<String> urls = <String>[];

  @override
  Future<LinkOpenResult> open(String url) async {
    urls.add(url);
    return const LinkOpened();
  }
}

class _ReadsLog {
  final List<int> markedRead = <int>[];
  int markedAll = 0;
}

class _FakeReads extends NotificationReads {
  _FakeReads(this.log);

  final _ReadsLog log;

  @override
  void build() {}

  @override
  Future<void> markRead(NotificationsTableData row) async {
    log.markedRead.add(row.id);
  }

  @override
  Future<void> markAllRead() async {
    log.markedAll++;
  }
}

class _Statuses extends NoticeStatuses {
  _Statuses(this.initial);

  final Map<String, NoticeStatus> initial;

  @override
  Map<String, NoticeStatus> build() => initial;
}
