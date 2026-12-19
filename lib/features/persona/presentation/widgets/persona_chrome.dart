import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// One block of the persona screen: a heading, an optional status chip, a
/// line of sub-copy, and the block's body — all inside one Landing panel.
///
/// The web renders these as rounded cards with the heading inside them; the
/// Landing boards draw a card as a [LandingPanel] with a mono card title. So
/// the heading moved INTO the panel (it sat above a separate card before).
///
/// Deliberately its own widget rather than an import from the Settings slice:
/// the two screens are separate feature slices, and a shared presentation
/// helper reaching across that line is the first step to them changing
/// together for no reason.
class PersonaSection extends StatelessWidget {
  const PersonaSection({
    required this.title,
    required this.child,
    this.lead,
    this.status,
    this.tone = PanelTone.glass,
    super.key,
  });

  final String title;

  /// The sentence under the heading. The web's copy is reproduced verbatim at
  /// every call site — several of those sentences are product decisions, not
  /// descriptions.
  final String? lead;

  /// A trailing chip, e.g. the audience's "Not set" marker.
  final Widget? status;

  final Widget child;

  /// The panel's tone. The audience block, the one the page argues for, is
  /// drawn in the night corner; the rest are glass or ink.
  final PanelTone tone;

  /// The gap between two persona blocks.
  static const double gap = 16;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: tone,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: LandingType.cardTitle),
                ),
              ),
              if (status != null) ...<Widget>[
                const SizedBox(width: 12),
                status!,
              ],
            ],
          ),
          if (lead != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              lead!,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// One `label / value` row in "Who you are".
///
/// The web lays these out as a label column fixed at 160px beside the value on
/// a wide screen, and stacked below `sm`. A phone is always below `sm`, so the
/// stacked form is the only one ported — it is the web's own mobile rendering,
/// not a mobile-specific invention.
class PersonaField extends StatelessWidget {
  const PersonaField({required this.label, this.value, this.child, super.key});

  final String label;

  /// The plain-text value, or null for the "not set yet" state.
  final String? value;

  /// A richer value — [PersonaChips], typically. Wins over [value].
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final bool isSet =
        child != null || (value != null && value!.trim().isNotEmpty);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Mono, sentence case — the boards never uppercase-track a label.
          LandingLabel(label, size: 13),
          const SizedBox(height: 6),
          if (child != null)
            child!
          else
            Text(
              isSet ? value!.trim() : _notSet,
              style: isSet
                  ? LandingType.body(
                      15,
                      weight: FontWeight.w600,
                      height: 1.5,
                      color: LandingColors.ink88,
                    )
                  : _notSetStyle,
            ),
        ],
      ),
    );
  }
}

const String _notSet = 'Not set yet';

/// Unset is the faintest legible step, not an error — the screen is a mirror,
/// and a blank field is information.
final TextStyle _notSetStyle = LandingType.body(
  15,
  height: 1.5,
  color: LandingColors.ink45,
).copyWith(fontStyle: FontStyle.italic);

/// A run of static tags — expertise, topics, products.
///
/// Static glass tags, not toggles: nothing here is selectable, and a chip that
/// does not respond to touch reads as a chip whose selected state is broken.
/// Drawn here rather than with [LandingChip] because these are the user's own
/// words of any length, and a tag must wrap rather than overflow the row.
class PersonaChips extends StatelessWidget {
  const PersonaChips({required this.items, super.key});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text(_notSet, style: _notSetStyle);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[for (final String item in items) PersonaTag(item)],
    );
  }
}

/// One static glass tag that wraps its text instead of overflowing.
class PersonaTag extends StatelessWidget {
  const PersonaTag(this.label, {this.color, super.key});

  final String label;

  /// The text colour; ink-88 by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: LandingType.body(
          13,
          weight: FontWeight.w600,
          color: color ?? LandingColors.ink88,
        ),
      ),
    );
  }
}

/// A hairline between two [PersonaField]s.
class PersonaDivider extends StatelessWidget {
  const PersonaDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: LandingColors.hairline);
}

/// Says that a block the web has is not reachable from the app, and why.
///
/// **This is never rendered as an empty state, and that is a product decision
/// copied straight from the web.** `/persona`'s empty material bank promises
/// "Plexa won't invent a story"; a failed read wearing the same face would make
/// that promise a lie and would push the user to re-add material they already
/// have. The web carries an explicit `unavailable` flag for exactly this. The
/// mobile version of "unavailable" is "there is no endpoint yet", and it gets
/// the same treatment.
///
/// Drawn as the boards' notice: a glass box, the alert glyph, a bold line and
/// a quiet one. Gold, not red — this is a waiting state, not a failure.
class PersonaUnavailableNote extends StatelessWidget {
  const PersonaUnavailableNote({
    required this.title,
    required this.message,
    super.key,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: LandingIcon(
                LandingIcons.alert,
                size: 20,
                color: LandingColors.xp,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: LandingType.body(
                      14,
                      height: 1.6,
                      color: LandingColors.ink62,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The loading placeholder for one persona block.
class PersonaSkeleton extends StatelessWidget {
  const PersonaSkeleton({this.lines = 3, super.key});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LandingSkeleton(width: box.maxWidth * 0.55, height: 22),
            for (int i = 0; i < lines; i++) ...<Widget>[
              const SizedBox(height: 14),
              LandingSkeleton(width: box.maxWidth * (1 - i * 0.12), height: 14),
            ],
          ],
        ),
      ),
    );
  }
}
