import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/claim_controllers.dart';
import '../../application/contest_controllers.dart';
import '../../domain/contest_repository.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/sheet/contest_sheet.dart' show weekdayDate;
import '../widgets/skip_level.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// The web's `VIDEO_LEVELS_RETIRED_LINE` and what follows it, for a video
/// the path no longer lists (lib/contest-week.ts).
const String kVideoRetiredLine =
    'Video levels were retired on 25 Nov 2026. Only a video link you sent '
    'before then can still be corrected or sent again.';

/// `/contest/claim?kind=&occurrence=` — one post-link claim, as a level of
/// its posting day. The web's `ClaimLevel`.
///
/// [kind] and [occurrence] are the route's query, as the path's node (or the
/// week card) built it, and they name the claim in `path.claims`. The
/// occurrence is opaque — sent back to the server exactly as it came.
class ContestClaimPage extends ConsumerWidget {
  const ContestClaimPage({
    required this.kind,
    required this.occurrence,
    super.key,
  });

  /// `article` or `video`, as the route spells it.
  final String kind;
  final String occurrence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An approval or a rejection reaches the learner only through the path,
    // so it is re-read whenever the app comes back to the foreground.
    ref.watch(contestResumeRefreshProvider);
    final ClaimKind claimKind = ClaimKind.parse(kind);
    final bool isVideo = claimKind == ClaimKind.video;
    final AsyncValue<ContestPath> path = ref.watch(contestPathProvider);

    return LevelSheet(
      onRefresh: () async {
        ref.invalidate(contestPathProvider);
        try {
          await ref.read(contestPathProvider.future);
        } on Object {
          // The sheet shows the failure itself.
        }
      },
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'LinkedIn · post link',
          title: isVideo
              ? 'Share your video’s link'
              : 'Share your article’s link',
          lead: isVideo
              ? 'Post the video you recorded on LinkedIn, then paste its '
                    'link here.'
              : 'Paste the article into LinkedIn’s newsletter and publish '
                    'it, then paste its link here.',
        ),
        Text(kClaimsLine, style: LevelType.meta),
        if (!isVideo) const WatchHow(guide: GuideId.publishArticle),
        _body(path, claimKind),
      ],
    );
  }

  Widget _body(AsyncValue<ContestPath> path, ClaimKind claimKind) {
    final ContestPath? data = path.value;
    if (data == null) {
      if (path.hasError) {
        return Semantics(
          liveRegion: true,
          child: Text(contestMessage(path.error!), style: LevelType.meta),
        );
      }
      return const LevelSheetSkeleton(shape: LevelSkeletonShape.claim);
    }
    if (data.status != ContestPathStatus.running) {
      return Text(
        'Links are claimed while a round of levels runs. Open your levels page first.',
        style: LevelType.meta,
      );
    }
    final ClaimLevel level = claimLevelOf(data, claimKind, occurrence);
    final PostClaim? claim = level.claim;
    if (claim == null) {
      return Text(
        claimKind == ClaimKind.video
            ? kVideoRetiredLine
            : 'This piece is not open to claim. Check the week card on the '
                  'path for what is.',
        style: LevelType.meta,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ClaimRow(claim: claim, lockedDetail: level.lockedDetail),
        ContestSkipLevel(
          kind: claim.kind == ClaimKind.article
              ? PathNodeKind.article
              : PathNodeKind.video,
          occurrence: claim.occurrence,
        ),
      ],
    );
  }
}

/// One claim: its status, and a link field while it can be claimed — open,
/// or rejected and sent again. The web's `ClaimRow`.
class _ClaimRow extends ConsumerStatefulWidget {
  const _ClaimRow({required this.claim, required this.lockedDetail});

  final PostClaim claim;
  final String? lockedDetail;

  @override
  ConsumerState<_ClaimRow> createState() => _ClaimRowState();
}

class _ClaimRowState extends ConsumerState<_ClaimRow> {
  final TextEditingController _link = TextEditingController();

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  /// Sent and waiting, or approved: the link is shown, the form is not.
  static bool _handedIn(ClaimStatus status) =>
      status == ClaimStatus.pending || status == ClaimStatus.approved;

