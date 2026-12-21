import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/platform/image_picking.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/contest_controllers.dart';
import '../../application/invites_controllers.dart';
import '../../domain/contest_repository.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';
import '../widgets/web_link.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// `/contest/invites` — Saturday's level: send the week's invitations, then
/// prove it with one screenshot. The web's `InvitesUpload`.
///
/// Every state is the path's `weekly_invites` node — there is no GET for
/// invites — plus what this page's own upload answered: once one lands, the
/// level stays "sent" whatever the re-read path then draws. On a Sunday
/// re-send of last week's legacy screenshot the path stops drawing that node
/// at all, and without this the page would jump to next Saturday's locked one
/// a moment after the XP appeared.
class ContestInvitesPage extends ConsumerWidget {
  const ContestInvitesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // An approval or an audit reaches the learner only through the path, so
    // it is re-read whenever the app comes back to the foreground.
    ref.watch(contestResumeRefreshProvider);
    final AsyncValue<ContestPath> path = ref.watch(contestPathProvider);
    final InvitesUpload upload = ref.watch(invitesActionsProvider);
    final InvitesLevel? found = invitesLevelOf(path.value);
    final bool lastWeek = upload.sent?.lastWeek ?? found?.lastWeek ?? false;
    final int points = found?.node.points ?? 0;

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
          kicker: lastWeek
              ? 'Last week · weekly invites'
              : 'Saturday · weekly invites',
          title: lastWeek
              ? 'Last week’s invitations'
              : 'Send this week’s invitations',
          points: points,
          lead: lastWeek
              ? 'Last week’s screenshot is still open: it is waiting for our '
                    'team, or you can send a new one today. A new one pays its '
                    'XP as soon as you send it, and our team checks every '
                    'screenshot.'
              // No fixed number: invitations still pending use up part of
              // LinkedIn's weekly allowance, so what anyone CAN send differs.
              : 'Invite people in your field until LinkedIn will not let you '
                    'send more this week. Invitations still waiting for an '
                    'answer count against that limit, so withdrawing old ones '
                    'gives you room. Then send us a screenshot of LinkedIn’s '
                    'Sent page. The XP lands as soon as you send it; our team '
                    'checks every screenshot.',
        ),
        const _Links(),
        const WatchHow(guide: GuideId.sentInvites),
        _body(path, upload, found, points),
      ],
    );
  }

  static Widget _body(
    AsyncValue<ContestPath> path,
    InvitesUpload upload,
    InvitesLevel? found,
    int points,
  ) {
    final ContestPath? data = path.value;
    if (data == null) {
      if (path.hasError) {
        return _Notice(
          dot: const LevelDot(
            tone: LevelTone.idle,
            label: 'Could not load this week',
          ),
          line: contestMessage(path.error!),
        );
      }
      return const LevelSheetSkeleton(shape: LevelSkeletonShape.invites);
    }

    if (data.status != ContestPathStatus.running) {
      return _Meta(
        data.status == ContestPathStatus.notJoined
            ? 'Open your levels page once and this level opens here. There is '
                  'nothing to join.'
            : 'This level runs while a round of levels does. The next round '
                  'starts soon.',
      );
    }
    final InvitesSent? sent = upload.sent;
    if (sent != null) return _Sent(points: sent.points);
    if (found == null) {
      return const _Meta(
        'There is no invites level in this week of the round.',
      );
    }

    final PathNode node = found.node;
    final bool lastWeek = found.lastWeek;
    return switch (node.state) {
      PathNodeState.pending => const _Pending(),
      PathNodeState.done => _Sent(points: points),
      PathNodeState.approved => _Approved(points: points),
      // Found fake: final, with the reason and what it cost in `detail`.
      PathNodeState.revoked => _Notice(
        dot: const LevelDot(tone: LevelTone.wrong, label: 'Screenshot removed'),
        line: node.detail ?? 'Our team found this screenshot was not genuine.',
        meta:
            'A fake screenshot loses its XP and the same again as a penalty. '
            'The next upload opens on Saturday.',
        // The web's appeal line, under the removal it answers.
        footer: const ContestAppealLine(),
      ),
      PathNodeState.rejected => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Notice(
            dot: const LevelDot(tone: LevelTone.wrong, label: 'Not approved'),
            line: node.detail ?? 'Our team could not approve that screenshot.',
          ),
          const SizedBox(height: 24),
          _UploadPanel(resend: true, points: points, lastWeek: lastWeek),
          if (!lastWeek)
            const ContestSkipLevel(kind: PathNodeKind.weeklyInvites),
        ],
      ),
      PathNodeState.today => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _UploadPanel(resend: false, points: points, lastWeek: lastWeek),
          if (!lastWeek)
            const ContestSkipLevel(kind: PathNodeKind.weeklyInvites),
        ],
      ),
      // Skipped today: still open until the day ends, and paid on upload as
      // usual.
      PathNodeState.skipped => _UploadPanel(
        resend: false,
        points: points,
        lastWeek: lastWeek,
      ),
      // Today's, behind an earlier level — or the coming Saturday's.
      PathNodeState.locked => const _LockedOrAhead(),
      PathNodeState.missed => const _Meta(
        'This week’s upload has closed. The next one opens on Saturday.',
      ),
      PathNodeState.unavailable => _Meta(
        node.detail ?? 'There is nothing to send today.',
      ),
    };
  }
}

