import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/zave/zave_kit.dart';
import '../../application/consistency_reward_controller.dart';
import '../../domain/consistency_reward.dart';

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
/// Billing copy: no XP, level, streak, points, score, game or prize words.
class ConsistencyRewardOptIn extends ConsumerStatefulWidget {
  const ConsistencyRewardOptIn({super.key});

  @override
  ConsumerState<ConsistencyRewardOptIn> createState() =>
      _ConsistencyRewardOptInState();
}

class _ConsistencyRewardOptInState
    extends ConsumerState<ConsistencyRewardOptIn> {
  /// The web's `#e5484d` — the plan step's one red for "this did not work".
  static const Color _alert = Color(0xFFE5484D);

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
          style: ZaveType.caption.copyWith(color: _alert),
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

    final TextStyle muted = ZaveType.caption.copyWith(height: 1.55);

    void flip(bool value) => ref
        .read(consistencyRewardSaveControllerProvider.notifier)
        .set(value, surface: RewardSurface.planStep);

    return Container(
      key: const Key('plan-step-reward'),
      width: double.infinity,
      padding: EdgeInsets.all(ZaveSpace.lg),
      decoration: BoxDecoration(
        border: Border.all(color: ZaveGlass.restBorder),
        borderRadius: ZaveRadius.cardSmBr,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            words.headline,
            style: ZaveType.label.copyWith(
              color: ZaveColors.white,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
          if (!on && consent.staleConsent) ...<Widget>[
            SizedBox(height: ZaveSpace.sm),
            Text(kStaleConsentLine, style: muted),
          ],
          SizedBox(height: ZaveSpace.md),
          _Box(checked: on, label: words.label, onChanged: busy ? null : flip),
          SizedBox(height: ZaveSpace.sm),
          Text(words.why, style: muted),
          // The rule the yes is given to, in full, beside the box.
          if (words.conditions.isNotEmpty) ...<Widget>[
            SizedBox(height: ZaveSpace.sm),
            for (final String line in words.conditions)
              Padding(
                padding: EdgeInsets.only(bottom: ZaveSpace.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(child: Text('•  ', style: muted)),
                    Expanded(child: Text(line, style: muted)),
                  ],
                ),
              ),
          ],
          SizedBox(height: ZaveSpace.sm),
          Text(note, key: const Key('plan-step-reward-note'), style: muted),
          if (error != null) ...<Widget>[
            SizedBox(height: ZaveSpace.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                key: const Key('plan-step-reward-error'),
                style: ZaveType.caption.copyWith(color: _alert),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The box and its label, the whole row its tap target. Zave has a switch
/// but no checkbox, and a consent is a box that is ticked, not a setting.
class _Box extends StatelessWidget {
  const _Box({
    required this.checked,
    required this.label,
    required this.onChanged,
  });

  final bool checked;
  final String label;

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
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: tap,
          borderRadius: ZaveRadius.cardSmBr,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: ZaveSpace.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: checked ? ZaveColors.white : Colors.transparent,
                    border: Border.all(
                      color: checked ? ZaveColors.white : ZaveColors.ink50,
                      width: 1.5,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  child: checked
                      ? const Icon(
                          AppIcons.check,
                          size: 16,
                          color: ZaveColors.ink,
                        )
                      : null,
                ),
                SizedBox(width: ZaveSpace.md),
                Expanded(
                  child: Opacity(
                    opacity: change == null ? 0.6 : 1,
                    child: Text(
                      label,
                      style: ZaveType.label.copyWith(
                        color: ZaveColors.white,
                        height: 1.45,
                      ),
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
