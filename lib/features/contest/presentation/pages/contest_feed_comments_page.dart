import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../discover/application/discover_controllers.dart';
import '../../../discover/application/discover_setup_controller.dart';
import '../../../discover/presentation/widgets/discover_setup_chat.dart';
import '../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../application/contest_controllers.dart';
import '../../application/feed_comments_controllers.dart';
import '../../domain/contest_repository.dart';
import '../widgets/feed/feed_comment_form.dart';
import '../widgets/feed/feed_halves.dart';
import '../widgets/feed/feed_panels.dart';
import '../widgets/feed/feed_words.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// **Post 5 valuable comments** — the web's `/contest/feed-comments`.
///
/// Every day: five comments on posts in the learner's own LinkedIn feed, the
/// link to each pasted here AS THEY GO — one at a time (owner, 11 Nov 2026).
/// Each pays its share of the day's total the moment it is sent.
///
/// ## What is trusted, and what is checked
///
/// LinkedIn tells us nothing back, so each link is paid on trust and an admin
/// audits the day after. A link that is not the learner's own comment, or a
/// comment that is not genuine, is revoked: the XP taken back and the
/// penalty deducted on top. The page says so plainly, with the real numbers,
/// BEFORE the send button.
///
/// ## The path first
///
/// The task's read is pure, so it goes out at once — but the form waits for
/// the path too: a locked level must not open sendable, then jump to "Not
/// open yet".
class ContestFeedCommentsPage extends ConsumerWidget {
  const ContestFeedCommentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(contestResumeRefreshProvider);
    final AsyncValue<FeedCommentsView> read = ref.watch(feedCommentsProvider);
    final TodayLock lock = ref.watch(
      todayLockProvider(PathNodeKind.feedComments),
    );
    final FeedCommentsView? view = read.value;

    if (read.hasError && !read.isLoading && view == null) {
      return LevelSheet(
        gap: 24,
        children: <Widget>[
          const LevelBack(),
          LevelLoadError(
            title: 'Could not load today’s task',
            message: contestMessage(read.error!),
            onRetry: () => ref.invalidate(feedCommentsProvider),
          ),
        ],
      );
    }
    if (view == null || lock.pending) return const _FeedSkeleton();

    final FeedCommentsNow now = effectiveFeed(
      view,
      ref.watch(
        feedCommentsActionsProvider.select((FeedCommentsSend s) => s.last),
      ),
    );
    final String? locked = lock.locked;
    final bool open = now.status == FeedCommentsStatus.open && locked == null;

    // A ten-comment day: five from Discover, the rest the learner's own
    // (owner, 15 Dec 2026). The setup chat comes first, once per device a
    // day, while Discover has room and the learner is not shown there.
    final FeedCommentsHalves? halves = view.halves;
    final bool ownFull =
        halves != null &&
        halves.own.cap > 0 &&
        now.links.length - halves.discover.sent >= halves.own.cap;
    final bool setupDue =
        open &&
        halves != null &&
        halves.discoverOpen &&
        !(ref.watch(discoverSetupAnsweredProvider).value ?? true) &&
        (ref.watch(discoverMembershipControllerProvider).value?.member ==
            false);

    final Widget body = switch (view.status) {
      FeedCommentsStatus.unavailable => Text(
        feedUnavailableLine(view.reason),
        style: LevelType.meta,
      ),
      _ when now.status == FeedCommentsStatus.done => FeedCommentsDone(
        view: view,
        links: now.links,
        linkPoints: now.linkPoints,
        paid: now.pointsApplied ?? 0,
      ),
      FeedCommentsStatus.revoked => FeedCommentsRevoked(view: view),
      _ when locked != null => LevelLocked(detail: locked),
      _ when setupDue => const DiscoverSetupChat(),
      _ when ownFull => FeedOwnHalfFull(cap: halves.own.cap),
      _ => FeedCommentForm(
        view: view,
        sent: now.links,
        linkPoints: now.linkPoints,
      ),
    };

    return LevelSheet(
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: halves != null ? 'Every day · 5 + 5' : kFeedEyebrow,
          title: 'Post ${view.perDay} valuable comments',
          points: view.status == FeedCommentsStatus.revoked ? 0 : view.points,
          lead: halves != null
              ? 'Five on members’ posts from Discover, where Plexa drafts each one, and five of your own anywhere on LinkedIn.'
              : 'Open your LinkedIn feed and leave ${view.perDay} comments that add something to the posts there. Paste the link to each one here as you go, one at a time.',
          beside: open
              ? const QuizPlexa(take: 'feed-comments', mood: QuizMood.inspect)
              : null,
        ),
        if (halves != null &&
            !setupDue &&
            view.status != FeedCommentsStatus.revoked &&
            view.status != FeedCommentsStatus.unavailable)
          FeedHalvesCard(halves: halves, pointsApplied: now.pointsApplied),
        if (open && !setupDue && halves != null)
          FeedDiscoverCard(halves: halves),
        if (open && !setupDue && !ownFull)
          Align(
            alignment: Alignment.centerLeft,
            child: GhostButton(
              label: 'Open your LinkedIn feed',
              trailingIcon: LandingIcons.external,
              onPressed: () => openLinkAndReport(context, ref, kFeedUrl),
            ),
          ),
        if (open && !setupDue && !ownFull)
          const WatchHow(guide: GuideId.commentLink),
        body,
        if (open && halves == null) const FeedDiscoverBox(),
        if (open) const ContestSkipLevel(kind: PathNodeKind.feedComments),
        // The form first, so the field is in reach; the why and the bar
        // for "valuable" follow it.
        if (open) ...const <Widget>[FeedWhyPanel(), FeedCountsPanel()],
      ],
    );
  }
}

/// The sheet's shape while the task and the path are read. The way back is
/// the real one. The web's `SheetSkeleton variant="feed"`.
class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();

  @override
  Widget build(BuildContext context) {
    return const LevelSheet(
      children: <Widget>[
        LevelBack(),
        LandingSkeletonGroup(
          label: 'Loading today’s task',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              LevelHeaderSkeleton(plexa: true),
              SizedBox(height: 32),
              LevelBodySkeleton(shape: LevelSkeletonShape.feed),
            ],
          ),
        ),
      ],
    );
  }
}
