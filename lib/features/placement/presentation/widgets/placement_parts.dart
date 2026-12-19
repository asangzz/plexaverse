/// The pieces more than one placement screen draws — a port of the web's
/// `components/placement/shared.tsx`, in the Landing style the web's
/// placement borrows from `components/contest/ui.tsx` (panel, tile, the 12%
/// step, kicker, page title, lead, meta, the idle dot).
///
/// ## Nothing here knows right from wrong
///
/// These render bands and words. No widget takes an item and an answer, so
/// there is nowhere on the page a correctness check could be bolted on.
///
/// ## Neutral, never amber
///
/// Every placement message is "try again" or "come back later", never
/// something the learner did wrong — and amber on this page would be the one
/// colour that could be misread as a marked answer. So notices and errors
/// alike take the idle dot.
library;

import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/placement_repository.dart';
import '../../domain/placement_words.dart';

/// The web's placement tokens (`components/contest/ui.tsx`), at phone size.
abstract final class PlacementLook {
  /// `panel` on a phone: 24px corners, white/10 edge, white/6 glass.
  static const double panelRadius = 24;

  /// `tile`: the nested radius inside a panel.
  static const double tileRadius = 20;

  /// The page's gap between blocks (`space-y-8`).
  static const double gap = 32;

  /// `panel`.
  static BoxDecoration get panel => BoxDecoration(
    color: LandingColors.glass,
    borderRadius: BorderRadius.circular(panelRadius),
    border: Border.all(color: LandingColors.glassLine),
  );

  /// `tile`.
  static BoxDecoration get tile => BoxDecoration(
    color: LandingColors.glass,
    borderRadius: BorderRadius.circular(tileRadius),
    border: Border.all(color: LandingColors.glassLine),
  );

  /// The idle dot: white/40.
  static Color get idleDot => LandingColors.white.withValues(alpha: 0.4);

  /// `kicker`: mono 14, medium, white/62. Sentence case, never tracked.
  static TextStyle get kicker =>
      LandingType.mono(14, weight: FontWeight.w500, color: LandingColors.ink62);

  /// `pageTitle` on a phone: Manrope 30 / 1.08 / 800 / -0.04em.
  static TextStyle get pageTitle =>
      LandingType.display(30, em: -0.04, height: 1.08);

  /// `lead`: 17 / 1.7, white/62.
  static TextStyle get lead => LandingType.lead;

  /// `meta`, read over two lines: 14 / 1.6, white/55.
  static TextStyle get meta =>
      LandingType.body(14, height: 1.6, color: LandingColors.ink55);

  /// Body copy a learner reads in full: 17 / 1.6, white/88.
  static TextStyle get read =>
      LandingType.body(17, height: 1.6, color: LandingColors.ink88);

  /// A row's title (the parts list, the writing offer): Manrope 17 bold.
  static TextStyle get rowTitle =>
      LandingType.display(17, weight: FontWeight.w700, em: -0.02, height: 1.3);

  /// A row's line under its title: 15 / 1.6, white/62.
  static TextStyle get rowLine =>
      LandingType.body(15, height: 1.6, color: LandingColors.ink62);

  /// Figures that sit in a column of figures.
  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];
}

/// Children with [gap] between them — the web's `space-y-*`. Leave a child
/// out with collection-if rather than passing an empty box, or it takes a gap.
class PlacementStack extends StatelessWidget {
  const PlacementStack({
    required this.children,
    this.gap = PlacementLook.gap,
    super.key,
  });

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: gap,
    children: children,
  );
}

/// The web's `panel` around [child].
class PlacementPanel extends StatelessWidget {
  const PlacementPanel({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: PlacementLook.panel,
    child: Padding(padding: padding, child: child),
  );
}

/// A kicker, the screen's title and its lead lines, with a Plexa moment
/// beside them when the screen has one.
class PlacementHeading extends StatelessWidget {
  const PlacementHeading({
    required this.kicker,
    required this.title,
    this.leads = const <String>[],
    this.titleStyle,
    this.beside,
    super.key,
  });

  final String kicker;
  final String title;

  /// Each its own paragraph, in the lead style.
  final List<String> leads;

  /// The page title unless a screen sets its own (the writing step's).
  final TextStyle? titleStyle;
  final Widget? beside;

