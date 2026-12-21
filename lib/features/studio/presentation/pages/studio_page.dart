import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/studio_controller.dart';
import '../../domain/studio_design.dart';
import '../widgets/canvas_presets.dart';
import '../widgets/design_tile.dart';
import '../widgets/studio_shared.dart';
import 'studio_design_page.dart';

/// **Plexa Studio** — the web's `/studio`.
///
/// ## What this screen is, and what it deliberately is not
///
/// The web Studio is two views in one 4,400-line component: a project picker
/// and a full vector editor with two 280px floating panels, six tools, a
/// right-click menu, fourteen keyboard shortcuts and 12px resize handles.
///
/// **Studio on a phone is VIEW plus LIGHT EDIT, and that is a product
/// decision, not a stage of one.** This screen is the picker; opening a design
/// gives you its preview, its text layers, its image layers and the AI
/// Designer. There is no freeform canvas, no Fabric.js and no webview. A
/// 280+280px panel layout cannot be squeezed into 375px, hover-only controls
/// have no touch equivalent, and a keyboard-driven editor has no keyboard —
/// so the honest phone surface is the one where every control is reachable by
/// a finger and does exactly what it says.
///
/// ## Routing
///
/// One path, two states, exactly as the web does it: `/studio` is the library,
/// `/studio?project=<id>` is one design. Keeping the query-param form means a
/// link works identically on both platforms.
class StudioPage extends ConsumerWidget {
  const StudioPage({this.designId, super.key});

  /// From `?project=` on the route. Null is the library.
  final String? designId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<StudioAccess> access = ref.watch(
      studioAccessControllerProvider,
    );

    return access.when(
      loading: () => const _StudioFrame(
        children: <Widget>[
          LandingSkeletonGroup(
            label: 'Loading Studio',
            child: Column(
              children: <Widget>[
                StudioSkeleton(height: _Skeleton.header),
                SizedBox(height: 20),
                StudioSkeleton(height: _Skeleton.card),
              ],
            ),
          ),
        ],
      ),
      error: (Object error, StackTrace _) => _StudioFrame(
        children: <Widget>[
          StudioNotice.failure(
            title: "Studio didn't load.",
            body:
                'We could not check whether Studio is open on this '
                'account.',
            onAction: () => ref.invalidate(studioAccessControllerProvider),
          ),
        ],
      ),
      data: (StudioAccess status) {
        if (!status.hasAccess) return const _LockedStudio();
        if (designId != null) return StudioDesignPage(designId: designId!);
        return const StudioLibraryView();
      },
    );
  }
}

/// The page every Studio state sits in: the kit's black scaffold, a back
/// header, the title and its line, then [children].
class _StudioFrame extends StatelessWidget {
  const _StudioFrame({required this.children, this.trailing, this.onRefresh});

  final List<Widget> children;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final Widget list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: <Widget>[
        const LandingPageTitle('Studio'),
        const SizedBox(height: 10),
        Text(
          'Your creative engine',
          style: LandingType.body(16, height: 1.55, color: LandingColors.ink62),
        ),
        const SizedBox(height: 24),
        ...children,
      ],
    );
    return LandingScaffold(
      header: LandingBackHeader(trailing: trailing),
      body: onRefresh == null
          ? list
          : RefreshIndicator(
              color: LandingColors.white,
              backgroundColor: LandingColors.black,
              onRefresh: onRefresh!,
              child: list,
            ),
    );
  }
}

/// Skeleton block heights.
///
/// The measured heights of the content each block stands in for.
abstract final class _Skeleton {
  static const double header = 92;
  static const double card = 180;
  static const double tile = 116;
}

/// The plan gate.
///
/// Studio used to be a one-time XP unlock; wallet XP is retired and Studio now
/// comes with every plan, so the only thing this screen can offer someone
/// without access is the way to a plan.
class _LockedStudio extends StatelessWidget {
  const _LockedStudio();

