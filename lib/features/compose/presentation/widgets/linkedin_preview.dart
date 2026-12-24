import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/compose_draft.dart';
import '../compose_words.dart';
import 'compose_image_view.dart';

/// "LinkedIn preview" — the web's `LinkedInPreview`: the post as it reads in
/// the feed, on a phone or a computer, with where LinkedIn folds it behind
/// "…see more". Only what is real: the author, the text and the image —
/// no reactions or comments, which a post that is not out yet does not have.
class LinkedInPreview extends StatefulWidget {
  const LinkedInPreview({
    required this.content,
    this.name,
    this.headline,
    this.avatarUrl,
    this.image,
    this.imageLabel,
    super.key,
  });

  final String content;

  /// The account or page; null while it is still loading.
  final String? name;
  final String? headline;
  final String? avatarUrl;
  final ComposeImage? image;

  /// What the image is ("Card"), when its flags do not say.
  final String? imageLabel;

  @override
  State<LinkedInPreview> createState() => _LinkedInPreviewState();
}

class _LinkedInPreviewState extends State<LinkedInPreview> {
  bool _computer = false;

  @override
  Widget build(BuildContext context) {
    final List<String> paragraphs = paragraphsOf(widget.content);
    final int fold = foldAfter(
      paragraphs,
      _computer ? computerFoldChars : phoneFoldChars,
    );
    final ComposeImage? image = widget.image;

    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'LinkedIn preview',
              style: LandingType.display(22, em: -0.04, height: 1.08),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            container: true,
            label: 'Preview size',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChipToggle(
                  label: 'Phone',
                  pressed: !_computer,
                  showCheck: false,
                  onPressed: () => setState(() => _computer = false),
                ),
                ChipToggle(
                  label: 'Computer',
                  pressed: _computer,
                  showCheck: false,
                  onPressed: () => setState(() => _computer = true),
                ),
              ],
            ),
          ),
          if (widget.name != null) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                AvatarFace(size: 44, url: widget.avatarUrl, name: widget.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.name!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LandingType.body(16, weight: FontWeight.w700),
                      ),
                      if (widget.headline != null)
                        Text(
                          widget.headline!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LandingType.body(
                            13,
                            color: LandingColors.ink55,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (paragraphs.isEmpty)
            Text(
              'Your post shows here as you write it.',
              style: LandingType.body(
                15,
                height: 1.7,
                color: LandingColors.ink55,
              ),
            )
          else
            for (int i = 0; i < paragraphs.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              Text(
                paragraphs[i],
                style: LandingType.body(
                  15,
                  height: 1.7,
                  color: fold != -1 && i > fold
                      ? LandingColors.ink55
                      : i == 0
                      ? LandingColors.white
                      : LandingColors.ink88,
                ),
              ),
              if (i == fold && i < paragraphs.length - 1) ...<Widget>[
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    const Expanded(child: _DashedLine()),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 4,
                      child: Text(
                        'LinkedIn shows “…see more” about here',
                        style: LandingType.mono(12, color: LandingColors.ink55),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          if (image != null && image.hasPreview) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              image: true,
              label: 'The image that goes with your post',
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: LandingColors.glass,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: LandingColors.glassLine),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ComposeImageView(image: image),
                      // Bottom right, as on the web: a poster's bottom left
                      // is its author.
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x99000000),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${widget.imageLabel ?? (image.aiGenerated ? 'Poster' : 'Your photo')} · 4:5',
                            style: LandingType.mono(
                              13,
                              color: LandingColors.ink88,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints c) {
      final int n = (c.maxWidth / 8).floor();
      return Row(
        children: <Widget>[
          for (int i = 0; i < n; i++)
            Container(
              width: 4,
              height: 1,
              margin: const EdgeInsets.only(right: 4),
              color: const Color(0x29FFFFFF),
            ),
        ],
      );
    },
  );
}