  @override
  Widget build(BuildContext context) {
    final Widget words = PlacementStack(
      gap: 12,
      children: <Widget>[
        Text(kicker, style: PlacementLook.kicker),
        Semantics(
          header: true,
          child: Text(title, style: titleStyle ?? PlacementLook.pageTitle),
        ),
        for (final String lead in leads)
          Text(
            lead,
            style: PlacementLook.lead.copyWith(
              fontFeatures: PlacementLook.tabular,
            ),
          ),
      ],
    );
    final Widget? moment = beside;
    if (moment == null) return words;
    return Row(
      children: <Widget>[
        Expanded(child: words),
        const SizedBox(width: 16),
        moment,
      ],
    );
  }
}

/// The idle dot and its word (the web's `Dot tone="idle"`). The word is not
/// optional: a bare dot says nothing to anyone who cannot separate the hues.
class PlacementDotLine extends StatelessWidget {
  const PlacementDotLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      // Centred on the first line of the word, which may wrap.
      Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: PlacementLook.idleDot,
            shape: BoxShape.circle,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
      ),
    ],
  );
}

/// One neutral line saying why the screen changed under the learner. Draw
/// it only when there is one: it takes the page's gap like any block.
class PlacementNotice extends StatelessWidget {
  const PlacementNotice(this.text, {super.key});

  final String text;

  /// Whether [text] is a line worth a block.
  static bool shows(String? text) => text != null && text.isNotEmpty;

  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: true, child: PlacementDotLine(text));
}

/// A failed request: what failed, then the server's words (or the page's own,
/// for the codes whose words are the page's — see `placementMessage`).
class PlacementErrorLine extends StatelessWidget {
  const PlacementErrorLine({
    required this.title,
    required this.message,
    super.key,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PlacementDotLine(title),
        const SizedBox(height: 4),
        Text(message, style: PlacementLook.meta),
      ],
    ),
  );
}

/// The band as the hero: the code huge, the plain name under it.
///
/// White, not amber. Amber is points and "waiting on you"; a band is neither,
/// and the levels page already has an amber figure meaning XP.
class BandHero extends StatelessWidget {
  const BandHero({required this.band, required this.label, super.key});

  final CefrBand band;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(label, style: PlacementLook.meta),
      const SizedBox(height: 8),
      Text(
        band.wire,
        style: LandingType.display(
          72,
          em: -0.04,
          height: 1,
        ).copyWith(fontFeatures: PlacementLook.tabular),
      ),
      const SizedBox(height: 12),
      Text(
        band.plainName,
        style: LandingType.display(
          20,
          weight: FontWeight.w700,
          em: -0.02,
          height: 1.3,
          color: LandingColors.ink88,
        ),
      ),
    ],
  );
}

/// The three parts, one tile each, stacked as the web stacks them on a phone.
///
/// A PART NOBODY TESTED SHOWS NO BAND. A test that closed on a walk-away
/// stores a value for every part, but one it never reached holds a CREDITED
/// value — printed as a band, it reads as a score the learner earned.
class SkillBands extends StatelessWidget {
  const SkillBands({required this.bands, required this.measured, super.key});

  final Map<ObjectiveSkill, CefrBand> bands;
  final PlacementMeasured measured;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your level in each part',
    container: true,
    child: PlacementStack(
      gap: 12,
      children: <Widget>[
        for (final ObjectiveSkill skill in ObjectiveSkill.values)
          _SkillTile(
            skill: skill,
            band: bands[skill],
            tested: measured.of(skill),
          ),
      ],
    ),
  );
}

class _SkillTile extends StatelessWidget {
  const _SkillTile({
    required this.skill,
    required this.band,
    required this.tested,
  });

  final ObjectiveSkill skill;
  final CefrBand? band;
  final bool tested;

