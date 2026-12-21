import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/engagement/top_voice_categories.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/engagement_controllers.dart';
import '../../domain/engagement_repository.dart';

/// Today's curated posts — one at a time.
///
/// ## Why one and not a list
///
/// The job here is not browsing, it is doing: read this post, take this
/// comment, go and post it. A list of five invites skimming and leaves the
/// person deciding which to start with, five times over. One card removes that
/// decision and makes the progress obvious. The web section this ports makes
/// the same argument.
///
/// ## Why the post looks like a LinkedIn post
///
/// The user is about to land on the real thing. Showing it in the shape they
/// will see it in means they recognise it on arrival instead of scanning a
/// feed for a summary they half-remember.
///
/// The whole day arrives in one request and is generated once, so stepping
/// back and forth through the five costs nothing.
class TopVoicesSection extends ConsumerStatefulWidget {
  const TopVoicesSection({super.key});

  @override
  ConsumerState<TopVoicesSection> createState() => _TopVoicesSectionState();
}

class _TopVoicesSectionState extends ConsumerState<TopVoicesSection> {
  int _index = 0;

  /// Seeded once, at the first post still outstanding.
  ///
  /// After that the arrows are the user's. Re-deriving on every rebuild would
  /// yank the card out from under someone who stepped back to re-read one they
  /// had already done.
  bool _seeded = false;

  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<TopVoiceDay> day = ref.watch(topVoicesControllerProvider);

    return day.when(
      loading: () => const _CuratedSkeleton(),
      // Quiet, and deliberately not the blocking error the generated half
      // shows. This is one of two ways to make the day's ten; losing it should
      // cost the user this section, not the screen.
      error: (Object error, StackTrace _) => _CuratedUnavailable(
        failure: error,
        onRetry: () => ref.invalidate(topVoicesControllerProvider),
      ),
      data: (TopVoiceDay value) {
        if (value.isEmpty) {
          return _CuratedEmpty(hasCategories: value.hasCategories);
        }

        if (!_seeded) {
          _index = value.firstOutstanding;
          _seeded = true;
        }
        final int index = _index.clamp(0, value.posts.length - 1);
        final TopVoice post = value.posts[index];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _Header(done: value.actedCount, total: value.posts.length),
            const SizedBox(height: 16),
            _PostCard(post: post),
            const SizedBox(height: 16),
            if (post.hasComment) ...<Widget>[
              _DraftBlock(comment: post.comment!),
              const SizedBox(height: 16),
            ] else ...<Widget>[
              const _NoDraftNote(),
              const SizedBox(height: 16),
            ],
            _Actions(post: post, copied: _copied, onAct: () => _act(post)),
            const SizedBox(height: 16),
            _Pager(
              index: index,
              posts: value.posts,
              onPick: (int i) => setState(() {
                _index = i;
                _copied = false;
              }),
            ),
          ],
        );
      },
    );
  }

  /// Copy the draft, stamp the post, hand off to LinkedIn.
  ///
  /// Clipboard FIRST. The next thing the user does is paste, and a hand-off
  /// that failed to open must not also cost them the text they were about to
  /// paste — which is also why this uses [openLinkKeepingClipboard] rather
  /// than the copy-the-url fallback: that one would overwrite the comment with
  /// a link to the page they are already looking at.
  Future<void> _act(TopVoice post) async {
    if (post.hasComment) {
      await Clipboard.setData(ClipboardData(text: post.comment!));
      if (mounted) setState(() => _copied = true);
    }

    // Stamped on open, not on return. Opening the post to comment is the last
    // thing this app can observe before the user leaves for LinkedIn, and it
    // is what `TopVoiceShown.actedAt` is documented to mean.
    await ref
        .read(topVoicesControllerProvider.notifier)
        .markActed(post.shownId);

    if (post.postUrl.isNotEmpty) {
      await openLinkKeepingClipboard(ref, post.postUrl);
    }

    // Step forward to the next one still outstanding, so the user comes back
    // from LinkedIn to the next piece of work rather than to the one they
    // just finished.
    final TopVoiceDay? day = ref.read(topVoicesControllerProvider).value;
    if (day == null || !mounted) return;
    final int next = day.posts.indexWhere((TopVoice p) => !p.isActed);
    if (next != -1) setState(() => _index = next);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      const Expanded(child: LandingLabel('TODAY’S TOP VOICES', size: 12)),
      LandingChip(
        label: '$done/$total',
        dot: done == total ? LandingColors.live : LandingColors.xp,
      ),
    ],
  );
}

/// The post, in the shape the user will meet it in.
class _PostCard extends StatelessWidget {
  const _PostCard({required this.post});

  final TopVoice post;

  @override
  Widget build(BuildContext context) {
    final String age = post.age();

    return LandingPanel(
      tone: PanelTone.glass,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                height: 40,
                width: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: LandingColors.glass,
                  border: Border.all(color: LandingColors.glassLine),
                ),
                child: Text(
                  post.initials,
                  style: LandingType.body(14, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      post.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(15, weight: FontWeight.w600),
                    ),
                    Text(
                      <String>[
                        if (post.authorHandle.isNotEmpty) post.authorHandle,
                        if (age.isNotEmpty) age,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
              // Only the dot here: the category is a long label and belongs
              // under the post.
              if (post.isActed)
                Semantics(
                  label: 'Done',
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: LandingColors.live,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(post.postContent, style: LandingType.body(15, height: 1.6)),
          if (post.category.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              'Picked for ${topVoiceCategoryLabel(post.category)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ],
        ],
      ),
    );
  }
}

/// What Plexa wrote for this post.
class _DraftBlock extends StatelessWidget {
  const _DraftBlock({required this.comment});

  final String comment;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const LandingLabel('YOUR COMMENT', size: 12),
      const SizedBox(height: 8),
      LandingPanel(
        tone: PanelTone.lavender,
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Text(
          comment,
          style: LandingType.body(15, color: LandingColors.lavenderInk),
        ),
      ),
    ],
  );
}

