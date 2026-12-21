import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../pricing/domain/pricing_repository.dart';
import '../../../pricing/presentation/widgets/billing_state_picker.dart';
import '../../../settings/application/account_extras_controller.dart';
import '../../../settings/domain/account_extras.dart';
import '../../../settings/presentation/widgets/tax_documents_list.dart'
    show showTaxDocumentSheet;
import 'profile_kit.dart';

/// How many documents the card lists before "All N documents in Settings".
const int kProfileInvoicesShown = 3;

/// The Profile page's "GST details" card (the web's ProfileClient GstCard):
/// the buyer's State — changed here, with the same picker Settings uses —
/// and the first GST documents, each opened in the app.
///
/// Shown to a buyer in India or with a State on record, or with documents.
class ProfileGstCard extends ConsumerStatefulWidget {
  const ProfileGstCard({super.key});

  @override
  ConsumerState<ProfileGstCard> createState() => _ProfileGstCardState();
}

class _ProfileGstCardState extends ConsumerState<ProfileGstCard> {
  bool _editing = false;
  bool _justSaved = false;

  @override
  Widget build(BuildContext context) {
    final BillingState? state = ref.watch(billingStateProvider).value;
    final AsyncValue<List<TaxDocument>> docs = ref.watch(taxDocumentsProvider);
    final List<TaxDocument> list = docs.value ?? const <TaxDocument>[];
    // The State is asked of India buyers only (or shown once one is on
    // record); outside India the card is the invoices alone, if any.
    final bool showState =
        state != null && (state.isIndia || state.stateCode != null);
    final bool show = showState || list.isNotEmpty;
    if (!show) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LandingPanel(
        tone: PanelTone.ink,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'GST details',
                style: LandingType.display(22, em: -0.03),
              ),
            ),
            if (showState) ...<Widget>[
              const SizedBox(height: 14),
              const ProfileMonoLabel('Your State'),
              const SizedBox(height: 6),
              if (_editing)
                BillingStateForm(
                  source: BillingStateSource.settings,
                  onSaved: (SavedBillingState _) => setState(() {
                    _editing = false;
                    _justSaved = true;
                  }),
                  onCancel: () => setState(() => _editing = false),
                )
              else ...<Widget>[
                Text(
                  state.stateName != null && state.stateCode != null
                      ? '${state.stateName} (${state.stateCode})'
                      : 'Not set yet',
                  style: LandingType.body(
                    17,
                    weight: FontWeight.w600,
                    color: state.stateCode == null
                        ? LandingColors.ink62
                        : LandingColors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$kBillingStateReason A change applies to invoices issued '
                  'from now on.',
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
                if (_justSaved) ...<Widget>[
                  const SizedBox(height: 8),
                  Semantics(liveRegion: true, child: const SavedLine('Saved.')),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: state.stateCode != null
                        ? 'Change State'
                        : 'Add your State',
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
                ),
              ],
            ],
            const SizedBox(height: 20),
            const ProfileMonoLabel('GST invoices'),
            const SizedBox(height: 8),
            if (docs.hasError && !docs.isLoading) ...<Widget>[
              Text(
                'We could not load your invoices.',
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: QuietButton(
                  label: 'Try again',
                  onPressed: () => ref.invalidate(taxDocumentsProvider),
                ),
              ),
            ] else if (!docs.hasValue)
              const LandingSkeletonGroup(
                label: 'Loading your invoices',
                child: LandingSkeleton(),
              )
            else if (list.isEmpty)
              const _NoneYet()
            else ...<Widget>[
              for (final TaxDocument d in list.take(kProfileInvoicesShown))
                _InvoiceRow(document: d),
              if (list.length > kProfileInvoicesShown)
                Align(
                  alignment: Alignment.centerLeft,
                  child: UnderlinedAction(
                    label: 'All ${list.length} documents in Settings',
                    onPressed: () => context.push(ZaveRoutes.settings),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.document});

  final TaxDocument document;

  @override
  Widget build(BuildContext context) {
    final String label = document.kind.label;
    final String day = istDay(document.issuedAt);
    final String amount = documentRupees(document.totalPaise);
    return LandingPressable(
      onTap: () => showTaxDocumentSheet(context, document),
      semanticLabel: '$label ${document.number}, $day, $amount. View or print',
      builder: (BuildContext context, bool down) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$label ${document.number}',
                      style: LandingType.body(15, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$day · $amount',
                      style: LandingType.body(13, color: LandingColors.ink62),
                    ),
                  ],
                ),
              ),
              Text(
                'View or print',
                style: LandingType.body(14, color: LandingColors.ink88),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "None yet." and, when it is known, why or when the first one comes.
class _NoneYet extends ConsumerWidget {
  const _NoneYet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AutopayStatus? autopay = ref.watch(autopayStatusProvider).value;
    final PlanFacts? facts = ref.watch(planFactsProvider).value;
    // Promised only in the free month of a live mandate, and only once the
    // server has said this is not a test account (unknown → no promise),
    // as the web's GstCard decides it.
    final DateTime? firstDebit =
        facts != null &&
            !facts.testAccount &&
            autopay?.rail == 'token' &&
            (autopay?.canStop ?? false) &&
            (autopay?.inTrial ?? false)
        ? autopay?.nextChargeAt
        : null;
    final String? line = (facts?.testAccount ?? false)
        ? 'Test account: your payments get a TEST copy by email, not a tax '
              'invoice.'
        : firstDebit != null
        ? 'Your first tax invoice comes with your first payment on '
              '${istDay(firstDebit)}.'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'None yet.',
          style: LandingType.body(15, color: LandingColors.ink88),
        ),
        if (line != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            line,
            style: LandingType.body(
              14,
              height: 1.5,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ],
    );
  }
}
