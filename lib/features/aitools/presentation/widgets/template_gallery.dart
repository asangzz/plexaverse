import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'ai_tool_image.dart';

/// How a category slug is written for a human.
///
/// The web pairs each slug with an emoji and a two-colour gradient. Neither
/// carries over: the product's copy has no emoji, and in the Landing kit
/// "this chip is selected" is said by the chip's own pressed state.
class CategoryLabel {
  const CategoryLabel(this.name);

  final String name;
}

/// Reimagine's categories — the Studio design taxonomy.
const Map<String, CategoryLabel> studioCategoryLabels = <String, CategoryLabel>{
  'social_media': CategoryLabel('Social Media'),
  'automate_posts_personal': CategoryLabel('Automate Posts'),
  'automate_posts_company': CategoryLabel('Company Posts'),
  'presentation': CategoryLabel('Presentation'),
  'marketing': CategoryLabel('Marketing'),
  'banner': CategoryLabel('Banner'),
  'infographic': CategoryLabel('Infographic'),
  'general': CategoryLabel('General'),
};

/// Festive's categories — occasions.
const Map<String, CategoryLabel> festiveCategoryLabels =
    <String, CategoryLabel>{
      'new_year': CategoryLabel('New Year'),
      'diwali': CategoryLabel('Diwali'),
      'christmas': CategoryLabel('Christmas'),
      'holi': CategoryLabel('Holi'),
      'eid': CategoryLabel('Eid'),
      'republic_day': CategoryLabel('Republic Day'),
      'independence_day': CategoryLabel('Independence Day'),
      'birthday': CategoryLabel('Birthday'),
      'anniversary': CategoryLabel('Anniversary'),
      'general': CategoryLabel('General'),
    };

/// The label for [slug], falling back to the slug itself so a category the
/// server grows tomorrow still renders as something legible.
CategoryLabel categoryLabel(Map<String, CategoryLabel> labels, String slug) =>
    labels[slug] ?? CategoryLabel(slug.replaceAll('_', ' '));

/// The horizontally-scrolling category filter above a gallery. [selected]
/// `null` means "All".
class CategoryBar extends StatelessWidget {
  const CategoryBar({
    required this.categories,
    required this.selected,
    required this.labels,
    required this.onSelect,
    super.key,
  });

  final List<String> categories;
  final String? selected;
  final Map<String, CategoryLabel> labels;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          ChipToggle(
            label: 'All',
            pressed: selected == null,
            showCheck: false,
            onPressed: () => onSelect(null),
          ),
          for (final String slug in categories) ...<Widget>[
            const SizedBox(width: 8),
            ChipToggle(
              label: categoryLabel(labels, slug).name,
              pressed: selected == slug,
              showCheck: false,
              onPressed: () => onSelect(slug),
            ),
          ],
        ],
      ),
    );
  }
}

/// One gallery tile: the whole card is the control and opens a sheet (the
/// web hides its actions behind hover, which a finger cannot reach).
class TemplateTile extends StatelessWidget {
  const TemplateTile({
    required this.title,
    required this.onTap,
    this.description,
    this.imageUrl,
    this.imageLabel,
    this.aspectRatio = 1,
    this.badge,
    super.key,
  });

  final String title;
  final String? description;
  final String? imageUrl;

  /// Printed inside the image box when there is no preview.
  final String? imageLabel;

  /// 4/3 for Studio designs, 1/1 for festive posters.
  final double aspectRatio;

  /// The category pill over the tile.
  final String? badge;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: 'Open $title',
      builder: (BuildContext context, bool pressed) => AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: pressed ? 0.8 : 1,
        child: LandingPanel(
          tone: PanelTone.glass,
          radius: 28,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AiToolImage(
                      source: imageUrl,
                      aspectRatio: aspectRatio,
                      label: imageLabel,
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: LandingChip(label: badge!),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: LandingType.body(17, weight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (description != null &&
                        description!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        description!,
                        style: LandingType.body(
                          14,
                          height: 1.5,
                          color: LandingColors.ink62,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The gallery's loading state, at the tile's own proportions.
class GallerySkeleton extends StatelessWidget {
  const GallerySkeleton({this.count = 3, this.aspectRatio = 1, super.key});

  final int count;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading templates',
    child: Column(
      children: <Widget>[
        for (int i = 0; i < count; i++) ...<Widget>[
          AspectRatio(
            aspectRatio: aspectRatio,
            child: const LandingSkeleton(radius: 28),
          ),
          const SizedBox(height: 16),
        ],
      ],
    ),
  );
}

/// A gallery that could not load.
class GalleryError extends StatelessWidget {
  const GalleryError({required this.onRetry, this.message, super.key});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 28,
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: Text(
            message ?? 'The templates did not load.',
            style: LandingType.body(17, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Check your connection and try again.',
          style: LandingType.body(14, color: LandingColors.ink62),
        ),
        const SizedBox(height: 16),
        GhostButton(label: 'Try again', onPressed: onRetry),
      ],
    ),
  );
}

/// A gallery with nothing in it.
class GalleryEmpty extends StatelessWidget {
  const GalleryEmpty({
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 28,
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: LandingType.body(17, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          message,
          style: LandingType.body(14, height: 1.55, color: LandingColors.ink62),
        ),
        if (action != null) ...<Widget>[const SizedBox(height: 16), action!],
      ],
    ),
  );
}
