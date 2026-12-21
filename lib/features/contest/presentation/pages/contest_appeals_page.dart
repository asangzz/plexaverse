import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/habit_level_controllers.dart';
import '../../domain/habit_level_repository.dart';
import '../../domain/contest_failures.dart';
import '../../domain/contest_words.dart';
import '../../domain/habit_level_words.dart';
import '../widgets/level_sheet/level_sheet.dart';

/// The authority a final decision can be appealed to (Online Gaming Rules
/// r.20) — the web's `APPEAL_AUTHORITY_NAME`.
const String kAppealAuthority = 'the Online Gaming Authority of India';

/// "This is our final decision. …" — the web's `authorityRouteLine`.
String authorityRouteLine(int days) =>
    'This is our final decision. If you disagree, you can appeal to '
    '$kAppealAuthority within $days days.';

/// "Post 10 valuable comments — 15 Dec" / "… — week of 13 Dec".
String appealClaimTitle(RevokedClaim c) => c.kind == 'feed_comments'
    ? '${c.kindLabel} — ${_dayKeyDate(c.occurrence)}'
    : '${c.kindLabel} — week of ${_dayKeyDate(c.occurrence)}';

/// `/contest/appeals` — the learner's removed claims, each with its reason
/// and its one appeal (23 Nov 2026; Online Gaming Rules r.20; the web's
/// `ContestAppeals`). Was web-only until now.
class ContestAppealsPage extends ConsumerWidget {
  const ContestAppealsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<MyRevokedClaims> q = ref.watch(contestAppealsProvider);
    final MyRevokedClaims? data = q.value;
    return LevelSheet(
      onRefresh: () async => ref.invalidate(contestAppealsProvider),
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'Levels',
          title: 'Removed claims and appeals',
          lead: data == null
              ? 'When our team removes one of your claims, it is listed here '
                    'with the reason, and you can appeal it once.'
              : 'When our team removes one of your claims, it is listed here '
                    'with the reason. You can appeal each removal once, '
                    'within ${data.windowDays} days, and we decide within '
                    '${data.decisionDays} days.',
        ),
        LevelTextLink(
          label: 'How appeals work',
          onTap: () => openLinkAndReport(
            context,
            ref,
            '$plexaverseLevelsRulesUrl#appeal',
          ),
        ),
        q.when(
          loading: () => const LevelSheetSkeleton(
            shape: LevelSkeletonShape.claim,
            label: 'Loading your appeals',
          ),
          error: (Object e, StackTrace _) => LevelLoadError(
            title: 'Could not load your appeals',
            message: contestMessage(e),
            onRetry: () => ref.invalidate(contestAppealsProvider),
          ),
          data: (MyRevokedClaims d) => d.claims.isEmpty
              ? _Empty(windowDays: d.windowDays)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final RevokedClaim c in d.claims) ...<Widget>[
                      _ClaimCard(claim: c, authorityDays: d.authorityDays),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.windowDays});

  final int windowDays;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: LandingColors.glassLine),
              ),
              child: const LandingIcon(
                LandingGlyph('<path d="M5 12.5l4.5 4.5L19 7.5"/>', stroke: 2.2),
                size: 20,
                color: LandingColors.live,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Nothing to appeal.',
              style: LandingType.display(22, em: -0.035),
            ),
            const SizedBox(height: 8),
            Text(
              'Nothing of yours has been removed. If a level you did is '
              'removed after a check, it shows here with the reason. You can '
              'appeal it once, within $windowDays days.',
              style: LevelType.body,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      GhostButton(
        label: 'Back to your levels',
        onPressed: () => context.go(ZaveRoutes.contest),
      ),
    ],
  );
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({required this.claim, required this.authorityDays});

  final RevokedClaim claim;
  final int authorityDays;

  @override
  Widget build(BuildContext context) {
    final String? reason = claim.reason;
    final (LevelTone tone, String status) = switch (claim) {
      RevokedClaim(state: 'reinstated') => (
        LevelTone.live,
        'Reinstated on appeal',
      ),
      RevokedClaim(appeal: AppealRecord(status: 'open')) => (
        LevelTone.waiting,
        'Appeal sent',
      ),
      RevokedClaim(appeal: AppealRecord(status: 'upheld')) => (
        LevelTone.wrong,
        'The removal stands',
      ),
      _ => (LevelTone.wrong, 'Removed'),
    };
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: LandingPanel(
        tone: PanelTone.night,
        radius: 28,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(appealClaimTitle(claim), style: LevelType.cardTitle),
            const SizedBox(height: 6),
            LevelDot(tone: tone, label: status),
            const SizedBox(height: 8),
            Text(
              '${reason == null || reason.isEmpty ? 'Our team found it was not genuine.' : 'Reason: $reason'}'
              '${claim.pointsDeducted > 0 ? ' — −${formatCount(claim.pointsDeducted)} XP' : ''}',
              style: LevelType.body,
            ),
            const SizedBox(height: 4),
            Text(
              'Removed ${_shortDate(claim.revokedAt)}',
              style: LevelType.meta,
            ),
            const SizedBox(height: 16),
            _AppealState(claim: claim, authorityDays: authorityDays),
          ],
        ),
      ),
    );
  }
}

