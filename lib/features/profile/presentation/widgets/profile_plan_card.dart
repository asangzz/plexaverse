import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../pricing/domain/autopay.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../profile_format.dart';
import 'profile_kit.dart';

/// The refund & cancellation policy, which names every way to stop AutoPay.
const String _refundPolicyUrl = 'https://www.plexaverse.com/refund-policy';

/// The plan on the Profile page — LandingProfile's lavender card and
/// LandingProfileStates1's "Your plan in one line" (the web's
/// `PlanCompact`): the plan's name and one line, then Plan & billing (and
/// Stop autopay while the mandate can debit) on the lavender card; AutoPay
/// off, or no plan, on the dark card. Straight after a stop the dark card
/// says what happens and how the UPI app's own stop and pause act here.
///
/// STOP AUTOPAY IS OWED (NPCI UPI circular 14.21): shown only while the
/// mandate can still debit, confirmed with exactly what happens, then
/// `POST /autopay/stop`. The word is "stop", never "cancel any time".
/// Billing copy: no XP, level or game words.
///
/// The board's round arrow button gives way to the live web's two pills.
class ProfilePlanCard extends ConsumerStatefulWidget {
  const ProfilePlanCard({super.key});

  @override
  ConsumerState<ProfilePlanCard> createState() => _ProfilePlanCardState();
}

class _ProfilePlanCardState extends ConsumerState<ProfilePlanCard> {
  /// The stop that just went through — the dark "AutoPay off" card keeps
  /// saying what happens even once the status is read again.
  StopAutopayResult? _stopped;

  void _billing() => context.push(ZaveRoutes.settingsBilling);

  void _plans() => context.push(ZaveRoutes.pricing);

  Future<void> _confirmStop(AutopayStatus status) async {
    ref.read(stopAutopayControllerProvider.notifier).reset();
    final StopAutopayResult? result =
        await LandingSheet.show<StopAutopayResult>(
          context,
          builder: (BuildContext ctx) => _StopAutopaySheet(status),
        );
    if (result != null && mounted) setState(() => _stopped = result);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AutopayStatus> read = ref.watch(autopayStatusProvider);
    final SubscriptionState? sub = ref
        .watch(accountSnapshotProvider)
        .value
        ?.subscription;
    final PlanFacts? facts = sub?.entitled == null
        ? null
        : PlanFacts(
            entitled: sub!.entitled!,
            reason: sub.entitlementReason,
            accessEndsAt: sub.accessEndsAt,
          );

    if (read.isLoading && !read.hasValue) {
      return const LandingSkeletonGroup(
        label: 'Loading your plan',
        child: LandingPanel(
          tone: PanelTone.lavender,
          radius: 28,
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingSkeleton(width: 160, height: 20, radius: 999),
              SizedBox(height: 8),
              LandingSkeleton(height: 16, radius: 999),
              SizedBox(height: 8),
              LandingSkeleton(height: 44, radius: 999),
            ],
          ),
        ),
      );
    }

    if (read.hasError && !read.hasValue) {
      // An unreadable status still says where to go: the UPI app always
      // works.
      return LandingPanel(
        tone: PanelTone.lavender,
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(header: true, child: Text('Your plan', style: _title)),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                'We could not load your billing details. You can also stop '
                'UPI AutoPay in your UPI app.',
                style: _line,
              ),
            ),
            const SizedBox(height: 8),
            _InkLink(
              label: 'Try again',
              onPressed: () => ref.invalidate(autopayStatusProvider),
            ),
          ],
        ),
      );
    }

    final AutopayStatus? status = read.value;
    final PlanCardView view = planCardView(status, facts);

    if (_stopped != null) return _stoppedCard(view, _stopped!);

    if (!planCompactLavender(status, facts)) {
      final bool autopayOff = status != null && status.isToken;
      final bool noPlan = view.action == PlanAction.plans;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _DarkCard(
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  autopayOff ? 'AutoPay off' : view.title,
                  style: LandingType.display(18, em: -0.02),
                ),
              ),
              Text(
                view.line,
                style: LandingType.body(
                  15,
                  height: 1.5,
                  color: LandingColors.ink88,
                ),
              ),
              if (!noPlan)
                GlassPill(label: 'Plan & billing', onPressed: _billing),
            ],
          ),
          if (noPlan) ...<Widget>[
            const SizedBox(height: 12),
            PrimaryButton(
              label: view.actionLabel,
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: _plans,
            ),
          ],
        ],
      );
    }

    return LandingPanel(
      tone: PanelTone.lavender,
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(header: true, child: Text(view.title, style: _title)),
          const SizedBox(height: 2),
          Text(view.line, style: _line),
          const SizedBox(height: 12),
          if (view.canStop && status != null)
            Row(
              children: <Widget>[
                Expanded(
                  child: InkPill(label: 'Plan & billing', onPressed: _billing),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkPill(
                    label: 'Stop autopay',
                    outlined: true,
                    onPressed: () => _confirmStop(status),
                  ),
                ),
              ],
            )
          else
            // A live plan of any kind: one way to it, never "See plans".
            InkPill(label: 'Plan & billing', onPressed: _billing),
        ],
      ),
    );
  }

  Widget _stoppedCard(PlanCardView view, StopAutopayResult stopped) =>
      _DarkCard(
        children: <Widget>[
          Text('Plan', style: LandingType.mono(13, color: LandingColors.ink62)),
          Semantics(
            header: true,
            child: Row(
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0x66FFFFFF),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'AutoPay off',
                  style: LandingType.display(22, em: -0.03, height: 1.1),
                ),
              ],
            ),
          ),
          Semantics(
            liveRegion: true,
            child: Text(view.line, style: LandingType.body(16, height: 1.5)),
          ),
          Text(
            'Your UPI app may take a few minutes to show it. Stopping AutoPay '
            'in your UPI app ends it here too. Pausing it there only holds '
            'debits while it is paused, except in the first month, where a '
            'pause counts as a stop.',
            style: _quiet,
          ),
          if (stopped.debitInFlight)
            Text(
              'A payment your UPI app already announced may still go through. '
              'If it does, we refund it in full.',
              style: _quiet,
            ),
          GlassPill(label: 'Plan & billing', onPressed: _billing),
        ],
      );

  static final TextStyle _title = LandingType.display(
    18,
    em: -0.02,
    color: LandingColors.lavenderInk,
  );

  static final TextStyle _line = LandingType.body(
    14,
    height: 1.5,
    color: LandingColors.lavenderInk,
  );

  static final TextStyle _quiet = LandingType.body(
    13,
    height: 1.6,
    color: LandingColors.ink62,
  );
}

