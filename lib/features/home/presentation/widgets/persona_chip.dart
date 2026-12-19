import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../persona/application/persona_controller.dart';
import '../../../persona/domain/persona_repository.dart';

/// The way into the persona from the roadmap — the web's `PersonaChip`, which
/// a phone draws as a full-width ghost pill after the connections card. The
/// LandingRoadmap board does not draw it; it is kept, after the board's last
/// element, as the web keeps it.
///
/// The roadmap is where the week ahead is judged, and an empty Substance Bank
/// is why those posts would read generic — so the fix is one tap away. A
/// missing AUDIENCE outranks a thin bank: no audience means every post is
/// written for the user's own colleagues.
///
/// When it nags, the edge and the words turn amber — and the words change
/// too, so the colour is never the only signal.
class PersonaChip extends ConsumerWidget {
  const PersonaChip({super.key});

  /// At or below this, the coming week cannot be fully grounded — say so.
  static const int lowWaterMark = 2;

  /// Tailwind's amber-300 at 70% and amber-200 — the web's nag colours,
  /// which the Landing kit has no token for.
  static const Color _amberEdge = Color(0xB3FCD34D);
  static const Color _amberInk = Color(0xFFFDE68A);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PersonaSnapshot? data = ref
        .watch(personaControllerProvider)
        .whenOrNull(data: (PersonaSnapshot s) => s);

    // An unreadable bank reads as unknown, never as zero — otherwise the
    // chip would nag "Add material" at a user whose bank is full. And only
    // nag about the audience once it has loaded: absent data is not an
    // absent answer.
    final int? count = data == null || data.bank.unavailable
        ? null
        : data.bank.availableCount;
    final bool needsAudience =
        data != null &&
        (data.audience.role?.trim().isEmpty ?? true) &&
        (data.audience.industry?.trim().isEmpty ?? true);
    final bool low = needsAudience || (count != null && count <= lowWaterMark);

    final String label = needsAudience
        ? 'Set your audience'
        : count == null
        ? 'Plexa'
        : count == 0
        ? 'Add material'
        : '$count left';
    final String spoken = needsAudience
        // Starts with the visible words, so a voice user can say them.
        ? 'Set your audience: who you want to be hired by'
        : count == null
        ? 'Plexa: open your persona'
        : 'Your persona — $count pieces of material left';

    return LandingPressable(
      semanticLabel: spoken,
      onTap: () => context.push(ZaveRoutes.persona),
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: low ? _amberEdge : LandingColors.ghostLine),
        ),
        child: ExcludeSemantics(
          child: Text(
            label,
            style: LandingType.body(
              16,
              weight: FontWeight.w700,
              height: 1.2,
              color: low ? _amberInk : LandingColors.white,
            ),
          ),
        ),
      ),
    );
  }
}
