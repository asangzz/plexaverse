import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/reimagine_controller.dart';
import '../../domain/studio_template.dart';
import '../widgets/ai_tool_image.dart';
import '../widgets/template_customizer_sheet.dart';
import '../widgets/template_gallery.dart'
    show categoryLabel, studioCategoryLabels;

/// **Reimagine** — the web's `/reimagine`, in the Landing style.
///
/// Browse the published Studio templates. Each one opens a sheet with the
/// web's two actions: **Customize** (the web's Preview — fill the template's
/// title, subtitle and image, render a PNG, share it) and **Use template**
/// (copy it into your designs, then open the copy in Studio at
/// `/studio?project=<id>`, as the web redirects).
///
/// On the web both actions sit in a hover overlay, so the page does nothing
/// on a touch screen. Here the tile is the control.
class ReimaginePage extends ConsumerWidget {
  const ReimaginePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<StudioTemplate>> gallery = ref.watch(
      reimagineControllerProvider,
    );

    return LandingScaffold(
      header: const LandingBackHeader(),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.black,
        onRefresh: () async {
          ref.invalidate(reimagineControllerProvider);
          await ref.read(reimagineControllerProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: <Widget>[
            const LandingPageTitle('Reimagine', eyebrow: 'STUDIO TEMPLATES'),
            const SizedBox(height: 12),
            Text(
              'Browse designs and make them yours. Fill one in here, or copy '
              'it into your designs and open it in Studio.',
              style: LandingType.body(15, color: LandingColors.ink62),
            ),
            const SizedBox(height: 24),
            ...gallery.when(
              loading: () => <Widget>[
                const LandingSkeletonGroup(
                  label: 'Loading templates',
                  child: Column(
                    children: <Widget>[
                      LandingSkeleton(height: 220),
                      SizedBox(height: 16),
                      LandingSkeleton(height: 220),
                    ],
                  ),
                ),
              ],
              error: (Object e, StackTrace _) => <Widget>[
                _Message(
                  title: 'The templates did not load',
                  body: 'Check your connection and try again.',
                  action: GhostButton(
                    label: 'Try again',
                    onPressed: () =>
                        ref.invalidate(reimagineControllerProvider),
                  ),
                ),
              ],
              data: (List<StudioTemplate> templates) => <Widget>[
                _Gallery(templates: templates),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Gallery extends ConsumerWidget {
  const _Gallery({required this.templates});

  final List<StudioTemplate> templates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? selected = ref.watch(reimagineCategoryProvider);
    final List<String> categories = studioCategoriesOf(templates);
    final List<StudioTemplate> visible = selected == null
        ? templates
        : templates
              .where((StudioTemplate t) => t.category == selected)
              .toList(growable: false);
    void select(String? c) =>
        ref.read(reimagineCategoryProvider.notifier).select(c);

    if (templates.isEmpty) {
      return const _Message(
        title: 'Templates are on their way',
        body:
            'There are no published Studio templates yet. When there are, '
            'they show up here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (categories.isNotEmpty) ...<Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                ChipToggle(
                  label: 'All',
                  pressed: selected == null,
                  showCheck: false,
                  onPressed: () => select(null),
                ),
                for (final String c in categories) ...<Widget>[
                  const SizedBox(width: 8),
                  ChipToggle(
                    label: categoryLabel(studioCategoryLabels, c).name,
                    pressed: selected == c,
                    showCheck: false,
                    onPressed: () => select(c),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (visible.isEmpty)
          _Message(
            title: 'Nothing in this category',
            body: 'Try another category, or go back to all templates.',
            action: GhostButton(
              label: 'Show all',
              onPressed: () => select(null),
            ),
          )
        else
          for (final StudioTemplate t in visible) ...<Widget>[
            _Tile(template: t),
            const SizedBox(height: 16),
          ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.template});

  final StudioTemplate template;

  @override
  Widget build(BuildContext context) {
    final String? category = template.category;
    return LandingPressable(
      onTap: () => LandingSheet.show<void>(
        context,
        builder: (BuildContext _) => _TemplateSheet(template: template),
      ),
      semanticLabel: 'Open ${template.name}',
      builder: (BuildContext context, bool pressed) => AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: pressed ? 0.8 : 1,
        child: LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AiToolImage(
                  source: template.thumbnail,
                  aspectRatio: 4 / 3,
                  label: template.sizeLabel,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            template.name,
                            style: LandingType.body(
                              17,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const LandingIcon(
                          LandingIcons.chevronRight,
                          size: 18,
                          color: LandingColors.ink55,
                        ),
                      ],
                    ),
                    if (template.description?.isNotEmpty ?? false) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        template.description!,
                        style: LandingType.body(14, color: LandingColors.ink62),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        LandingChip(label: template.sizeLabel),
                        if (category != null)
                          LandingChip(
                            label: categoryLabel(
                              studioCategoryLabels,
                              category,
                            ).name,
                          ),
                      ],
                    ),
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

/// A tile's sheet: the design at size and its two actions.
class _TemplateSheet extends ConsumerWidget {
  const _TemplateSheet({required this.template});

  final StudioTemplate template;

  Future<void> _use(BuildContext context, WidgetRef ref) async {
    await ref.read(templateCopyControllerProvider.notifier).copy(template);
    final TemplateCopyState after = ref.read(templateCopyControllerProvider);
    final StudioTemplate? copied = after.copied;
    if (copied == null || !context.mounted) return;
    final GoRouter router = GoRouter.of(context);
    Navigator.of(context).pop();
    ref.read(templateCopyControllerProvider.notifier).dismiss();
    // The web's redirect: the copy, open in Studio.
    await router.push('${ZaveRoutes.studio}?project=${copied.id}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TemplateCopyState copy = ref.watch(templateCopyControllerProvider);
    final bool copying = copy.isCopying(template.id);

    return LandingSheet(
      title: template.name,
      description: template.description,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AiToolImage(
              source: template.thumbnail,
              aspectRatio: 4 / 3,
              fit: BoxFit.contain,
              label: template.sizeLabel,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${template.sizeLabel} px',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
          const SizedBox(height: 20),
          if (copy.error != null) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: Text(
                copy.error!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            label: 'Use template',
            expand: true,
            busy: copying,
            onPressed: copy.busy ? null : () => _use(context, ref),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Customize',
            expand: true,
            onPressed: copy.busy
                ? null
                : () {
                    Navigator.of(context).pop();
                    LandingSheet.show<void>(
                      context,
                      builder: (BuildContext _) =>
                          TemplateCustomizerSheet(template: template),
                    );
                  },
          ),
          const SizedBox(height: 12),
          Text(
            'Use template copies it into your designs and opens it in '
            'Studio. Customize fills in its words and image and makes a PNG.',
            style: LandingType.body(13, color: LandingColors.ink55),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LandingPanel(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingCardTitle(title: title),
        const SizedBox(height: 8),
        Text(body, style: LandingType.body(15, color: LandingColors.ink62)),
        if (action != null) ...<Widget>[const SizedBox(height: 16), action!],
      ],
    ),
  );
}
