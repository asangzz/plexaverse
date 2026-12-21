import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/consistency_reward_controller.dart';
import '../../domain/consistency_reward.dart';

/// The consistency reward, where a UPI AutoPay learner sees it — the web's
/// `ConsistencyRewardSection` (owner, 25 Nov 2026; CONSISTENCY_BILLING.md):
///
///   1. the headline;
///   2. the coming debit: "Next debit: ₹80 on 25 Dec" once its price is fixed
///      (72h before it) with the breakdown under it; before that, with the
///      switch on, "Next debit: about ₹80 on 25 Dec (estimate)" and when it
///      becomes the price; while the server is still fixing it, no figure;
///   3. the switch, "Use my consistency to set my monthly price" — never
///      pre-ticked, drawn from the server's answer — with its why and the
///      conditions while it is off.
///
/// The parent shows this only while the reward applies to the account
/// (`live`). The words come from `GET /billing/consistency-reward` and are
/// shown verbatim; until they arrive — or if they cannot be read, a 404 from
/// a server older than the route included — nothing is drawn, and the
/// billing screen around it (Stop autopay above all) is never held up.
///
/// Billing copy, not game copy: no XP, level, streak, points, score, game,
/// play, win or prize anywhere here.
class ConsistencyRewardSection extends ConsumerStatefulWidget {
  const ConsistencyRewardSection({
    required this.nextDebitAt,
    this.fixed,
    this.estimate,
    this.fixesAt,
    this.fixing = false,
    this.minDays = 0,
    this.estimateConsented,
    this.surface = RewardSurface.billing,
    super.key,
  });

  /// The coming debit's date.
  final DateTime? nextDebitAt;

  /// Its price, once fixed.
  final FixedDebitPrice? fixed;

  /// Before the fix: the estimate from the window so far.
  final EstimatedDebitPrice? estimate;

  /// When its price is (or was) fixed.
  final DateTime? fixesAt;

  /// Past the fix instant and not fixed yet: no figure.
  final bool fixing;

  /// The fewest counted days a month needs, for the estimate's note.
  final int minDays;

  /// The consent the estimate was computed under (the meter's own
  /// `price.consented`), or null when unknown.
  final bool? estimateConsented;

  /// Settings → Billing, or the consistency card.
  final RewardSurface surface;

  @override
  ConsumerState<ConsistencyRewardSection> createState() =>
      _ConsistencyRewardSectionState();
}

class _ConsistencyRewardSectionState
    extends ConsumerState<ConsistencyRewardSection> {
  /// The save as it stood when this section was drawn. Its error belongs to
  /// an older tap (an earlier visit) and is never shown here — not even for
  /// the one frame before [ConsistencyRewardSaveController.dismiss] clears it.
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
          .dismiss(widget.surface);
    });
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? nextDebitAt = widget.nextDebitAt;
    final FixedDebitPrice? fixed = widget.fixed;
    final EstimatedDebitPrice? estimate = widget.estimate;
    final DateTime? fixesAt = widget.fixesAt;
    final bool fixing = widget.fixing;
    final int minDays = widget.minDays;
    final bool? estimateConsented = widget.estimateConsented;
    final RewardSurface surface = widget.surface;

    final AsyncValue<ConsistencyRewardConsent> read = ref.watch(
      consistencyRewardConsentControllerProvider,
    );
    final RewardSave watched = ref.watch(
      consistencyRewardSaveControllerProvider,
    );
    final RewardSave save = identical(watched, _before) && !watched.saving
        ? const RewardSave()
        : watched;
    // Any error hides the section — a failed re-read keeps the previous value
    // in Riverpod, and those may be words the server now refuses.
    final ConsistencyRewardConsent? consent = read.hasError ? null : read.value;
    if (consent == null) {
      // A tap here was refused and the words could not be read again: the
      // switch cannot be drawn, but the tap is still answered. Never while
      // the words are only loading.
      final String? lost = read.hasError && save.surface == surface
          ? save.error
          : null;
      if (lost == null) return const SizedBox.shrink();
      return Semantics(
        liveRegion: true,
        child: Text(
          lost,
          style: LandingType.body(
            13,
            weight: FontWeight.w600,
            lineHeight: 20,
            color: LandingColors.error,
          ),
        ),
      );
    }
    final ConsistencyRewardWords words = consent.words;
    final bool on = consent.consented;
    // Not while saving, nor while the words are being re-read (after a 409
    // the ones on screen are the refused ones).
    final bool busy = save.saving || read.isLoading;
    // Not once the server holds what was asked (a reply lost after the
    // write landed): "try again" there would make the next tap undo it.
    final String? error = save.errorFor(surface, consented: on);

    final RewardDebit? debit = RewardDebit.of(
      nextDebitAt: nextDebitAt,
      fixed: fixed,
      estimate: estimate,
      consented: on,
      fixing: fixing,
      minDays: minDays,
      estimateConsented: estimateConsented,
    );

    final TextStyle strong = LandingType.body(
      surface == RewardSurface.card ? 15 : 16,
      weight: FontWeight.w700,
      lineHeight: surface == RewardSurface.card ? 21 : 23,
    );
    final TextStyle muted = LandingType.body(
      13,
      lineHeight: 21,
      color: LandingColors.ink62,
    );

    void flip(bool value) => ref
        .read(consistencyRewardSaveControllerProvider.notifier)
        .set(value, surface: surface);

    return LandingPanel(
      key: const Key('consistency-reward'),
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              words.headline,
              style: LandingType.display(
                surface == RewardSurface.card ? 18 : 20,
                em: -0.03,
                lineHeight: surface == RewardSurface.card ? 23 : 25,
              ),
            ),
          ),

          if (debit != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(debit.line, style: strong),
                  if (debit.note case final String note) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(note, style: muted),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          if (!on && consent.staleConsent) ...<Widget>[
            Text(kStaleConsentLine, style: muted),
            const SizedBox(height: 10),
          ],
          // The switch, never pre-ticked: drawn from the server's answer. One
          // node for a screen reader — the label read once, with the state.
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(child: Text(words.label, style: strong)),
                const SizedBox(width: 14),
                LandingSwitch(value: on, onChanged: busy ? null : flip),
              ],
            ),
          ),

          if (!on) ...<Widget>[
            const SizedBox(height: 10),
            Text(words.why, style: muted),
            // The rule the yes is given to, in full, beside the switch.
            if (words.conditions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              for (final String line in words.conditions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('•  ', style: muted),
                      Expanded(child: Text(line, style: muted)),
                    ],
                  ),
                ),
            ],
            if (fixed != null &&
                words.appliesFromNextLine.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(words.appliesFromNextLine, style: muted),
            ] else if (fixed == null && !fixing && fixesAt != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(switchOnBeforeLine(fixesAt), style: muted),
            ],
          ],

          if (error != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: muted.copyWith(
                  color: LandingColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
