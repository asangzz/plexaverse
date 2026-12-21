import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/platform/link_opening.dart';
import 'package:plexaverse/core/plan/plan_refusal.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/discover/data/discover_repositories.dart';
import 'package:plexaverse/features/discover/domain/discover.dart';
import 'package:plexaverse/features/discover/presentation/pages/discover_member_page.dart';
import 'package:plexaverse/features/discover/presentation/pages/discover_page.dart';
import 'package:plexaverse/features/discover/presentation/pages/discover_settings_page.dart';
import 'package:plexaverse/features/notifications/data/notification_repositories.dart';
import 'package:plexaverse/features/notifications/domain/notification_repository.dart';

class _Opener implements LinkOpeningService {
  final List<String> opened = <String>[];

  @override
  Future<LinkOpenResult> open(String url) async {
    opened.add(url);
    return const LinkOpened();
  }
}

Future<(_Opener, List<String>)> _pump(
  WidgetTester tester,
  FakeDiscoverRepository repo, {
  String at = ZaveRoutes.discover,
  _Notices? notices,
}) async {
  notices ??= _Notices();
  tester.view.physicalSize = const Size(1170, 12000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final List<String> clipboard = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard.add(
          (call.arguments as Map<Object?, Object?>)['text']! as String,
        );
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  final _Opener opener = _Opener();
  final GoRouter router = GoRouter(
    initialLocation: at,
    routes: <RouteBase>[
      GoRoute(
        path: ZaveRoutes.discover,
        builder: (_, _) => const DiscoverPage(),
      ),
      GoRoute(
        path: ZaveRoutes.discoverSettings,
        builder: (_, _) => const DiscoverSettingsPage(),
      ),
      GoRoute(
        path: ZaveRoutes.discoverMember,
        builder: (_, GoRouterState s) =>
            DiscoverMemberScreen(memberKey: s.pathParameters['key']!),
      ),
      for (final String p in <String>[
        ZaveRoutes.notifications,
        ZaveRoutes.contestFeedComments,
        ZaveRoutes.accounts,
        ZaveRoutes.pricing,
      ])
        GoRoute(
          path: p,
          builder: (_, _) => Scaffold(body: Text('page $p')),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        discoverRepositoryProvider.overrideWithValue(repo),
        linkOpeningProvider.overrideWithValue(opener),
        notificationRepositoryProvider.overrideWithValue(notices),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (opener, clipboard);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('the wire', () {
    test('a feed page parses, and a missing field is its safe default', () {
      final DiscoverFeedPage page = DiscoverFeedPage.fromJson(<String, dynamic>{
        'posts': <Object?>[
          <String, dynamic>{
            'id': 'p1',
            'text': 'Hello',
            'publishedAt': '2026-12-20T10:00:00.000Z',
            'linkedinUrl':
                'https://www.linkedin.com/feed/update/urn:li:share:1/',
            'author': <String, dynamic>{'key': 'k', 'name': 'Asha Rao'},
            'tag': 'following',
            'memberComments': 2,
            'myComment': <String, dynamic>{
              'id': 'c',
              'outcome': 'counted',
              'points': 10,
            },
          },
          'not a post',
        ],
        'nextBefore': null,
        'today': <String, dynamic>{
          'levelSent': 6,
          'perDay': 10,
          'perComment': 10,
          'discoverHalf': <String, dynamic>{'sent': 2, 'cap': 5},
        },
      });
      expect(page.posts, hasLength(1));
      expect(page.posts.single.tag.label, 'Following');
      expect(page.posts.single.author.firstName, 'Asha');
      expect(page.posts.single.myComment!.counted, isTrue);
      expect(page.nextBefore, isNull);
      expect(page.today.sent, 2);
      expect(page.today.of, 5);
    });

    test('a five-comment day counts the level itself', () {
      final DiscoverToday t = DiscoverToday.fromJson(<String, dynamic>{
        'levelSent': 3,
        'perDay': 5,
      });
      expect(t.discoverHalf, isNull);
      expect((t.sent, t.of), (3, 5));
    });

    test('membership: a viewer reads without being shown', () {
      final DiscoverMembership m = DiscoverMembership.fromJson(
        <String, dynamic>{'member': false, 'canComment': true},
      );
      expect(m.viewerOnly, isTrue);
      expect(m.notifyComments, isTrue);
    });
  });

  testWidgets('no 18+ on record: the join card, and 18+ alone starts '
      'commenting as a learner', (WidgetTester tester) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
      adultDeclared: false,
    );
    await _pump(tester, repo);
    expect(
      find.text('Build an active LinkedIn network with people who post.'),
      findsOneWidget,
    );
    expect(find.text('Feed'), findsNothing);

    await _tap(tester, find.text('I am 18 or older.'));
    await _tap(tester, find.text('Start commenting'));

    expect(repo.writes, <String>['adult']);
    expect(find.text('Your network’s posts'), findsOneWidget);
    expect(
      find.textContaining('reach their authors as “a learner”'),
      findsOneWidget,
    );
  });

  testWidgets('comment: draft, copy & open, I’ve posted it, counted', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    final (_Opener opener, List<String> clipboard) = await _pump(tester, repo);
    expect(find.text('Today’s comments from Discover'), findsOneWidget);
    expect(find.text('0 of 5'), findsOneWidget);

    await _tap(tester, find.text('Comment').first);
    expect(find.text('Comment on Sample’s post'), findsOneWidget);
    expect(repo.writes.last, 'draft:p1:experience');
    expect(find.textContaining('Sample draft 1'), findsOneWidget);

    await _tap(tester, find.text('A question'));
    expect(repo.writes.last, 'draft:p1:question');

    await _tap(tester, find.text('Copy & open LinkedIn'));
    expect(clipboard.single, contains('Sample draft 2'));
    expect(opener.opened.single, contains('urn:li:share:p1'));
    expect(find.text('Did you post it?'), findsOneWidget);

    await _tap(tester, find.text('I’ve posted it'));
    expect(repo.writes.last, 'claim:p1');
    expect(find.text('+10 XP · counted'), findsOneWidget);
    expect(
      find.text('Comment 1 of 10 for today’s valuable comments.'),
      findsOneWidget,
    );

    await _tap(tester, find.text('Back to the feed'));
    expect(find.text('You commented · +10 XP'), findsOneWidget);
    expect(find.text('1 of 5'), findsOneWidget);
  });

  testWidgets('a plan refusal closes the sheet and shows the plan sheet', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
      draftRefusal: const PlanRefusal(
        kind: PlanRefusalKind.limitReached,
        message: 'You have used today’s comment drafts.',
        limit: 15,
        period: 'day',
      ),
    );
    await _pump(tester, repo);
    await _tap(tester, find.text('Comment').first);
    expect(find.text('Comment on Sample’s post'), findsNothing);
    expect(find.text('You have used today’s comment drafts.'), findsOneWidget);
  });

  testWidgets('hide a member from a post’s menu: their posts leave the feed', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    await _pump(tester, repo);
    expect(find.text('Sample Anil'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('More for Sample’s post').first);
    await _tap(tester, find.text('Don’t show me Sample'));
    expect(repo.writes, contains('hide:m-anil'));
    expect(find.text('Sample Anil'), findsNothing);
  });

  testWidgets('report needs a reason, and hides the author', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    await _pump(tester, repo);
    await _tap(tester, find.bySemanticsLabel('More for Sample’s post').first);
    await _tap(tester, find.text('Report this post'));
    await _tap(tester, find.text('Spam or selling'));
    await _tap(tester, find.text('Send report'));
    expect(repo.writes, contains('report:p1:spam'));
    expect(find.text('Sample Anil'), findsNothing);
  });

  testWidgets('People: follow and unfollow', (WidgetTester tester) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    await _pump(tester, repo);
    await _tap(tester, find.text('People'));
    expect(find.text('People who post'), findsOneWidget);
    await _tap(tester, find.text('Follow').first);
    expect(repo.writes.last, 'follow:m-neha');
    await _tap(tester, find.text('Following').first);
    expect(repo.writes.last, 'unfollow:m-anil');
  });

  testWidgets('Activity: a learner’s comment, and I can’t find it', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    await _pump(tester, repo);
    await _tap(tester, find.text('Activity · 2'));
    expect(
      find.textContaining('A learner says they commented'),
      findsOneWidget,
    );
    expect(find.text('Reply on LinkedIn'), findsNWidgets(2));
    await _tap(tester, find.text('I can’t find it').last);
    expect(repo.writes.last, 'missing:a2');
    expect(find.text('You said you can’t find it'), findsOneWidget);
  });

  testWidgets('Activity carries its unread count, and opening it reads them', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    final _Notices notices = _Notices();
    await _pump(tester, repo, notices: notices);
    expect(find.text('Activity · 2'), findsOneWidget);
    expect(notices.read, isEmpty);
    await _tap(tester, find.text('Activity · 2'));
    expect(notices.read, <String>['n-discover-1', 'n-discover-2']);
    expect(find.text('Activity · 2'), findsNothing);
  });

  test('the tab label names a count only when there is one', () {
    expect(activityTabLabel(0), 'Activity');
    expect(activityTabLabel(3), 'Activity · 3');
  });

  test('Activity reads unread and its notice ids, and an older server', () {
    final DiscoverActivity a = DiscoverActivity.fromJson(<String, dynamic>{
      'onMyPosts': <Object>[],
      'mine': <Object>[],
      'followers': 1,
      'unread': 2,
      'unreadNoticeIds': <Object?>['n1', '', 3, 'n2'],
    });
    expect(a.unread, 2);
    expect(a.unreadNoticeIds, <String>['n1', 'n2']);
    final DiscoverActivity old = DiscoverActivity.fromJson(<String, dynamic>{
      'followers': 1,
    });
    expect(old.unread, 0);
    expect(old.unreadNoticeIds, isEmpty);
  });

  testWidgets('a member page, and one not in Discover any more', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
    );
    final (_Opener opener, _) = await _pump(
      tester,
      repo,
      at: ZaveRoutes.discoverMemberOf('m-kabir'),
    );
    expect(find.text('Sample Kabir'), findsWidgets);
    expect(find.text('Recent posts'), findsOneWidget);
    await _tap(tester, find.text('Connect on LinkedIn'));
    expect(opener.opened.single, 'https://www.linkedin.com/in/sample-kabir');

    await _tap(tester, find.text('Don’t show me this member'));
    expect(find.text('Show me this member again'), findsOneWidget);
  });

  testWidgets('a member who left', (WidgetTester tester) async {
    await _pump(
      tester,
      FakeDiscoverRepository(latency: Duration.zero),
      at: ZaveRoutes.discoverMemberOf('gone'),
    );
    expect(
      find.text('This member is not in Discover any more.'),
      findsOneWidget,
    );
  });

  testWidgets('settings: notices, the link, and Leave asks first', (
    WidgetTester tester,
  ) async {
    final FakeDiscoverRepository repo = FakeDiscoverRepository(
      latency: Duration.zero,
      member: true,
    );
    await _pump(tester, repo, at: ZaveRoutes.discoverSettings);
    expect(find.text('Discover settings'), findsOneWidget);
    expect(
      find.text('Tell me when a member says they commented on my post'),
      findsOneWidget,
    );
    await _tap(tester, find.byType(LandingSwitch));
    expect(repo.notifyComments, isFalse);

    await _tap(tester, find.text('Leave Discover'));
    expect(find.text('Leave Discover?'), findsOneWidget);
    await _tap(tester, find.text('Stay'));
    expect(repo.member, isTrue);

    await _tap(tester, find.text('Leave Discover'));
    await _tap(tester, find.text('Leave'));
    expect(repo.writes.last, 'leave');
    expect(repo.member, isFalse);
  });
}

/// Records the notices marked read.
class _Notices implements NotificationRepository {
  final List<String> read = <String>[];

  @override
  Future<void> markRead(String id) async => read.add(id);

  @override
  Future<void> markAllRead() async {}

  @override
  Future<NotificationPage> fetchInbox({String? cursor, int limit = 20}) async =>
      const NotificationPage(notifications: []);

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  Stream<Never> get incoming => const Stream<Never>.empty();

  @override
  Future<void> registerDevice(
    String token, {
    String platform = '',
    String? appVersion,
  }) async {}

  @override
  Future<void> unregisterDevice(String token) async {}
}
