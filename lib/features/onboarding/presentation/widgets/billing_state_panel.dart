import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/domain/billing_state.dart';
import 'onboarding_chrome.dart';

/// Onboarding's "Which State are you in?" step — the web's
/// `components/onboarding/BillingStateStep.tsx`, as LandingOnbState draws it.
///
/// WHERE IT SITS. Straight after the LinkedIn connect and BEFORE the plan
/// step, because the plan step can take a payment and the buyer's State has
/// to be on record before any supply (Circular 242/36/2024-GST para 4.5.2):
/// every GST invoice names it, and it decides CGST + SGST or IGST.
///
/// WHO SEES IT. A buyer in India with no State on record — decided by the
/// controller (`billingStateStepAsks`). Plexa's line above asks the
/// question, so the panel is the picker and a Continue.
///
/// PRE-SELECTED FROM THE REGION, NEVER SUBMITTED FOR THEM: Continue stays
/// disabled while nothing is chosen, and only the buyer's tap saves.
class BillingStatePanel extends StatelessWidget {
  const BillingStatePanel({
    required this.onSubmit,
    this.preset,
    this.busy = false,
    this.error,
    super.key,
  });

  final ValueChanged<String> onSubmit;
  final String? preset;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return OnboardingStatePicker(
      onSubmit: onSubmit,
      preset: preset,
      busy: busy,
      error: error,
      submitLabel: 'Continue',
      stacked: true,
    );
  }
}

/// The State picker in the landing look — the web's `BillingStatePicker`
/// with `appearance="landing"`.
///
/// The step only asks a buyer with no State on record, so whatever it starts
/// on is the region's suggestion, and it says so ("Suggested from your
/// region…") until the buyer picks. A `<select>` becomes a field that opens
/// a sheet of the States: a 36-line dropdown is not a phone control.
class OnboardingStatePicker extends StatefulWidget {
  const OnboardingStatePicker({
    required this.onSubmit,
    required this.submitLabel,
    this.preset,
    this.busy = false,
    this.error,
    this.showQuestion = false,
    this.stacked = false,
    this.onCancel,
    super.key,
  });

  /// Called with a declarable code only — never an empty choice.
  final ValueChanged<String> onSubmit;

  /// "Continue" on the step, "Save and continue" before a payment.
  final String submitLabel;

  /// The region's suggestion; null shows the placeholder.
  final String? preset;

  final bool busy;
  final String? error;

  /// Print the question and why over the field (the inline ask before a
  /// payment). The step leaves both to Plexa's line above.
  final bool showQuestion;

  /// The fields in a night panel, the button under it (the phone board).
  final bool stacked;

  /// A ghost "Cancel", for the inline ask before a payment.
  final VoidCallback? onCancel;

  /// The field's label — the web's `<label>`.
  static const String fieldLabel = 'State or Union Territory';

  /// What the field says before anything is chosen.
  static const String placeholder = 'Choose your State or UT';

  @override
  State<OnboardingStatePicker> createState() => _OnboardingStatePickerState();
}

class _OnboardingStatePickerState extends State<OnboardingStatePicker> {
  /// Null until the buyer picks; until then the field shows the preset.
  String? _picked;

  String? get _value => _picked ?? widget.preset;

  Future<void> _choose() async {
    final String? code = await showOnboardingStateSheet(
      context,
      selected: _value,
    );
    if (code == null || !mounted) return;
    setState(() => _picked = code);
  }

