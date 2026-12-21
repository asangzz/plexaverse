import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/compose_controller.dart';
import '../../domain/compose_draft.dart';
import '../../domain/compose_models.dart';
import 'compose_image_view.dart';

/// "A template" — the web composer's `TemplateGallery`: the Studio templates
/// in a two-column grid; tapping one fills it with the post
/// (`POST /studio/customize`) and makes it the image. Returns the chosen
/// template's id, or null when the sheet is closed.
Future<String?> pickTemplate(BuildContext context, {String? selectedId}) =>
    LandingSheet.show<String>(
      context,
      builder: (BuildContext _) => _TemplateSheet(selectedId: selectedId),
    );

class _TemplateSheet extends ConsumerWidget {
  const _TemplateSheet({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<StudioTemplateOption>> templates = ref.watch(
      composeTemplatesProvider,
    );
    return LandingSheet(
      title: 'A template',
      description:
          'A Studio template filled with your post. Making it is not counted.',
      child: templates.when(
        loading: () => const LandingSkeletonGroup(
          label: 'Loading the templates',
          child: Row(
            children: <Widget>[
              Expanded(child: LandingSkeleton(height: 140, radius: 16)),
              SizedBox(width: 10),
              Expanded(child: LandingSkeleton(height: 140, radius: 16)),
            ],
          ),
        ),
        error: (Object _, StackTrace _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              liveRegion: true,
              child: Text(
                'The templates could not be loaded.',
                style: LandingType.body(14, color: LandingColors.ink88),
              ),
            ),
            const SizedBox(height: 12),
            GhostButton(
              label: 'Try again',
              icon: LandingIcons.retry,
              onPressed: () => ref.invalidate(composeTemplatesProvider),
            ),
          ],
        ),
        data: (List<StudioTemplateOption> list) => list.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No templates available yet. Create one in Admin panel.',
                  textAlign: TextAlign.center,
                  style: LandingType.body(14, color: LandingColors.ink62),
                ),
              )
            : GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.25,
                children: <Widget>[
                  for (final StudioTemplateOption t in list)
                    _TemplateTile(
                      template: t,
                      selected: t.id == selectedId,
                      onTap: () => Navigator.of(context).pop(t.id),
                    ),
                ],
              ),
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    required this.template,
    required this.selected,
    required this.onTap,
  });

  final StudioTemplateOption template;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? thumb = template.thumbnail;
    return Semantics(
      selected: selected,
      child: LandingPressable(
        onTap: onTap,
        selected: selected,
        semanticLabel: 'Apply the ${template.name} template',
        builder: (BuildContext context, bool pressed) => Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: LandingColors.glass,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? LandingColors.lavender
                          : LandingColors.glassLine,
                      width: selected ? 2 : 1,
                    ),
                    boxShadow: selected
                        ? const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x66B8B0FF),
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: thumb == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              template.name,
                              textAlign: TextAlign.center,
                              style: LandingType.body(
                                12,
                                color: LandingColors.ink55,
                              ),
                            ),
                          ),
                        )
                      : ComposeImageView(
                          image: thumb.startsWith('data:')
                              ? ComposeImage(dataUri: thumb, aiGenerated: false)
                              : ComposeImage(url: thumb, aiGenerated: false),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              // The web's mark: a check before the applied template's name.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: <Widget>[
                    if (selected) ...<Widget>[
                      const LandingIcon(LandingIcons.check, size: 14),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        template.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LandingType.body(
                          13,
                          weight: FontWeight.w600,
                          color: LandingColors.ink88,
                        ),
                      ),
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
