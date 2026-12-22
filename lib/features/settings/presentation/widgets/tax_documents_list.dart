import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/image_sharing.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../pricing/domain/pricing_repository.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import 'plan_billing_parts.dart'
    show BillingGlassPill, BillingMonoTitle, GlassBox;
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
  const TaxDocumentsList({this.fromNotice = false, super.key});

  /// Opened from an invoice's notice (`?section=invoices`, the web's
  /// `#invoices`): the newest document carries "From your notice" on the
  /// highlighted box.
  final bool fromNotice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<TaxDocument>> documents = ref.watch(
      taxDocumentsProvider,
    );

    final Widget body;
    if (documents.hasError && !documents.hasValue && !documents.isLoading) {
      body = Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'We could not load your invoices',
              style: LandingType.body(17, weight: FontWeight.w700, height: 1.4),
            ),
            const SizedBox(height: 8),
            const SettingsNote(
              'Nothing about your plan or AutoPay has changed. Your invoices '
              'are also in the emails we sent for each payment.',
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Try again',
              expand: true,
              onPressed: () => ref.invalidate(taxDocumentsProvider),
            ),
          ],
        ),
      );
    } else if (!documents.hasValue) {
      body = const ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LandingSkeleton(width: 160, height: 20),
            SizedBox(height: 8),
            LandingSkeleton(height: 16),
          ],
        ),
      );
    } else if (documents.value!.isEmpty) {
      body = const _NoInvoicesYet();
    } else {
      final List<TaxDocument> list = documents.value!;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < list.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            _DocumentCard(document: list[i], fromNotice: fromNotice && i == 0),
          ],
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: SettingsSection.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const BillingMonoTitle('Invoices'),
          const SizedBox(height: 14),
          body,
        ],
      ),
    );
  }
}

/// "GST invoice. Pays for 9 Dec – 8 Jan, including GST." — the web's
/// `invoiceLine`, with the period's ends as the document prints them.
String invoiceLine(TaxDocument doc) {
  final String kind = switch (doc.kind) {
    TaxDocumentKind.invoice => 'GST invoice',
    TaxDocumentKind.creditNote => 'Credit note',
    TaxDocumentKind.refundVoucher => 'Refund voucher',
    TaxDocumentKind.other => 'Tax document',
  };
  final DateTime? from = doc.periodFrom;
  final DateTime? to = doc.periodTo;
  if (doc.kind == TaxDocumentKind.invoice && from != null && to != null) {
    return '$kind. Pays for ${istDay(from)} – ${istDay(to)}, including GST.';
  }
  return '$kind.';
}

/// One document — the web's `InvoiceDoc`: its date and number, the amount,
/// what it is, and View or print / Download.
class _DocumentCard extends ConsumerWidget {
  const _DocumentCard({required this.document, required this.fromNotice});

  final TaxDocument document;
  final bool fromNotice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String number = document.number;
    return GlassBox(
      highlight: fromNotice,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (fromNotice) ...<Widget>[
            const LandingChip(label: 'From your notice', dot: LandingColors.xp),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Text(
                  '${istDay(document.issuedAt)} · $number',
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                rupeesFromPaise(document.totalPaise),
                style: LandingType.display(24, em: -0.02, height: 1.1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SettingsNote(invoiceLine(document)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              BillingGlassPill(
                label: 'View or print',
                glyph: SettingsGlyphs.document,
                semanticLabel: 'View or print $number',
                onPressed: () => showTaxDocumentSheet(context, document),
              ),
              BillingGlassPill(
                label: 'Download',
                glyph: SettingsGlyphs.download,
                semanticLabel: 'Download $number',
                onPressed: () => downloadTaxDocument(context, ref, document),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The web's Download link, in one step: the page is fetched with the
/// user's token and handed straight to the share sheet (Save to Files,
/// Drive …) as the `.html` file the web downloads — no document sheet on the
/// way. A phone has no Downloads folder an app may write to without asking,
/// so the share sheet is where the file is saved.
Future<void> downloadTaxDocument(
  BuildContext context,
  WidgetRef ref,
  TaxDocument document,
) async {
  final ImageSharingService sharing = ref.read(imageSharingProvider);
  final String html;
  // Held for the length of the read: the page's provider is autoDispose.
  final ProviderSubscription<AsyncValue<String>> hold = ref.listenManual(
    taxDocumentHtmlProvider(document.id),
    (_, _) {},
  );
  try {
    html = await ref.read(taxDocumentHtmlProvider(document.id).future);
  } on Object {
    hold.close();
    if (context.mounted) {
      showSettingsMessage(context, 'We could not load this document.');
    }
    return;
  }
  hold.close();
  final ShareResult result = await sharing.shareTextFile(
    contents: html,
    fileName: document.fileName,
    text: '${document.kind.label} ${document.number}',
  );
  if (result is ShareFailed && context.mounted) {
    showSettingsMessage(
      context,
      'We could not open the share sheet. Try again.',
    );
  }
}

/// Opens [document] on a sheet: fetched with the user's token, read as text,
/// and offered whole to the share sheet.
///
/// [download] is the web's Download link: once the page has loaded it goes
/// straight to the share sheet (Save to Files / Drive), as a download would.
Future<void> showTaxDocumentSheet(
  BuildContext context,
  TaxDocument document, {
  bool download = false,
}) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: const Color(0x00000000),
  barrierColor: const Color(0xB3000000),
  isScrollControlled: true,
  useSafeArea: true,
  builder: (BuildContext _) =>
      TaxDocumentSheet(document: document, download: download),
);

/// One tax document, in the app.
///
/// **Text, because the app has no HTML view.** It depends on no web view and
/// no HTML renderer, and none was added for this, so the printable page is
/// read as its words and figures ([taxDocumentLines]). The page itself —
/// the one that prints or saves as PDF — leaves through **Save or share**, as
/// the `.html` file the web's Download link gives.
class TaxDocumentSheet extends ConsumerStatefulWidget {
  const TaxDocumentSheet({
    required this.document,
    this.download = false,
    super.key,
  });

  final TaxDocument document;

  /// Opened by Download: hand the page to the share sheet once it loads.
  final bool download;

  @override
  ConsumerState<TaxDocumentSheet> createState() => _TaxDocumentSheetState();
}

class _TaxDocumentSheetState extends ConsumerState<TaxDocumentSheet> {
  bool _sharing = false;
  String? _shareError;

  /// Download has already handed the page over once.
  bool _downloaded = false;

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
    if (widget.download && html != null && !_downloaded) {
      _downloaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _share(html);
      });
    }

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
    return _EmptyBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'No invoices yet',
            style: LandingType.body(15, weight: FontWeight.w700, height: 1.45),
          ),
          const SizedBox(height: 6),
          SettingsNote(line),
        ],
      ),
    );
  }
}

/// The empty state's box — the web's `rounded-[20px] border border-dashed
/// border-white/[0.16] px-4 py-3.5`.
class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LandingDashedBox(
    color: const Color(0x29FFFFFF),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: SizedBox(width: double.infinity, child: child),
  );
}