/// The dark plan card: glass, a hairline, 28px corners, 12px apart.
class _DarkCard extends StatelessWidget {
  const _DarkCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 12),
          children[i],
        ],
      ],
    ),
  );
}

/// An underlined ink link on the lavender card ("Try again").
class _InkLink extends StatelessWidget {
  const _InkLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPressed,
    builder: (BuildContext context, bool pressed) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      child: Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            style: LandingType.body(
              15,
              weight: FontWeight.w600,
              color: LandingColors.lavenderInk,
            ).copyWith(decoration: TextDecoration.underline),
          ),
        ),
      ),
    ),
  );
}

/// "Stop autopay?" — LandingProfileStopAutopay: what happens, in order, then
/// the one action. Pops with the server's result once it went through.
class _StopAutopaySheet extends ConsumerWidget {
  const _StopAutopaySheet(this.status);

  final AutopayStatus status;

  Future<void> _stop(BuildContext context, WidgetRef ref) async {
    final StopAutopayResult? result = await ref
        .read(stopAutopayControllerProvider.notifier)
        .stop();
    if (result != null && context.mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<StopAutopayResult?> stop = ref.watch(
      stopAutopayControllerProvider,
    );
    final bool busy = stop.isLoading;
    final List<StopStep> steps = stopTimeline(status);
    return PopScope(
      canPop: !busy,
      child: ProfileSheet(
        showClose: !busy,
        title: 'Stop autopay?',
        description: stopConsequence(status),
        children: <Widget>[
          Semantics(
            label: 'What happens',
            container: true,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < steps.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: i < steps.length - 1
                          ? const Border(
                              bottom: BorderSide(color: LandingColors.hairline),
                            )
                          : null,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 82,
                          child: Text(
                            steps[i].when,
                            style: LandingType.mono(
                              13,
                              height: 1.6,
                              color: LandingColors.ink88,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            steps[i].what,
                            style: LandingType.body(
                              14,
                              height: 1.6,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (stop.hasError)
            const ProfileAlert(
              title: 'AutoPay is still on',
              detail:
                  'We couldn’t stop it just now, and nothing changed. Try '
                  'once more, or stop it in your UPI app: that ends it here '
                  'too.',
            ),
          PrimaryButton(
            label: busy
                ? 'Stopping…'
                : stop.hasError
                ? 'Try again'
                : 'Stop autopay',
            busy: busy,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () => _stop(context, ref),
          ),
          GhostButton(
            label: 'Keep autopay',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: busy ? null : () => Navigator.of(context).pop(),
          ),
          _PolicyFootnote(
            onPolicy: () => openLinkAndReport(context, ref, _refundPolicyUrl),
          ),
        ],
      ),
    );
  }
}

/// "You can also stop AutoPay in your UPI app, at your bank, or by writing to
/// us — see the refund & cancellation policy." The words are the web's; the
/// whole line opens the policy in the browser.
class _PolicyFootnote extends StatelessWidget {
  const _PolicyFootnote({required this.onPolicy});

  final VoidCallback onPolicy;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPolicy,
    semanticLabel:
        'You can also stop AutoPay in your UPI app, at your bank, or by '
        'writing to us. Opens the refund & cancellation policy.',
    builder: (BuildContext context, bool pressed) {
      final TextStyle quiet = LandingType.body(
        13,
        height: 1.6,
        color: pressed ? LandingColors.ink88 : LandingColors.ink55,
      );
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Center(
          child: ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                style: quiet,
                children: <InlineSpan>[
                  const TextSpan(
                    text:
                        'You can also stop AutoPay in your UPI app, at your '
                        'bank, or by writing to us — see the ',
                  ),
                  TextSpan(
                    text: 'refund & cancellation policy',
                    style: quiet.copyWith(decoration: TextDecoration.underline),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    },
  );
}