  @override
  Widget build(BuildContext context) {
    return _StudioFrame(
      children: <Widget>[
        Text(
          'The design surface behind your posters. Open a saved design, '
          'rewrite its text, swap its images, or have the AI Designer build '
          'one for you.',
          style: LandingType.body(17, height: 1.55, color: LandingColors.ink88),
        ),
        const SizedBox(height: 20),
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const LandingChip(
                label: 'Included in every plan',
                dot: LandingColors.xp,
              ),
              const SizedBox(height: 14),
              Text(
                'Pick a plan or a 30-day pass and Studio opens.',
                style: LandingType.body(
                  16,
                  height: 1.5,
                  color: LandingColors.ink88,
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'See plans',
                expand: true,
                onPressed: () => context.push(ZaveRoutes.pricing),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The library — the web picker, restated as a list.
///
/// The web's grid puts edit and delete behind `opacity-0 group-hover`, which
/// on touch means they do not exist. Here they live behind a persistent
/// trailing control on every row.
class StudioLibraryView extends ConsumerStatefulWidget {
  const StudioLibraryView({super.key});

  @override
  ConsumerState<StudioLibraryView> createState() => _StudioLibraryViewState();
}

enum _LibraryTab { designs, templates }

class _StudioLibraryViewState extends ConsumerState<StudioLibraryView> {
  _LibraryTab _tab = _LibraryTab.designs;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<StudioDesign>> designs = ref.watch(
      studioDesignsControllerProvider,
    );
    final AsyncValue<List<StudioDesign>> templates = ref.watch(
      studioTemplatesControllerProvider,
    );
    // The copy in flight, if any. Watched rather than held, so the flag
    // outlives this view and one copy cannot start while another is open.
    final String? busyId = ref.watch(templateUseControllerProvider);
    final AsyncValue<List<StudioDesign>> shown = _tab == _LibraryTab.designs
        ? designs
        : templates;

    return _StudioFrame(
      trailing: LandingIconButton(
        glyph: LandingIcons.plus,
        label: 'New design',
        onPressed: _openNewDesignSheet,
      ),
      onRefresh: () async {
        ref.invalidate(studioDesignsControllerProvider);
        ref.invalidate(studioTemplatesControllerProvider);
        await ref.read(studioDesignsControllerProvider.future);
      },
      children: <Widget>[
        const _TemplateGuideCard(),
        const SizedBox(height: 28),
        LandingPillTabs<_LibraryTab>(
          label: 'Studio library',
          tabs: <LandingTab<_LibraryTab>>[
            LandingTab<_LibraryTab>(
              _LibraryTab.designs,
              _countLabel('Designs', designs.value?.length),
            ),
            LandingTab<_LibraryTab>(
              _LibraryTab.templates,
              _countLabel('Templates', templates.value?.length),
            ),
          ],
          selected: _tab,
          onSelect: (_LibraryTab tab) => setState(() => _tab = tab),
        ),
        const SizedBox(height: 16),
        ...shown.when(
          loading: () => <Widget>[
            LandingSkeletonGroup(
              label: 'Loading',
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < 3; i++) ...<Widget>[
                    const StudioSkeleton(height: _Skeleton.tile),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
          error: (Object error, StackTrace _) => <Widget>[
            StudioNotice.failure(
              title: _tab == _LibraryTab.designs
                  ? "Your designs didn't load."
                  : "Templates didn't load.",
              onAction: _reloadCurrentTab,
            ),
          ],
          data: (List<StudioDesign> rows) => rows.isEmpty
              ? <Widget>[_emptyState()]
              : <Widget>[
                  for (final StudioDesign row in rows) ...<Widget>[
                    DesignTile(
                      design: row,
                      busy: busyId == row.id,
                      onOpen: () => _tab == _LibraryTab.designs
                          ? _open(row.id)
                          : _useTemplate(row),
                      onMore: _tab == _LibraryTab.designs
                          ? () => _openActionsSheet(row)
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
        ),
      ],
    );
  }

  /// "Designs · 4" once the count is known, the bare word before.
  static String _countLabel(String word, int? count) =>
      count == null ? word : '$word · $count';

  /// Re-reads whichever list is on screen. Written as a method rather than a
  /// ternary inside `ref.invalidate` because the two generated providers have
  /// no common type that the call would accept.
  void _reloadCurrentTab() {
    if (_tab == _LibraryTab.designs) {
      ref.invalidate(studioDesignsControllerProvider);
    } else {
      ref.invalidate(studioTemplatesControllerProvider);
    }
  }

  Widget _emptyState() => _tab == _LibraryTab.designs
      ? StudioNotice(
          kicker: 'Nothing saved yet',
          title: 'Your gallery is quiet.',
          body:
              'Start from a template, or make an empty design and let the '
              'AI Designer fill it.',
          actionLabel: 'Browse templates',
          onAction: () => setState(() => _tab = _LibraryTab.templates),
        )
      : const StudioNotice(
          kicker: 'No templates',
          title: 'Nothing to start from yet.',
          body: 'Templates are designs marked shareable in Studio on the web.',
        );

  /// Opens a design. The web pushes `/studio?project=<id>`; so does this, so a
  /// link means the same thing on both platforms.
  void _open(String id) => context.push('${ZaveRoutes.studio}?project=$id');

  /// Copies a template and opens the copy.
  ///
  /// The copy itself — including whether one is already running — belongs to
  /// [TemplateUseController]; what is left here is the part that genuinely
  /// needs this widget: switching the visible tab and pushing the route.
  Future<void> _useTemplate(StudioDesign template) async {
    // Another row's copy is still open. Only the tapped row is closed while
    // one runs, so a second row remains tappable — and a second copy is
    // exactly what must not start. Silently, because nothing failed.
    if (ref.read(templateUseControllerProvider) != null) return;

    final StudioDesign? copy = await ref
        .read(templateUseControllerProvider.notifier)
        .use(template);
    if (!mounted) return;
    if (copy == null) {
      _toast('Could not copy that template.');
      return;
    }
    setState(() => _tab = _LibraryTab.designs);
    _open(copy.id);
  }

  void _toast(String message) => showLandingToast(context, message);

  Future<void> _openActionsSheet(StudioDesign design) async {
    final _DesignAction? action = await StudioSheet.show<_DesignAction>(
      context,
      (BuildContext sheetContext) => StudioSheet(
        children: <Widget>[
          StudioHeading(label: 'Design', title: design.name),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Open',
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(_DesignAction.open),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Rename',
            expand: true,
            icon: LandingIcons.pencil,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_DesignAction.rename),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Destroy project',
            expand: true,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_DesignAction.delete),
          ),
        ],
      ),
    );

    if (!mounted || action == null) return;
    switch (action) {
      case _DesignAction.open:
        _open(design.id);
      case _DesignAction.rename:
        await _openRenameSheet(design);
      case _DesignAction.delete:
        await _confirmDelete(design);
    }
  }

  Future<void> _openRenameSheet(StudioDesign design) async {
    final TextEditingController controller = TextEditingController(
      text: design.name,
    );
    final String? name = await StudioSheet.show<String>(
      context,
      (BuildContext sheetContext) => StudioSheet(
        padBottomInset: true,
        children: <Widget>[
          const StudioHeading(label: 'Rename', title: 'Project identifier'),
          const SizedBox(height: 18),
          LandingField(
            label: 'Project identifier',
            hideLabel: true,
            controller: controller,
            placeholder: 'Untitled deployment',
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (String value) =>
                Navigator.of(sheetContext).pop(value.trim()),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Save',
            expand: true,
            onPressed: () =>
                Navigator.of(sheetContext).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();

    if (!mounted || name == null || name.isEmpty || name == design.name) {
      return;
    }
    await ref
        .read(studioDesignsControllerProvider.notifier)
        .rename(design.id, name);
  }

  /// The web's copy, kept: this product's register is deliberately technical
  /// and flattening it into "Delete design?" would make the phone read like a
  /// different app.
  Future<void> _confirmDelete(StudioDesign design) async {
    final bool? confirmed = await StudioSheet.show<bool>(
      context,
      (BuildContext sheetContext) => StudioSheet(
        children: <Widget>[
          const LandingChip(
            label: 'This cannot be undone',
            dot: LandingColors.red,
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              'Destroy project?',
              style: LandingType.display(
                24,
                weight: FontWeight.w700,
                em: -0.02,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${design.name} will be permanently purged from the Plexaverse.',
            style: studioBodyStyle,
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Confirm',
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Abort',
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    await ref.read(studioDesignsControllerProvider.notifier).delete(design.id);
  }

  Future<void> _openNewDesignSheet() async {
    final CanvasPreset? preset = await StudioSheet.show<CanvasPreset>(
      context,
      (BuildContext sheetContext) => StudioSheet(
        children: <Widget>[
          const StudioHeading(label: 'Frame presets', title: 'New design'),
          const SizedBox(height: 10),
          Text(
            'Pick a page size. The AI Designer fills it — there is no blank '
            'canvas to draw on here.',
            style: studioBodyStyle,
          ),
          const SizedBox(height: 20),
          for (final CanvasPreset option in CanvasPreset.all) ...<Widget>[
            LandingRow(
              label: option.name,
              value: option.dimensions,
              onTap: () => Navigator.of(sheetContext).pop(option),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );

    if (!mounted || preset == null) return;
    try {
      final StudioDesign created = await ref
          .read(studioDesignsControllerProvider.notifier)
          .create(name: 'Untitled deployment', canvas: preset.canvas);
      if (!mounted) return;
      _open(created.id);
    } on Object {
      if (!mounted) return;
      _toast('Could not create that design.');
    }
  }
}

enum _DesignAction { open, rename, delete }

/// The web's "Customizable Templates Guide" — the four naming rules that make
/// a design fillable by the auto-post pipeline.
///
/// It matters more on a phone than on the web, because a design whose layers
/// are NOT named `title` / `subtitle` / `image` has nothing this screen can
/// edit: light edit works through named layers.
class _TemplateGuideCard extends StatelessWidget {
  const _TemplateGuideCard();

  static const List<String> _rules = <String>[
    'Create a frame and name it poster.',
    'Name text layers title and subtitle so they can be rewritten.',
    'Name image layers image so they can be swapped.',
    'Toggle "Save as Template" when you save it.',
  ];

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const LandingLabel('Customizable templates guide', size: 13),
        const SizedBox(height: 14),
        for (int i = 0; i < _rules.length; i++) ...<Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 22,
                child: Text(
                  '${i + 1}',
                  style: LandingType.mono(13, color: LandingColors.lavender),
                ),
              ),
              Expanded(
                child: Text(
                  _rules[i],
                  style: LandingType.body(
                    15,
                    height: 1.5,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            ],
          ),
          if (i != _rules.length - 1) const SizedBox(height: 10),
        ],
      ],
    ),
  );
}
