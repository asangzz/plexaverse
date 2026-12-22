import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/domain/billing_state.dart';
import '../../../pricing/domain/pricing_repository.dart';
import 'gstin_section.dart';
import 'plan_billing_parts.dart' show BillingGlassPill, BillingMonoTitle;
import 'settings_section.dart';

/// Settings → Billing → **Your State** — the buyer's GST State, shown and
/// changeable (the web's `GstDetailsPanel`).
///
/// Asked in onboarding and before a payment when missing; here it can be
/// seen and changed at any time (source `settings`). Changing it moves only
/// invoices issued afterwards — every issued document keeps the State it was
/// issued with — and the row says so.
///
/// Shown to an India account (the server's reading of the region) or to
/// anyone with a State on record; a buyer abroad pays in dollars and has no
/// GST State to show. Nothing at all while it loads or when it cannot be
/// read — the State is never a reason to put an error under someone's plan.
class BillingStateRow extends ConsumerStatefulWidget {
  const BillingStateRow({super.key});

  @override
  ConsumerState<BillingStateRow> createState() => _BillingStateRowState();
}

class _BillingStateRowState extends ConsumerState<BillingStateRow> {
  /// The last change went through — "Saved." until Change is tapped again.
  bool _justSaved = false;

  Future<void> _change(BillingState data) async {
    ref
        .read(billingStateSaveProvider(BillingStateSource.settings).notifier)
        .reset();
    setState(() => _justSaved = false);
    final bool? saved = await LandingSheet.show<bool>(
      context,
      builder: (BuildContext _) => GstStateSheet(
        onRecord: data.stateCode,
        suggested: data.stateCode == null ? data.suggestedStateCode : null,
      ),
    );
    if (saved == true && mounted) setState(() => _justSaved = true);
  }

  @override
  Widget build(BuildContext context) {
    final BillingState? data = ref.watch(billingStateProvider).value;
    if (data == null || !(data.isIndia || data.declared)) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(top: SettingsSection.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _stateSection(data),
          SizedBox(height: SettingsSection.gap),
          // The buyer's optional GSTIN (lib/gstin.ts), below the State.
          const GstinSection(),
        ],
      ),
    );
  }

  Widget _stateSection(BillingState data) {
    final String? code = data.stateCode;
    final String? label = code == null ? null : gstStateLabel(code);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const BillingMonoTitle('GST State'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            border: Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label ?? 'Not set yet',
                      style: LandingType.body(17, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    SettingsNote(
                      label != null
                          ? 'Printed on your invoices. A change applies to '
                                'future invoices only.'
                          : kBillingStateReason,
                    ),
                    if (_justSaved) ...<Widget>[
                      const SizedBox(height: 4),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'Saved. Invoices from now on show ${label ?? 'it'}.',
                          style: LandingType.body(13, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BillingGlassPill(
                label: label != null ? 'Change' : 'Add your State',
                semanticLabel: label != null
                    ? 'Change your GST State'
                    : 'Add your GST State',
                onPressed: () => _change(data),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Maharashtra (27)" — the web's `stateLabel`.
String gstStateLabel(String code) =>
    '${billingStateName(code) ?? code} ($code)';

/// The States a search shows, by name or code, [pinned] first — the web's
/// `filterStates`.
List<BillingStateOption> filterGstStates(String query, String? pinned) {
  final String q = query.trim().toLowerCase();
  final List<BillingStateOption> all = <BillingStateOption>[
    for (final BillingStateOption o in kBillingStateOptions)
      if (q.isEmpty || o.name.toLowerCase().contains(q) || o.code.contains(q))
        o,
  ];
  if (pinned == null) return all;
  return <BillingStateOption>[
    ...all.where((BillingStateOption o) => o.code == pinned),
    ...all.where((BillingStateOption o) => o.code != pinned),
  ];
}

/// Settings' "Your GST State" — the web's `StatePickerDialog` with source
/// `settings` (its `variant="sheet"`): "Find your State", the States as rows
/// with the one on record (or the region's suggestion) first and selected,
/// and Cancel / Save. Nothing is saved until Save; pops `true` once saved.
class GstStateSheet extends ConsumerStatefulWidget {
  const GstStateSheet({this.onRecord, this.suggested, super.key});

  /// The State on record, if any.
  final String? onRecord;

  /// The region's suggestion, used only when nothing is on record.
  final String? suggested;

  @override
  ConsumerState<GstStateSheet> createState() => _GstStateSheetState();
}

class _GstStateSheetState extends ConsumerState<GstStateSheet> {
  final TextEditingController _query = TextEditingController();
  String? _picked;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _submit(String code) async {
    final SavedBillingState? saved = await ref
        .read(billingStateSaveProvider(BillingStateSource.settings).notifier)
        .save(code);
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<SavedBillingState?> save = ref.watch(
      billingStateSaveProvider(BillingStateSource.settings),
    );
    final bool saving = save.isLoading;
    final String? onRecord = widget.onRecord;
    final String? pinned = onRecord ?? widget.suggested;
    final String? value = _picked ?? pinned;
    final bool chosen = isBillingStateCode(value);
    final List<BillingStateOption> options = filterGstStates(
      _query.text,
      pinned,
    );
    return LandingSheet(
      title: 'Your GST State',
      description:
          'Printed on your GST invoices. A change applies to future invoices '
          'only${onRecord != null ? '; invoices already issued keep ${gstStateLabel(onRecord)}' : ''}.',
      footer: <Widget>[
        GhostButton(
          label: 'Cancel',
          onPressed: saving ? null : () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: saving ? 'Saving…' : 'Save',
          busy: saving,
          onPressed: chosen && !saving ? () => _submit(value!) : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'Find your State',
            placeholder: 'Type a name or code, e.g. Karnataka',
            controller: _query,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 248,
            child: options.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      'No State or Union Territory matches that.',
                      style: LandingType.body(14, color: LandingColors.ink62),
                    ),
                  )
                : ListView.separated(
                    itemCount: options.length,
                    separatorBuilder: (BuildContext _, int _) =>
                        const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int i) {
                      final BillingStateOption o = options[i];
                      final String? note = o.code == onRecord
                          ? 'Now'
                          : o.code == widget.suggested
                          ? 'Suggested from your region'
                          : null;
                      return _GstStateRow(
                        label: gstStateLabel(o.code),
                        note: note,
                        // The web prints the region's suggestion under the
                        // name, and "Now" at the row's end.
                        noteBelow: o.code != onRecord && note != null,
                        selected: o.code == value,
                        onTap: saving
                            ? null
                            : () => setState(() => _picked = o.code),
                      );
                    },
                  ),
          ),
          if (save.hasError && !saving) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                billingStateSaveError(save.error!),
                style: LandingType.body(
                  14,
                  weight: FontWeight.w600,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One State as the web's radio row: lavender when chosen.
class _GstStateRow extends StatelessWidget {
  const _GstStateRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
    this.noteBelow = false,
  });

  final String label;
  final String? note;
  final bool noteBelow;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color ink = selected
        ? LandingColors.lavenderInk
        : LandingColors.white;
    return LandingPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: note == null ? label : '$label, $note',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
            border: selected
                ? null
                : Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      style: LandingType.body(
                        15,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    if (note != null && noteBelow)
                      Text(note!, style: LandingType.body(13, color: ink)),
                  ],
                ),
              ),
              if (note != null && !noteBelow) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  note!,
                  style: LandingType.body(
                    13,
                    weight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
