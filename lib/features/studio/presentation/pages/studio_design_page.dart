import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/tour_anchor.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/studio_editor_controller.dart';
import '../../application/studio_export_controller.dart';
import '../../application/studio_editor_state.dart';
import '../../domain/studio_design.dart';
import '../widgets/ai_designer_sheet.dart';
import '../widgets/design_canvas.dart';
import '../widgets/studio_shared.dart';

/// **One design, open for light editing** — the web's `/studio?project=<id>`.
///
/// ## The scope, stated where it is easiest to violate
///
/// The web's editor view is a vector canvas: six tools, drag-to-move,
/// twelve-pixel resize handles, a layer tree with drag-to-nest, a right-click
/// menu and fourteen keyboard shortcuts. **None of that is here, on purpose.**
/// A phone has no hover, no right-click, no keyboard and no room for the two
/// 280px panels the editor's layout is built around.
///
/// What a phone CAN do well is the part users actually do most: open a poster,
/// fix its words, change its picture, and ask the AI Designer for a different
/// take. That is this screen, and each of those four things is a real control
/// that does exactly what it says.
///
/// ## Light edit works through NAMED layers
///
/// The text and image sections list the design's text and image nodes by their
/// layer name. A template that follows the web's own naming guide (`title`,
/// `subtitle`, `image`) is therefore editable here without any further work —
/// which is the same contract the auto-post pipeline fills templates through.
///
/// ## Saving is explicit
///
/// The web autosaves every five minutes. This does not: a background PATCH
/// that replaces a design somebody is also editing on a laptop is data loss,
/// not convenience. Edits live in memory until **Save**, and the header says
/// so while they are unsaved.
class StudioDesignPage extends ConsumerStatefulWidget {
  const StudioDesignPage({required this.designId, super.key});

  final String designId;

  @override
  ConsumerState<StudioDesignPage> createState() => _StudioDesignPageState();
}

class _StudioDesignPageState extends ConsumerState<StudioDesignPage> {
  /// Which layer the preview outlines. Purely a viewing aid, so it is local
  /// state and dies with the screen.
  String? _highlightId;

  /// The canvas's boundary, drawn to a PNG by Export.
  final GlobalKey _canvasKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final AsyncValue<StudioEditorState> editor = ref.watch(
      studioEditorProvider(widget.designId),
    );

