import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/zave_routes.dart';
import '../ui/landing/landing_kit.dart';
import 'plan_refusal.dart';

/// The one sheet every AI feature opens when the plan says no.
///
/// Two states, because the two refusals want opposite remedies:
///
///   • needs a plan → the server's message and a way to the pricing page.
///   • limit reached → the server's message and when it comes back. No
///     pricing button: the user already has a plan, and selling them one
///     for a limit that resets tonight would be wrong.
///
/// Neither offers "Try again" — the same request would be refused the same
/// way until something changes outside this screen.
class PlanLimitSheet extends StatelessWidget {
  const PlanLimitSheet({required this.refusal, this.now, super.key});

  final PlanRefusal refusal;

  /// Injectable clock for the "Back at" line, for tests.
  final DateTime? now;

  static Future<void> show(BuildContext context, PlanRefusal refusal) {
    return LandingSheet.show<void>(
      context,
      builder: (BuildContext _) => PlanLimitSheet(refusal: refusal),
    );
  }

  /// The web's PlanLimitModal on the kit's sheet: the title, the server's
  /// sentence, when the limit comes back, and the footer — a quiet "Not now"
  /// / "OK" and, only for a missing plan, "See plans".
  @override
  Widget build(BuildContext context) {
    final String? back = refusal.isLimit ? refusal.backAtLabel(now: now) : null;
    return LandingSheet(
      title: refusal.needsPlan ? 'Needs a plan' : 'Limit reached',
      footer: <Widget>[
        GhostButton(
          label: refusal.needsPlan ? 'Not now' : 'OK',
          onPressed: () => Navigator.of(context).pop(),
        ),
        if (refusal.needsPlan)
          PrimaryButton(
            label: 'See plans',
            onPressed: () {
              // Read the router before popping: the sheet's context is
              // gone once it closes.
              final GoRouter router = GoRouter.of(context);
              Navigator.of(context).pop();
              router.push(ZaveRoutes.pricing);
            },
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              refusal.message,
              style: LandingType.body(
                15,
                height: 1.65,
                color: LandingColors.ink62,
              ),
            ),
          ),
          if (back != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(back, style: LandingType.body(13, color: LandingColors.ink55)),
          ],
        ],
      ),
    );
  }
}
