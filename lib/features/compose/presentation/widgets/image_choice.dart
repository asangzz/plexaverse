import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../core/platform/image_picking.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/compose_draft.dart';
import 'compose_bits.dart';
import 'compose_image_view.dart';

/// What "Use this image" does.
enum ImagePick { newPoster, photo, camera, template, none }

/// The post's image (LandingWriteImage): a dashed "No image yet" row, or the
/// image with "Change image" — both open the "Add an image" sheet.
class ImageChoice extends StatelessWidget {
  const ImageChoice({
    required this.image,
    required this.canMakePoster,
    required this.busy,
    required this.onPick,
    this.busyLabel,
    super.key,
  });

  final ComposeImage? image;

  /// A poster brief is stored, so a new one can be drawn from it.
  final bool canMakePoster;
  final bool busy;

  /// "Designing your poster…" while one is being drawn.
  final String? busyLabel;
  final ValueChanged<ImagePick> onPick;

  Future<void> _open(BuildContext context) async {
    final ImagePick? pick = await LandingSheet.show<ImagePick>(
      context,
      builder: (BuildContext _) =>
          _AddImageSheet(image: image, canMakePoster: canMakePoster),
    );
    if (pick != null) onPick(pick);
  }

  @override
  Widget build(BuildContext context) {
    final ComposeImage? current = image;
    final bool has = current != null && current.hasPreview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const ComposeMonoLabel('Image'),
        const SizedBox(height: 8),
        if (has)
          DecoratedBox(
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(LandingSize.panelRadius),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Semantics(
                    image: true,
                    label: 'The image that goes with your post',
                    child: Container(
                      width: 132,
                      height: 165,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: LandingColors.glassLine),
                      ),
                      child: ComposeImageView(image: current, height: 165),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          imageLine(current),
                          style: LandingType.body(
                            15,
                            weight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _SmallPill(
                          label: 'Change image',
                          onPressed: busy ? null : () => _open(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          CustomPaint(
            painter: const _DashedBorder(radius: 24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'No image yet. Photos are portrait, 4:5.',
                      style: LandingType.body(
                        14,
                        height: 1.55,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _SmallPill(
                    label: 'Add an image',
                    onPressed: busy ? null : () => _open(context),
                  ),
                ],
              ),
            ),
          ),
        if (busy && busyLabel != null) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const ComposeSpinner(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  busyLabel!,
                  style: LandingType.body(13, color: LandingColors.ink62),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// "Change image" / "Add an image": 44px, glass, 14px / 600.
class _SmallPill extends StatelessWidget {
  const _SmallPill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onPressed,
      enabled: onPressed != null,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) => Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingColors.ghostLine),
          ),
          child: Text(
            label,
            style: LandingType.body(14, weight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = LandingColors.ghostLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    for (final PathMetric metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
        d += 8;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.radius != radius;
}

class _Option {
  const _Option(this.pick, this.title, this.note);

  final ImagePick pick;
  final String title;
  final String note;
}

/// "Add an image": the choices as radios; nothing happens until "Use this
/// image".
class _AddImageSheet extends StatefulWidget {
  const _AddImageSheet({required this.image, required this.canMakePoster});

  final ComposeImage? image;
  final bool canMakePoster;

  @override
  State<_AddImageSheet> createState() => _AddImageSheetState();
}

class _AddImageSheetState extends State<_AddImageSheet> {
  ImagePick? _picked;

  List<_Option> get _options {
    final bool hasPhoto = widget.image?.kind == ComposeImageKind.photo;
    return <_Option>[
      if (widget.canMakePoster)
        const _Option(ImagePick.newPoster, 'Make a new poster', 'Uses 1 image'),
      _Option(
        ImagePick.photo,
        hasPhoto ? 'Choose another photo' : 'My own photo',
        'From your photos',
      ),
      const _Option(ImagePick.camera, 'Take a photo', 'With the camera'),
      // The web's "A template": a Studio template filled with the post.
      const _Option(ImagePick.template, 'A template', 'Not counted'),
      if (widget.image != null)
        const _Option(ImagePick.none, 'No image', 'Text only'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LandingSheet(
      title: 'Add an image',
      description:
          'Images are portrait, 4:5. You make them here or upload your own.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final _Option o in _options) ...<Widget>[
            _OptionTile(
              option: o,
              selected: _picked == o.pick,
              onTap: () => setState(() => _picked = o.pick),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          PrimaryButton(
            label: 'Use this image',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: _picked == null
                ? null
                : () => Navigator.of(context).pop(_picked),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _Option option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: LandingPressable(
        onTap: onTap,
        selected: selected,
        semanticLabel: '${option.title}, ${option.note}',
        builder: (BuildContext context, bool pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? LandingSurfaces.lavender : null,
            color: selected
                ? null
                : pressed
                ? LandingColors.ghostHover
                : LandingColors.glass,
            borderRadius: BorderRadius.circular(20),
            border: selected
                ? null
                : Border.all(color: LandingColors.glassLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                option.title,
                style: LandingType.body(
                  16,
                  weight: FontWeight.w700,
                  height: 1.4,
                  color: selected
                      ? LandingColors.lavenderInk
                      : LandingColors.white,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                option.note,
                style: LandingType.body(
                  13,
                  height: 1.45,
                  color: selected
                      ? LandingColors.lavenderInk.withValues(alpha: 0.78)
                      : LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The line beside the image — the web's ImageChoice: which kind of image
/// it is, never claiming a poster or a photo for one opened from Posts.
String imageLine(ComposeImage image) => switch (image.kind) {
  ComposeImageKind.template => 'A template',
  ComposeImageKind.existing => 'The image saved with the post',
  ComposeImageKind.photo => 'My own photo',
  ComposeImageKind.poster =>
    image.aiGenerated ? 'Poster made from the post' : 'My own photo',
};

/// Where a picked photo comes from.
ImageSourceKind? sourceFor(ImagePick pick) => switch (pick) {
  ImagePick.photo => ImageSourceKind.gallery,
  ImagePick.camera => ImageSourceKind.camera,
  _ => null,
};
