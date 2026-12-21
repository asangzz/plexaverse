import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/domain/pricing_repository.dart';
import '../../../pricing/presentation/widgets/billing_state_picker.dart';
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
  /// The picker is open in place of the State's name.
  bool _editing = false;

  /// The last change went through — "Saved." until the picker opens again.
  bool _justSaved = false;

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
    final String? label = data.stateName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const BillingMonoTitle('GST State'),
        const SizedBox(height: 12),
        if (_editing)
          BillingStateForm(
            source: BillingStateSource.settings,
            onSaved: (SavedBillingState _) => setState(() {
              _editing = false;
              _justSaved = true;
            }),
            onCancel: () => setState(() => _editing = false),
          )
        else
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
                            'Saved. Invoices from now on show '
                            '${label ?? 'it'}.',
                            style: LandingType.body(
                              13,
                              weight: FontWeight.w600,
                            ),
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
                  onPressed: () {
                    ref
                        .read(
                          billingStateSaveProvider(
                            BillingStateSource.settings,
                          ).notifier,
                        )
                        .reset();
                    setState(() {
                      _justSaved = false;
                      _editing = true;
                    });
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
