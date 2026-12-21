import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/zave/zave_image.dart';
import '../../domain/library_post.dart';
import '../post_words.dart';
import 'post_kit.dart';

/// One post as a tile in the library's two columns (LandingPosts; the web's
/// components/posts/PostTile.tsx).
///
/// A panel in the board's cycle of tones and shapes — night 4:5, ink 1:1,
/// night-corner 3:4 — with the mono kicker and the Manrope title; a post with
/// an image shows it between them and the tile grows to fit. Under the tile:
/// the day and its figure. A post waiting for the user's OK keeps its own
/// Approve and Delete (CLAUDE.md: every post keeps its own Approve); a
/// published post keeps "Open on LinkedIn" from the app's old row.
class PostTile extends StatelessWidget {
  const PostTile({
    required this.post,
    required this.look,
    required this.onOpen,
    this.withStatus = false,
    this.busy = false,
    this.onApprove,
    this.onDelete,
    this.onOpenLinkedIn,
    super.key,
  });

  final LibraryPost post;

  /// The tile's place in the cycle (column × 2 + row).
  final int look;
  final bool withStatus;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback? onApprove;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenLinkedIn;

  static const List<PanelTone> _tones = <PanelTone>[
    PanelTone.night,
    PanelTone.ink,
    PanelTone.nightCorner,
  ];

  @override
  Widget build(BuildContext context) {
    final ({String label, String title}) text = tileText(post);
    final (int, double) cycle = tileCycle[look % tileCycle.length];
    final String? image = post.imageSrc;
    final String day = tileDate(post);
    final String? figure = tileFigure(post, withStatus: withStatus);
    final bool approvable = needsApprove(post) && onApprove != null;

    final Widget kicker = Text(
      text.label,
      style: LandingType.mono(12, color: LandingColors.ink62),
    );
    final Widget title = Text(
      text.title,
      maxLines: image != null ? 3 : 6,
      overflow: TextOverflow.ellipsis,
      style: LandingType.display(
        17,
        weight: FontWeight.w800,
        em: -0.02,
        height: 1.15,
      ),
    );

    final Widget panel = LandingPanel(
      tone: _tones[cycle.$1],
      padding: const EdgeInsets.all(16),
      child: image != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                kicker,
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: PostImage(url: image),
                  ),
                ),
                const SizedBox(height: 10),
                title,
              ],
            )
          : AspectRatio(
              aspectRatio: cycle.$2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  kicker,
                  Flexible(child: title),
                ],
              ),
            ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LandingPressable(
          onTap: onOpen,
          semanticLabel: '${text.label}: ${text.title}',
          builder: (BuildContext context, bool pressed) =>
              Opacity(opacity: pressed ? 0.85 : 1, child: panel),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  day,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(13, color: LandingColors.ink55),
                ),
              ),
              if (figure != null)
                Flexible(
                  child: Text(
                    figure,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: LandingType.body(13, color: LandingColors.ink88),
                  ),
                ),
            ],
          ),
        ),
        if (approvable || (onOpenLinkedIn != null && post.linkedinUrl != null))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: <Widget>[
                if (approvable)
                  Expanded(
                    child: PrimaryButton(
                      label: busy ? 'Approving…' : 'Approve',
                      busy: busy,
                      expand: true,
                      semanticLabel: 'Approve “${text.title}”',
                      onPressed: busy ? null : onApprove,
                    ),
                  ),
                if (!approvable) const Spacer(),
                if (approvable && onDelete != null)
                  LandingIconButton(
                    glyph: postTrashGlyph,
                    label: 'Delete “${text.title}”',
                    tone: LandingIconButtonTone.ghost,
                    iconSize: 16,
                    onPressed: busy ? null : onDelete,
                  ),
                if (onOpenLinkedIn != null && post.linkedinUrl != null)
                  LandingIconButton(
                    glyph: LandingIcons.external,
                    label: 'Open “${text.title}” on LinkedIn',
                    tone: LandingIconButtonTone.ghost,
                    iconSize: 16,
                    onPressed: onOpenLinkedIn,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A post's image from its stored URL — a `data:` poster (older posts) or our
/// Storage URL. Decoded by [ZaveImage]'s shared cache; a malformed `data:`
/// URL draws nothing and never throws.
class PostImage extends StatelessWidget {
  const PostImage({required this.url, this.fit = BoxFit.cover, super.key});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) =>
      ZaveImage(source: url, fit: fit, tone: ZaveImageTone.quiet);
}
