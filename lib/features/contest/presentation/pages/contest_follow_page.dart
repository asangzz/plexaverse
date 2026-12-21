import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/contest_controllers.dart';
import '../../application/follow_winners_controllers.dart';
import '../../domain/contest_repository.dart';
import '../../domain/levels_words.dart';
import '../../domain/linkedin_profile_url.dart';
import '../widgets/featured/person_tile.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// `/contest/follow` — "Follow last round's top learners" (owner, 24 Nov
/// 2026). The web's `FollowWinners` (`/levels/follow`).
///
/// ## Two steps per top learner
///
///   1. Follow on LinkedIn — opens their public LinkedIn profile in the
///      learner's own LinkedIn app or browser, and the TAP is recorded.
///      LinkedIn tells no app who follows whom, so this step is the
///      learner's word, and the line under it says so. Nothing is fetched
///      from LinkedIn and nothing is done there for them.
///   2. Follow on Plexaverse — a real follow of their public profile, and
///      the level re-checks it against the follow itself.
///
/// Both done → the level's XP for that top learner, once this round.
///
/// ## Outside the order
///
/// This level never waits for another and never holds one back, so the page
/// has no lock and no Skip.
class ContestFollowPage extends ConsumerWidget {
  const ContestFollowPage({super.key});

  static const Map<FollowWinnersReason, String> _unavailable =
      <FollowWinnersReason, String>{
        FollowWinnersReason.notRunning:
            'No round of levels is running right now. The next one starts '
            'soon.',
        FollowWinnersReason.notJoined:
            'Open your levels page first: today’s levels open there.',
        FollowWinnersReason.noWinners:
            'There is nobody to follow in this level right now.',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An approval or a payment elsewhere reaches this screen on resume too.
    ref.watch(contestResumeRefreshProvider);
    final AsyncValue<FollowWinnersView> level = ref.watch(
      followWinnersProvider,
    );
    final FollowWinnersView? view = level.value;

    return LevelSheet(
      onRefresh: () async {
        ref.invalidate(followWinnersProvider);
        try {
          await ref.read(followWinnersProvider.future);
        } on Object {
          // The sheet says what went wrong.
        }
      },
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'Level',
          title: kFollowWinnersTitle,
          lead: followWinnersLead(view?.pointsEach ?? 0),
        ),
        if (view != null && view.winners.isNotEmpty)
          const WatchHow(guide: GuideId.followLearner),
        if (view == null && level.hasError)
          LevelPanel(
            child: Semantics(
              liveRegion: true,
              child: Text(
                contestMessage(level.error!),
                style: LandingType.body(
                  15,
                  height: 1.55,
                  color: LevelColors.wrongText,
                ),
              ),
            ),
          )
        else if (view == null)
          const LevelSheetSkeleton(
            shape: LevelSkeletonShape.claim,
            label: 'Loading last round’s top learners',
          )
        else if (view.status == FollowWinnersStatus.unavailable ||
            view.winners.isEmpty)
          LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const LevelDot(
                  tone: LevelTone.idle,
                  label: 'Nothing to follow',
                ),
                const SizedBox(height: 8),
                Text(
                  _unavailable[view.reason] ??
                      _unavailable[FollowWinnersReason.noWinners]!,
                  style: LevelType.body,
                ),
              ],
            ),
          )
        else
          _Winners(view: view),
        LevelTextLink(
          label: 'How this level pays',
          size: 14,
          onTap: () =>
              openLinkAndReport(context, ref, '$plexaverseLevelsRulesUrl#xp'),
        ),
      ],
    );
  }
}

/// The top learners, each with their two steps, and — once every one is
/// followed — the way on.
class _Winners extends StatelessWidget {
  const _Winners({required this.view});

  final FollowWinnersView view;

  @override
  Widget build(BuildContext context) {
    final String? from = view.fromRoundLastDayKey;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (from != null) ...<Widget>[
          Text(
            'The top learners of ${roundEndedPhrase(from)} who agreed to be '
            'featured.',
            style: LevelType.meta,
          ),
          const SizedBox(height: 16),
        ],
        for (final FollowWinnerView w in view.winners) ...<Widget>[
          FollowWinnerCard(winner: w, pointsEach: view.pointsEach),
          const SizedBox(height: 16),
        ],
        if (view.status == FollowWinnersStatus.done) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: const LevelDot(
              tone: LevelTone.live,
              label: 'You follow every one of them',
            ),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: LevelNext(from: PathNodeKind.followWinners),
          ),
        ],
      ],
    );
  }
}

