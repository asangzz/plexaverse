import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/studio_design.dart';
import 'css_value.dart';
import 'studio_shared.dart';

/// One row in the Studio library.
///
/// The web renders these as a four-column grid of thumbnail cards whose edit
/// and delete buttons only appear on hover — which on a phone means they never
/// appear at all. So the actions move onto a persistent trailing control that
/// opens a sheet, and the card itself opens the design. Same two actions, same
/// destructive confirmation; reachable by a finger.
///
/// A summary row carries no element tree (the list endpoint omits `data` to
/// stay small), so the preview is the server's [StudioDesign.thumbnail] when
/// there is one and a proportioned placeholder when there is not — never a
/// spinner, because nothing is loading.
class DesignTile extends StatelessWidget {
  const DesignTile({
    required this.design,
    required this.onOpen,
    this.onMore,
    this.busy = false,
    super.key,
  });

  final StudioDesign design;
  final VoidCallback onOpen;

  /// Opens the actions sheet. Null for a template, which the user copies
  /// rather than edits.
  final VoidCallback? onMore;

  /// The design is being opened or copied.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      onTap: busy ? null : onOpen,
      semanticLabel: busy ? '${design.name}, opening' : 'Open ${design.name}',
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Thumbnail(design: design),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  design.name,
                  style: LandingType.body(
                    17,
                    weight: FontWeight.w700,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  _meta(design),
                  style: LandingType.mono(12, color: LandingColors.ink50),
                ),
                if (design.isTemplate ||
                    design.categoryLabel != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (design.isTemplate)
                        const LandingChip(
                          label: 'Template',
                          dot: LandingColors.lavender,
                        ),
                      if (design.categoryLabel != null)
                        LandingChip(label: design.categoryLabel!),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (busy)
            const SizedBox(
              height: LandingSize.hit,
              width: LandingSize.hit,
              child: Center(
                child: SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: LandingColors.white,
                  ),
                ),
              ),
            )
          else if (onMore != null)
            LandingIconButton(
              glyph: LandingIcons.dots,
              label: 'Design actions',
              tone: LandingIconButtonTone.ghost,
              onPressed: onMore,
            ),
        ],
      ),
    );
  }

  /// "1080 × 1350 · Updated 17 Sep". The date is parsed leniently — a row
  /// whose timestamp we cannot read still deserves its dimensions.
  static String _meta(StudioDesign design) {
    final StringBuffer out = StringBuffer('${design.width} × ${design.height}');
    final DateTime? updated = design.updatedAtDate;
    if (updated != null) {
      const List<String> months = <String>[
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final DateTime local = updated.toLocal();
      out.write(' · Updated ${local.day} ${months[local.month - 1]}');
    }
    return out.toString();
  }
}

/// The tile's preview square.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.design});

  final StudioDesign design;

  /// Kept square regardless of the design's own ratio so the list's left edge
  /// stays a column. A 2480×3508 A4 poster beside a 1600×900 banner would
  /// otherwise make every row a different height.
  ///
  /// One tap target plus one gutter step.
  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object>? provider = studioImageProvider(
      design.thumbnail,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: _size,
        width: _size,
        child: provider == null
            ? const _TilePlaceholder()
            : Image(
                image: provider,
                fit: BoxFit.cover,
                // A tile that is still decoding, and one that failed, both
                // used to be a blank square. Same glyph as the no-thumbnail
                // branch above, so a slow grid reads as a grid of designs
                // rather than a grid of holes.
                frameBuilder:
                    (_, Widget child, int? frame, bool wasSyncLoaded) =>
                        wasSyncLoaded || frame != null
                        ? child
                        : const _TilePlaceholder(),
                errorBuilder: (_, _, _) => const _TilePlaceholder(),
              ),
      ),
    );
  }
}

/// What a tile shows before, and instead of, a thumbnail.
class _TilePlaceholder extends StatelessWidget {
  const _TilePlaceholder();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: const Center(
      child: LandingIcon(
        LandingIcons.image,
        size: 22,
        color: LandingColors.ink45,
      ),
    ),
  );
}
