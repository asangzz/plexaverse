import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/image_sharing.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../pricing/domain/pricing_repository.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';

/// Settings → Billing → **Tax invoices**: the user's GST tax invoices, credit
/// notes and refund vouchers (TOKEN_AUTOPAY_SPEC.md §5.9) — the web's
/// `InvoiceList`.
///
/// With nothing to list it says so (the web's "No invoices yet"): when the
/// first invoice comes, or why there will be none — a TEST account, a pass
/// paid in dollars. Every figure is the server's: the number, the date it was issued,
/// and the GST-inclusive total.
///
/// **A document is opened in the app, never in a browser.** Its route needs
/// the bearer token, so a URL handed to a browser could only 401. The page is
/// fetched through the app's client and shown on [showTaxDocumentSheet].
class TaxDocumentsList extends ConsumerWidget {
  const TaxDocumentsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<TaxDocument>> documents = ref.watch(
      taxDocumentsProvider,
    );

    if (documents.hasError && !documents.isLoading) {
      return Padding(
        padding: EdgeInsets.only(top: SettingsSection.gap),
        child: SettingsSection(
          title: 'Invoices',
          boxed: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const UnavailableNote(
                message: 'We could not load your invoices.',
              ),
              const SizedBox(height: 8),
              SettingsPillButton(
                label: 'Try again',
                onPressed: () => ref.invalidate(taxDocumentsProvider),
              ),
            ],
          ),
        ),
      );
    }

    if (!documents.hasValue) return const SizedBox.shrink();
    final List<TaxDocument> list = documents.value!;
    if (list.isEmpty) return const _NoInvoicesYet();

    return Padding(
      padding: EdgeInsets.only(top: SettingsSection.gap),
      child: SettingsSection(
        title: 'Invoices',
        padded: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < list.length; i++) ...<Widget>[
              if (i > 0) const SettingsDivider(),
              _DocumentRow(document: list[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.document});

  final TaxDocument document;

  @override
  Widget build(BuildContext context) {
    final String label = document.kind.label;
    final String amount = documentRupees(document.totalPaise);
    final String issued = istDay(document.issuedAt);
    final TextStyle strong = LandingType.body(
      16,
      weight: FontWeight.w700,
      lineHeight: 22,
    );
    final TextStyle quiet = LandingType.body(
      14,
      lineHeight: 20,
      color: LandingColors.ink62,
    );

    return LandingPressable(
      onTap: () => showTaxDocumentSheet(context, document),
      semanticLabel: '$label ${document.number}, $issued, $amount. Open',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          color: pressed ? LandingColors.ghostHover : null,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              const SettingsIconTile(
                child: LandingIcon(SettingsGlyphs.receipt, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(label, style: strong),
                    const SizedBox(height: 2),
                    Text(document.number, style: quiet),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(amount, style: strong),
                  const SizedBox(height: 2),
                  Text(issued, style: quiet),
                ],
              ),
              const SizedBox(width: 8),
              const LandingIcon(
                SettingsGlyphs.chevron,
                size: 18,
                color: LandingColors.ink45,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens [document] on a sheet: fetched with the user's token, read as text,
/// and offered whole to the share sheet.
Future<void> showTaxDocumentSheet(BuildContext context, TaxDocument document) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0x00000000),
      barrierColor: const Color(0xB3000000),
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext _) => TaxDocumentSheet(document: document),
    );

/// One tax document, in the app.
///
/// **Text, because the app has no HTML view.** It depends on no web view and
/// no HTML renderer, and none was added for this, so the printable page is
/// read as its words and figures ([taxDocumentLines]). The page itself —
/// the one that prints or saves as PDF — leaves through **Save or share**, as
/// the `.html` file the web's Download link gives.
class TaxDocumentSheet extends ConsumerStatefulWidget {
  const TaxDocumentSheet({required this.document, super.key});

  final TaxDocument document;

  @override
  ConsumerState<TaxDocumentSheet> createState() => _TaxDocumentSheetState();
}

class _TaxDocumentSheetState extends ConsumerState<TaxDocumentSheet> {
  bool _sharing = false;
  String? _shareError;

  Future<void> _share(String html) async {
    setState(() {
      _sharing = true;
      _shareError = null;
    });
    final ShareResult result = await ref
        .read(imageSharingProvider)
        .shareTextFile(
          contents: html,
          fileName: widget.document.fileName,
          text: '${widget.document.kind.label} ${widget.document.number}',
        );
    if (!mounted) return;
    setState(() {
      _sharing = false;
      _shareError = result is ShareFailed
          ? 'We could not open the share sheet. Try again.'
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TaxDocument document = widget.document;
    final AsyncValue<String> page = ref.watch(
      taxDocumentHtmlProvider(document.id),
    );
    final String? html = page.hasValue && !page.hasError ? page.value : null;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      expand: false,
      builder: (BuildContext ctx, ScrollController scroll) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              LandingColors.inkCardTop,
              LandingColors.inkCardBottom,
            ],
          ),
          border: Border(top: BorderSide(color: LandingColors.glassLine)),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LandingSize.panelRadius),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        document.kind.label,
                        style: LandingType.display(
                          22,
                          em: -0.035,
                          lineHeight: 26,
                        ),
                      ),
                    ),
                  ),
                  if (html != null)
                    SettingsPillButton(
                      label: 'Save or share',
                      white: true,
                      busy: _sharing,
                      onPressed: _sharing ? null : () => _share(html),
                    ),
                ],
              ),
              if (_shareError != null) ...<Widget>[
                const SizedBox(height: 8),
                Semantics(liveRegion: true, child: SettingsNote(_shareError!)),
              ],
              const SizedBox(height: 16),
              Expanded(child: _body(page, html, scroll)),
            ],
          ),
        ),
      ),
    );
  }

  /// Always a scroll view on the sheet's own controller, so dragging the
  /// body drags the sheet in every state. A column, not a lazy list: a
  /// document is a page of a few dozen lines, and all of it is the content.
  Widget _body(AsyncValue<String> page, String? html, ScrollController scroll) {
    final List<Widget> children;
    if (page.hasError && !page.isLoading) {
      children = <Widget>[
        const UnavailableNote(message: 'We could not load this document.'),
        const SizedBox(height: 12),
        SettingsPillButton(
          label: 'Try again',
          onPressed: () =>
              ref.invalidate(taxDocumentHtmlProvider(widget.document.id)),
        ),
      ];
    } else if (html == null) {
      children = const <Widget>[SectionSkeleton(lines: 6)];
    } else {
      children = <Widget>[
        const SettingsNote('Save or share it to print it or keep a PDF.'),
        const SizedBox(height: 16),
        for (final TaxDocumentLine line in taxDocumentLines(html))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Line(line: line),
          ),
      ];
    }
    final Widget body = SingleChildScrollView(
      controller: scroll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
    return html == null ? body : SelectionArea(child: body);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.line});

  final TaxDocumentLine line;

  @override
  Widget build(BuildContext context) {
    final String? value = line.value;
    final TextStyle body = LandingType.body(15, lineHeight: 21);
    if (value == null) {
      return Text(
        line.text,
        style: line.heading
            ? LandingType.display(18, em: -0.03, lineHeight: 23)
            : body,
      );
    }
    // A table row of the page: the label, and its amount on the right.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: Text(line.text, style: body)),
        const SizedBox(width: 12),
        Text(
          value,
          style: LandingType.body(15, weight: FontWeight.w700, lineHeight: 21),
        ),
      ],
    );
  }
}

