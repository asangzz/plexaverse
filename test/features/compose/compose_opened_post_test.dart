import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/compose/application/compose_controller.dart';
import 'package:plexaverse/features/compose/data/compose_repositories.dart';
import 'package:plexaverse/features/compose/domain/compose_context.dart';
import 'package:plexaverse/features/compose/domain/compose_models.dart';
import 'package:plexaverse/features/compose/domain/compose_repository.dart';
import 'package:plexaverse/features/compose/domain/linkedin_account.dart';
import 'package:plexaverse/features/compose/presentation/pages/compose_page.dart';
import 'package:plexaverse/features/preferences/domain/user_preferences.dart';

const String _pixel =
    'data:image/png;base64,'
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
    'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

class _Context extends ComposeContextController {
  @override
  Future<ComposeContextState> build() async => const ComposeContextState(
    preferences: UserPreferences(
      exists: true,
      brandType: 'personal',
      preferredTime: '09:00',
    ),
    accounts: <LinkedinAccount>[
      LinkedinAccount(id: 'a1', profileName: 'Riya Kapoor'),
    ],
  );
}

/// The fake, recording what a save sends.
class _Repo extends FakeComposeRepository {
  _Repo({
    this.image,
    this.content = 'We hired three people this quarter.',
    this.edited = false,
  });

  final String? image;
  final String content;
  final bool edited;
  final List<Map<String, Object?>> updates = <Map<String, Object?>>[];
  final List<String> created = <String>[];

  @override
  Future<ExistingPost> fetchPost(String id) async => ExistingPost(
    id: id,
    title: 'Hiring notes',
    content: content,
    imageUrl: image,
    aiWritten: true,
    contentEdited: edited,
  );

  @override
  Future<CreatedPost> updatePost(
    String id, {
    required String content,
    required String status,
    String? title,
    bool imageChanged = false,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
  }) async {
    updates.add(<String, Object?>{
      'id': id,
      'content': content,
      'status': status,
      'imageChanged': imageChanged,
      'imageUrl': imageUrl,
      'aiWritten': aiWritten,
    });
    return CreatedPost(id: id, status: status, imageUrl: imageUrl);
  }

  @override
  Future<CreatedPost> createPost({
    required String content,
    required String status,
    String? title,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
    bool aiEdited = false,
  }) async {
    created.add(content);
    return CreatedPost(id: 'new', status: status, imageUrl: imageUrl);
  }

  @override
  Future<String> applyTemplate({
    required String templateId,
    required String title,
    required String body,
    required String name,
    required String headline,
    String? logoData,
  }) async => _pixel;
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Repo repo, {
  String? postId,
  bool festive = false,
  void Function(ProviderContainer)? before,
}) async {
  tester.view.physicalSize = const Size(375, 5200) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Posts')),
        routes: <RouteBase>[
          GoRoute(
            path: 'create',
            builder: (_, _) =>
                ComposePage(postId: postId, fromFestive: festive),
          ),
        ],
      ),
    ],
    initialLocation: '/',
  );
  addTearDown(router.dispose);
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      envProvider.overrideWithValue(Env.mock),
      composeContextControllerProvider.overrideWith(_Context.new),
      composeRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  before?.call(container);
  router.push('/create');
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  return container;
}

void main() {
  testWidgets('a post opened from Posts is seeded and saved in place', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    await _pump(tester, repo, postId: 'p1');

    expect(find.text('Your post'), findsWidgets);
    expect(
      find.text('Your post from Posts. Nothing goes out until you approve it.'),
      findsOneWidget,
    );
    expect(find.text('What happened?'), findsNothing);
    expect(find.text('Your notes'), findsNothing);
    expect(find.text('We hired three people this quarter.'), findsWidgets);
    expect(find.text('AI draft'), findsOneWidget);

    await tester.tap(find.text('Save draft'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.created, isEmpty);
    expect(repo.updates, hasLength(1));
    expect(repo.updates.single['id'], 'p1');
    expect(repo.updates.single['status'], 'draft');
    // The image was not touched, so none is sent.
    expect(repo.updates.single['imageChanged'], isFalse);
    // Still Plexa's words: "Written by Plexa" is kept.
    expect(repo.updates.single['aiWritten'], isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Posts'), findsOneWidget);
  });

  testWidgets('Change image: a template fills the post and becomes the image', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo(image: _pixel);
    await _pump(tester, repo, postId: 'p1');

    expect(find.text('The image saved with the post'), findsOneWidget);
    await tester.tap(find.text('Change image'));
    await tester.pumpAndSettle();
    expect(find.text('Not counted'), findsOneWidget);
    await tester.tap(find.text('A template'));
    await tester.pump();
    await tester.tap(find.text('Use this image'));
    await tester.pumpAndSettle();
    // No thumbnail: the web prints the name in the frame and under it.
    expect(find.text('Sample template'), findsNWidgets(2));
    await tester.tap(find.text('Sample template').last);
    await tester.pumpAndSettle();

    expect(find.text('A template'), findsOneWidget);
    expect(find.text('The image saved with the post'), findsNothing);

    await tester.tap(find.text('Save draft'));
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.updates.single['imageChanged'], isTrue);
    // The inline template went to storage first.
    expect(repo.updates.single['imageUrl'], startsWith('https://'));
  });

  testWidgets('the festive hand-off opens a new post with its poster', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    await _pump(
      tester,
      repo,
      festive: true,
      before: (ProviderContainer c) => c
          .read(composeHandoffProvider.notifier)
          .hand(_pixel, title: 'Happy Diwali'),
    );
    expect(find.text('What happened?'), findsOneWidget);
    expect(find.text('A template'), findsOneWidget);
    expect(find.text('Happy Diwali'), findsWidgets);
  });

  testWidgets('an opened post Plexa wrote and the person edited keeps '
      '"Edited by you" and is sent as it was, untrimmed', (
    WidgetTester tester,
  ) async {
    const String text =
        'We hired three people this quarter and kept all of them.\n';
    final _Repo repo = _Repo(content: text, edited: true);
    await _pump(tester, repo, postId: 'p1');

    expect(find.text('AI draft'), findsNothing);
    expect(find.text('Edited by you'), findsOneWidget);
    await tester.tap(find.text('Save draft'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repo.updates.single['content'], text);
    expect(repo.updates.single['aiWritten'], isTrue);
  });
}
