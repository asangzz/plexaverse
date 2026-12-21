import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../../core/ui/zave/zave_image_sheet.dart';
import '../../../persona/domain/reach_reading.dart';
import '../../application/post_library_controllers.dart';
import '../../domain/post_library_repository.dart';
import '../post_words.dart';
import '../widgets/post_card.dart';
import '../widgets/post_cards.dart';
import '../widgets/post_confirm_sheet.dart';
import '../widgets/post_kit.dart';
import '../widgets/schedule_sheet.dart';

/// **One post** (LandingPostsApprove; the web's /posts/[id]).
///
/// The board's order: the day and kind, the status chip, the title, where it
/// stands, what it was written from, the whole post, its image — and at the
/// bottom the one thing it waits for (Approve for its time, or the way back
/// once approved). The app's other actions stay, after the board's: publish
/// now, change the time, copy the text, view on LinkedIn, delete, and on a
/// published post its figures.
///
/// [postId] is the SERVER id (a cuid), never a local row id.
class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({required this.postId, super.key});

  final String postId;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  /// LinkedIn's own limit, and the web's `charLimit`.
  static const int _charLimit = 3000;

  /// The web warns at 90% of the limit.
  static const int _charWarnAt = 2700;

  final TextEditingController _title = TextEditingController();
  final TextEditingController _content = TextEditingController();
  bool _editing = false;
  bool _seeded = false;

  /// The "has passed" sheet opens by itself, once (the web's openedPassed).
  bool _openedPassed = false;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  void _seed(LibraryPost post) {
    if (_seeded) return;
    _title.text = post.title ?? '';
    _content.text = post.content;
    _seeded = true;
  }

  void _toast(String message) {
    if (mounted) showLandingToast(context, message);
  }

  PostDetailAction get _actions =>
      ref.read(postDetailActionProvider(widget.postId).notifier);

  void _back() {
    if (_editing) {
      setState(() {
        _seeded = false;
        _editing = false;
      });
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ZaveRoutes.posts);
    }
  }

  Future<void> _approve(LibraryPost post) async {
    // A post with no time ahead asks for one first: an OK with no time books
    // nothing (the web's approve).
    final DateTime? at = post.scheduledFor;
    if (at == null || postStateOf(post) != PostState.needs) {
      await _pickTime(post, _Sheet.pick);
      return;
    }
    final Object? problem = await _actions.approve();
    ref.invalidate(postCountsProvider);
    _toast(
      problem == null
          ? 'Approved. It goes out at ${whenPhrase(at)}.'
          : 'Your OK didn\u2019t go through, so nothing is scheduled. Your edits are kept.',
    );
  }

  /// Back to waiting for the user's OK — the web's "Take back my OK".
  Future<void> _takeBack(LibraryPost post) async {
    final Object? problem = await _actions.save(
      title: post.title,
      content: post.content,
      status: PostLibraryStatus.pendingApproval,
    );
    ref.invalidate(postCountsProvider);
    _toast(
      problem == null
          ? 'Your OK is taken back. It won\u2019t go out until you approve it again.'
          : 'Could not change that post.',
    );
  }

  /// Publish, then open the post on LinkedIn, as the web does. The publish is
  /// what succeeded; a failure to open never reads as a failure to publish.
  Future<void> _publish() async {
    final ({String? url, Object? error}) result = await _actions.publish();
    if (result.error != null) {
      _toast('Could not publish that post.');
      return;
    }
    ref.invalidate(postCountsProvider);
    final String? url = result.url;
    if (url == null || !mounted) {
      _toast('Published to LinkedIn.');
      return;
    }
    final String? problem = await openLinkOrCopy(ref, url);
    _toast(problem ?? 'Published to LinkedIn.');
  }

  Future<void> _save({required bool asDraft}) async {
    final Object? problem = await _actions.save(
      title: _title.text.trim().isEmpty ? null : _title.text.trim(),
      content: _content.text,
      status: asDraft ? PostLibraryStatus.draft : null,
    );
    if (problem != null) {
      _toast('Could not save that post.');
      return;
    }
    if (mounted) setState(() => _editing = false);
    _toast(asDraft ? 'Saved as a draft.' : 'Post updated.');
  }

  /// "Change image": the post opens in Write (`/create?postId=`), where the
  /// image is changed and the post saved — the web's link. Back here, the
  /// post is read again.
  Future<void> _changeImage(LibraryPost post) async {
    await context.push('${ZaveRoutes.create}?postId=${post.id}');
    if (!mounted) return;
    ref.invalidate(postDetailProvider(widget.postId));
    ref.invalidate(postLibraryProvider);
    ref.invalidate(postCountsProvider);
  }

  Future<void> _schedule(LibraryPost post) async {
    final ScheduleChoice? choice = await pickSchedule(
      context,
      initial: post.scheduledFor,
    );
    if (choice == null) return;
    final Object? problem = await _actions.setSchedule(
      choice.cleared ? null : choice.when,
    );
    if (problem != null) {
      _toast('Could not change the schedule.');
      return;
    }
    _toast(choice.cleared ? 'Schedule removed.' : 'Post rescheduled.');
  }

  Future<void> _delete() async {
    final bool published =
        ref.read(postDetailProvider(widget.postId)).value?.isPublished ?? false;
    final bool confirmed = await confirmDestructive(
      context,
      title: 'Delete this post?',
      message: published
          ? 'Delete this post from Plexaverse? It stays on LinkedIn. This cannot be undone.'
          : 'This cannot be undone.',
      confirmLabel: 'Delete this post',
    );
    if (!confirmed) return;
    final Object? problem = await _actions.delete();
    if (problem != null) {
      _toast('Couldn\u2019t delete this post. Try again.');
      return;
    }
    ref.invalidate(postCountsProvider);
    if (!mounted) return;
    _back();
  }

  Future<void> _openOnLinkedIn(LibraryPost post) async {
    final String? url = post.linkedinUrl;
    if (url == null) return;
    final String? message = await openLinkOrCopy(ref, url);
    if (message != null) _toast(message);
  }

  Future<void> _copyBody(LibraryPost post) async {
    await Clipboard.setData(ClipboardData(text: post.content));
    _toast('Post text copied.');
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LibraryPost> detail = ref.watch(
      postDetailProvider(widget.postId),
    );
    final bool busy =
        ref.watch(postDetailActionProvider(widget.postId)) != null;
    final LibraryPost? post = detail.value;
    if (post != null) _seed(post);
    // The time went by unapproved: the sheet opens by itself, once.
    if (post != null &&
        !_openedPassed &&
        !_editing &&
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
                _editing ? 'Edit post' : postKicker(post),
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
              label: _editing ? 'Stop editing' : 'Back to your posts',
              onPressed: _back,
            ),
            kicker,
          ],
        ),
      ),
      bottom: post == null || _editing ? null : _bottomBar(post, busy),
      body: post != null
          ? (_editing ? _editBody(post, busy) : _viewBody(post, busy))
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

  // ── View ────────────────────────────────────────────────────────────────

  Widget _viewBody(LibraryPost post, bool busy) {
    final String meta = postMetaLine(post);
    final List<String> paragraphs = post.content
        .split(RegExp(r'\n\s*\n'))
        .map((String p) => p.trim())
        .where((String p) => p.isNotEmpty)
        .toList(growable: false);
    final String? image = post.imageSrc;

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
              onOpen: () => setState(() => _editing = true),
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
          if (image != null && image.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                'Image',
                style: LandingType.mono(14, color: LandingColors.ink62),
              ),
            ),
            const SizedBox(height: 8),
            LandingPressable(
              semanticLabel: 'Show the whole image',
              onTap: () => showPosterSheet(
                context,
                imageUrl: (post.imageUrl?.isNotEmpty ?? false)
                    ? post.imageUrl!
                    : image,
                title: post.title,
              ),
              builder: (BuildContext context, bool pressed) => ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: PostImage(url: image),
                ),
              ),
            ),
            if (post.allImages.length > 1) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '${post.allImages.length} images.',
                style: LandingType.body(13, color: LandingColors.ink55),
              ),
            ],
            const SizedBox(height: 10),
            _ImageLine(
              published: post.isPublished,
              onChange: post.isPublished || busy
                  ? null
                  : () => _changeImage(post),
            ),
          ],
          if (post.review != null) ...<Widget>[
            const SizedBox(height: 16),
            _ReviewLine(review: post.review!),
          ],
          if (post.isPublished && post.metrics != null) ...<Widget>[
            const SizedBox(height: 16),
            _Figures(metrics: post.metrics!),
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (!post.isPublished)
                GhostButton(
                  label: 'Publish now',
                  busy: busy,
                  onPressed: busy ? null : _publish,
                ),
              if (!post.isPublished)
                GhostButton(
                  label: post.scheduledFor == null ? 'Schedule' : 'Change time',
                  onPressed: busy ? null : () => _schedule(post),
                ),
              GhostButton(
                label: 'Copy text',
                icon: LandingIcons.copy,
                onPressed: () => _copyBody(post),
              ),
              if (post.linkedinUrl != null)
                GhostButton(
                  label: 'View on LinkedIn',
                  icon: LandingIcons.external,
                  onPressed: () => _openOnLinkedIn(post),
                ),
              GhostButton(
                label: 'Delete this post',
                icon: postTrashGlyph,
                onPressed: busy ? null : _delete,
              ),
            ],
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
                        label: busy
                            ? 'Approving\u2026'
                            : timed
                            ? 'Approve for ${whenPhrase(at)}'
                            : 'Approve',
                        size: LandingButtonSize.lg,
                        busy: busy,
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

  /// "Edit": the post opens in Write (`/create?postId=`), as the web's link.
  Future<void> _openInWrite(LibraryPost post) => _changeImage(post);

  /// The web's TimeSheet: [_Sheet.passed] (Publish now first), [_Sheet.pick]
  /// (approve for a time) or [_Sheet.move] (an approved post's new time).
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
    final ScheduleChoice? choice = await pickSchedule(
      context,
      initial: kind == _Sheet.move && !unscheduled ? old : null,
      heading: copy.heading,
      description: copy.description,
      confirmLabel: kind == _Sheet.move
          ? 'Move it here'
          : 'Approve for this time',
      confirmLabelFor: kind == _Sheet.move
          ? (DateTime at) => moveToChoice(at)
          : (DateTime at) => approveForChoice(at),
      offerPublishNow: kind == _Sheet.passed,
      offerRemove: false,
    );
    if (choice == null || !mounted) return;
    if (choice.publishNow) {
      await _publish();
      return;
    }
    final DateTime? at = choice.when;
    if (at == null) return;
    // The post's own controller: it sends the write whether or not the
    // library list behind this page was ever loaded.
    final Object? problem = kind == _Sheet.move
        ? await _actions.setSchedule(at)
        : await _actions.approveAt(at);
    if (!mounted) return;
    ref.invalidate(postCountsProvider);
    _toast(
      problem == null
          ? '${kind == _Sheet.move ? 'Moved' : 'Approved'}. It goes out at ${whenPhrase(at)}.'
          : kind == _Sheet.move
          ? 'Could not change the schedule.'
          : 'Your OK didn\u2019t go through, so nothing is scheduled. Your edits are kept.',
    );
  }

  // ── Edit ────────────────────────────────────────────────────────────────

  Widget _editBody(LibraryPost post, bool busy) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: <Widget>[
        const PostHeading('Edit post', size: 30, height: 1.08, em: -0.04),
        const SizedBox(height: 16),
        LandingField(
          label: 'Title',
          controller: _title,
          placeholder: 'Post title (optional)',
          hint: 'Only you see this. LinkedIn shows the body.',
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _content,
          builder: (BuildContext context, TextEditingValue value, Widget? _) {
            final int length = value.text.characters.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LandingField(
                  label: 'Post',
                  controller: _content,
                  placeholder: 'Post content…',
                  multiline: true,
                  minLines: 8,
                  maxLength: _charLimit,
                  error: value.text.trim().isEmpty
                      ? 'A post needs some words.'
                      : null,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$length/$_charLimit',
                    style: LandingType.mono(
                      13,
                      color: length > _charWarnAt
                          ? LandingColors.xp
                          : LandingColors.ink55,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (post.allImages.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          if (post.imageSrc case final String src when src.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: PostImage(url: src),
              ),
            ),
          if (post.allImages.length > 1) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              '${post.allImages.length} images.',
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ],
          const SizedBox(height: 10),
          _ImageLine(
            published: post.isPublished,
            onChange: post.isPublished || busy
                ? null
                : () => _changeImage(post),
          ),
        ],
        const SizedBox(height: 20),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _content,
          builder: (BuildContext context, TextEditingValue value, Widget? _) {
            final bool empty = value.text.trim().isEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                PrimaryButton(
                  label: 'Save changes',
                  size: LandingButtonSize.lg,
                  expand: true,
                  busy: busy,
                  onPressed: empty ? null : () => _save(asDraft: false),
                ),
                const SizedBox(height: 10),
                GhostButton(
                  label: 'Save as draft',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: empty || busy ? null : () => _save(asDraft: true),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Cancel',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: busy
              ? null
              : () {
                  _seeded = false;
                  _seed(post);
                  setState(() => _editing = false);
                },
        ),
      ],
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
          : (ok: false, text: 'Could not save those numbers.'),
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

/// A published post's figures, on a glass panel: impressions and the
/// engaged rate, then reactions, comments and shares.
class _Figures extends StatelessWidget {
  const _Figures({required this.metrics});

  final PostMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final NumberFormat number = NumberFormat.decimalPattern();
    final int engaged = metrics.reactions + metrics.comments + metrics.shares;
    final String rate = metrics.impressions <= 0
        ? 'No reach recorded yet'
        : '${NumberFormat.decimalPercentPattern(decimalDigits: 1).format(engaged / metrics.impressions)} engaged';

    Widget cell(String label, int value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            number.format(value),
            style: LandingType.display(22, em: -0.03, height: 1.1),
          ),
          Text(label, style: LandingType.body(13, color: LandingColors.ink55)),
        ],
      ),
    );

    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'How it did',
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            number.format(metrics.impressions),
            style: LandingType.display(36, em: -0.045, height: 1.02),
          ),
          Text(
            '${metrics.impressions == 1 ? 'impression' : 'impressions'} · $rate',
            style: LandingType.body(13, color: LandingColors.ink62),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              cell('Reactions', metrics.reactions),
              cell('Comments', metrics.comments),
              cell('Shares', metrics.shares),
            ],
          ),
        ],
      ),
    );
  }
}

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
