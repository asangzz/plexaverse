import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// What a money notice is about, on Plan & billing — the web's
/// PlanBillingPage hash (`#debit`, `#invoices`, `#gst`, `#allowances`).
enum BillingFocus {
  /// The next debit (the plan / AutoPay card).
  debit,

  /// The GST documents.
  invoices,

  /// The buyer's GST State.
  gst,

  /// What's left of the plan's allowances.
  allowances;

  /// The section a `?focus=` / `#…` word names, or null.
  static BillingFocus? parse(String? word) {
    final String w = (word ?? '').replaceFirst('#', '').trim().toLowerCase();
    for (final BillingFocus f in BillingFocus.values) {
      if (f.name == w) return f;
    }
    return null;
  }
}

/// Marks the card a notice was about: "From your notice" above it, and the
/// page scrolled to it once it is drawn (the web moves focus there). Not
/// [active] → the card alone.
class BillingNoticeAnchor extends StatefulWidget {
  const BillingNoticeAnchor({
    required this.active,
    required this.child,
    super.key,
  });

  final bool active;
  final Widget child;

  @override
  State<BillingNoticeAnchor> createState() => _BillingNoticeAnchorState();
}

class _BillingNoticeAnchorState extends State<BillingNoticeAnchor> {
  final GlobalKey _key = GlobalKey();
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    if (!_shown) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? target = _key.currentContext;
        if (target == null || !target.mounted) return;
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
          alignment: 0.1,
        );
      });
    }
    return Semantics(
      container: true,
      label: 'From your notice',
      child: Column(
        key: _key,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: LandingChip(
              label: 'From your notice',
              dot: LandingColors.xp,
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}