  @override
  Widget build(BuildContext context) {
    final CefrBand? shown = tested ? band : null;
    return DecoratedBox(
      decoration: PlacementLook.tile,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(skill.label, style: PlacementLook.meta),
            const SizedBox(height: 8),
            if (shown == null)
              // The band row's height (30px), so the labels line up.
              Text(
                notTestedLabel,
                style: LandingType.display(
                  20,
                  weight: FontWeight.w700,
                  em: -0.02,
                  lineHeight: 30,
                  color: LandingColors.ink62,
                ),
              )
            else ...<Widget>[
              Text(
                shown.wire,
                style: LandingType.display(
                  30,
                  em: -0.035,
                  height: 1,
                ).copyWith(fontFeatures: PlacementLook.tabular),
              ),
              const SizedBox(height: 8),
              Text(
                shown.plainName,
                style: LandingType.body(14, color: LandingColors.ink55),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A result as a panel: the band, the three parts under it, and what an
/// unfinished test does to a level when this one closed early. The intro's
/// "your level is set" card and the result screen draw the same one.
class PlacementResultCard extends StatelessWidget {
  const PlacementResultCard({
    required this.band,
    required this.skills,
    required this.measured,
    required this.closedEarly,
    super.key,
  });

  final CefrBand band;
  final Map<ObjectiveSkill, CefrBand>? skills;
  final PlacementMeasured measured;
  final bool closedEarly;

  @override
  Widget build(BuildContext context) {
    final Map<ObjectiveSkill, CefrBand>? parts = skills;
    return PlacementPanel(
      child: PlacementStack(
        gap: 24,
        children: <Widget>[
          BandHero(band: band, label: 'Your level'),
          if (parts != null) SkillBands(bands: parts, measured: measured),
          if (closedEarly) Text(closedEarlyLine, style: PlacementLook.meta),
        ],
      ),
    );
  }
}

/// The writing result, apart from the three parts, saying it does not count.
///
/// A model graded it, and a model's grade can be neither reproduced nor
/// appealed, so it never reaches the band. In the same row as the three parts
/// it would look averaged in.
///
/// Graded: the band, its feedback, "feedback only". Not graded: the learner
/// wrote and the provider refused it for good — said, because a section that
/// silently vanishes reads as "your writing was thrown away". Not written:
/// nothing at all, because skipping costs nothing — so a screen asks
/// [shows] before it gives the panel a place.
class WritingPanel extends StatelessWidget {
  const WritingPanel({
    required this.writingBand,
    required this.feedback,
    required this.submitted,
    this.title = 'Writing',
    super.key,
  });

  final CefrBand? writingBand;
  final WritingFeedback? feedback;

  /// Text was sent for grading, whether or not a grade came back.
  final bool submitted;
  final String title;

  /// Whether the panel has anything to say.
  static bool shows({
    required CefrBand? writingBand,
    required WritingFeedback? feedback,
    required bool submitted,
  }) =>
      writingBand != null ||
      submitted ||
      (feedback?.strengths.isNotEmpty ?? false) ||
      (feedback?.improvements.isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final CefrBand? band = writingBand;
    final List<String> strengths = feedback?.strengths ?? const <String>[];
    final List<String> improvements =
        feedback?.improvements ?? const <String>[];
    final TextStyle heading = LandingType.display(22, em: -0.035, height: 1.2);

    return PlacementPanel(
      child: PlacementStack(
        gap: 20,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: heading),
                ),
              ),
              if (band != null) ...<Widget>[
                const SizedBox(width: 16),
                Text(
                  band.wire,
                  style: heading.copyWith(fontFeatures: PlacementLook.tabular),
                ),
              ],
            ],
          ),
          Text(
            band == null && submitted
                ? 'We could not grade this writing. Your level is unaffected.'
                : 'Feedback only. It does not change your level.',
            style: PlacementLook.meta,
          ),
          if (strengths.isNotEmpty)
            _FeedbackList(title: 'What works', items: strengths),
          if (improvements.isNotEmpty)
            _FeedbackList(title: 'What to improve', items: improvements),
        ],
      ),
    );
  }
}

class _FeedbackList extends StatelessWidget {
  const _FeedbackList({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) => PlacementStack(
    gap: 8,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(title, style: PlacementLook.rowTitle),
      ),
      for (final String item in items)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: LandingColors.white.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(item, style: PlacementLook.rowLine)),
          ],
        ),
    ],
  );
}

/// [placementDisclaimer], on every screen that shows a band.
class PlacementDisclaimer extends StatelessWidget {
  const PlacementDisclaimer({super.key});

  @override
  Widget build(BuildContext context) =>
      Text(placementDisclaimer, style: PlacementLook.meta);
}
