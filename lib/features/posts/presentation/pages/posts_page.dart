import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/post_library_controllers.dart';
import '../../domain/library_post.dart';
import '../../domain/post_counts.dart';
import '../post_words.dart';
import '../widgets/post_card.dart';
import '../widgets/post_cards.dart';
import '../widgets/post_confirm_sheet.dart';
import '../widgets/post_kit.dart';

/// **Your posts** — the post library (LandingPosts, LandingPostsDidntGo,
/// LandingPostsStates1; the web's app/(dashboard)/posts/page.tsx).
///
/// The server's list of every post, whoever wrote it. The web's tabs in its
/// order, opening on Published; the card tabs (Needs you, Didn’t go out)
/// draw cards with their way out, the rest two columns of tiles dealt row by
/// row. Search covers the pages loaded, as on the web; Load more hides while
/// searching.
///
/// The kicker ("38 published · 2 scheduled") and the tab pills are the
/// library's exact figures from `GET /posts/counts`; neither is shown until
/// that read lands, and a failed read shows none.
class PostsPage extends ConsumerStatefulWidget {
  const PostsPage({super.key});

  @override
  ConsumerState<PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends ConsumerState<PostsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _searchOpen = false;

  /// When the list last loaded, for "These are as of 6:41 pm".
  DateTime? _asOf;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _q => _query.trim().toLowerCase();

