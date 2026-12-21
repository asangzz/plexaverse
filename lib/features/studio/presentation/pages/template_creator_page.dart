import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/template_controller.dart';
import '../../application/template_creator_state.dart';
import '../../domain/studio_repository.dart';
import '../widgets/canvas_presets.dart';
import '../widgets/css_value.dart';

/// **Template Creator** — the web's `/template-creator`, in the Landing style.
///
/// Four steps: a reference photo from the library, a page size and a style
/// (and an optional logo), a check of what will be made, and the new
/// template, opened in Studio at `/studio?project=<id>`.
class TemplateCreatorPage extends ConsumerWidget {
  const TemplateCreatorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TemplateCreatorState state = ref.watch(
      templateCreatorControllerProvider,
    );

    return LandingScaffold(
      header: const LandingBackHeader(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: <Widget>[
          const LandingPageTitle('Template creator', eyebrow: 'PLEXA STUDIO'),
          const SizedBox(height: 12),
          Text(
            'Show Plexa a design you like and it builds you a template you can '
            'fill.',
            style: LandingType.body(15, color: LandingColors.ink62),
          ),
          const SizedBox(height: 24),
          _StepRail(step: state.step),
          const SizedBox(height: 24),
          if (state.error != null) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: Text(
                state.error!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            ),
            const SizedBox(height: 16),
          ],
          switch (state.step) {
            TemplateStep.upload => _UploadStep(state: state),
            TemplateStep.configure => _ConfigureStep(state: state),
            TemplateStep.generate => _GenerateStep(state: state),
            TemplateStep.result => _ResultStep(state: state),
          },
        ],
      ),
    );
  }
}

/// Four segments; the ones you have reached are white.
class _StepRail extends StatelessWidget {
  const _StepRail({required this.step});

  final TemplateStep step;

  static const List<String> _names = <String>[
    'Reference',
    'Configure',
    'Generate',
    'Done',
  ];

  @override
  Widget build(BuildContext context) {
    final int reached = TemplateStep.values.indexOf(step);
    return Semantics(
      label: 'Step ${reached + 1} of 4, ${_names[reached]}',
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < TemplateStep.values.length; i++) ...<Widget>[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= reached
                      ? LandingColors.white
                      : LandingColors.glassLine,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (i < TemplateStep.values.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

/// Step 1 — the reference.
class _UploadStep extends ConsumerWidget {
  const _UploadStep({required this.state});

  final TemplateCreatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TemplateCreatorController controller = ref.read(
      templateCreatorControllerProvider.notifier,
    );
    return LandingPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const LandingCardTitle(
            title: 'Reference image',
            subtitle:
                'A screenshot or design to reimagine. Its layout, colours and '
                'styling are what Plexa reads.',
          ),
          const SizedBox(height: 16),
          if (state.hasReference) ...<Widget>[
            _ImagePreview(url: state.referenceImage!, label: 'Your reference'),
            const SizedBox(height: 12),
          ],
          GhostButton(
            label: state.hasReference ? 'Choose another' : 'Choose a photo',
            icon: LandingIcons.image,
            expand: true,
            busy: state.picking,
            onPressed: state.busy ? null : controller.pickReference,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Next',
            expand: true,
            onPressed: state.hasReference && !state.busy
                ? controller.next
                : null,
          ),
        ],
      ),
    );
  }
}

/// Step 2 — page size, style, naming, options, branding.
class _ConfigureStep extends ConsumerStatefulWidget {
  const _ConfigureStep({required this.state});

  final TemplateCreatorState state;

  @override
  ConsumerState<_ConfigureStep> createState() => _ConfigureStepState();
}