    return LandingScaffold(
      header: LandingBackHeader(
        backLabel: 'Back to Studio',
        onBack: () => context.pop(),
        trailing: editor.value == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TourAnchor(
                    id: 'studio-ai',
                    child: LandingIconButton(
                      glyph: LandingIcons.sparkle,
                      label: 'AI Designer',
                      onPressed: _openDesigner,
                    ),
                  ),
                  const SizedBox(width: 10),
                  LandingIconButton(
                    glyph: LandingIcons.download,
                    label: 'Export',
                    onPressed: () => _openExport(editor.value!),
                  ),
                ],
              ),
      ),
      body: editor.when(
        loading: () => _scroll(<Widget>[
          const LandingSkeletonGroup(
            label: 'Loading the design',
            child: Column(
              children: <Widget>[
                StudioSkeleton(height: _Skeleton.canvas),
                SizedBox(height: 20),
                StudioSkeleton(height: _Skeleton.section),
                SizedBox(height: 12),
                StudioSkeleton(height: _Skeleton.section),
              ],
            ),
          ),
        ]),
        error: (Object error, StackTrace _) => _scroll(<Widget>[
          StudioNotice.failure(
            title: "That design didn't open.",
            body:
                'It may have been deleted, or the connection dropped on '
                'the way.',
            onAction: () =>
                ref.invalidate(studioEditorProvider(widget.designId)),
          ),
        ]),
        data: _body,
      ),
    );
  }

  /// The page's scrolling column, at the kit's gutters.
  Widget _scroll(List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
    children: children,
  );

  Widget _body(StudioEditorState editor) {
    final StudioDesignData data = editor.data;
    final List<StudioElement> texts = data.textElements;
    final List<StudioElement> images = data.imageElements;

    return _scroll(<Widget>[
      LandingPageTitle(editor.design.name, size: 30, height: 1.08),
      const SizedBox(height: 18),
      TourAnchor(
        id: 'studio-canvas',
        child: RepaintBoundary(
          key: _canvasKey,
          child: DesignCanvas(data: data, highlightId: _highlightId),
        ),
      ),
      const SizedBox(height: 16),
      _SaveBar(editor: editor, designId: widget.designId),
      const SizedBox(height: 32),

      const LandingLabel('Text', size: 13),
      const SizedBox(height: 12),
      if (texts.isEmpty)
        const StudioNotice(
          kicker: 'No text layers',
          title: 'Nothing to rewrite here.',
          body:
              'This design has no text nodes. On the web, name a text '
              'layer title or subtitle and it will appear here.',
        )
      else
        for (final StudioElement element in texts) ...<Widget>[
          _TextLayerCard(
            element: element,
            focused: _highlightId == element.id,
            onFocus: () => setState(() => _highlightId = element.id),
            onChanged: (String value) => ref
                .read(studioEditorProvider(widget.designId).notifier)
                .editText(element.id, value),
          ),
          const SizedBox(height: 12),
        ],

      const SizedBox(height: 32),
      const LandingLabel('Images', size: 13),
      const SizedBox(height: 12),
      if (images.isEmpty)
        const StudioNotice(
          kicker: 'No image layers',
          title: 'Nothing to swap here.',
          body: 'This design has no image nodes.',
        )
      else
        for (final StudioElement element in images) ...<Widget>[
          _ImageLayerCard(
            element: element,
            onFocus: () => setState(() => _highlightId = element.id),
            onSwap: () => _openImageSheet(element),
          ),
          const SizedBox(height: 12),
        ],
    ]);
  }

  void _openDesigner() {
    StudioSheet.show<void>(
      context,
      (BuildContext _) => AiDesignerSheet(designId: widget.designId),
    );
  }

  /// The export sheet: the design as a PNG to the share sheet (saved to
  /// Photos or sent — the web's Export → PNG), or its words to the clipboard,
  /// which is what goes into a post's body.
  void _openExport(StudioEditorState editor) {
    final String words = editor.data.textElements
        .map((StudioElement e) => e.textValue.trim())
        .where((String t) => t.isNotEmpty)
        .join('\n\n');

    StudioSheet.show<void>(
      context,
      (BuildContext sheetContext) => Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? _) {
          final StudioPngExport export = ref.watch(
            studioPngExportControllerProvider(widget.designId),
          );
          return StudioSheet(
            children: <Widget>[
              StudioHeading(label: 'Export', title: editor.design.name),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Save or share PNG',
                expand: true,
                icon: LandingIcons.download,
                busy: export.sharing,
                onPressed: export.sharing ? null : () => _sharePng(editor),
              ),
              if (export.error != null) ...<Widget>[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(export.error!, style: studioErrorStyle),
                ),
              ],
              const SizedBox(height: 10),
              GhostButton(
                label: words.isEmpty ? 'No text to copy' : 'Copy the words',
                expand: true,
                icon: LandingIcons.copy,
                onPressed: words.isEmpty
                    ? null
                    : () async {
                        await ClipboardPolicy.copyNonSensitive(words);
                        if (!sheetContext.mounted) return;
                        Navigator.of(sheetContext).pop();
                        _notify('Copied.');
                      },
              ),
              const SizedBox(height: 16),
              Text(
                'The PNG is drawn here at ${editor.data.canvas.width.round()} '
                'px wide. Unsaved edits are in it; save them to keep them.',
                style: studioCaptionStyle,
              ),
            ],
          );
        },
      ),
    );
  }

  /// Clears the layer outline so it is not drawn into the PNG, waits a frame,
  /// then exports.
  Future<void> _sharePng(StudioEditorState editor) async {
    if (_highlightId != null) {
      setState(() => _highlightId = null);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    await ref
        .read(studioPngExportControllerProvider(widget.designId).notifier)
        .share(
          canvasKey: _canvasKey,
          designName: editor.design.name,
          width: editor.data.canvas.width,
        );
  }

  /// Swapping an image.
  ///
  /// Three routes in: `POST /ai/image` generates a replacement inline as a
  /// data URI, a photo from this phone goes on as a data URI (the web reads
  /// an uploaded file the same way), and a pasted https URL always works.
  Future<void> _openImageSheet(StudioElement element) async {
    await StudioSheet.show<void>(
      context,
      (BuildContext _) =>
          _ImageSwapSheet(designId: widget.designId, element: element),
    );
  }

  void _notify(String message) {
    if (!mounted) return;
    showLandingToast(context, message);
  }
}

