import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../compose/application/compose_controller.dart';
import '../../application/template_customizer_controller.dart';
import '../../domain/studio_template.dart';
import '../../domain/template_layers.dart';
import 'ai_tool_image.dart';

/// The web's `TemplateCustomizer` as a sheet: the template's named layers
/// (title, subtitle, image) filled in here, rendered to a PNG on the server
/// (`POST /studio/customize`) and handed to the share sheet, where it is
/// saved to Photos or sent — the phone's Download — or, as the web's "Use as
/// Post", handed to Write as a new post's image (`/create?source=festive`).
class TemplateCustomizerSheet extends ConsumerStatefulWidget {
  const TemplateCustomizerSheet({required this.template, super.key});

  final StudioTemplate template;

  @override
  ConsumerState<TemplateCustomizerSheet> createState() =>
      _TemplateCustomizerSheetState();
}

class _TemplateCustomizerSheetState
    extends ConsumerState<TemplateCustomizerSheet> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _subtitle = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    super.dispose();
  }

  String get _fileName =>
      'custom-poster-'
      '${widget.template.name.toLowerCase().replaceAll(RegExp(r'\s+'), '-')}'
      '.png';

  /// "Use as post": the PNG becomes the image of a new post in Write.
  void _useAsPost(String? poster) {
    if (poster == null) return;
    ref
        .read(composeHandoffProvider.notifier)
        .hand(poster, title: 'Happy ${widget.template.name}');
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('${ZaveRoutes.create}?source=festive');
  }

  @override
  Widget build(BuildContext context) {
    final String id = widget.template.id;
    final AsyncValue<TemplateLayers> layers = ref.watch(
      templateLayersProvider(id),
    );
    final TemplateCustomizerState state = ref.watch(
      templateCustomizerProvider(id),
    );
    final TemplateCustomizer controller = ref.read(
      templateCustomizerProvider(id).notifier,
    );

    final TemplateLayers? found = layers.value;
    if (found != null && !_seeded) {
      _seeded = true;
      _title.text = found.title;
      _subtitle.text = found.subtitle;
    }

    return LandingSheet(
      title: 'Customize ${widget.template.name}',
      description: 'Fill in the words and the image, then make the PNG.',
      child: layers.when(
        loading: () => const LandingSkeletonGroup(
          label: 'Reading the template',
          child: Column(
            children: <Widget>[
              LandingSkeleton(height: 52),
              SizedBox(height: 12),
              LandingSkeleton(height: 52),
            ],
          ),
        ),
        error: (Object e, StackTrace _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'The template did not load. Try again.',
              style: LandingType.body(15, color: LandingColors.ink62),
            ),
            const SizedBox(height: 12),
            GhostButton(
              label: 'Try again',
              onPressed: () => ref.invalidate(templateLayersProvider(id)),
            ),
          ],
        ),
        data: (TemplateLayers l) => !l.isEditable
            ? Text(
                l.foundDesign
                    ? 'This template has no layers to fill in. A '
                          'template needs layers named “title”, '
                          '“subtitle” or “image”.'
                    : 'This template has no design to fill in yet.',
                style: LandingType.body(15, color: LandingColors.ink62),
              )
            : _Form(
                layers: l,
                state: state,
                title: _title,
                subtitle: _subtitle,
                onEdited: controller.edited,
                onPick: controller.pickImage,
                onClearImage: controller.clearImage,
                onRender: () => controller.render(
                  title: l.hasTitle ? _title.text : null,
                  subtitle: l.hasSubtitle ? _subtitle.text : null,
                ),
                onShare: () => controller.share(fileName: _fileName),
                onUseAsPost: () => _useAsPost(state.poster),
              ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({
    required this.onUseAsPost,
    required this.layers,
    required this.state,
    required this.title,
    required this.subtitle,
    required this.onEdited,
    required this.onPick,
    required this.onClearImage,
    required this.onRender,
    required this.onShare,
  });

  final TemplateLayers layers;
  final TemplateCustomizerState state;
  final TextEditingController title;
  final TextEditingController subtitle;
  final VoidCallback onEdited;
  final VoidCallback onPick;
  final VoidCallback onClearImage;
  final VoidCallback onRender;
  final VoidCallback onShare;
  final VoidCallback onUseAsPost;

  @override
  Widget build(BuildContext context) {
    final Uint8List? poster = state.posterBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (layers.hasTitle) ...<Widget>[
          LandingField(
            label: 'Title',
            controller: title,
            maxLength: 120,
            enabled: !state.busy,
            onChanged: (_) => onEdited(),
          ),
          const SizedBox(height: 12),
        ],
        if (layers.hasSubtitle) ...<Widget>[
          LandingField(
            label: 'Subtitle',
            controller: subtitle,
            maxLength: 200,
            multiline: true,
            minLines: 2,
            enabled: !state.busy,
            onChanged: (_) => onEdited(),
          ),
          const SizedBox(height: 12),
        ],
        if (layers.hasImage) ...<Widget>[
          LandingLabel('IMAGE', size: 12, color: LandingColors.ink55),
          const SizedBox(height: 8),
          if (state.imageData != null)
            Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: AiToolImage(source: state.imageData, aspectRatio: 1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: QuietButton(
                    label: 'Remove image',
                    onPressed: state.busy ? null : onClearImage,
                  ),
                ),
              ],
            )
          else
            GhostButton(
              label: 'Choose a photo',
              icon: LandingIcons.image,
              busy: state.pickingImage,
              expand: true,
              onPressed: state.busy ? null : onPick,
            ),
          const SizedBox(height: 4),
          Text(
            'No photo keeps the template’s own image.',
            style: LandingType.body(13, color: LandingColors.ink55),
          ),
          const SizedBox(height: 16),
        ],
        if (state.error != null) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              state.error!,
              style: LandingType.body(14, color: LandingColors.error),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (poster != null) ...<Widget>[
          Semantics(
            image: true,
            label: 'Your poster',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                poster,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox(height: 120),
              ),
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save or share PNG',
            icon: LandingIcons.download,
            expand: true,
            busy: state.sharing,
            onPressed: state.busy ? null : onShare,
          ),
          const SizedBox(height: 12),
          GhostButton(
            label: 'Use as post',
            expand: true,
            onPressed: state.busy ? null : onUseAsPost,
          ),
        ] else
          PrimaryButton(
            label: 'Make the PNG',
            expand: true,
            busy: state.rendering,
            onPressed: state.busy ? null : onRender,
          ),
      ],
    );
  }
}