class _ConfigureStepState extends ConsumerState<_ConfigureStep> {
  late final TextEditingController _name = TextEditingController(
    text: widget.state.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TemplateCreatorState state = widget.state;
    final TemplateCreatorController controller = ref.read(
      templateCreatorControllerProvider.notifier,
    );
    final TemplateStyle style = TemplateStyle.all.firstWhere(
      (TemplateStyle s) => s.id == state.styleId,
      orElse: () => TemplateStyle.all.first,
    );

    // One scrolling row per choice: a long label never has to wrap.
    Widget chips<T>(
      List<T> options,
      String Function(T) label,
      bool Function(T) selected,
      void Function(T) onTap,
    ) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final T o in options) ...<Widget>[
            ChipToggle(
              label: label(o),
              pressed: selected(o),
              showCheck: false,
              onPressed: () => onTap(o),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const LandingLabel('CANVAS SIZE', size: 12),
        const SizedBox(height: 10),
        chips<CanvasPreset>(
          CanvasPreset.all,
          (CanvasPreset p) => p.name,
          (CanvasPreset p) => p.name == state.preset.name,
          controller.setPreset,
        ),
        const SizedBox(height: 6),
        Text(
          state.preset.dimensions,
          style: LandingType.mono(12, color: LandingColors.ink55),
        ),
        const SizedBox(height: 24),
        const LandingLabel('OVERALL STYLE', size: 12),
        const SizedBox(height: 10),
        chips<TemplateStyle>(
          TemplateStyle.all,
          (TemplateStyle s) => s.name,
          (TemplateStyle s) => s.id == state.styleId,
          (TemplateStyle s) => controller.setStyle(s.id),
        ),
        const SizedBox(height: 6),
        Text(
          style.description,
          style: LandingType.body(13, color: LandingColors.ink55),
        ),
        const SizedBox(height: 24),
        LandingField(
          label: 'Template name',
          controller: _name,
          placeholder: state.effectiveName,
          onChanged: controller.setName,
        ),
        const SizedBox(height: 24),
        const LandingLabel('CATEGORY', size: 12),
        const SizedBox(height: 10),
        chips<String>(
          kTemplateCategories,
          categoryLabel,
          (String c) => c == state.category,
          controller.setCategory,
        ),
        const SizedBox(height: 24),
        LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Include AI content',
                      style: LandingType.body(16, weight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Add a heading, a subheading and a call to action.',
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
              LandingSwitch(
                value: state.includeText,
                label: 'Include AI content',
                onChanged: controller.setIncludeText,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const LandingLabel('BRANDING (OPTIONAL)', size: 12),
        const SizedBox(height: 10),
        if (state.logoImage != null) ...<Widget>[
          _ImagePreview(url: state.logoImage!, label: 'Your logo'),
          const SizedBox(height: 8),
          QuietButton(
            label: 'Remove logo',
            onPressed: state.busy ? null : controller.clearLogo,
          ),
        ] else
          GhostButton(
            label: 'Add a logo',
            icon: LandingIcons.plus,
            expand: true,
            busy: state.picking,
            onPressed: state.busy ? null : controller.pickLogo,
          ),
        const SizedBox(height: 28),
        PrimaryButton(
          label: 'Continue',
          expand: true,
          onPressed: state.busy ? null : controller.next,
        ),
        const SizedBox(height: 10),
        GhostButton(label: 'Back', expand: true, onPressed: controller.back),
      ],
    );
  }
}

/// Step 3 — what will be made, and the call.
class _GenerateStep extends ConsumerWidget {
  const _GenerateStep({required this.state});

  final TemplateCreatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TemplateCreatorController controller = ref.read(
      templateCreatorControllerProvider.notifier,
    );
    final TemplateStyle style = TemplateStyle.all.firstWhere(
      (TemplateStyle s) => s.id == state.styleId,
      orElse: () => TemplateStyle.all.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const LandingLabel('READY TO GENERATE', size: 12),
              const SizedBox(height: 10),
              Text(state.effectiveName, style: LandingType.cardTitle),
              const SizedBox(height: 6),
              Text(
                '${state.preset.dimensions} · ${style.name} · '
                '${categoryLabel(state.category)}',
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  if (state.hasReference)
                    Expanded(
                      child: _ImagePreview(
                        url: state.referenceImage!,
                        label: 'Your reference',
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: LandingIcon(
                      LandingIcons.arrowRight,
                      size: 20,
                      color: LandingColors.ink45,
                    ),
                  ),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: state.preset.width / state.preset.height,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: LandingColors.glass,
                          border: Border.all(color: LandingColors.glassLine),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          child: Text(
            state.generating
                ? 'Plexa is reading your design and drawing the template. '
                      'This takes about a minute.'
                : 'Plexa reads the reference, draws a fresh background and '
                      'saves the template to your designs.',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Generate template',
          icon: LandingIcons.sparkle,
          expand: true,
          size: LandingButtonSize.lg,
          busy: state.generating,
          onPressed: state.busy ? null : controller.generate,
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Back',
          expand: true,
          onPressed: state.busy ? null : controller.back,
        ),
      ],
    );
  }
}

/// Step 4 — the new template, and the way into Studio.
class _ResultStep extends ConsumerWidget {
  const _ResultStep({required this.state});

  final TemplateCreatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CreatedTemplate? created = state.created;
    final TemplateCreatorController controller = ref.read(
      templateCreatorControllerProvider.notifier,
    );
    return LandingPanel(
      tone: PanelTone.nightCorner,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const LandingChip(label: 'Saved', dot: LandingColors.live),
          const SizedBox(height: 14),
          Text(
            created?.name ?? state.effectiveName,
            style: LandingType.cardTitle,
          ),
          const SizedBox(height: 6),
          Text(
            'It is in your designs, ready to fill in Studio.',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
          if (created != null && created.images.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            _ImagePreview(url: created.images.first, label: 'The background'),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Open in Studio',
            expand: true,
            onPressed: created == null
                ? null
                : () => context.push(
                    '${ZaveRoutes.studio}?project=${created.id}',
                  ),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Make another',
            expand: true,
            onPressed: controller.reset,
          ),
        ],
      ),
    );
  }
}

/// A picked or generated image in a 4:3 window.
class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.url, required this.label});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object>? provider = studioImageProvider(url);
    final Widget fallback = Center(
      child: Text(
        'That image did not load',
        style: LandingType.body(13, color: LandingColors.ink55),
      ),
    );
    return Semantics(
      image: true,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: LandingColors.glass,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: provider == null
                ? fallback
                : Image(
                    image: provider,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => fallback,
                  ),
          ),
        ),
      ),
    );
  }
}