/// One top learner: who they are, and their two steps. The web's
/// `WinnerCard`.
class FollowWinnerCard extends ConsumerWidget {
  const FollowWinnerCard({
    required this.winner,
    required this.pointsEach,
    super.key,
  });

  final FollowWinnerView winner;
  final int pointsEach;

  Future<void> _followOnLinkedIn(
    BuildContext context,
    WidgetRef ref,
    String href,
  ) async {
    // The profile opens first: it is the point. The tap is recorded beside
    // it — once; a repeat only reopens the profile.
    final Future<void> opened = openLinkAndReport(context, ref, href);
    if (!winner.linkedinDone) {
      await ref
          .read(followWinnersActionsProvider.notifier)
          .tappedLinkedIn(winner.handle);
    }
    await opened;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FollowWinnerBusy busy = ref.watch(followWinnersActionsProvider);
    // Re-checked on the way out, as every profile link on someone else's
    // screen is. A link that fails the rule shows no Step 1 button.
    final String? linkedin = profileHref(winner.linkedinUrl);
    final bool mine = busy.handle == winner.handle;
    final String? problem = busy.errorFor == winner.handle ? busy.error : null;
    final String name = winner.name.trim().isEmpty
        ? 'A Plexaverse learner'
        : winner.name.trim();
    final String? headline = winner.headline?.trim();
    final int? paid = winner.paid;
    final int? tag = winner.done && paid != null && paid > 0
        ? paid
        : (!winner.done && pointsEach > 0 ? pointsEach : null);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: name,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  PersonAvatar(name: name, image: winner.image, diameter: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Semantics(
                          header: true,
                          child: Text(name, style: LevelType.cardTitle),
                        ),
                        if (headline != null &&
                            headline.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            headline,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LandingType.body(
                              14,
                              height: 1.5,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ],
                        LevelTextLink(
                          label: 'plexaverse.com/${winner.handle}',
                          size: 14,
                          onTap: () => openLinkAndReport(
                            context,
                            ref,
                            plexaverseProfileUrl(winner.handle),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Never wider than half the row: the name keeps its room.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        LevelDot(
                          tone: winner.done
                              ? LevelTone.live
                              : LevelTone.waiting,
                          label: winner.done ? 'Done' : 'To do',
                        ),
                        if (tag != null) ...<Widget>[
                          const SizedBox(height: 4),
                          LevelXp(points: tag),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _StepRow(
              step: 'Step 1',
              note: kLinkedInSelfReportedLine,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (linkedin != null)
                    GhostButton(
                      label: kFollowOnLinkedIn,
                      trailingIcon: LandingIcons.external,
                      // Off while ANY step is in flight, on every card — as
                      // Step 2 is: the actions run one step at a time and
                      // drop a second, so a tap here would open LinkedIn and
                      // silently not record step 1 (review, 24 Nov 2026).
                      onPressed: busy.busy
                          ? null
                          : () => _followOnLinkedIn(context, ref, linkedin),
                    ),
                  if (winner.linkedinDone)
                    const LevelDot(tone: LevelTone.live, label: 'Tapped'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _StepRow(
              step: 'Step 2',
              child: winner.plexaverseDone
                  ? const LevelDot(
                      tone: LevelTone.live,
                      label: 'Following on Plexaverse',
                    )
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: GhostButton(
                        label: mine && busy.step == FollowWinnerStep.plexaverse
                            ? 'Following…'
                            : kFollowOnPlexaverse,
                        onPressed: busy.busy
                            ? null
                            : () => ref
                                  .read(followWinnersActionsProvider.notifier)
                                  .followOnPlexaverse(winner.handle),
                      ),
                    ),
            ),
            if (problem != null) ...<Widget>[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  problem,
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LevelColors.wrongText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Step 1" in lavender mono, its control, and a line under it. The web's
/// step label: `font-mono text-[14px] font-medium text-[#b8b0ff]`.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.child, this.note});

  final String step;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final String? n = note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          step,
          style: LandingType.mono(
            14,
            weight: FontWeight.w500,
            color: LandingColors.lavender,
          ),
        ),
        const SizedBox(height: 8),
        child,
        if (n != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(n, style: LevelType.meta),
        ],
      ],
    );
  }
}
