import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/zave/zave_kit.dart' show ZaveButtonKind;
import '../../application/billing_state_controller.dart';
import '../../domain/pricing_repository.dart';

/// "Which State are you in?" — the buyer's GST State, the web's
/// `components/billing/BillingStatePicker.tsx`.
///
/// ONE PICKER, EVERY PLACE: onboarding's step before the plan, Settings →
/// Billing, and inline before a payment (the plan step, Pricing, Settings'
/// way back). The same list, sentence and rule everywhere.
///
/// PRE-SELECTED, NEVER SUBMITTED FOR THEM. It starts on [preset] — the State
/// on record, else the one the server's region points at — and only the
/// button sends it, which stays disabled while nothing is chosen. So the
/// record is always the buyer's own choice.
///
/// A web `<select>` becomes a field that opens a sheet of the States: a
/// 36-line dropdown is not a phone control.
///
/// Holds only what the buyer has picked and not yet sent. Whether a save is
/// running, and why one failed, belong to whoever saves ([busy], [error]):
/// onboarding's chat, or [BillingStateForm].
class BillingStatePicker extends StatefulWidget {
  const BillingStatePicker({
    required this.onSubmit,
    this.preset,
    this.busy = false,
    this.error,
    this.submitLabel = 'Save',
    this.submitKind = ZaveButtonKind.primary,
    this.showQuestion = false,
    this.onCancel,
    super.key,
  });

  /// Called with a declarable code only — never an empty choice.
  final ValueChanged<String> onSubmit;

  /// What the field shows until the buyer picks: the State on record, else
  /// the server's suggestion, else nothing.
  final String? preset;

  /// A save is running: the controls hold still.
  final bool busy;

  /// Why the last save did not go through, in one sentence.
  final String? error;

  /// The button's words. "Continue" in onboarding, "Save and continue"
  /// before a payment.
  final String submitLabel;

  /// Kept for callers (onboarding, the way back). In the Landing kit every
  /// submit is the white primary button, so it no longer changes the look.
  final ZaveButtonKind submitKind;

  /// Print the question as a heading. Onboarding leaves it to Plexa's line
  /// above the panel.
  final bool showQuestion;

  /// A secondary "Cancel", for Settings' change and the inline checkout ask.
  final VoidCallback? onCancel;

  /// The field's label — the web's `<label>`.
  static const String fieldLabel = 'State or Union Territory';

  /// What the field says before anything is chosen.
  static const String placeholder = 'Choose your State or UT';

  @override
  State<BillingStatePicker> createState() => _BillingStatePickerState();
}

class _BillingStatePickerState extends State<BillingStatePicker> {
  /// Null until the buyer picks; until then the field shows [preset].
  String? _picked;

  String? get _value => _picked ?? widget.preset;

  Future<void> _choose() async {
    final String? code = await showBillingStateSheet(context, selected: _value);
    if (code == null || !mounted) return;
    setState(() => _picked = code);
  }