  @override
  Widget build(BuildContext context) {
    final String? value = _value;
    final String? name = billingStateName(value);
    final bool chosen = isBillingStateCode(value);
    final bool suggested = _picked == null && name != null;

    final List<Widget> fields = <Widget>[
      if (widget.showQuestion)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                kBillingStateQuestion,
                style: LandingType.body(
                  18,
                  weight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              kBillingStateReason,
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: Text(
              OnboardingStatePicker.fieldLabel,
              style: LandingType.mono(
                14,
                lineHeight: 20,
                color: LandingColors.ink62,
              ),
            ),
          ),
          SizedBox(height: widget.stacked ? 10 : 8),
          _StateField(name: name, busy: widget.busy, onTap: _choose),
        ],
      ),
      if (suggested)
        Text(
          'Suggested from your region. Saved only when you press '
          '${widget.submitLabel}.',
          style: LandingType.body(13, height: 1.55, color: LandingColors.ink62),
        ),
      if (widget.error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            widget.error!,
            style: LandingType.body(
              14,
              weight: FontWeight.w600,
              height: 1.6,
              color: LandingColors.error,
            ),
          ),
        ),
    ];

    final Widget submit = widget.stacked
        ? OnboardingWidePill(
            label: widget.busy ? 'Saving…' : widget.submitLabel,
            busy: widget.busy,
            // Disabled while nothing is chosen: the record must be the
            // buyer's own choice, never an empty one.
            onPressed: chosen && !widget.busy
                ? () => widget.onSubmit(value!)
                : null,
          )
        : PrimaryButton(
            label: widget.busy ? 'Saving…' : widget.submitLabel,
            busy: widget.busy,
            size: LandingButtonSize.lg,
            onPressed: chosen && !widget.busy
                ? () => widget.onSubmit(value!)
                : null,
          );

    final Widget actions = Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        submit,
        if (widget.onCancel != null)
          GhostButton(
            label: 'Cancel',
            onPressed: widget.busy ? null : widget.onCancel,
          ),
      ],
    );

    if (widget.stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          OnboardingPanel(gap: 12, children: fields),
          const SizedBox(height: 12),
          if (widget.onCancel == null) submit else actions,
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final Widget f in fields) ...<Widget>[
          f,
          const SizedBox(height: 12),
        ],
        actions,
      ],
    );
  }
}

/// The select: 52px, round 20, glass with its line, the chevron at the end.
class _StateField extends StatelessWidget {
  const _StateField({
    required this.name,
    required this.busy,
    required this.onTap,
  });

  final String? name;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      key: const ValueKey<String>('billing-state-field'),
      onTap: busy ? null : onTap,
      enabled: !busy,
      semanticLabel:
          '${OnboardingStatePicker.fieldLabel}: '
          '${name ?? OnboardingStatePicker.placeholder}',
      builder: (BuildContext context, bool pressed) => Opacity(
        opacity: busy ? 0.5 : 1,
        child: Container(
          height: 52,
          padding: const EdgeInsets.only(left: 18, right: 20),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
            border: Border.all(
              color: pressed
                  ? LandingColors.ghostLine
                  : LandingColors.glassLine,
            ),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    name ?? OnboardingStatePicker.placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LandingType.body(
                      16,
                      color: name == null
                          ? LandingColors.ink50
                          : LandingColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const LandingIcon(
                  LandingIcons.chevronDown,
                  size: 18,
                  color: LandingColors.ink62,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The States, as a landing sheet. Returns the chosen code, or null when
/// dismissed.
Future<String?> showOnboardingStateSheet(
  BuildContext context, {
  String? selected,
}) {
  return LandingSheet.show<String>(
    context,
    builder: (BuildContext ctx) => LandingSheet(
      title: kBillingStateQuestion,
      description: kBillingStateReason,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final BillingStateOption o in kBillingStateOptions)
            LandingPressable(
              onTap: () => Navigator.of(ctx).pop(o.code),
              selected: o.code == selected,
              semanticLabel: o.name,
              builder: (BuildContext context, bool pressed) => Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: LandingColors.hairline),
                  ),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          o.name,
                          style: LandingType.body(
                            16,
                            weight: o.code == selected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: pressed
                                ? LandingColors.ink62
                                : LandingColors.white,
                          ),
                        ),
                      ),
                      if (o.code == selected)
                        const LandingIcon(
                          LandingIcons.check,
                          size: 18,
                          color: LandingColors.lavender,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
