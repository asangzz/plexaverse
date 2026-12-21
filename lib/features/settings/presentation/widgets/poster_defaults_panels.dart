import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../planner/domain/poster_styles.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../../studio/application/studio_controller.dart';
import '../../../studio/domain/studio_design.dart';
import '../../application/settings_write_controller.dart';
import 'settings_section.dart';

/// **Default poster style** — a company page's AI posters (the web's
/// DefaultPosterStylePanel, lib/poster-style.ts; owner 14 Dec 2026).
///
/// Shown only to a company page ([UserPreferences.isCompanyPage]): a personal
/// account gets the designed card, with no style to pick. A Save button
/// rather than save-on-pick, as on the web. The saved value is read from the
/// preferences row; this State holds only a pick not saved yet.
class DefaultPosterStylePanel extends ConsumerStatefulWidget {
  const DefaultPosterStylePanel({required this.preferences, super.key});

  final UserPreferences preferences;

  @override
  ConsumerState<DefaultPosterStylePanel> createState() =>
      _DefaultPosterStylePanelState();
}

class _DefaultPosterStylePanelState
    extends ConsumerState<DefaultPosterStylePanel> {
  String? _choice;

  String get _saved =>
      resolvePosterStyle(null, null, widget.preferences.posterStyle ?? '');

  Future<void> _save(String style) async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .savePosterStyle(style);
    if (!mounted) return;
    showSettingsMessage(
      context,
      failure ?? 'Saved. New AI posters use this style.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.posterStyle),
      ),
    );
    final String shown = _choice ?? _saved;
    final bool dirty = shown != _saved;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PanelHead(
          title: 'Default poster style',
          lead:
              'AI posters on your planned posts use this style, and you can '
              'change it on any post.',
        ),
        const SizedBox(height: 12),
        for (final PosterStyleOption o in kPosterStyles) ...<Widget>[
          _ChoiceRow(
            title: o.label,
            subtitle: o.blurb,
            selected: o.id == shown,
            onTap: saving ? null : () => setState(() => _choice = o.id),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryButton(
            label: saving ? 'Saving…' : 'Save default style',
            busy: saving,
            onPressed: saving || !dirty ? null : () => _save(shown),
          ),
        ),
      ],
    );
  }
}

/// **Poster template** — the Studio design a company's posters are filled
/// into (`posterTemplateId`), or the default AI hero and overlay. Picking
/// saves at once, as the web's select does; "Auto-generate from my brand"
/// builds one from the logo, theme and colours and makes it the active one.
class PosterTemplatePanel extends ConsumerWidget {
  const PosterTemplatePanel({required this.preferences, super.key});

  final UserPreferences preferences;

  Future<void> _pick(BuildContext context, WidgetRef ref, String? id) async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .setPosterTemplate(id);
    if (!context.mounted) return;
    showSettingsMessage(
      context,
      failure ??
          (id != null
              ? 'Poster template set — new posters will use your Studio design.'
              : 'Cleared — posters use the default AI style.'),
    );
  }

  Future<void> _generate(BuildContext context, WidgetRef ref) async {
    final String? failure = await ref
        .read(settingsWriteControllerProvider.notifier)
        .generateBrandTemplate();
    if (!context.mounted) return;
    showSettingsMessage(
      context,
      failure ??
          'Brand template created — open it in Studio to fine-tune, or '
              'generate a post to see it.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<String> open = ref.watch(settingsWriteControllerProvider);
    final bool picking = open.contains(SettingsWrite.posterTemplate);
    final bool generating = open.contains(SettingsWrite.brandTemplate);
    final bool busy = picking || generating;
    final AsyncValue<List<StudioDesign>> designs = ref.watch(
      studioDesignsControllerProvider,
    );
    final String? active = preferences.posterTemplateId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const _PanelHead(
          title: 'Poster template',
          lead:
              'Design a template in Plexa Studio and pick it here — we fill '
              'its named layers ([hero], [headline], [subtitle], [logo]) with '
              'generated content. Leave it on Default to use the AI and '
              'overlay style.',
        ),
        const SizedBox(height: 12),
        _ChoiceRow(
          title: 'Default — AI hero and overlay (no template)',
          selected: active == null || active.isEmpty,
          onTap: busy ? null : () => _pick(context, ref, null),
        ),
        const SizedBox(height: 8),
        ...switch (designs) {
          AsyncData<List<StudioDesign>>(:final List<StudioDesign> value) =>
            <Widget>[
              for (final StudioDesign d in value) ...<Widget>[
                _ChoiceRow(
                  title: d.name.trim().isEmpty ? 'Untitled design' : d.name,
                  selected: d.id == active,
                  onTap: busy ? null : () => _pick(context, ref, d.id),
                ),
                const SizedBox(height: 8),
              ],
            ],
          // The picker still works without the list: Default and the
          // generator need no designs.
          AsyncError<List<StudioDesign>>() => const <Widget>[
            SettingsNote('Your Studio designs could not be loaded.'),
            SizedBox(height: 8),
          ],
          _ => const <Widget>[
            SettingsNote('Loading your Studio designs…'),
            SizedBox(height: 8),
          ],
        },
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            PrimaryButton(
              label: generating ? 'Generating…' : 'Auto-generate from my brand',
              busy: generating,
              onPressed: busy ? null : () => _generate(context, ref),
            ),
            QuietButton(
              label: 'Open Plexa Studio',
              trailingIcon: LandingIcons.arrowRight,
              onPressed: () => context.push(ZaveRoutes.studio),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const SettingsNote(
          'Auto-generate builds a ready-made template from your logo, theme '
          'and colours — then you can fine-tune it in Studio.',
        ),
      ],
    );
  }
}

class _PanelHead extends StatelessWidget {
  const _PanelHead({required this.title, required this.lead});

  final String title;
  final String lead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Semantics(
        header: true,
        child: Text(
          title,
          style: LandingType.body(
            15,
            weight: FontWeight.w700,
            color: LandingColors.white,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        lead,
        style: LandingType.body(13, lineHeight: 19, color: LandingColors.ink62),
      ),
    ],
  );
}

/// One radio-like choice: a glass row, white when chosen.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    enabled: onTap != null,
    selected: selected,
    semanticLabel: subtitle == null ? title : '$title. $subtitle',
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: selected
            ? LandingColors.white
            : pressed
            ? LandingColors.ghostHover
            : LandingColors.glass,
        border: Border.all(
          color: selected ? LandingColors.white : LandingColors.ghostLine,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              title,
              style: LandingType.body(
                14,
                weight: FontWeight.w700,
                color: selected ? LandingColors.black : LandingColors.white,
              ),
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: LandingType.body(
                  12.5,
                  lineHeight: 17,
                  color: selected
                      ? LandingColors.black.withValues(alpha: 0.62)
                      : LandingColors.ink62,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