  static (LevelTone, String) _status(ClaimStatus status) => switch (status) {
    ClaimStatus.notReady => (LevelTone.idle, 'Not open yet'),
    ClaimStatus.open => (LevelTone.waiting, 'Share the link'),
    ClaimStatus.pending => (LevelTone.waiting, 'Waiting for our team'),
    ClaimStatus.approved => (LevelTone.live, 'Approved'),
    ClaimStatus.rejected => (LevelTone.wrong, 'Not approved'),
  };

  @override
  Widget build(BuildContext context) {
    final PostClaim listed = widget.claim;
    final ClaimActionsProvider provider = claimActionsProvider(
      listed.kind,
      listed.occurrence,
    );
    final ClaimSend send = ref.watch(provider);
    // Once sent, the server's answer — pending, with the link it normalised
    // — stands for the claim until the re-read path has caught up with it.
    final PostClaim? sent = send.sent;
    final PostClaim claim = sent != null && !_handedIn(listed.status)
        ? sent
        : listed;
    final String? locked = widget.lockedDetail;
    final (LevelTone tone, String word) = _status(claim.status);
    final String opens = weekdayDate(claim.opensOnKey);
    final String goesOut = weekdayDate(claim.postingDayKey);
    final bool isArticle = claim.kind == ClaimKind.article;
    final bool canClaim =
        locked == null &&
        sent == null &&
        (claim.status == ClaimStatus.open ||
            claim.status == ClaimStatus.rejected);
    final String? postUrl = claim.postUrl;
    final bool handedIn = _handedIn(claim.status);

    return Semantics(
      label: '${isArticle ? 'Article' : 'Video'}: ${claim.title}',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final double half = box.maxWidth / 2;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            isArticle ? 'Article' : 'Video',
                            style: LevelType.meta,
                          ),
                          const SizedBox(height: 4),
                          Text(claim.title, style: LevelType.cardTitle),
                          if (goesOut.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text('Goes out $goesOut', style: LevelType.meta),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Never more than half the row: the title keeps its room
                    // when the status is long.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: half),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          LevelDot(tone: tone, label: word),
                          if (claim.points > 0) ...<Widget>[
                            const SizedBox(height: 8),
                            LevelXp(points: claim.points),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            if (locked != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                '$locked. Finish it on the path, then come back here.',
                style: LevelType.body,
              ),
            ] else if (claim.status == ClaimStatus.notReady) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                opens.isNotEmpty
                    ? 'You can share its link from $opens, the day it goes out.'
                    : 'You can share its link from the day it goes out.',
                style: LevelType.meta,
              ),
            ],
            if (claim.status == ClaimStatus.rejected) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                '${claim.rejectReason ?? 'Our team could not approve that link.'} '
                'Send the right link below.',
                style: LevelType.body,
              ),
            ],
            if (handedIn && postUrl != null) ...<Widget>[
              const SizedBox(height: 8),
              LevelTextLink(
                label: postUrl,
                size: 14,
                trailing: LandingIcons.external,
                onTap: () => openLinkAndReport(context, ref, postUrl),
              ),
            ],
            if (handedIn) ...<Widget>[
              const SizedBox(height: 12),
              LevelNext(
                from: isArticle ? PathNodeKind.article : PathNodeKind.video,
              ),
            ],
            if (canClaim) ...<Widget>[
              const SizedBox(height: 12),
              LevelLinkField(
                label: 'LinkedIn post link for ${claim.title}',
                controller: _link,
                placeholder: 'https://www.linkedin.com/posts/…',
                onChanged: (_) => ref.read(provider.notifier).edited(),
                onSubmitted: (String raw) =>
                    ref.read(provider.notifier).submit(raw),
              ),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: _link,
                builder: (BuildContext context, Widget? _) => Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: 'Submit',
                    busy: send.busy,
                    onPressed: _link.text.trim().isEmpty
                        ? null
                        : () => ref.read(provider.notifier).submit(_link.text),
                  ),
                ),
              ),
            ],
            if (send.problem != null || send.error != null) ...<Widget>[
              const SizedBox(height: 12),
              LevelAlert(
                message: send.problem ?? send.error!,
                backToPath: send.locked,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
