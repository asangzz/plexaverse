import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../persona/domain/reach_reading.dart';
import '../../application/post_library_controllers.dart';
import '../../application/post_notice_controller.dart';
import '../../domain/post_library_repository.dart';
import '../post_words.dart';
import '../widgets/post_card.dart';
import '../widgets/post_cards.dart';
import '../widgets/post_confirm_sheet.dart';
import '../widgets/post_kit.dart';
import '../widgets/time_sheet.dart';

/// **One post** (LandingPostsApprove; the web's /posts/[id],
/// PostDetailClient.tsx).
///
/// The web's order: the day and kind, the status chip, the title, where it
/// stands, the state's own card (the "Didn’t go out" card, or "Your OK
/// didn’t go through" with Try again), what it was written from, the whole
/// post, its image, the review — then View on LinkedIn and Delete, the
/// outcome line, and at the bottom the one thing it waits for (Approve for
/// its time, or the way back once approved).
///
/// Every outcome is said on the page, as the web says it — never a toast.
/// Edit, and Change image, open the post in Write (`/create?postId=`).
///
/// [postId] is the SERVER id (a cuid), never a local row id.
class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({required this.postId, super.key});

  final String postId;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  /// The "has passed" sheet opens by itself, once (the web's openedPassed).
  bool _openedPassed = false;

  PostDetailAction get _actions =>
      ref.read(postDetailActionProvider(widget.postId).notifier);

  PostNoticeController get _notice =>
      ref.read(postNoticeProvider(widget.postId).notifier);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ZaveRoutes.posts);
    }
  }

  Future<void> _approve(LibraryPost post) async {
    _notice.clear();
    // A post with no time ahead asks for one first: an OK with no time books
    // nothing (the web's approve).
    final DateTime? at = post.scheduledFor;
    if (at == null || postStateOf(post) != PostState.needs) {
      await _pickTime(post, _Sheet.pick);
      return;
    }
    final Object? problem = await _actions.approve();
    if (!mounted) return;
    ref.invalidate(postCountsProvider);
    if (problem == null) {
      _notice.say('Approved. It goes out at ${whenPhrase(at)}.');
    } else {
      _notice.approveFailed();
    }
  }

  /// Back to waiting for the user's OK — the web's "Take back my OK".
  Future<void> _takeBack(LibraryPost post) async {
    _notice.clear();
    final Object? problem = await _actions.save(
      title: post.title,
      content: post.content,
      status: PostLibraryStatus.pendingApproval,
    );
    if (!mounted) return;
    ref.invalidate(postCountsProvider);
    if (problem == null) {
      _notice.say(
        'Your OK is taken back. It won\u2019t go out until you approve it again.',
      );
    } else {
      _notice.say(
        failureText(problem, 'Could not change that post.'),
        ok: false,
      );
    }
  }

  /// "Publish now" in the time-has-passed sheet: publish, then open the post
  /// on LinkedIn, as the web does. True when it went out (the sheet closes).
  Future<bool> _publish() async {
    final PostNoticeController notice = _notice;
    final ({String? url, Object? error}) result = await _actions.publish();
    final Object? error = result.error;
    if (error != null) {
      notice.sheetError(failureText(error, 'Could not publish that post.'));
      return false;
    }
    if (!mounted) return true;
    ref.invalidate(postCountsProvider);
    notice.say('Published to LinkedIn.');
    final String? url = result.url;
    if (url != null) {
      final String? problem = await openLinkOrCopy(ref, url);
      if (problem != null && mounted) notice.say(problem);
    }
    return true;
  }

  /// "Edit" and "Change image": the post opens in Write (`/create?postId=`),
  /// where it is changed and saved — the web's links. Back here, the post is
  /// read again.
  Future<void> _openInWrite(LibraryPost post) async {
    await context.push('${ZaveRoutes.create}?postId=${post.id}');
    if (!mounted) return;
    ref.invalidate(postDetailProvider(widget.postId));
    ref.invalidate(postLibraryProvider);
    ref.invalidate(postCountsProvider);
  }

  Future<void> _delete() async {
    final bool published =
        ref.read(postDetailProvider(widget.postId)).value?.isPublished ?? false;
    final bool confirmed = await confirmDestructive(
      context,
      title: 'Delete this post?',
      message: published
          ? 'Delete this post from Plexaverse? It stays on LinkedIn. This cannot be undone.'
          : 'Delete this post? This cannot be undone.',
      confirmLabel: 'Delete this post',
    );
    if (!confirmed || !mounted) return;
    final Object? problem = await _actions.delete();
    if (!mounted) return;
    if (problem != null) {
      _notice.say('Couldn\u2019t delete this post. Try again.', ok: false);
      return;
    }
    ref.invalidate(postCountsProvider);
    context.go(ZaveRoutes.posts);
  }

  Future<void> _openOnLinkedIn(LibraryPost post) async {
    final String? url = post.linkedinUrl;
    if (url == null) return;
    final String? message = await openLinkOrCopy(ref, url);
    if (message != null && mounted) _notice.say(message);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LibraryPost> detail = ref.watch(
      postDetailProvider(widget.postId),
    );
    final bool busy =
        ref.watch(postDetailActionProvider(widget.postId)) != null;
    final PostNotice notice = ref.watch(postNoticeProvider(widget.postId));
    final LibraryPost? post = detail.value;
    // The time went by unapproved: the sheet opens by itself, once.
    if (post != null &&
        !_openedPassed &&
        postStateOf(post) == PostState.passed) {
      _openedPassed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickTime(post, _Sheet.passed);
      });
    }

    final Widget kicker = post == null
        ? const SizedBox.shrink()
        : Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: PostKicker(
                postKicker(post),
                size: 14,
                color: LandingColors.ink62,
              ),
            ),
          );

    return LandingScaffold(
      bottomSafe: true,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Row(
          children: <Widget>[
            LandingIconButton(
              glyph: LandingIcons.back,
              label: 'Back to your posts',
              onPressed: _back,
            ),
            kicker,
          ],
        ),
      ),
      bottom: post == null ? null : _bottomBar(post, busy),
      body: post != null
          ? _viewBody(post, busy, notice)
          : detail.hasError && !detail.isLoading
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              children: detail.error is PostNotFound
                  ? <Widget>[
                      const PostHeading(
                        'This post isn\u2019t here',
                        size: 30,
                        height: 1.08,
                        em: -0.04,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'It was deleted, or it belongs to another account.',
                        style: LandingType.body(
                          14,
                          height: 1.6,
                          color: LandingColors.ink62,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PrimaryButton(
                          label: 'Back to your posts',
                          onPressed: () => context.go(ZaveRoutes.posts),
                        ),
                      ),
                    ]
                  : <Widget>[
                      PostBanner(
                        text: 'Couldn\u2019t load this post.',
                        action: GhostButton(
                          label: 'Try again',
                          onPressed: () =>
                              ref.invalidate(postDetailProvider(widget.postId)),
                        ),
                      ),
                    ],
            )
          : const _DetailSkeleton(),
    );
  }

  Widget _viewBody(LibraryPost post, bool busy, PostNotice notice) {
    final String meta = postMetaLine(post);
    final List<String> paragraphs = post.content
        .split(RegExp(r'\n\s*\n'))
        .map((String p) => p.trim())
        .where((String p) => p.isNotEmpty)
        .toList(growable: false);
    final List<String> images = post.allImages
        .where((String u) => u.isNotEmpty)
        .take(9)
        .toList(growable: false);
    final ({bool ok, String text})? said = notice.said;

    return RefreshIndicator(
      color: LandingColors.white,
      backgroundColor: LandingColors.black,
      onRefresh: () async {
        ref.invalidate(postDetailProvider(widget.postId));
        try {
          await ref.read(postDetailProvider(widget.postId).future);
        } on Object {
          // The page keeps what it had.
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        children: <Widget>[
          Align(alignment: Alignment.centerLeft, child: PostStateChip(post)),
          const SizedBox(height: 16),
          PostHeading(tileText(post).title, size: 30, height: 1.08, em: -0.04),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              meta,
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
          if (post.status == PostLibraryStatus.failed) ...<Widget>[
            const SizedBox(height: 16),
            FailedCard(
              post: post,
              head: false,
              readLink: false,
              onOpen: () {},
              onEdit: () => _openInWrite(post),
            ),
          ],
          if (notice.approveFailed) ...<Widget>[
            const SizedBox(height: 16),
            LandingPanel(
              tone: PanelTone.ink,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Your OK didn\u2019t go through, so nothing is scheduled. Your edits are kept.',
                      style: LandingType.body(
                        14,
                        height: 1.6,
                        color: LandingColors.ink88,
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Try again',
                      size: LandingButtonSize.lg,
                      busy: busy,
                      expand: true,
                      onPressed: busy ? null : () => _approve(post),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (post.writtenFrom.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            WrittenFromPanel(post.writtenFrom),
          ],
          const SizedBox(height: 16),
          LandingPanel(
            tone: PanelTone.night,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    'The whole post',
                    style: LandingType.mono(14, color: LandingColors.ink62),
                  ),
                ),
                for (int i = 0; i < paragraphs.length; i++) ...<Widget>[
                  const SizedBox(height: 12),
                  SelectableText(
                    paragraphs[i],
                    style: LandingType.body(
                      15,
                      height: 1.7,
                      color: i == 0 || i == paragraphs.length - 1
                          ? LandingColors.white
                          : LandingColors.ink88,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (images.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                images.length > 1 ? 'Images' : 'Image',
                style: LandingType.mono(14, color: LandingColors.ink62),
              ),
            ),
            const SizedBox(height: 10),
            _Images(urls: images),
            const SizedBox(height: 10),
            _ImageLine(
              published: post.isPublished,
              onChange: post.isPublished || busy
                  ? null
                  : () => _openInWrite(post),
            ),
          ],
          if (post.review != null) ...<Widget>[
            const SizedBox(height: 16),
            _ReviewLine(review: post.review!),
          ],
          if (post.isPublished) ...<Widget>[
            const SizedBox(height: 16),
            // Keyed on the stored figures so a save (or a refresh) reseeds
            // the fields from the server's row.
            _ReachForm(
              key: ValueKey<String>(
                '${post.reachMeasuredAt}|${post.reach?.impressions}|'
                '${post.reach?.reactions}|${post.reach?.comments}',
              ),
              post: post,
            ),
          ],
          const SizedBox(height: 16),
          // After the board's elements, as on the web: View on LinkedIn and
          // Delete.
          Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (post.linkedinUrl != null)
                PostTextLink(
                  label: 'View on LinkedIn',
                  onTap: () => _openOnLinkedIn(post),
                ),
              QuietButton(
                label: 'Delete this post',
                onPressed: busy ? null : _delete,
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: said == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      said.text,
                      style: LandingType.body(
                        14,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: said.ok
                            ? LandingColors.ink88
                            : LandingColors.error,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// The board's bottom bar — the web post page's: Edit and the one thing
  /// the post waits for, by its state.
  Widget? _bottomBar(LibraryPost post, bool busy) {
    final PostState state = postStateOf(post);
    final DateTime? at = post.scheduledFor;
    final bool approving =
        ref.watch(postDetailActionProvider(widget.postId)) ==
        PostDetailOp.approve;
    final TextStyle line = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink62,
    );
    final List<Widget> rows;
    switch (state) {
      case PostState.needs:
      case PostState.passed:
      case PostState.rejected:
        final bool timed = at != null && state == PostState.needs;
        rows = <Widget>[
          Row(
            children: <Widget>[
              GhostButton(
                label: 'Edit',
                size: LandingButtonSize.lg,
                onPressed: busy ? null : () => _openInWrite(post),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: state == PostState.passed
                    ? PrimaryButton(
                        label: 'Choose when it goes out',
                        size: LandingButtonSize.lg,
                        expand: true,
                        onPressed: busy
                            ? null
                            : () => _pickTime(post, _Sheet.passed),
                      )
                    : PrimaryButton(
                        label: approving
                            ? 'Approving\u2026'
                            : timed
                            ? 'Approve for ${whenPhrase(at)}'
                            : 'Approve',
                        size: LandingButtonSize.lg,
                        busy: approving,
                        expand: true,
                        onPressed: busy ? null : () => _approve(post),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'It won\u2019t go out until you approve.',
              style: LandingType.body(
                13,
                height: 1.6,
                color: LandingColors.ink55,
              ),
            ),
          ),
        ];
      case PostState.unscheduled:
        rows = <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Approved, but it has no time${at != null ? ' still ahead' : ''}, so it won\u2019t go out.',
              style: line,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: 'Pick a time',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: busy ? null : () => _pickTime(post, _Sheet.move),
                ),
              ),
              const SizedBox(width: 12),
              QuietButton(
                label: 'Take back my OK',
                onPressed: busy ? null : () => _takeBack(post),
              ),
            ],
          ),
        ];
      case PostState.scheduled:
      case PostState.going:
        rows = <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              state == PostState.scheduled
                  ? '${goesOut(at!)} You can change this until then.'
                  : 'It goes out shortly. You can still take your OK back.',
              style: line,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (state == PostState.scheduled)
                GhostButton(
                  label: 'Change time',
                  onPressed: busy ? null : () => _pickTime(post, _Sheet.move),
                ),
              QuietButton(
                label: 'Take back my OK',
                onPressed: busy ? null : () => _takeBack(post),
              ),
            ],
          ),
        ];
      case PostState.published:
      case PostState.failed:
        return null;
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: LandingColors.black,
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }

  /// The web's TimeSheet: [_Sheet.passed] (Publish now first), [_Sheet.pick]
  /// (approve for a time) or [_Sheet.move] (an approved post's new time).
  /// It stays open while the write runs and says in itself why one failed.
  Future<void> _pickTime(LibraryPost post, _Sheet kind) async {
    final DateTime? old = post.scheduledFor;
    final bool unscheduled = postStateOf(post) == PostState.unscheduled;
    final ({String heading, String description}) copy = switch (kind) {
      _Sheet.passed => (
        heading: old != null
            ? '${whenPhrase(old)} has passed'
            : 'Its time has passed',
        description:
            '${weekdayLong(old).isEmpty ? 'This' : weekdayLong(old)}\u2019s post wasn\u2019t approved in time. When should it go out?',
      ),
      _Sheet.move when unscheduled => (
        heading: 'Pick a time',
        description:
            'It\u2019s approved but has no time ahead, so it won\u2019t go out. When should it go out?',
      ),
      _Sheet.move => (
        heading: 'Change the time',
        description: 'It goes out at ${whenPhrase(old)}. Pick another time.',
      ),
      _Sheet.pick => (
        heading: 'When should it go out?',
        description: 'Pick a time. It goes out then, on its own.',
      ),
    };
    final PostNoticeController notice = _notice;
    final PostDetailAction actions = _actions;
    notice.sheetError(null);
    await showTimeSheet(
      context,
      postId: widget.postId,
      heading: copy.heading,
      description: copy.description,
      verb: kind == _Sheet.move ? TimePickVerb.move : TimePickVerb.approve,
      onPublishNow: kind == _Sheet.passed ? _publish : null,
      onPick: (DateTime at) async {
        // The post's own controller: it sends the write whether or not the
        // library list behind this page was ever loaded.
        final Object? problem = kind == _Sheet.move
            ? await actions.setSchedule(at)
            : await actions.approveAt(at);
        if (problem != null) {
          notice.sheetError(
            failureText(
              problem,
              kind == _Sheet.move
                  ? 'Could not change the time.'
                  : 'Your OK didn\u2019t go through, so nothing is scheduled.',
            ),
          );
          return false;
        }
        if (mounted) ref.invalidate(postCountsProvider);
        notice.say(
          '${kind == _Sheet.move ? 'Moved' : 'Approved'}. It goes out at ${whenPhrase(at)}.',
        );
        return true;
      },
    );
  }
}

/// The post's images, never cropped (the web's PostImage): the user approves
/// exactly what goes out. One image takes its own shape once loaded (4:5
/// held until then); a set in squares, two to a row, each contained on black.
class _Images extends StatelessWidget {
  const _Images({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    Widget frame(String url, double ratio) => ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: ColoredBox(
        color: LandingColors.black,
        child: AspectRatio(
          aspectRatio: ratio,
          child: PostImage(url: url, fit: BoxFit.contain),
        ),
      ),
    );
    if (urls.length == 1) {
      return Semantics(
        label: 'The post\u2019s image',
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: ColoredBox(
            color: LandingColors.black,
            child: PostImage(
              url: urls.single,
              fit: BoxFit.contain,
              placeholderAspectRatio: 4 / 5,
            ),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double w = (c.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (int i = 0; i < urls.length; i++)
              Semantics(
                label: 'Image ${i + 1} of ${urls.length}',
                image: true,
                child: SizedBox(width: w, child: frame(urls[i], 1)),
              ),
          ],
        );
      },
    );
  }
}

/// "It goes out with this image" and, while the post can still change,
/// "Change image" (the web's PostImage).
class _ImageLine extends StatelessWidget {
  const _ImageLine({required this.published, required this.onChange});

  final bool published;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        Text(
          published
              ? 'It went out with this image'
              : 'It goes out with this image',
          style: LandingType.body(14, height: 1.5, color: LandingColors.ink88),
        ),
        if (!published) GhostButton(label: 'Change image', onPressed: onChange),
      ],
    );
  }
}