/// Skeleton block heights — the measured heights of what they stand in for.
abstract final class _Skeleton {
  static const double canvas = 300;
  static const double section = 120;
}

/// The save state, and the only control that writes.
///
/// Reads as a status row until there is something to save, at which point it
/// grows the button. That ordering is deliberate: a permanently-present Save
/// button trains people to ignore it, and then the one time it matters they do.
class _SaveBar extends ConsumerWidget {
  const _SaveBar({required this.editor, required this.designId});

  final StudioEditorState editor;
  final String designId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool failed = editor.saveError != null;

    final String state = failed
        ? 'Not saved'
        : (editor.dirty ? 'Unsaved changes' : 'Saved');

    return StudioCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StudioDot(
                failed
                    ? LandingColors.error
                    : (editor.dirty ? LandingColors.xp : LandingColors.live),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    state,
                    style: LandingType.body(15, weight: FontWeight.w600),
                  ),
                ),
              ),
              Text(
                '${editor.data.canvas.width.round()} × '
                '${editor.data.canvas.height.round()}',
                style: LandingType.mono(12, color: LandingColors.ink50),
              ),
            ],
          ),
          if (failed) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              // A failed save is recoverable — the edits are still in memory.
              'The last save did not go through. Your edits are still here.',
              style: studioErrorStyle,
            ),
          ],
          if (editor.dirty || failed) ...<Widget>[
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Save',
              expand: true,
              busy: editor.saving,
              onPressed: editor.saving
                  ? null
                  : () => ref
                        .read(studioEditorProvider(designId).notifier)
                        .save(),
            ),
          ],
        ],
      ),
    );
  }
}

/// One text layer, editable in place.
class _TextLayerCard extends StatefulWidget {
  const _TextLayerCard({
    required this.element,
    required this.focused,
    required this.onFocus,
    required this.onChanged,
  });

  final StudioElement element;
  final bool focused;
  final VoidCallback onFocus;
  final ValueChanged<String> onChanged;

  @override
  State<_TextLayerCard> createState() => _TextLayerCardState();
}

class _TextLayerCardState extends State<_TextLayerCard> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.element.textValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Seeded once at construction and never re-seeded from the model. The
    // controller is the source of truth while the field has focus; rewriting
    // it on every rebuild would fight the user's cursor on each keystroke.
    return StudioCard(
      focused: widget.focused,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: LandingLabel(widget.element.displayName, size: 13),
              ),
              if (widget.element.fontSize != null)
                Text(
                  '${widget.element.fontSize!.round()}pt',
                  style: LandingType.mono(12, color: LandingColors.ink50),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LandingField(
            label: widget.element.displayName,
            hideLabel: true,
            controller: _controller,
            placeholder: 'Empty',
            multiline: true,
            minLines: 1,
            onChanged: (String value) {
              widget.onFocus();
              widget.onChanged(value);
            },
          ),
        ],
      ),
    );
  }
}

/// One image layer, with its current picture and the swap control.
class _ImageLayerCard extends StatelessWidget {
  const _ImageLayerCard({
    required this.element,
    required this.onFocus,
    required this.onSwap,
  });

  final StudioElement element;
  final VoidCallback onFocus;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) => StudioCard(
    onTap: onFocus,
    semanticLabel: 'Show ${element.displayName} on the preview',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingLabel(element.displayName, size: 13),
        const SizedBox(height: 10),
        // Shows the layer in isolation, at its own shape, using the same
        // renderer the canvas uses — so what you swap is what you saw.
        DesignCanvas(
          data: StudioDesignData(
            canvas: StudioCanvas(
              width: element.width > 0 ? element.width : 1,
              height: element.height > 0 ? element.height : 1,
              background: 'transparent',
            ),
            elements: <StudioElement>[element.copyWith(x: 0.0, y: 0.0)],
          ),
        ),
        const SizedBox(height: 14),
        GhostButton(
          label: element.imageUrl == null ? 'Add an image' : 'Swap image',
          expand: true,
          icon: LandingIcons.image,
          onPressed: onSwap,
        ),
      ],
    ),
  );
}

