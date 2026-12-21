import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import 'plan_billing_parts.dart' show BillingGlassPill, BillingMonoTitle;
import 'settings_section.dart';

/// The web's GSTIN_COPY (lib/gstin.ts), word for word.
abstract final class GstinCopy {
  static const String title = 'GSTIN for business invoices';
  static const String offer =
      'Buying for a registered business? Add your GSTIN';
  static const String reason =
      'For a business registered for GST: your invoices then carry its '
      'GSTIN, legal name and address, so it can claim the GST as input tax '
      'credit. Optional.';
  static const String futureOnly =
      'It applies to invoices issued from now on; invoices already issued do '
      'not change.';
  static const String legalNameMissing =
      'Enter the legal name on the GST registration.';
  static const String addressMissing =
      'Enter the address on the GST registration.';
  static const String saved = 'Saved. Invoices from now on carry your GSTIN.';
  static const String removed =
      'Removed. Invoices from now on go to you as an unregistered buyer.';
}

/// GST details → **GSTIN** (LandingBillingGst, the web's GstDetailsPanel):
/// the buyer's optional GST registration, with Add / Change opening the
/// GSTIN sheet. Checked by the server (format, check character, State).
class GstinSection extends ConsumerStatefulWidget {
  const GstinSection({super.key});

  @override
  ConsumerState<GstinSection> createState() => _GstinSectionState();
}

class _GstinSectionState extends ConsumerState<GstinSection> {
  String? _status;