/// The stored review's line (the web's `ReviewLine`): a dot and whether the
/// post keeps the writing rules, then up to three it breaks.
class _ReviewLine extends StatelessWidget {
  const _ReviewLine({required this.review});

  final PostReview review;

  @override
  Widget build(BuildContext context) {
    final List<String> errors = review.errors;
    final String line = review.ok
        ? 'Review: passes the writing rules'
        : 'Review: ${errors.length == 1 ? 'one writing rule' : '${errors.isEmpty ? 'some' : errors.length} writing rules'} to fix';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: review.ok ? LandingColors.live : LandingColors.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                line,
                style: LandingType.body(
                  14,
                  height: 1.5,
                  color: LandingColors.ink88,
                ),
              ),
            ),
          ],
        ),
        if (!review.ok)
          for (final String e in errors.take(3))
            Padding(
              padding: const EdgeInsets.only(left: 18, top: 4),
              child: Text(
                '\u2022  $e',
                style: LandingType.body(
                  13,
                  height: 1.6,
                  color: LandingColors.ink62,
                ),
              ),
            ),
      ],
    );
  }
}

/// "The reach you saw" (LandingPostsStates2): LinkedIn gives apps none of a
/// personal post's figures, so the user types what the post shows. A column
/// nobody reported stays empty — never a 0 they didn't type.
class _ReachForm extends ConsumerStatefulWidget {
  const _ReachForm({required this.post, super.key});