class _AppealState extends StatelessWidget {
  const _AppealState({required this.claim, required this.authorityDays});

  final RevokedClaim claim;
  final int authorityDays;

  @override
  Widget build(BuildContext context) {
    final AppealRecord? a = claim.appeal;
    if (a == null) {
      if (claim.canAppeal) return _AppealForm(claim: claim);
      return Text(
        'The time to appeal this ended on ${_shortDate(claim.appealBy)}.',
        style: LevelType.meta,
      );
    }
    final String decided = a.decidedAt == null ? '' : _shortDate(a.decidedAt!);
    final String note = a.note == null || a.note!.isEmpty ? '' : ' ${a.note}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Your appeal, sent ${_shortDate(a.at)}:', style: LevelType.meta),
        const SizedBox(height: 4),
        Text(a.message, style: LevelType.body),
        const SizedBox(height: 8),
        if (a.status == 'open')
          Text(
            'We will decide by ${_shortDate(a.respondBy)} and tell you here '
            'and in your notifications.',
            style: LevelType.meta,
          ),
        if (a.status == 'upheld') ...<Widget>[
          Text(
            'Decided $decided: the removal stands.$note',
            style: LevelType.body,
          ),
          const SizedBox(height: 4),
          Text(authorityRouteLine(authorityDays), style: LevelType.meta),
        ],
        if (a.status == 'reversed')
          Text(
            'Decided $decided: the removal was reversed'
            '${(a.restored ?? 0) > 0 ? ' and ${formatCount(a.restored!)} XP was given back' : ''}.'
            '$note',
            style: LevelType.body,
          ),
      ],
    );
  }
}

/// The one appeal a claim allows.
class _AppealForm extends ConsumerStatefulWidget {
  const _AppealForm({required this.claim});

  final RevokedClaim claim;

  @override
  ConsumerState<_AppealForm> createState() => _AppealFormState();
}

class _AppealFormState extends ConsumerState<_AppealForm> {
  final TextEditingController _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppealSend s = ref.watch(appealActionsProvider);
    final String id = widget.claim.taskId;
    final bool busy = s.busyTaskId == id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingField(
          label: 'Why do you think this is wrong?',
          controller: _message,
          placeholder:
              'Say what our team missed — for example, which comments are '
              'yours and where to find them.',
          multiline: true,
          minLines: 4,
          maxLength: kAppealMax,
          error: s.errorFor(id),
          enabled: !busy,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryButton(
            label: busy ? 'Sending…' : 'Send appeal',
            busy: busy,
            onPressed: () => ref
                .read(appealActionsProvider.notifier)
                .send(id, _message.text),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'You can appeal once, until ${_shortDate(widget.claim.appealBy)}.',
          style: LevelType.meta,
        ),
      ],
    );
  }
}

String _shortDate(String iso) {
  final DateTime? d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  return '${d.day} ${_months[d.month - 1]}';
}

String _dayKeyDate(String key) {
  final DateTime? d = DateTime.tryParse('${key}T00:00:00Z');
  if (d == null) return key;
  return '${d.day} ${_months[d.month - 1]}';
}

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