  Future<void> _edit(BuyerGstin? current) async {
    setState(() => _status = null);
    final String? outcome = await LandingSheet.show<String>(
      context,
      builder: (BuildContext _) =>
          GstinSheet(current: current, source: 'settings'),
    );
    if (!mounted || outcome == null) return;
    setState(() => _status = outcome);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<BuyerGstin?> gstin = ref.watch(buyerGstinProvider);
    if (gstin.hasError && !gstin.hasValue) return const SizedBox.shrink();
    if (!gstin.hasValue) return const SectionSkeleton(lines: 2);
    final BuyerGstin? value = gstin.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const BillingMonoTitle('GSTIN'),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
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
                        if (value != null) ...<Widget>[
                          Text(
                            value.gstin,
                            style: LandingType.mono(
                              16,
                              weight: FontWeight.w700,
                              em: 0.04,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(value.legalName, style: LandingType.body(14)),
                          const SizedBox(height: 4),
                          const SettingsNote(
                            'Printed on your invoices with the registered '
                            'address. A change applies to future invoices only.',
                          ),
                        ] else ...<Widget>[
                          Text(
                            'None',
                            style: LandingType.body(
                              17,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const SettingsNote(GstinCopy.reason),
                        ],
                        if (_status != null) ...<Widget>[
                          const SizedBox(height: 6),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _status!,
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
                    label: value == null ? 'Add GSTIN' : 'Change',
                    semanticLabel: value == null
                        ? 'Add your GSTIN'
                        : 'Change or remove your GSTIN',
                    onPressed: () => _edit(value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The GSTIN sheet (the web's GstinDialog): the GSTIN, the legal name and
/// the registered address — all three or none (Rule 46(e)) — and, with one
/// on file, "Remove my GSTIN". Pops with the status line to show.
class GstinSheet extends ConsumerStatefulWidget {
  const GstinSheet({required this.current, required this.source, super.key});

  final BuyerGstin? current;

  /// `settings` | `checkout`.
  final String source;

  @override
  ConsumerState<GstinSheet> createState() => _GstinSheetState();
}

class _GstinSheetState extends ConsumerState<GstinSheet> {
  late final TextEditingController _gstin = TextEditingController(
    text: widget.current?.gstin ?? '',
  );
  late final TextEditingController _name = TextEditingController(
    text: widget.current?.legalName ?? '',
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.current?.address ?? '',
  );
  Map<String, String> _fields = const <String, String>{};
  String? _problem;

  @override
  void dispose() {
    _gstin.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final Map<String, String> local = <String, String>{
      if (_gstin.text.trim().length != 15)
        'gstin':
            'That is not a valid GSTIN. Check it against your registration '
            'certificate — 15 characters, like 29ABCDE1234F1Z5.',
      if (_name.text.trim().isEmpty) 'legalName': GstinCopy.legalNameMissing,
      if (_address.text.trim().isEmpty) 'address': GstinCopy.addressMissing,
    };
    if (local.isNotEmpty) {
      setState(() {
        _fields = local;
        _problem = null;
      });
      return;
    }
    setState(() {
      _fields = const <String, String>{};
      _problem = null;
    });
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .saveGstin(
          gstin: _gstin.text.trim().toUpperCase(),
          legalName: _name.text.trim(),
          address: _address.text.trim(),
          source: widget.source,
        );
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop(GstinCopy.saved);
      return;
    }
    setState(() {
      _fields = r.fields;
      _problem = r.fields.isEmpty ? r.message : null;
    });
  }

  Future<void> _remove() async {
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .removeGstin();
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop(GstinCopy.removed);
    } else {
      setState(() => _problem = r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> open = ref.watch(accountExtrasWriteProvider);
    final bool saving = open.contains(AccountExtrasKey.gstin);
    final bool removing = open.contains(AccountExtrasKey.gstinRemove);
    return LandingSheet(
      title: widget.current == null ? 'Add your GSTIN' : 'Your GSTIN',
      description: '${GstinCopy.reason} ${GstinCopy.futureOnly}',
      footer: <Widget>[
        PrimaryButton(
          label: 'Save',
          busy: saving,
          onPressed: saving || removing ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'GSTIN',
            hint: '15 characters, from your GST registration certificate.',
            placeholder: '29ABCDE1234F1Z5',
            controller: _gstin,
            error: _fields['gstin'],
            maxLength: 15,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z]')),
            ],
          ),
          const SizedBox(height: 14),
          LandingField(
            label: 'Legal name',
            hint: 'As on the GST registration.',
            controller: _name,
            error: _fields['legalName'],
            maxLength: 100,
            autofillHints: const <String>[AutofillHints.organizationName],
          ),
          const SizedBox(height: 14),
          LandingField(
            label: 'Registered address',
            hint: 'As on the GST registration. Printed on the invoice.',
            controller: _address,
            error: _fields['address'],
            multiline: true,
            minLines: 3,
            maxLength: 300,
            autofillHints: const <String>[AutofillHints.fullStreetAddress],
          ),
          if (_problem != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(liveRegion: true, child: SettingsNote(_problem!)),
          ],
          if (widget.current != null) ...<Widget>[
            const SizedBox(height: 14),
            Center(
              child: QuietButton(
                label: 'Remove my GSTIN',
                busy: removing,
                onPressed: saving || removing ? null : _remove,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The line beside an India payment (the web's GstinCheckoutLine): with a
/// GSTIN on file, who the GST invoice goes to and "Change"; without one, the
/// offer to add it. Only for an India buyer with a State on record; nothing
/// while it loads or when it cannot be read — never a reason to block a
/// payment.
class GstinCheckoutLine extends ConsumerWidget {
  const GstinCheckoutLine({required this.isIndia, this.stateCode, super.key});

  final bool isIndia;
  final String? stateCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isIndia || stateCode == null) return const SizedBox.shrink();
    final AsyncValue<BuyerGstin?> gstin = ref.watch(buyerGstinProvider);
    if (!gstin.hasValue) return const SizedBox.shrink();
    final BuyerGstin? value = gstin.value;
    void open() => LandingSheet.show<String>(
      context,
      builder: (BuildContext _) =>
          GstinSheet(current: value, source: 'checkout'),
    );
    final TextStyle base = LandingType.body(
      13,
      lineHeight: 21,
      color: LandingColors.ink62,
    );
    final TextStyle link = base.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: LandingColors.white.withValues(alpha: 0.4),
    );
    if (value == null) {
      return Center(
        child: LandingPressable(
          isButton: true,
          onTap: open,
          builder: (BuildContext _, bool _) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Text(
                GstinCopy.offer,
                textAlign: TextAlign.center,
                style: link,
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      children: <Widget>[
        Text.rich(
          TextSpan(
            style: base,
            children: <InlineSpan>[
              const TextSpan(text: 'GST invoice to '),
              TextSpan(
                text: value.legalName,
                style: base.copyWith(
                  color: LandingColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const TextSpan(text: ' · GSTIN '),
              TextSpan(
                text: value.gstin,
                style: LandingType.mono(13, color: LandingColors.white),
              ),
              const TextSpan(text: '.'),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        LandingPressable(
          onTap: open,
          semanticLabel: 'Change your GSTIN',
          builder: (BuildContext _, bool _) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Center(child: Text('Change', style: link)),
          ),
        ),
      ],
    );
  }
}