/// The batch wrote this row and the model gave nothing back for it.
///
/// The pick is still the user's for today — dropping it would hand them the
/// same post tomorrow and charge for it twice — so the card renders, says why
/// there is no draft, and still lets them go and write their own.
class _NoDraftNote extends StatelessWidget {
  const _NoDraftNote();

  @override
  Widget build(BuildContext context) => Text(
    'No draft came back for this one — it is still yours for today, so '
    'open it and write your own.',
    style: LandingType.body(13, color: LandingColors.ink55),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.post,
    required this.copied,
    required this.onAct,
  });

  final TopVoice post;
  final bool copied;
  final VoidCallback onAct;

  @override
  Widget build(BuildContext context) => PrimaryButton(
    // The label names BOTH halves of what the tap does, because the clipboard
    // write is invisible.
    label: post.hasComment
        ? (copied ? 'Copied — open the post' : 'Copy and open')
        : 'Open the post',
    icon: copied ? LandingIcons.check : LandingIcons.linkedin,
    expand: true,
    onPressed: onAct,
  );
}

/// Five dots and two arrows. Position, and what is left.
class _Pager extends StatelessWidget {
  const _Pager({
    required this.index,
    required this.posts,
    required this.onPick,
  });

  final int index;
  final List<TopVoice> posts;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      LandingIconButton(
        glyph: LandingIcons.chevronLeft,
        label: 'Previous post',
        onPressed: index > 0 ? () => onPick(index - 1) : null,
      ),
      Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < posts.length; i++)
              Semantics(
                button: true,
                selected: i == index,
                label:
                    'Post ${i + 1} of ${posts.length}'
                    '${posts[i].isActed ? ', done' : ''}',
                child: GestureDetector(
                  onTap: () => onPick(i),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    // The dot is 8pt; the tap target around it is not.
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 18,
                    ),
                    child: Container(
                      height: 8,
                      width: i == index ? 20 : 8,
                      decoration: BoxDecoration(
                        color: posts[i].isActed
                            ? LandingColors.live
                            : (i == index
                                  ? LandingColors.white
                                  : LandingColors.tickOff),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      LandingIconButton(
        glyph: LandingIcons.chevronRight,
        label: 'Next post',
        onPressed: index < posts.length - 1 ? () => onPick(index + 1) : null,
      ),
    ],
  );
}

/// Nothing picked today — and the two reasons need different answers.
class _CuratedEmpty extends StatelessWidget {
  const _CuratedEmpty({required this.hasCategories});

  /// False only when the user has never opened the subject picker.
  final bool hasCategories;

  @override
  Widget build(BuildContext context) => LandingPanel(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const LandingLabel('TODAY’S TOP VOICES', size: 12),
        const SizedBox(height: 8),
        Text(
          hasCategories
              // Not fixable from here, so it does not pretend to be. The
              // niche drafts below still make the day.
              ? 'Nothing new in your subjects today. The comments below still '
                    'count toward the day.'
              : 'Pick the subjects you work in and five curated posts land '
                    'here every morning, each with a comment already written.',
          style: LandingType.body(15, color: LandingColors.ink62),
        ),
        if (!hasCategories) ...<Widget>[
          const SizedBox(height: 16),
          GhostButton(
            label: 'Choose subjects',
            trailingIcon: LandingIcons.chevronRight,
            onPressed: () => context.push(ZaveRoutes.settings),
          ),
        ],
      ],
    ),
  );
}

class _CuratedUnavailable extends StatelessWidget {
  const _CuratedUnavailable({required this.failure, required this.onRetry});

  final Object failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final Object f = failure;
    // A plan refusal is not retryable, so it gets the server's sentence
    // (which, for a limit, says when it comes back) and no "Try again".
    final PlanRefusal? refusal = f is EngagementFailure ? f.refusal : null;
    final bool refused =
        f is EngagementFailure &&
        (f.kind == EngagementBlock.needsPlan ||
            f.kind == EngagementBlock.limitReached);

    return LandingPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingLabel('TODAY’S TOP VOICES', size: 12),
          const SizedBox(height: 8),
          Text(
            refused
                ? '${refusal?.displayMessage() ?? 'Today’s curated posts need a plan.'} '
                      'The comments below are already written and still count.'
                : 'Could not load today’s curated posts. The comments below '
                      'still count toward the day.',
            style: LandingType.body(15, color: LandingColors.ink62),
          ),
          if (!refused) ...<Widget>[
            const SizedBox(height: 16),
            GhostButton(
              label: 'Try again',
              icon: LandingIcons.retry,
              onPressed: onRetry,
            ),
          ],
          // A limit has no button: the sentence above says when it is back.
          if (refused && !(refusal?.isLimit ?? false)) ...<Widget>[
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'See plans',
              onPressed: () => context.push(ZaveRoutes.pricing),
            ),
          ],
        ],
      ),
    );
  }
}

class _CuratedSkeleton extends StatelessWidget {
  const _CuratedSkeleton();

  @override
  Widget build(BuildContext context) => const LandingSkeletonGroup(
    label: 'Loading today’s top voices',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingLabel('TODAY’S TOP VOICES', size: 12),
        SizedBox(height: 16),
        // Rows in the shape of the cards that are coming, not a spinner.
        LandingSkeleton(height: 56),
        SizedBox(height: 12),
        LandingSkeleton(height: 56),
        SizedBox(height: 12),
        LandingSkeleton(height: 56),
      ],
    ),
  );
}
