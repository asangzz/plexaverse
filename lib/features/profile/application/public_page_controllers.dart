import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_repositories.dart';
import 'profile_controllers.dart';

part 'public_page_controllers.g.dart';

/// One public page as the app holds it: the page, the posts and articles
/// read so far (older pages appended below, the web's pager as a list), and
/// where the in-flight asks stand.
class PublicPageState {
  const PublicPageState({
    required this.page,
    this.posts = const <PagePost>[],
    this.postsPage = 1,
    this.postsHasMore = false,
    this.loadingPosts = false,
    this.postsFailed = false,
    this.articles = const <PageArticle>[],
    this.articlesPage = 1,
    this.articlesHasMore = false,
    this.loadingArticles = false,
    this.articlesFailed = false,
    this.followBusy = false,
    this.followError,
  });

  factory PublicPageState.of(PublicPage page) => PublicPageState(
    page: page,
    posts: page.posts.items,
    postsPage: page.posts.page,
    postsHasMore: page.posts.hasMore,
    articles: page.articles.items,
    articlesPage: page.articles.page,
    articlesHasMore: page.articles.hasMore,
  );

  final PublicPage page;
  final List<PagePost> posts;
  final int postsPage;
  final bool postsHasMore;
  final bool loadingPosts;
  final bool postsFailed;
  final List<PageArticle> articles;
  final int articlesPage;
  final bool articlesHasMore;
  final bool loadingArticles;
  final bool articlesFailed;
  final bool followBusy;

  /// Why the last follow or unfollow did not land, in the server's words.
  final String? followError;

  /// "Newsletter · 4 articles" — only when every article is on this one read.
  int? get articleCount =>
      articlesPage == 1 && !articlesHasMore ? articles.length : null;

  PublicPageState copyWith({
    PublicPage? page,
    List<PagePost>? posts,
    int? postsPage,
    bool? postsHasMore,
    bool? loadingPosts,
    bool? postsFailed,
    List<PageArticle>? articles,
    int? articlesPage,
    bool? articlesHasMore,
    bool? loadingArticles,
    bool? articlesFailed,
    bool? followBusy,
    String? Function()? followError,
  }) => PublicPageState(
    page: page ?? this.page,
    posts: posts ?? this.posts,
    postsPage: postsPage ?? this.postsPage,
    postsHasMore: postsHasMore ?? this.postsHasMore,
    loadingPosts: loadingPosts ?? this.loadingPosts,
    postsFailed: postsFailed ?? this.postsFailed,
    articles: articles ?? this.articles,
    articlesPage: articlesPage ?? this.articlesPage,
    articlesHasMore: articlesHasMore ?? this.articlesHasMore,
    loadingArticles: loadingArticles ?? this.loadingArticles,
    articlesFailed: articlesFailed ?? this.articlesFailed,
    followBusy: followBusy ?? this.followBusy,
    followError: followError == null ? this.followError : followError(),
  );
}

/// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
/// (the web's `/<handle>`). More posts and articles are read 1 page at a
/// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
/// replaces the page's.
@riverpod
class PublicPageController extends _$PublicPageController {
  @override
  Future<PublicPageState> build(String handle) async => PublicPageState.of(
    await ref.watch(profileRepositoryProvider).fetchFullPage(handle),
  );