  @override
  Widget build(BuildContext context) {
    final String? value = _value;
    final String? name = billingStateName(value);
    final bool chosen = isBillingStateCode(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (widget.showQuestion) ...<Widget>[
          Semantics(
            header: true,
            child: Text(
              kBillingStateQuestion,
              style: LandingType.display(20, em: -0.035, lineHeight: 24),
            ),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          kBillingStateReason,
          style: LandingType.body(
            15,
            lineHeight: 23,
            color: LandingColors.ink62,
          ),
        ),
        const SizedBox(height: 14),
        ExcludeSemantics(
          child: Text(
            BillingStatePicker.fieldLabel,
            style: LandingType.body(
              14,
              weight: FontWeight.w700,
              lineHeight: 18,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LandingPressable(
          key: const ValueKey<String>('billing-state-field'),
          onTap: widget.busy ? null : _choose,
          semanticLabel:
              '${BillingStatePicker.fieldLabel}: '
              '${name ?? BillingStatePicker.placeholder}',
          builder: (BuildContext context, bool pressed) => ExcludeSemantics(
            child: Container(
              height: LandingSize.fieldHeight,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: pressed ? LandingColors.ghostHover : LandingColors.glass,
                border: Border.all(color: LandingColors.fieldLine),
                borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      name ?? BillingStatePicker.placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(
                        16,
                        lineHeight: 22,
                        color: name == null
                            ? LandingColors.ink45
                            : LandingColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const LandingIcon(
                    _chevronDown,
                    size: 18,
                    color: LandingColors.ink55,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.error != null) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.error!,
              style: LandingType.body(
                14,
                weight: FontWeight.w600,
                lineHeight: 20,
                color: LandingColors.error,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        // Full width and stacked: "Save and continue" beside a Cancel does
        // not fit a phone's card.
        PrimaryButton(
          expand: true,
          size: LandingButtonSize.lg,
          label: widget.busy ? 'Saving…' : widget.submitLabel,
          busy: widget.busy,
          // Disabled while nothing is chosen: the record must be the
          // buyer's own choice, never an empty one. While busy the button
          // takes no tap — its spinner is the news.
          onPressed: chosen ? () => widget.onSubmit(value!) : null,
        ),
        if (widget.onCancel != null) ...<Widget>[
          const SizedBox(height: 10),
          GhostButton(
            label: 'Cancel',
            expand: true,
            onPressed: widget.busy ? null : widget.onCancel,
          ),
        ],
      ],
    );
  }
}

const LandingGlyph _chevronDown = LandingGlyph('<path d="M6 9l6 6 6-6"/>');

/// The States, as a sheet. Returns the chosen code, or null when dismissed.
Future<String?> showBillingStateSheet(
  BuildContext context, {
  String? selected,
}) {
  return LandingSheet.show<String>(
    context,
    builder: (BuildContext sheetContext) => _StateSheet(selected: selected),
  );
}

/// The boards' GST sheet: "Find your State", then one row per State or UT
/// (52 high, 20 corners; the chosen one lavender).
class _StateSheet extends StatefulWidget {
  const _StateSheet({this.selected});

  final String? selected;

  @override
  State<_StateSheet> createState() => _StateSheetState();
}

class _StateSheetState extends State<_StateSheet> {
  final TextEditingController _find = TextEditingController();

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _find.text.trim().toLowerCase();
    final List<BillingStateOption> options = <BillingStateOption>[
      for (final BillingStateOption o in kBillingStateOptions)
        if (q.isEmpty || o.name.toLowerCase().contains(q)) o,
    ];
    return LandingSheet(
      title: kBillingStateQuestion,
      description: kBillingStateReason,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'Find your State',
            hideLabel: true,
            placeholder: 'Find your State',
            controller: _find,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          for (final BillingStateOption o in options) ...<Widget>[
            _StateRow(
              option: o,
              selected: o.code == widget.selected,
              onTap: () => Navigator.of(context).pop(o.code),
            ),
            const SizedBox(height: 6),
          ],
          if (options.isEmpty)
            Semantics(
              liveRegion: true,
              child: Text(
                'No State or UT matches that.',
                style: LandingType.body(
                  14,
                  lineHeight: 20,
                  color: LandingColors.ink62,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StateRow extends StatelessWidget {
  const _StateRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final BillingStateOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: option.name,
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      LandingColors.lavenderTabTop,
                      LandingColors.lavenderTabBottom,
                    ],
                  )
                : null,
            color: selected
                ? null
                : (pressed ? LandingColors.ghostHover : LandingColors.glass),
            border: Border.all(
              color: selected
                  ? const Color(0x00000000)
                  : LandingColors.glassLine,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  option.name,
                  style: LandingType.body(
                    16,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    lineHeight: 22,
                    color: selected
                        ? LandingColors.lavenderInk
                        : LandingColors.white,
                  ),
                ),
              ),
              if (selected)
                const LandingIcon(
                  LandingIcons.check,
                  size: 18,
                  color: LandingColors.lavenderInk,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [BillingStatePicker] that saves for itself, through [BillingStateSave] —
/// for Settings and the inline asks on Pricing and Settings' way back.
/// Onboarding's chat saves through its own controller instead, because its
/// State is one more answer in the conversation.
///
/// Pre-selected from `GET /user/billing-state`: the State on record, else
/// the server's region.
class BillingStateForm extends ConsumerWidget {
  const BillingStateForm({
    required this.source,
    required this.onSaved,
    this.onCancel,
    this.showQuestion = false,
    this.submitLabel = 'Save',
    this.submitKind = ZaveButtonKind.primary,
    super.key,
  });

  final BillingStateSource source;

  /// The State is on record. Before a payment, the caller runs that payment
  /// again; it now goes straight through.
  final ValueChanged<SavedBillingState> onSaved;

  final VoidCallback? onCancel;
  final bool showQuestion;
  final String submitLabel;
  final ZaveButtonKind submitKind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BillingState? onRecord = ref.watch(billingStateProvider).value;
    final AsyncValue<SavedBillingState?> save = ref.watch(
      billingStateSaveProvider(source),
    );
    return BillingStatePicker(
      preset: onRecord?.preset,
      busy: save.isLoading,
      error: save.hasError && !save.isLoading
          ? billingStateSaveError(save.error!)
          : null,
      submitLabel: submitLabel,
      submitKind: submitKind,
      showQuestion: showQuestion,
      onSubmit: (String code) async {
        final SavedBillingState? saved = await ref
            .read(billingStateSaveProvider(source).notifier)
            .save(code);
        // Left the screen meanwhile: the State is saved, and the payment it
        // was asked for is not run behind their back.
        if (saved == null || !context.mounted) return;
        onSaved(saved);
      },
      onCancel: onCancel == null
          ? null
          : () {
              ref.read(billingStateSaveProvider(source).notifier).reset();
              onCancel!();
            },
    );
  }
}
