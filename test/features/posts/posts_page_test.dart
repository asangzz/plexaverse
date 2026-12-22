import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/persona/data/persona_writes_repository.dart';
import 'package:plexaverse/features/posts/application/post_library_controllers.dart';
import 'package:plexaverse/features/posts/data/post_library_repositories.dart';
import 'package:plexaverse/features/posts/domain/post_library_repository.dart';
import 'package:plexaverse/features/posts/presentation/pages/post_detail_page.dart';
import 'package:plexaverse/features/posts/presentation/pages/posts_page.dart';
import 'package:plexaverse/features/posts/presentation/post_words.dart';
import 'package:plexaverse/features/settings/data/settings_repositories.dart';
import 'package:plexaverse/features/settings/domain/settings_entities.dart';

/// Your posts on the Landing kit, at the narrowest phone: the title, the
/// web's tabs with counts, tiles, the card tabs with their way out, the
/// empty words, the delete confirm and one post's page.
void main() {
  final DateTime now = DateTime.now();

  LibraryPost post(
    String id,
    PostLibraryStatus status, {
    String? title,
    DateTime? scheduledFor,
    PostFailure? failure,
    List<PostMaterial> writtenFrom = const <PostMaterial>[],
  }) => LibraryPost(
    id: id,
    content: 'First line.\n\nMiddle.\n\nLast line.',
    title: title,
    status: status,
    createdAt: now.subtract(const Duration(days: 1)),
    scheduledFor: scheduledFor,
    failure: failure,
    writtenFrom: writtenFrom,
  );

  Future<_Repo> pump(
    WidgetTester tester,
    _Repo repo, {
    Widget home = const PostsPage(),
    FakePersonaWritesRepository? writes,
    _Settings? settings,
  }) async {
    tester.view.physicalSize = const Size(375, 667) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          postLibraryRepositoryProvider.overrideWithValue(repo),
          envProvider.overrideWithValue(Env.mock),
          if (writes != null)
            personaWritesRepositoryProvider.overrideWithValue(writes),
          if (settings != null)
            settingsRepositoryProvider.overrideWithValue(settings),
        ],
        child: MaterialApp(home: home),
      ),
    );
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    return repo;
  }

  testWidgets('opens on Published with the title, tabs and tiles', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post('p1', PostLibraryStatus.published, title: '[poll] Ask me'),
        post(
          'a1',
          PostLibraryStatus.pendingApproval,
          title: 'Wait for me',
          scheduledFor: now.add(const Duration(days: 1)),
        ),
      ]),
    );

    expect(find.text('Your posts'), findsOneWidget);
    expect(find.text('Published'), findsWidgets);
    expect(find.text('Needs you · 1'), findsOneWidget);
    // The kicker: the library's exact figures (GET /posts/counts).
    expect(find.text('1 published · 0 scheduled'), findsOneWidget);
    expect(find.text('Ask me'), findsOneWidget);
    expect(find.text('Poll'), findsOneWidget);
    expect(find.text('Wait for me'), findsNothing);
  });

  testWidgets('Needs you draws a card with its own Approve', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'a1',
          PostLibraryStatus.pendingApproval,
          title: 'Wait for me',
          scheduledFor: now.add(const Duration(days: 1)),
        ),
      ]),
    );
    await tester.tap(find.text('Needs you · 1'));
    await tester.pumpAndSettle();

    expect(find.text('Wait for me'), findsOneWidget);
    expect(find.text('Needs your approval'), findsOneWidget);
    expect(find.text('Read the whole post'), findsOneWidget);

    await tester.tap(find.widgetWithText(PrimaryButton, 'Approve'));
    await tester.pump();
    expect(repo.updated, contains('a1'));
    // The web's words for it, exactly.
    expect(find.text('Post approved!'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('Didn’t go out: the reason and the way out', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'f1',
          PostLibraryStatus.failed,
          title: 'Stuck',
          failure: PostFailure(kind: 'refused', at: now),
          writtenFrom: const <PostMaterial>[
            PostMaterial(text: 'Shipped the billing rewrite', kind: 'project'),
          ],
        ),
      ]),
    );
    await tester.tap(find.textContaining('Didn\u2019t go out').first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'A post that didn\u2019t go out stays here with its reason until you fix it.',
      ),
      findsOneWidget,
    );
    expect(find.text('LinkedIn refused it.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Pick a time'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Written from'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.text('Written from'), findsOneWidget);
    expect(find.text('Shipped the billing rewrite'), findsOneWidget);
  });

  testWidgets('a failed card’s time sheet says in itself why the OK failed', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'f1',
          PostLibraryStatus.failed,
          title: 'Stuck',
          failure: PostFailure(kind: 'refused', at: now),
        ),
      ])..failUpdate = true,
    );
    await tester.tap(find.textContaining('Didn\u2019t go out').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(GhostButton, 'Pick a time'));
    await tester.pumpAndSettle();
    final List<DateTime> choices = timeChoices();
    await tester.tap(find.text(approveForChoice(choices.first)));
    await tester.pumpAndSettle();

    // The sheet stays open with its own error line, as the web's does.
    expect(find.text(approveForChoice(choices.first)), findsOneWidget);
    expect(find.text('Could not change the schedule.'), findsOneWidget);
    expect(repo.updated, isEmpty);
  });

  testWidgets('an empty tab says so, and Drafts offers Write a post', (
    WidgetTester tester,
  ) async {
    await pump(tester, _Repo(const <LibraryPost>[]));
    expect(find.text('Nothing published yet.'), findsOneWidget);
    expect(find.text('Write a post'), findsOneWidget);

    await tester.ensureVisible(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('No posts yet'), findsOneWidget);
    expect(find.text('Plan your month in the Planner'), findsOneWidget);
  });

  testWidgets('a tile’s Delete asks first, and Not now keeps it', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(
      tester,
      _Repo(<LibraryPost>[
        post('d1', PostLibraryStatus.draft, title: 'Half done'),
      ]),
    );
    await tester.ensureVisible(find.text('Drafts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drafts'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Delete “Half done”'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this post?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(repo.deleted, isEmpty);
  });

  testWidgets('one post: the whole post and Approve for its time', (
    WidgetTester tester,
  ) async {
    final DateTime at = now.add(const Duration(days: 1));
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'a1',
          PostLibraryStatus.pendingApproval,
          title: 'Wait for me',
          scheduledFor: at,
        ),
      ]),
      home: const PostDetailPage(postId: 'a1'),
    );

    expect(find.text('Wait for me'), findsOneWidget);
    expect(find.text('The whole post'), findsOneWidget);
    expect(find.text('Middle.'), findsOneWidget);
    expect(find.text('Approve for ${whenPhrase(at)}'), findsOneWidget);
    expect(
      find.text('It won\u2019t go out until you approve.'),
      findsOneWidget,
    );
  });

  testWidgets('the meta line says what the post waits for', (
    WidgetTester tester,
  ) async {
    final DateTime at = now.add(const Duration(days: 1));
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'a1',
          PostLibraryStatus.pendingApproval,
          title: 'Wait for me',
          scheduledFor: at,
        ).copyWith(aiWritten: true),
      ]),
      home: const PostDetailPage(postId: 'a1'),
    );
    expect(
      find.textContaining(
        'Planned for ${whenPhrase(at)}. It won\u2019t go out until you approve.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Written by Plexa on '), findsOneWidget);
  });

  testWidgets('a scheduled post: Change time and Take back my OK', (
    WidgetTester tester,
  ) async {
    final DateTime at = now.add(const Duration(days: 2));
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          's1',
          PostLibraryStatus.approved,
          title: 'Booked',
          scheduledFor: at,
        ),
      ]),
      home: const PostDetailPage(postId: 's1'),
    );
    expect(find.text('Take back my OK'), findsOneWidget);
    expect(find.text('Change time'), findsWidgets);
    expect(
      find.text('${goesOut(at)} You can change this until then.'),
      findsOneWidget,
    );
  });

  testWidgets('a post that is not there says so', (WidgetTester tester) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[]),
      home: const PostDetailPage(postId: 'gone'),
    );
    await tester.pumpAndSettle();
    expect(find.text('This post isn\u2019t here'), findsOneWidget);
    expect(find.text('Back to your posts'), findsWidgets);
  });

  testWidgets('one failed post: Try again reaches the server with no list '
      'loaded', (WidgetTester tester) async {
    final _Repo repo = await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'f1',
          PostLibraryStatus.failed,
          title: 'Stuck',
          failure: PostFailure(kind: 'refused', at: now),
        ),
      ]),
      home: const PostDetailPage(postId: 'f1'),
    );
    await tester.ensureVisible(find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.published, <String>['f1']);
    expect(find.text('Published to LinkedIn.'), findsOneWidget);
  });

  testWidgets('a held post on a planner day offers Fix with AI and Edit', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'h1',
          PostLibraryStatus.failed,
          title: 'Held',
          failure: PostFailure(
            kind: 'held',
            at: now,
            notes: const <String>['No hype words.'],
          ),
        ).copyWith(
          plannedSlot: const PostPlannedSlot(weekNumber: 3, dayIndex: 0),
          review: const PostReview(errors: <String>['No hype words.']),
        ),
      ]),
      home: const PostDetailPage(postId: 'h1'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fix with AI'), findsOneWidget);
    expect(find.text('Edit'), findsWidgets);
    await tester.dragUntilVisible(
      find.text('Review: one writing rule to fix'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.text('Review: one writing rule to fix'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('Reconnect and try again connects in place, then offers it', (
    WidgetTester tester,
  ) async {
    final _Settings settings = _Settings();
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'r1',
          PostLibraryStatus.failed,
          title: 'Expired',
          failure: PostFailure(kind: 'reconnect', at: now),
        ),
      ]),
      home: const PostDetailPage(postId: 'r1'),
      settings: settings,
    );
    await tester.pumpAndSettle();
    expect(find.text('Reconnect and try again'), findsOneWidget);
    expect(find.text('Publish now'), findsNothing);

    await tester.tap(find.text('Reconnect and try again'));
    await tester.pumpAndSettle();
    expect(settings.connects, 1);
    expect(find.text('Reconnect and try again'), findsNothing);
    // The post's own page says it in one line, as the web's does.
    expect(
      find.textContaining('LinkedIn is connected now, so it can go out.'),
      findsOneWidget,
    );
    expect(find.text('Publish now'), findsWidgets);
  });

  testWidgets('a held post the user rewrote can go out now', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'h2',
          PostLibraryStatus.failed,
          title: 'Rewritten',
          failure: PostFailure(kind: 'held', at: now),
        ).copyWith(contentEdited: true),
      ]),
      home: const PostDetailPage(postId: 'h2'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Fixed: it keeps the writing rules now. Pick a time for it.'),
      findsOneWidget,
    );
    expect(find.text('Fix with AI'), findsNothing);
    expect(find.text('Publish now'), findsWidgets);
  });

  testWidgets('a published post: the reach you saw, saved for the post', (
    WidgetTester tester,
  ) async {
    final FakePersonaWritesRepository writes = FakePersonaWritesRepository();
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post('p1', PostLibraryStatus.published, title: 'Out there').copyWith(
          review: const PostReview(ok: true),
          reach: const PostReach(impressions: 1240),
          reachMeasuredAt: now.subtract(const Duration(days: 2)),
        ),
      ]),
      home: const PostDetailPage(postId: 'p1'),
      writes: writes,
    );
    expect(find.text('Review: passes the writing rules'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Save the new numbers'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.text('The reach you saw'), findsOneWidget);
    expect(find.text('1,240'), findsOneWidget);

    await tester.enterText(find.widgetWithText(LandingField, 'Reactions'), 'x');
    await tester.tap(find.text('Save the new numbers'));
    await tester.pumpAndSettle();
    expect(find.text('Use whole numbers only, like 1,240.'), findsOneWidget);
    expect(writes.readings, isEmpty);

    await tester.enterText(
      find.widgetWithText(LandingField, 'Reactions'),
      '38',
    );
    await tester.tap(find.text('Save the new numbers'));
    await tester.pumpAndSettle();
    expect(writes.readings.single.postId, 'p1');
    expect(writes.readings.single.impressions, 1240);
    expect(writes.readings.single.reactions, 38);
    expect(writes.readings.single.comments, isNull);
  });

  group('writes are sent even when the library list is not loaded', () {
    ProviderContainer container(_Repo repo) {
      final ProviderContainer c = ProviderContainer(
        overrides: [postLibraryRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('the library: approveAt and publish', () async {
      final _Repo repo = _Repo(<LibraryPost>[
        post('a1', PostLibraryStatus.pendingApproval),
      ]);
      final ProviderContainer c = container(repo);
      final DateTime at = now.add(const Duration(days: 2));
      final PostLibrary library = c.read(postLibraryProvider.notifier);
      expect(c.read(postLibraryProvider).value, isNull);

      await library.approveAt('a1', at);
      await library.publish('a1');

      expect(repo.updated, <String>['a1']);
      expect(repo.times, <DateTime?>[at]);
      expect(repo.published, <String>['a1']);
    });

    test('one post: approveAt goes through its own controller', () async {
      final _Repo repo = _Repo(<LibraryPost>[
        post('a1', PostLibraryStatus.failed),
      ]);
      final ProviderContainer c = container(repo);
      final DateTime at = now.add(const Duration(days: 2));

      final Object? problem = await c
          .read(postDetailActionProvider('a1').notifier)
          .approveAt(at);

      expect(problem, isNull);
      expect(repo.updated, <String>['a1']);
      expect(repo.times, <DateTime?>[at]);
      expect(
        c.read(postDetailProvider('a1')).value?.status,
        PostLibraryStatus.approved,
      );
      expect(c.read(postDetailActionProvider('a1')), isNull);
    });
  });

  testWidgets('one post: only the web’s actions — no Copy text, no extra '
      'Publish now or Schedule', (WidgetTester tester) async {
    await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          'a1',
          PostLibraryStatus.pendingApproval,
          title: 'Wait for me',
          scheduledFor: now.add(const Duration(days: 1)),
        ),
      ]),
      home: const PostDetailPage(postId: 'a1'),
    );
    await tester.dragUntilVisible(
      find.text('Delete this post'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.text('Delete this post'), findsOneWidget);
    expect(find.text('Copy text'), findsNothing);
    expect(find.text('Publish now'), findsNothing);
    expect(find.text('Schedule'), findsNothing);
    expect(find.text('Change time'), findsNothing);
  });

  testWidgets('a failed OK says so on the page, with Try again', (
    WidgetTester tester,
  ) async {
    final DateTime at = now.add(const Duration(days: 1));
    final _Repo repo = _Repo(<LibraryPost>[
      post(
        'a1',
        PostLibraryStatus.pendingApproval,
        title: 'Wait for me',
        scheduledFor: at,
      ),
    ])..failUpdate = true;
    await pump(tester, repo, home: const PostDetailPage(postId: 'a1'));

    await tester.tap(find.text('Approve for ${whenPhrase(at)}'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Your OK didn\u2019t go through, so nothing is scheduled. Your edits are kept.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);

    repo.failUpdate = false;
    await tester.tap(find.widgetWithText(PrimaryButton, 'Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your OK didn\u2019t go through'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Approved. It goes out at ${whenPhrase(at)}.'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(
      find.text('Approved. It goes out at ${whenPhrase(at)}.'),
      findsOneWidget,
    );
  });

  testWidgets('Change time offers the web’s six times and says the move', (
    WidgetTester tester,
  ) async {
    final DateTime at = now.add(const Duration(days: 2));
    final _Repo repo = await pump(
      tester,
      _Repo(<LibraryPost>[
        post(
          's1',
          PostLibraryStatus.approved,
          title: 'Booked',
          scheduledFor: at,
        ),
      ]),
      home: const PostDetailPage(postId: 's1'),
    );
    await tester.tap(find.widgetWithText(GhostButton, 'Change time'));
    await tester.pumpAndSettle();

    expect(find.text('Change the time'), findsWidgets);
    final List<DateTime> choices = timeChoices();
    expect(choices, hasLength(6));
    for (final DateTime c in choices) {
      expect(find.widgetWithText(ChipToggle, choiceLabel(c)), findsOneWidget);
    }
    // The first is chosen, as the web's select opens on it.
    expect(find.text(moveToChoice(choices.first)), findsOneWidget);
    await tester.tap(find.text(choiceLabel(choices[2])));
    await tester.pumpAndSettle();
    await tester.tap(find.text(moveToChoice(choices[2])));
    await tester.pumpAndSettle();

    expect(repo.times.last, choices[2]);
    expect(find.text('Change the time'), findsNothing);
    await tester.dragUntilVisible(
      find.text('Moved. It goes out at ${whenPhrase(choices[2])}.'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
  });

  test('the times on offer are the web’s: 9, 13, 18 and 20 o’clock, at '
      'least 15 minutes ahead', () {
    final List<DateTime> from1250 = timeChoices(
      now: DateTime(2026, 12, 22, 12, 50),
    );
    expect(from1250, <DateTime>[
      DateTime(2026, 12, 22, 18),
      DateTime(2026, 12, 22, 20),
      DateTime(2026, 12, 23, 9),
      DateTime(2026, 12, 23, 13),
      DateTime(2026, 12, 23, 18),
      DateTime(2026, 12, 23, 20),
    ]);
    expect(
      timeChoices(now: DateTime(2026, 12, 22, 12, 40)).first,
      DateTime(2026, 12, 22, 13),
    );
    expect(
      choiceLabel(
        DateTime(2026, 12, 22, 13),
        now: DateTime(2026, 12, 22, 12, 40),
      ),
      'Today, 1:00 pm',
    );
  });

  test('tile words follow the web', () {
    final LibraryPost tagged = post(
      'x',
      PostLibraryStatus.draft,
      title: '[text-only] **Bold** idea',
    );
    expect(tileText(tagged).label, 'Text');
    expect(tileText(tagged).title, 'Bold idea');
    expect(
      failureWords(
        const PostFailure(kind: 'held', notes: <String>['No hype words.']),
      ).why,
      'It still breaks a writing rule: no hype words.',
    );
  });
}

class _Repo implements PostLibraryRepository {
  _Repo(this.posts);

  final List<LibraryPost> posts;
  final List<String> updated = <String>[];
  final List<String> deleted = <String>[];
  final List<String> published = <String>[];
  final List<DateTime?> times = <DateTime?>[];

  /// Every update fails, as a server that refuses it.
  bool failUpdate = false;

  @override
  Future<PostPage> fetchPage({
    String? status,
    String? cursor,
    int limit = kPostPageLimit,
  }) async => PostPage(
    posts: posts
        .where((LibraryPost p) => status == null || p.status.wire == status)
        .toList(),
  );

  @override
  Future<LibraryPost> fetchOne(String id) async => posts.firstWhere(
    (LibraryPost p) => p.id == id,
    orElse: () => throw const PostNotFound(),
  );

  @override
  Future<LibraryPost> create({
    required String content,
    String? title,
    DateTime? scheduledFor,
    PostLibraryStatus status = PostLibraryStatus.draft,
  }) => throw UnimplementedError();

  @override
  Future<LibraryPost> update(
    String id, {
    String? title,
    String? content,
    PostLibraryStatus? status,
    DateTime? scheduledFor,
    bool clearSchedule = false,
  }) async {
    if (failUpdate) throw StateError('refused');
    updated.add(id);
    times.add(scheduledFor);
    final LibraryPost p = posts.firstWhere((LibraryPost p) => p.id == id);
    return p.copyWith(status: status ?? p.status);
  }

  @override
  Future<String?> publish(String id) async {
    published.add(id);
    return null;
  }

  @override
  Future<void> delete(String id) async => deleted.add(id);
}

/// LinkedIn's account dead until the in-place reconnect runs.
class _Settings extends FakeSettingsRepository {
  int connects = 0;

  @override
  Future<List<LinkedinAccount>> fetchLinkedinAccounts() async =>
      <LinkedinAccount>[
        LinkedinAccount(
          id: 'li',
          profileName: 'Me',
          needsReconnect: connects == 0,
        ),
      ];

  @override
  Future<ConnectOutcome> connectLinkedin({required String type}) async {
    connects++;
    return const ConnectSucceeded();
  }
}