  Future<void> morePosts() async {
    final PublicPageState? s = state.value;
    if (s == null || s.loadingPosts || !s.postsHasMore) return;
    state = AsyncData<PublicPageState>(
      s.copyWith(loadingPosts: true, postsFailed: false),
    );
    try {
      final PublicPage next = await ref
          .read(profileRepositoryProvider)
          .fetchFullPage(handle, postsPage: s.postsPage + 1);
      if (!ref.mounted) return;
      final PublicPageState now = state.value ?? s;
      state = AsyncData<PublicPageState>(
        now.copyWith(
          posts: <PagePost>[...now.posts, ...next.posts.items],
          postsPage: next.posts.page,
          postsHasMore: next.posts.hasMore,
          loadingPosts: false,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      state = AsyncData<PublicPageState>(
        (state.value ?? s).copyWith(loadingPosts: false, postsFailed: true),
      );
    }
  }

  Future<void> moreArticles() async {
    final PublicPageState? s = state.value;
    if (s == null || s.loadingArticles || !s.articlesHasMore) return;
    state = AsyncData<PublicPageState>(
      s.copyWith(loadingArticles: true, articlesFailed: false),
    );
    try {
      final PublicPage next = await ref
          .read(profileRepositoryProvider)
          .fetchFullPage(handle, articlesPage: s.articlesPage + 1);
      if (!ref.mounted) return;
      final PublicPageState now = state.value ?? s;
      state = AsyncData<PublicPageState>(
        now.copyWith(
          articles: <PageArticle>[...now.articles, ...next.articles.items],
          articlesPage: next.articles.page,
          articlesHasMore: next.articles.hasMore,
          loadingArticles: false,
        ),
      );
    } on Object {
      if (!ref.mounted) return;
      state = AsyncData<PublicPageState>(
        (state.value ?? s).copyWith(
          loadingArticles: false,
          articlesFailed: true,
        ),
      );
    }
  }

  /// Follow, or unfollow when already following. Never on one's own page.
  Future<void> toggleFollow() async {
    final PublicPageState? s = state.value;
    if (s == null || s.followBusy || s.page.isOwner) return;
    state = AsyncData<PublicPageState>(
      s.copyWith(followBusy: true, followError: () => null),
    );
    try {
      final FollowState f = s.page.viewerFollows
          ? await ref.read(profileRepositoryProvider).unfollow(handle)
          : await ref.read(profileRepositoryProvider).follow(handle);
      if (!ref.mounted) return;
      final PublicPageState now = state.value ?? s;
      state = AsyncData<PublicPageState>(
        now.copyWith(
          page: now.page.copyWith(
            viewerFollows: f.following,
            followers: f.followers,
          ),
          followBusy: false,
        ),
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = AsyncData<PublicPageState>(
        (state.value ?? s).copyWith(
          followBusy: false,
          followError: () => e is ProfileFailure
              ? e.message
              : 'That did not come through. Try again.',
        ),
      );
    }
  }
}

/// `GET /profile/<handle>/articles/<id>` — one newsletter article.
@riverpod
Future<PublicArticle> publicArticle(Ref ref, String handle, String id) =>
    ref.watch(profileRepositoryProvider).fetchArticle(handle, id);

/// Where an extras save stands. Null error while nothing went wrong.
class PageExtrasSave {
  const PageExtrasSave({this.busy = false, this.error});

  final bool busy;
  final String? error;
}

/// `GET /user/page-extras` — Edit my page's "Results and LinkedIn link".
@riverpod
Future<PageExtrasSettings> pageExtras(Ref ref) =>
    ref.watch(profileRepositoryProvider).fetchPageExtras();

/// `PUT /user/page-extras`: show them (a yes, written with what to show) or
/// take them off (erased). True once saved.
@riverpod
class PageExtrasActions extends _$PageExtrasActions {
  @override
  PageExtrasSave build() => const PageExtrasSave();

  Future<bool> save({
    required bool show,
    List<PageResult> results = const <PageResult>[],
    String? linkedinUrl,
  }) async {
    if (state.busy) return false;
    state = const PageExtrasSave(busy: true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .savePageExtras(
            show: show,
            results: results,
            linkedinUrl: linkedinUrl,
          );
      if (!ref.mounted) return false;
      state = const PageExtrasSave();
      ref.invalidate(pageExtrasProvider);
      ref.invalidate(publicProfileSettingsControllerProvider);
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = PageExtrasSave(
        error: e is ProfileFailure
            ? e.message
            : 'Could not save that. Try again.',
      );
      return false;
    }
  }
}