/// "Find people to invite" and LinkedIn's own Sent page — the two places the
/// level's work happens.
class _Links extends ConsumerWidget {
  const _Links();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: <Widget>[
        // The ordinary Connection Sprint, not the levels' Monday level.
        GhostButton(
          label: 'Find people to invite',
          onPressed: () => context.push(ZaveRoutes.connections),
        ),
        GhostButton(
          label: 'Open your sent invitations',
          trailingIcon: LandingIcons.external,
          onPressed: () => openLinkAndReport(context, ref, kSentInvitationsUrl),
        ),
      ],
    );
  }
}

/// A locked invites node: today's, waiting on the day's earlier levels
/// (the gate's own line), or a Saturday still ahead.
class _LockedOrAhead extends ConsumerWidget {
  const _LockedOrAhead();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? locked = ref
        .watch(todayLockProvider(PathNodeKind.weeklyInvites))
        .locked;
    if (locked != null) return LevelLocked(detail: locked);
    return const _Meta(
      'The upload opens on Saturday. You can send invites any day before '
      'then.',
    );
  }
}

/// Sent and paid — the XP is in; our team checks it after. The rule is said
/// again here, with what it would cost, now that the XP has landed.
class _Sent extends StatelessWidget {
  const _Sent({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LevelDot(
              tone: LevelTone.live,
              label: points > 0 ? 'Screenshot sent · XP in' : 'Screenshot sent',
            ),
            if (points > 0) ...<Widget>[
              const SizedBox(height: 12),
              LevelXp(points: points),
            ],
            const SizedBox(height: 12),
            Text(invitesFakeRule(points), style: LevelType.meta),
            const SizedBox(height: 20),
            const LevelNext(from: PathNodeKind.weeklyInvites),
          ],
        ),
      ),
    );
  }
}

/// A screenshot sent under the old review flow, still waiting for an admin.
class _Pending extends StatelessWidget {
  const _Pending();

  @override
  Widget build(BuildContext context) {
    return LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LevelDot(
            tone: LevelTone.waiting,
            label: 'Waiting for our team',
          ),
          const SizedBox(height: 8),
          Text(
            'We have your screenshot. The XP lands once it is approved.',
            style: LevelType.meta,
          ),
          const SizedBox(height: 20),
          const LevelNext(from: PathNodeKind.weeklyInvites),
        ],
      ),
    );
  }
}

/// Approved under the old review flow.
class _Approved extends StatelessWidget {
  const _Approved({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    return LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LevelDot(tone: LevelTone.live, label: 'Approved'),
          if (points > 0) ...<Widget>[
            const SizedBox(height: 12),
            LevelXp(points: points),
          ],
          const SizedBox(height: 20),
          const LevelNext(from: PathNodeKind.weeklyInvites),
        ],
      ),
    );
  }
}

/// Choose the screenshot, see it, read the two rules, send it.
class _UploadPanel extends ConsumerWidget {
  const _UploadPanel({
    required this.resend,
    required this.points,
    required this.lastWeek,
  });

  /// A rejected screenshot is being replaced.
  final bool resend;
  final int points;
  final bool lastWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final InvitesUpload upload = ref.watch(invitesActionsProvider);
    final InvitesActions actions = ref.read(invitesActionsProvider.notifier);
    final PickedImage? shot = upload.screenshot;

    return Semantics(
      label: 'Upload your screenshot',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              resend
                  ? 'Send a new screenshot'
                  : 'Upload a screenshot of your sent invitations',
              style: LandingType.body(16, weight: FontWeight.w700, height: 1.4),
            ),
            const SizedBox(height: 16),
            // The web's file input, as a phone chooses a picture.
            GhostButton(
              label: shot == null ? 'Choose a screenshot' : 'Choose another',
              icon: LandingIcons.image,
              onPressed: upload.busy ? null : actions.choose,
            ),
            if (shot != null) ...<Widget>[
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      LandingSize.fieldRadius,
                    ),
                    border: Border.all(color: LandingColors.glassLine),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      LandingSize.fieldRadius,
                    ),
                    child: Image.memory(
                      shot.bytes,
                      fit: BoxFit.contain,
                      semanticLabel: 'Your screenshot',
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            ],
            if (upload.problem != null) ...<Widget>[
              const SizedBox(height: 16),
              LevelAlert(message: upload.problem!),
            ],
            if (upload.error != null) ...<Widget>[
              const SizedBox(height: 16),
              LevelAlert(message: upload.error!),
            ],
            const SizedBox(height: 16),
            Text(kInvitesPrivacyLine, style: LevelType.meta),
            const SizedBox(height: 16),
            // The rule, with the real numbers, where the decision to send is
            // made.
            Text(
              invitesFakeRule(points),
              style: LandingType.body(
                14,
                weight: FontWeight.w700,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Send screenshot',
              icon: LandingIcons.image,
              busy: upload.busy,
              onPressed: shot == null
                  ? null
                  : () => actions.send(lastWeek: lastWeek),
            ),
          ],
        ),
      ),
    );
  }
}

/// A status, its line, and an optional quieter line under it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.dot,
    required this.line,
    this.meta,
    this.footer,
  });

  final LevelDot dot;
  final String line;
  final String? meta;

  /// Under everything else in the panel — a removed screenshot's appeal.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            dot,
            const SizedBox(height: 8),
            Text(line, style: LevelType.body),
            if (meta != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(meta!, style: LevelType.meta),
            ],
            if (footer case final Widget below) ...<Widget>[
              const SizedBox(height: 8),
              below,
            ],
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: LevelType.meta);
}