  List<LibraryPost> _filter(List<LibraryPost> posts) {
    if (_q.isEmpty) return posts;
    return posts
        .where(
          (LibraryPost p) =>
              '${tileText(p).title} ${p.content}'.toLowerCase().contains(_q),
        )
        .toList(growable: false);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ZaveRoutes.contest);
    }
  }

  void _toast(String message) {
    if (mounted) showLandingToast(context, message);
  }

  Future<void> _approve(LibraryPost post) async {
    try {
      await ref.read(postLibraryProvider.notifier).approve(post.id);
      ref.invalidate(postCountsProvider);
      _toast('Post approved.');
    } on Object {
      _toast('Could not approve that post.');
    }
  }

  Future<void> _delete(LibraryPost post) async {
    final bool confirmed = await confirmDestructive(
      context,
      title: 'Delete this post?',
      message:
          'It is removed from your library and, if it was scheduled, it will '
          'not go out.',
      confirmLabel: 'Delete post',
    );
    if (!confirmed) return;
    try {
      await ref.read(postLibraryProvider.notifier).delete(post.id);
      ref.invalidate(postCountsProvider);
      _toast('Post deleted.');
    } on Object {
      _toast('Could not delete that post.');
    }
  }

  Future<void> _openLinkedIn(String url) async {
    final String? message = await openLinkOrCopy(ref, url);
    if (message != null) _toast(message);
  }

  void _open(LibraryPost post) => context.push(ZaveRoutes.post(post.id));

  Future<void> _refresh() async {
    ref.invalidate(postLibraryProvider);
    ref.invalidate(postCountsProvider);
    try {
      await ref.read(postLibraryProvider.future);
    } on Object {
      // The banner says so.
    }
  }

  @override
  Widget build(BuildContext context) {
    final PostLibraryFilter tab = ref.watch(postFilterProvider);
    final AsyncValue<PostLibraryState> library = ref.watch(postLibraryProvider);
    ref.listen<AsyncValue<PostLibraryState>>(postLibraryProvider, (_, next) {
      if (next.hasValue && !next.hasError && !next.isLoading) {
        _asOf = DateTime.now();
      }
    });
    if (library.hasValue && !library.hasError && _asOf == null) {
      _asOf = DateTime.now();
    }

    final PostCounts? counts = ref.watch(postCountsProvider).value;
    final NumberFormat number = NumberFormat.decimalPattern('en_IN');
    String tabLabel(PostLibraryFilter f) {
      final int? n = counts == null
          ? null
          : switch (f) {
              PostLibraryFilter.approval => counts.pendingApproval,
              PostLibraryFilter.failed => counts.failed,
              PostLibraryFilter.scheduled => counts.scheduled,
              _ => null,
            };
      return n != null && n > 0 ? '${f.label} · ${number.format(n)}' : f.label;
    }

    final String? kicker = counts == null
        ? null
        : '${number.format(counts.published)} published · '
              '${number.format(counts.scheduled)} scheduled';

    final List<LibraryPost> all = library.value?.posts ?? const <LibraryPost>[];
    final List<LibraryPost> shown = _filter(all);
    final bool firstLoad = library.isLoading && !library.hasValue;
    final bool noPostsAtAll =
        tab == PostLibraryFilter.all &&
        library.hasValue &&
        !library.hasError &&
        all.isEmpty &&
        _q.isEmpty;

    final List<Widget> children = <Widget>[
      // ── The title, and the live extras at its right.
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // The board's mono kicker; its line is held while the
                // figures load so the title does not jump.
                SizedBox(
                  height: 18,
                  child: kicker == null
                      ? const SizedBox.shrink()
                      : Text(
                          kicker,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LandingType.mono(
                            14,
                            color: LandingColors.ink50,
                          ),
                        ),
                ),
                const SizedBox(height: 6),
                const PostHeading('Your posts'),
              ],
            ),
          ),
          const SizedBox(width: 12),
          LandingIconButton(
            glyph: _searchOpen ? LandingIcons.close : LandingIcons.search,
            label: _searchOpen ? 'Close search' : 'Search posts',
            iconSize: 18,
            onPressed: () => setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) {
                _search.clear();
                _query = '';
              }
            }),
          ),
          const SizedBox(width: 8),
          LandingIconButton(
            glyph: LandingIcons.plus,
            label: 'New post',
            iconSize: 18,
            onPressed: () => context.push(ZaveRoutes.create),
          ),
        ],
      ),
      if (_searchOpen) ...<Widget>[
        const SizedBox(height: 16),
        LandingField(
          label: 'Search posts',
          hideLabel: true,
          controller: _search,
          placeholder: 'Search the posts loaded',
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (String v) => setState(() => _query = v),
        ),
      ],
      const SizedBox(height: 16),
      LandingPillTabs<PostLibraryFilter>(
        label: 'Posts by status',
        tabs: <LandingTab<PostLibraryFilter>>[
          for (final PostLibraryFilter f in PostLibraryFilter.values)
            LandingTab<PostLibraryFilter>(f, tabLabel(f)),
        ],
        selected: tab,
        onSelect: (PostLibraryFilter f) =>
            ref.read(postFilterProvider.notifier).select(f),
      ),
      const SizedBox(height: 16),
      if (tab == PostLibraryFilter.failed) ...<Widget>[
        const PostHeading(
          'Didn\u2019t go out',
          size: 26,
          height: 1.08,
          em: -0.04,
        ),
        const SizedBox(height: 4),
        Text(
          'A post that didn\u2019t go out stays here with its reason until you fix it.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
        const SizedBox(height: 16),
      ],
      if (library.hasError) ...<Widget>[
        PostBanner(
          text: library.hasValue && _asOf != null
              ? 'Couldn\u2019t load your latest posts. These are as of ${clock(_asOf)}.'
              : 'Couldn\u2019t load your posts.',
          action: GhostButton(
            label: 'Try again',
            busy: library.isLoading,
            onPressed: () => ref.invalidate(postLibraryProvider),
          ),
        ),
        const SizedBox(height: 16),
      ],
      if (firstLoad)
        _Loading(cards: tab.asCards)
      else if (library.hasError && !library.hasValue)
        const SizedBox.shrink()
      else if (noPostsAtAll)
        const _NoPostsYet()
      else if (shown.isEmpty)
        _Empty(
          text: _q.isNotEmpty
              ? 'No posts match \u201c${_query.trim()}\u201d.'
              : emptyWords[tab.name]!,
          showWrite: _q.isEmpty && tab != PostLibraryFilter.failed,
        )
      else if (tab.asCards)
        for (int i = 0; i < shown.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 16),
          if (tab == PostLibraryFilter.failed)
            FailedCard(post: shown[i], onOpen: () => _open(shown[i]))
          else
            NeedsCard(
              post: shown[i],
              busy: library.value!.isBusy(shown[i].id),
              onApprove: () => _approve(shown[i]),
              onOpen: () => _open(shown[i]),
            ),
          if (tab == PostLibraryFilter.failed) _WrittenFromOf(shown[i].id),
        ]
      else
        _Tiles(
          posts: shown,
          withStatus: tab == PostLibraryFilter.all,
          busy: library.value!.isBusy,
          onOpen: _open,
          onApprove: _approve,
          onDelete: _delete,
          onOpenLinkedIn: _openLinkedIn,
        ),
      if (_q.isEmpty &&
          (library.value?.hasMore ?? false) &&
          !firstLoad) ...<Widget>[
        const SizedBox(height: 16),
        Center(
          child: GhostButton(
            label: library.value!.loadingMore ? 'Loading…' : 'Load more',
            busy: library.value!.loadingMore,
            onPressed: library.value!.loadingMore
                ? null
                : () => ref.read(postLibraryProvider.notifier).loadMore(),
          ),
        ),
      ],
    ];

    return LandingScaffold(
      bottomSafe: true,
      header: LandingBackHeader(onBack: _back),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.black,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
          children: children,
        ),
      ),
    );
  }
}