  final LibraryPost post;

  @override
  ConsumerState<_ReachForm> createState() => _ReachFormState();
}

class _ReachFormState extends ConsumerState<_ReachForm> {
  static final NumberFormat _number = NumberFormat.decimalPattern('en_IN');

  late final TextEditingController _impressions = _seed(
    widget.post.reach?.impressions,
  );
  late final TextEditingController _reactions = _seed(
    widget.post.reach?.reactions,
  );
  late final TextEditingController _comments = _seed(
    widget.post.reach?.comments,
  );
  ({bool ok, String text})? _said;

  static TextEditingController _seed(int? n) =>
      TextEditingController(text: n == null ? '' : _number.format(n));

  @override
  void dispose() {
    _impressions.dispose();
    _reactions.dispose();
    _comments.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final int? impressions = parseCount(_impressions.text);
    final int? reactions = parseCount(_reactions.text);
    final int? comments = parseCount(_comments.text);
    final List<int?> all = <int?>[impressions, reactions, comments];
    if (all.contains(invalidCount)) {
      setState(
        () => _said = (ok: false, text: 'Use whole numbers only, like 1,240.'),
      );
      return;
    }
    if (all.every((int? n) => n == null)) {
      setState(() => _said = (ok: false, text: 'Type at least one number.'));
      return;
    }
    setState(() => _said = null);
    final Object? problem = await ref
        .read(postDetailActionProvider(widget.post.id).notifier)
        .saveReach(
          ReachReadingInput(
            postId: widget.post.id,
            impressions: impressions,
            reactions: reactions,
            comments: comments,
            // Reposts are kept as typed before: the save replaces the row.
            reposts: widget.post.reach?.reposts,
          ),
        );
    if (!mounted) return;
    setState(
      () => _said = problem == null
          ? (ok: true, text: 'Saved.')
          : (
              ok: false,
              text: failureText(problem, 'Could not save those numbers.'),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? measured = widget.post.reachMeasuredAt;
    final bool saving =
        ref.watch(postDetailActionProvider(widget.post.id)) ==
        PostDetailOp.reach;

    Widget field(String label, TextEditingController c) => Expanded(
      child: LandingField(
        label: label,
        controller: c,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
      ),
    );

    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'The reach you saw',
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            measured != null
                ? 'LinkedIn doesn\u2019t share these with apps, so these are the numbers you typed on ${shortDay(measured)}. Change any of them to what the post shows now.'
                : 'LinkedIn doesn\u2019t share these with apps. Type what the post shows now.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              field('Impressions', _impressions),
              const SizedBox(width: 8),
              field('Reactions', _reactions),
              const SizedBox(width: 8),
              field('Comments', _comments),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: saving
                ? 'Saving…'
                : (measured != null
                      ? 'Save the new numbers'
                      : 'Save the numbers'),
            busy: saving,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: saving ? null : _submit,
          ),
          Semantics(
            liveRegion: true,
            child: _said == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _said!.text,
                      style: LandingType.body(
                        13,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: _said!.ok
                            ? LandingColors.ink88
                            : LandingColors.error,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The page while the post is read (the web's DetailSkeleton).
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading the post',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      children: const <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: LandingSkeleton(width: 150, height: 30),
        ),
        SizedBox(height: 16),
        LandingSkeleton(height: 30),
        SizedBox(height: 8),
        FractionallySizedBox(
          widthFactor: 0.6,
          alignment: Alignment.centerLeft,
          child: LandingSkeleton(height: 30),
        ),
        SizedBox(height: 20),
        LandingSkeleton(height: 280, radius: 32),
      ],
    ),
  );
}

enum _Sheet { passed, pick, move }
