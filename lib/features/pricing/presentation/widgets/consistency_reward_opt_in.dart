import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/consistency_reward_controller.dart';
import '../../domain/consistency_reward.dart';
import '../pages/reward_rules_page.dart';

/// "Use my consistency to set my monthly price" on the plan step at sign-up
/// — the web's `components/billing/ConsistencyRewardOptIn.tsx` (owner, 26 Nov
/// 2026): the consistency reward's in-context ask, beside the UPI AutoPay
/// registration it would lower.
///
/// **A choice, never a condition.** Un-ticked unless the server says they
/// already agreed; the plan step's button works the same either way and
/// never waits on a save (DPDP s6: a consent may not be bundled with the
/// service), and the note under the box says so.
///
/// The parent draws this only on the UPI AutoPay offer and only while the
/// offer's `consistencyReward` is non-null (the reward applies to the
/// account). The words are the server's, verbatim, from
/// `GET /billing/consistency-reward` — the headline, the label, the why, the
/// conditions and the plan-step note. Until they arrive, or if they cannot be
/// read, nothing is drawn and the step goes on without it.
///
/// Each tick or untick is recorded at once through `PUT
/// /billing/consistency-reward` (the only place it is granted), and the box
/// then shows the server's answer. A 409 re-reads the words, as Settings →
/// Billing does. A failed save shows its sentence under the box and nothing
/// else: the box is redrawn from what the server holds when it can be asked
/// (a reply lost after the write landed says nothing at all), and stays as
/// it was when it cannot (offline). Should the words themselves become
/// unreadable after a refusal, the sentence is still shown on its own.
///
/// A box drawn afresh starts without an older tap's refusal (a later visit,
/// or the next account in the same app session).
///
/// **Drawn as LandingOnbPlan draws it** (the web's `PlanRewardCard`, 30 Nov
/// 2026): the green-glow glass card under the plan — "Pay less when you stay
/// consistent", the bounds with the live plan price, the box, "How it works
/// and the rules →" (the rule in full, [RewardRulesPage], in the server's
/// own words) and the note.
///
/// Billing copy: no XP, level, streak, points, score, game or prize words.
class ConsistencyRewardOptIn extends ConsumerStatefulWidget {
  const ConsistencyRewardOptIn({required this.planRupees, super.key});

  /// The plan's monthly price — the most the reward ever leaves to pay.
  final num planRupees;

  @override
  ConsumerState<ConsistencyRewardOptIn> createState() =>
      _ConsistencyRewardOptInState();
}

