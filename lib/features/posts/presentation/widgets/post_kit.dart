import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/library_post.dart';
import '../post_words.dart';

// The posts screens' shared pieces, built only from the Landing kit: the
// boards' Manrope titles (the kit's LandingPageTitle sets Urbanist), the
// status chip, the card head, the one-line banner, "Written from", the
// underlined text link and the loading cards.

/// A delete glyph — the kit has none.
const LandingGlyph postTrashGlyph = LandingGlyph(
  '<path d="M4.5 7h15"/><path d="M9.5 7V5h5v2"/>'
  '<path d="M6.5 7l1 12.5h9l1-12.5"/><path d="M10.5 11v5M13.5 11v5"/>',
  stroke: 1.8,
);

/// A heading in Manrope at the boards' sizes: 36 / 1.02 for a page,
/// 30 / 1.08 for a post's page, 26 for a section, 22 for a card.
class PostHeading extends StatelessWidget {
  const PostHeading(
    this.text, {
    this.size = 36,
    this.height = 1.02,
    this.em = -0.045,
    this.maxLines,
    super.key,
  });

  final String text;
  final double size;
  final double height;
  final double em;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: LandingType.display(
        size,
        weight: FontWeight.w800,
        em: em,
        height: height,
      ),
    ),
  );
}

/// The mono line above a title ("Wed 25 · Story post").
class PostKicker extends StatelessWidget {
  const PostKicker(this.text, {this.size = 13, this.color, super.key});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: LandingType.mono(size, color: color ?? LandingColors.ink55),
  );
}

/// The status chip, its dot and words from [stateChip].
class PostStateChip extends StatelessWidget {
  const PostStateChip(this.post, {super.key});

  final LibraryPost post;

  @override
  Widget build(BuildContext context) {
    final ({String label, int dot}) chip = stateChip(post);
    // The kit's LandingChip, with words that wrap instead of overflowing a
    // narrow card or a large text size.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Color(chip.dot),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              chip.label,
              style: LandingType.body(
                13,
                weight: FontWeight.w600,
                color: LandingColors.ink88,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The chip and the kicker on one row; on a narrow card the kicker wraps below.
class PostCardHead extends StatelessWidget {
  const PostCardHead(this.post, {super.key});

  final LibraryPost post;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 6,
    children: <Widget>[PostStateChip(post), PostKicker(postKicker(post))],
  );
}

/// A one-line notice with a dot and an optional action (LandingPostsStates1
/// "Couldn’t load", LandingPostsStates2 "connected again").
class PostBanner extends StatelessWidget {
  const PostBanner({
    required this.text,
    this.live = false,
    this.action,
    super.key,
  });

  final String text;
  final bool live;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      padding: EdgeInsets.fromLTRB(16, 12, action != null ? 12 : 16, 12),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: live ? LandingColors.live : LandingColors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: LandingType.body(
                14,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ),
          if (action != null) ...<Widget>[const SizedBox(width: 12), action!],
        ],
      ),
    ),
  );
}

/// "Written from" — the material the post was written from.
class WrittenFromPanel extends StatelessWidget {
  const WrittenFromPanel(this.items, {super.key});

  final List<PostMaterial> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Written from',
            style: LandingType.mono(14, color: LandingColors.ink62),
          ),
          for (final PostMaterial item in items) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              materialTitle(item.text),
              style: LandingType.body(15, weight: FontWeight.w700, height: 1.4),
            ),
            const SizedBox(height: 2),
            Text(
              <String>[
                materialKind(item.kind),
                if (item.addedAt != null) addedOn(item.addedAt),
              ].join(' · '),
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ],
        ],
      ),
    );
  }
}

/// The underlined text link ("Read the whole post", "Take back my OK").
class PostTextLink extends StatelessWidget {
  const PostTextLink({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (BuildContext context, bool pressed) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      child: Align(
        alignment: Alignment.centerLeft,
        widthFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            style:
                LandingType.body(
                  15,
                  weight: FontWeight.w600,
                  color: pressed ? LandingColors.white : LandingColors.ink88,
                ).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: LandingColors.ghostLine,
                ),
          ),
        ),
      ),
    ),
  );
}

/// The loading cards of the card tabs (LandingPostsStates1).
class PostCardSkeletons extends StatelessWidget {
  const PostCardSkeletons({this.count = 2, super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (int i = 0; i < count; i++) ...<Widget>[
        if (i > 0) const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                LandingSkeleton(width: c.maxWidth * 0.34, height: 20),
                const SizedBox(height: 10),
                LandingSkeleton(width: c.maxWidth * 0.86),
                const SizedBox(height: 10),
                LandingSkeleton(width: c.maxWidth * 0.62, height: 12),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}
