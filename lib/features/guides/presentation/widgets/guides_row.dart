import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';

/// The row to every "Watch how" guide, under the levels beside the rules row
/// (the web's `GuidesRow`, 16 Dec 2026): a 52px glass row with a chevron.
class GuidesRow extends StatelessWidget {
  const GuidesRow({super.key});

  static const String label = 'How-to videos for every LinkedIn step';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      child: LandingPressable(
        onTap: () => context.push(ZaveRoutes.contestGuides),
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(label, style: LandingType.body(15))),
              const SizedBox(width: 12),
              const LandingIcon(LandingIcons.chevronRight, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