/// "Written from" under a failed post's card, from the post's own read.
class _WrittenFromOf extends ConsumerWidget {
  const _WrittenFromOf(this.postId);

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<PostMaterial> items =
        ref.watch(postDetailProvider(postId)).value?.writtenFrom ??
        const <PostMaterial>[];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: WrittenFromPanel(items),
    );
  }
}

/// Two columns, dealt row by row: the top row is the newest.
class _Tiles extends StatelessWidget {
  const _Tiles({
    required this.posts,
    required this.withStatus,
    required this.busy,
    required this.onOpen,
    required this.onApprove,
    required this.onDelete,
    required this.onOpenLinkedIn,
  });

  final List<LibraryPost> posts;
  final bool withStatus;
  final bool Function(String id) busy;
  final void Function(LibraryPost) onOpen;
  final void Function(LibraryPost) onApprove;
  final void Function(LibraryPost) onDelete;
  final void Function(String url) onOpenLinkedIn;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (int c = 0; c < 2; c++) ...<Widget>[
        if (c > 0) const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = c; i < posts.length; i += 2) ...<Widget>[
                if (i >= 2) const SizedBox(height: 10),
                PostTile(
                  post: posts[i],
                  look: c * 2 + i ~/ 2,
                  withStatus: withStatus,
                  busy: busy(posts[i].id),
                  onOpen: () => onOpen(posts[i]),
                  onApprove: () => onApprove(posts[i]),
                  onDelete: () => onDelete(posts[i]),
                  onOpenLinkedIn: posts[i].linkedinUrl == null
                      ? null
                      : () => onOpenLinkedIn(posts[i].linkedinUrl!),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.cards});

  final bool cards;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading your posts…',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(
            'Loading your posts…',
            style: LandingType.mono(14, color: LandingColors.ink62),
          ),
        ),
        const SizedBox(height: 14),
        if (cards)
          const PostCardSkeletons()
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int c = 0; c < 2; c++) ...<Widget>[
                if (c > 0) const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int r = 0; r < 2; r++) ...<Widget>[
                        if (r > 0) const SizedBox(height: 10),
                        AspectRatio(
                          aspectRatio: tileCycle[(c * 2 + r) % 4].$2,
                          child: const LandingSkeleton(radius: 32),
                        ),
                        const SizedBox(height: 8),
                        const FractionallySizedBox(
                          widthFactor: 0.5,
                          alignment: Alignment.centerLeft,
                          child: LandingSkeleton(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text, required this.showWrite});

  final String text;
  final bool showWrite;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: LandingColors.hairline),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          text,
          style: LandingType.body(
            16,
            weight: FontWeight.w600,
            color: LandingColors.ink88,
          ),
        ),
        if (showWrite) ...<Widget>[
          const SizedBox(height: 12),
          GhostButton(
            label: 'Write a post',
            onPressed: () => context.push(ZaveRoutes.create),
          ),
        ],
      ],
    ),
  );
}

/// Plexa's "No posts yet" (LandingPostsStates1): the All tab is empty, so the
/// account has no posts at all.
class _NoPostsYet extends StatelessWidget {
  const _NoPostsYet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          const SizedBox(width: 104, child: PlexaArt(PlexaArt.shoutout)),
          const SizedBox(width: 16),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: PostHeading('No posts yet', size: 30, height: 1.04),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Text(
        'Posts Plexa writes for your planned days, and posts you write '
        'yourself, appear here with what each one needs from you.',
        style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
      ),
      const SizedBox(height: 14),
      PrimaryButton(
        label: 'Plan your month in the Planner',
        size: LandingButtonSize.lg,
        onPressed: () => context.push(ZaveRoutes.planner),
      ),
    ],
  );
}