/// The web's empty state: "No invoices yet" with the line that fits — a TEST
/// account, a dollar pass, the free month's first debit, or the general one.
class _NoInvoicesYet extends ConsumerWidget {
  const _NoInvoicesYet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AutopayStatus? autopay = ref.watch(autopayStatusProvider).value;
    final PlanFacts? facts = ref.watch(planFactsProvider).value;
    final bool onToken = autopay?.rail == 'token';
    final DateTime? firstDebit = onToken && (autopay?.inTrial ?? false)
        ? autopay?.nextChargeAt
        : null;
    final bool dollarPass = !onToken && (facts?.dollarPass ?? false);
    final String line = (facts?.testAccount ?? false)
        ? 'Payments on this account are test payments: each gets an emailed '
              'copy marked TEST, not a GST invoice.'
        : dollarPass
        ? 'Your 30-day pass was paid in US dollars. GST invoices are only for '
              'payments in rupees, so it has none here.'
        : firstDebit != null
        ? 'Your first GST invoice appears here after the debit on '
              '${istDay(firstDebit)}, to view, print or download. We email it '
              'to you as well.'
        : 'Your GST invoices appear here after each payment, to view, print '
              'or download. We email them to you as well.';
    return Padding(
      padding: EdgeInsets.only(top: SettingsSection.gap),
      child: SettingsSection(
        title: 'Invoices',
        boxed: false,
        child: _EmptyBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'No invoices yet',
                style: LandingType.body(
                  15,
                  weight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 6),
              SettingsNote(line),
            ],
          ),
        ),
      ),
    );
  }
}

/// The empty state's box: 20px radius, a quiet 16% line, 16 / 14 padding.
/// (The web's dashed edge; Flutter draws no dashed border, so a solid hairline.)
class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0x29FFFFFF)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}
