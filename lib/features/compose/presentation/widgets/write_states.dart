import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../domain/compose_status.dart';
import '../compose_words.dart';
import 'compose_bits.dart';

/// The writing card that takes the post card's place while Plexa writes
/// (LandingWriteLimits, the web's `WritingCard`).
class WritingCard extends StatelessWidget {
  const WritingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.night,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const ComposeDot(LandingColors.lavender),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Writing from your notes…',
                  style: LandingType.mono(
                    14,
                    height: 1.45,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final double w in const <double>[
                  0.7,
                  0.92,
                  0.86,
                  0.9,
                  0.6,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FractionallySizedBox(
                      widthFactor: w,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0x17FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            button: true,
            enabled: false,
            label: 'Submit for approval',
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: LandingColors.hairline),
                ),
                child: Text(
                  'Submit for approval',
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    color: LandingColors.ink55,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'You can submit once the draft is here.',
            style: LandingType.small,
          ),
        ],
      ),
    );
  }
}

/// "Plexa couldn’t write the post" — the text step failed. The notes stay,
/// and nothing was counted (a failed generation never is).
class WriteFailedCard extends StatelessWidget {
  const WriteFailedCard({
    required this.onRetry,
    required this.reason,
    super.key,
  });

  final VoidCallback? onRetry;

  /// What the server said, under the board's words.
  final String? reason;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.glass,
      padding: const EdgeInsets.all(22),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'Plexa couldn’t write the post',
                style: LandingType.display(28, em: -0.04, height: 1.08),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'It wasn’t counted against your posts. Your notes are kept.',
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
            if (reason != null && reason!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(reason!, style: LandingType.small),
            ],
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Try again',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Anything else that did not go through, or a plan that said no — said on
/// the page, beside the sheet that also says it.
class ComposeProblemCard extends StatelessWidget {
  const ComposeProblemCard({
    required this.status,
    this.refusal,
    this.onRetryPoster,
    super.key,
  });

  final ComposeStatus status;
  final PlanRefusal? refusal;

  /// Offered when the poster is the only thing missing.
  final VoidCallback? onRetryPoster;

  @override
  Widget build(BuildContext context) {
    // A refusal whose details were lost still reads as "needs a plan": with
    // wallet XP gone, a plan is the only thing a bare 402 can be asking for.
    final bool needsPlan =
        status.insufficientXp && !(refusal?.isLimit ?? false);
    final String title = !status.insufficientXp
        ? 'This didn’t go through'
        : needsPlan
        ? 'This needs a plan'
        : 'Limit reached';
    return ComposeGlassRow(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const ComposeDot(LandingColors.xp),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: LandingType.body(15, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              status.error ?? 'This needs a Plexaverse plan.',
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
            if (needsPlan || onRetryPoster != null) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  if (needsPlan)
                    PrimaryButton(
                      label: 'See plans',
                      onPressed: () => context.push(ZaveRoutes.pricing),
                    ),
                  if (onRetryPoster case final VoidCallback retry)
                    GhostButton(label: 'Make the poster', onPressed: retry),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Saved as a draft" / "Submitted for approval" / "Scheduled" / "Published".
class ComposeOutcomeCard extends ConsumerWidget {
  const ComposeOutcomeCard({required this.status, super.key});

  final ComposeStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String line = switch (status.outcome) {
      ComposeOutcome.draftSaved =>
        'Saved as a draft. You can finish it from Posts.',
      ComposeOutcome.submitted =>
        'Submitted for approval. It goes out once approved.',
      ComposeOutcome.scheduled =>
        'Scheduled. It goes out at the time you picked.',
      ComposeOutcome.published => 'Live on your company page now.',
      null => 'Done.',
    };
    return ComposeGlassRow(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 7),
                  child: ComposeDot(LandingColors.live),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    line,
                    style: LandingType.body(
                      14,
                      height: 1.6,
                      color: LandingColors.ink88,
                    ),
                  ),
                ),
              ],
            ),
            if (status.publishedUrl != null) ...<Widget>[
              const SizedBox(height: 12),
              GhostButton(
                label: 'View on LinkedIn',
                trailingIcon: LandingIcons.external,
                expand: true,
                onPressed: () =>
                    openLinkAndReport(context, ref, status.publishedUrl!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The sheet the web opens when writing is refused (`WriteRefusalSheet`):
/// a plan, or a used-up limit with when it comes back.
Future<void> showWriteRefusalSheet(BuildContext context, PlanRefusal? refusal) {
  final bool isPlan = refusal == null || refusal.needsPlan;
  final String? period = refusal?.period;
  final bool isPosts = !isPlan && refusal.key == 'ai_generate_post';
  final bool isImages = !isPlan && refusal.key == 'ai_generate_image';
  final String title = isPlan
      ? 'Writing posts needs a plan'
      : isPosts
      ? 'No posts left ${periodPhrase(period)}'
      : isImages
      ? 'No images left ${periodPhrase(period)}'
      : 'Limit reached';
  final int? n = refusal?.limit;
  final String comesBack = periodComesBack(period);
  final String body = isPlan
      ? 'Posts, images and news searches come with a plan. You can still '
            'write a post yourself and use it as it is.'
      : isPosts
      ? '${n != null ? 'You’ve written $n of $n posts ${periodPhrase(period)}. ' : ''}'
            'Writing comes back $comesBack.'
      : isImages
      ? '${n != null ? 'You’ve made $n of $n images ${periodPhrase(period)}. ' : ''}'
            'Images come back $comesBack.'
      : refusal.displayMessage();

  return LandingSheet.show<void>(
    context,
    builder: (BuildContext ctx) => LandingSheet(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            body,
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: isPlan ? 'See plans' : 'OK',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              if (isPlan) context.push(ZaveRoutes.pricing);
            },
          ),
          const SizedBox(height: 6),
          Center(
            child: ComposeTextLink(
              label: isPlan ? 'Not now' : 'See all your allowances',
              onPressed: () {
                Navigator.of(ctx).pop();
                if (!isPlan) context.push(ZaveRoutes.pricing);
              },
            ),
          ),
        ],
      ),
    ),
  );
}