class _ConsistencyRewardOptInState
    extends ConsumerState<ConsistencyRewardOptIn> {
  /// The save as it stood when this box was drawn. Its error belongs to an
  /// older tap and is never shown here — not even for the one frame before
  /// [ConsistencyRewardSaveController.dismiss] clears it.
  late final RewardSave _before;

  @override
  void initState() {
    super.initState();
    _before = ref.read(consistencyRewardSaveControllerProvider);
    // Never during build: after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(consistencyRewardSaveControllerProvider.notifier)
          .dismiss(RewardSurface.planStep);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ConsistencyRewardConsent> read = ref.watch(
      consistencyRewardConsentControllerProvider,
    );
    final RewardSave watched = ref.watch(
      consistencyRewardSaveControllerProvider,
    );
    final RewardSave save = identical(watched, _before) && !watched.saving
        ? const RewardSave()
        : watched;
    // Any error hides the box: a failed re-read keeps the previous value in
    // Riverpod, and those may be words the server now refuses.
    final ConsistencyRewardConsent? consent = read.hasError ? null : read.value;
    if (consent == null) {
      // A save was refused and the words could not be read again: the box
      // cannot be drawn, but the tap is still answered. Never while the
      // words are only loading.
      final String? lost =
          read.hasError && save.surface == RewardSurface.planStep
          ? save.error
          : null;
      if (lost == null) return const SizedBox.shrink();
      return Semantics(
        liveRegion: true,
        child: Text(
          lost,
          key: const Key('plan-step-reward-error'),
          style: LandingType.body(
            14,
            weight: FontWeight.w600,
            height: 1.55,
            color: LandingColors.error,
          ),
        ),
      );
    }
    final ConsistencyRewardWords words = consent.words;
    // What the server has recorded — never ticked by us.
    final bool on = consent.consented;
    // Not while saving, nor while the words are being re-read (after a 409
    // the ones on screen are the refused ones).
    final bool busy = save.saving || read.isLoading;
    // Not once the server holds what was asked (a reply lost after the write
    // landed): "try again" there would make the next tap undo it.
    final String? error = save.errorFor(RewardSurface.planStep, consented: on);
    final String note = words.planStepNote.isNotEmpty
        ? words.planStepNote
        : kRewardPlanStepNote;

    final TextStyle muted = LandingType.body(
      13,
      lineHeight: 20,
      color: LandingColors.ink62,
    );

    void flip(bool value) => ref
        .read(consistencyRewardSaveControllerProvider.notifier)
        .set(value, surface: RewardSurface.planStep);

    void openRules() => Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => RewardRulesPage(words: words, planStepNote: note),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        key: const Key('plan-step-reward'),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(LandingSize.panelRadius),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(LandingSize.panelRadius),
          child: CustomPaint(
            painter: const _GreenGlow(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 18, 25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      kPlanRewardTitle,
                      style: LandingType.body(
                        14,
                        weight: FontWeight.w700,
                        lineHeight: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 275),
                      child: Text(
                        rewardBoundsLine(widget.planRupees),
                        style: muted,
                      ),
                    ),
                  ),
                  if (!on && consent.staleConsent) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(kPlanStepStaleConsentLine, style: muted),
                  ],
                  const SizedBox(height: 10),
                  _Box(
                    checked: on,
                    label: words.label,
                    hint: note,
                    onChanged: busy ? null : flip,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: LandingPressable(
                      onTap: openRules,
                      semanticLabel: 'How it works and the rules',
                      builder: (BuildContext context, bool pressed) =>
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: LandingSize.hit,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: 1,
                              child: Text(
                                'How it works and the rules\u00a0→',
                                key: const Key('plan-step-reward-rules'),
                                style: LandingType.body(
                                  14,
                                  height: 1.4,
                                  color: pressed
                                      ? LandingColors.white
                                      : LandingColors.ink88,
                                ),
                              ),
                            ),
                          ),
                    ),
                  ),
                  Text(
                    note,
                    key: const Key('plan-step-reward-note'),
                    style: muted,
                  ),
                  if (error != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        key: const Key('plan-step-reward-error'),
                        style: LandingType.body(
                          14,
                          weight: FontWeight.w600,
                          height: 1.55,
                          color: LandingColors.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The board's green glow, rising from under the card's foot: a 465×150
/// ellipse centred 44px below the bottom edge, over the glass.
class _GreenGlow extends CustomPainter {
  const _GreenGlow();

  static const List<Color> _colors = <Color>[
    Color(0xCC96F0C8),
    Color(0xB336E098),
    Color(0x8C00B86C),
    Color(0x8006482C),
    Color(0x0006482C),
  ];
  static const List<double> _stops = <double>[0, 0.22, 0.42, 0.62, 0.82];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height + 44);
    canvas.scale(465, 150);
    final Rect unit = Rect.fromCircle(center: Offset.zero, radius: 1);
    canvas.drawRect(
      unit,
      Paint()
        ..shader = const RadialGradient(
          colors: _colors,
          stops: _stops,
        ).createShader(unit),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GreenGlow old) => false;
}

/// The box and its label, the whole row its tap target (44px at least): the
/// board's 21px box, lavender when ticked. A consent is a box that is
/// ticked, not a setting.
class _Box extends StatelessWidget {
  const _Box({
    required this.checked,
    required this.label,
    required this.hint,
    required this.onChanged,
  });

  final bool checked;
  final String label;

  /// The note under the card — the box's description (aria-describedby).
  final String hint;

  /// Null while a save or a re-read is in flight.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? change = onChanged;
    final VoidCallback? tap = change == null ? null : () => change(!checked);
    return Semantics(
      key: const Key('plan-step-reward-box'),
      checked: checked,
      enabled: change != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Opacity(
            opacity: change == null ? 0.6 : 1,
            child: Row(
              children: <Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    color: checked
                        ? LandingColors.lavender
                        : LandingColors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: checked
                          ? LandingColors.lavender
                          : const Color(0xFF767676),
                    ),
                  ),
                  child: checked
                      ? const Center(
                          child: LandingIcon(
                            LandingIcons.check,
                            size: 15,
                            color: LandingColors.lavenderInk,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: LandingType.body(
                      14,
                      height: 1.45,
                      color: LandingColors.ink88,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