/// The swap sheet: a generated image, a photo from this phone, or a URL.
class _ImageSwapSheet extends ConsumerStatefulWidget {
  const _ImageSwapSheet({required this.designId, required this.element});

  final String designId;
  final StudioElement element;

  @override
  ConsumerState<_ImageSwapSheet> createState() => _ImageSwapSheetState();
}

class _ImageSwapSheetState extends ConsumerState<_ImageSwapSheet> {
  final TextEditingController _url = TextEditingController();
  final TextEditingController _prompt = TextEditingController();

  @override
  void initState() {
    super.initState();
    // A failure from the last time this sheet was open would otherwise be
    // sitting under an empty prompt. The flag and the message live on the
    // editor now, so clearing them is an explicit act rather than a side
    // effect of the widget being rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(studioEditorProvider(widget.designId).notifier).clearSwapError();
    });
  }

  @override
  void dispose() {
    _url.dispose();
    _prompt.dispose();
    super.dispose();
  }

  /// The closest ratio `/ai/image` offers to the layer's own shape. The route
  /// takes a fixed set, so an arbitrary layer has to be rounded to one — and
  /// rounding to the nearest is visibly better than always asking for a square
  /// and letting `BoxFit.cover` crop the difference away.
  String get _aspectRatio {
    final double w = widget.element.width;
    final double h = widget.element.height;
    if (w <= 0 || h <= 0) return '1:1';
    final double ratio = w / h;
    const Map<String, double> options = <String, double>{
      '16:9': 16 / 9,
      '4:3': 4 / 3,
      '1:1': 1,
      '3:4': 3 / 4,
      '9:16': 9 / 16,
    };
    String best = '1:1';
    double bestDelta = double.infinity;
    options.forEach((String name, double value) {
      final double delta = (value - ratio).abs();
      if (delta < bestDelta) {
        bestDelta = delta;
        best = name;
      }
    });
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final StudioEditorState? editor = ref
        .watch(studioEditorProvider(widget.designId))
        .value;
    final bool generating = editor?.isSwapping(widget.element.id) ?? false;
    final String? error = editor?.swapError;

    return StudioSheet(
      padBottomInset: true,
      children: <Widget>[
        StudioHeading(label: 'Swap image', title: widget.element.displayName),
        const SizedBox(height: 20),

        LandingField(
          label: 'Describe a new image',
          controller: _prompt,
          placeholder: 'A quiet desk at first light, shot from above',
          multiline: true,
          minLines: 2,
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Generate',
          expand: true,
          icon: LandingIcons.sparkle,
          busy: generating,
          onPressed: generating ? null : _generate,
        ),

        const SizedBox(height: 10),
        GhostButton(
          label: 'Choose from my photos',
          expand: true,
          icon: LandingIcons.image,
          onPressed: generating ? null : _fromPhone,
        ),

        const SizedBox(height: 28),
        LandingField(
          label: 'Or paste an image URL',
          controller: _url,
          placeholder: 'https://…',
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _useUrl(),
        ),
        const SizedBox(height: 14),
        GhostButton(label: 'Use this URL', expand: true, onPressed: _useUrl),

        if (error != null) ...<Widget>[
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(error, style: studioErrorStyle),
          ),
        ],
      ],
    );
  }

  void _useUrl() {
    final bool swapped = ref
        .read(studioEditorProvider(widget.designId).notifier)
        .swapImageFromUrl(widget.element.id, _url.text);
    if (swapped) Navigator.of(context).pop();
  }

  Future<void> _fromPhone() async {
    final bool swapped = await ref
        .read(studioEditorProvider(widget.designId).notifier)
        .swapImageFromPhone(widget.element.id);
    if (!swapped || !mounted) return;
    Navigator.of(context).pop();
  }

  /// Fires the generation and closes on success.
  ///
  /// Nothing is held here while it runs: the editor owns the in-flight flag
  /// and applies the image itself, so dismissing this sheet mid-call no
  /// longer throws away a generation the user has already been billed for.
  Future<void> _generate() async {
    final bool swapped = await ref
        .read(studioEditorProvider(widget.designId).notifier)
        .generateImageInto(
          elementId: widget.element.id,
          prompt: _prompt.text,
          aspectRatio: _aspectRatio,
        );
    if (!swapped || !mounted) return;
    Navigator.of(context).pop();
  }
}
