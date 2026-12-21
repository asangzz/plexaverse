import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The Settings boards' own line icons (LandingSettingsHome), which the kit
/// does not carry. 24-unit paths, drawn at 18px with a 1.8 stroke.
abstract final class SettingsGlyphs {
  static const LandingGlyph back = LandingGlyph('<path d="M15 6l-6 6 6 6"/>');
  static const LandingGlyph chevron = LandingGlyph('<path d="M9 6l6 6-6 6"/>');
  static const LandingGlyph person = LandingGlyph(
    '<circle cx="12" cy="8.5" r="4"/><path d="M4.5 20a7.5 7.5 0 0 1 15 0"/>',
    stroke: 1.8,
  );
  static const LandingGlyph globe = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 0 1 0 '
    '18M12 3a14 14 0 0 0 0 18"/>',
    stroke: 1.8,
  );
  static const LandingGlyph send = LandingGlyph(
    '<path d="M21 3L10 14"/><path d="M21 3l-7 18-4-7-7-4z"/>',
    stroke: 1.8,
  );
  static const LandingGlyph link = LandingGlyph(
    '<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1"/>'
    '<path d="M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>',
    stroke: 1.8,
  );
  static const LandingGlyph approve = LandingGlyph(
    '<path d="M9 11l3 3 8-8"/><path d="M20 12v6a2 2 0 0 1-2 2H6a2 2 0 0 '
    '1-2-2V6a2 2 0 0 1 2-2h9"/>',
    stroke: 1.8,
  );
  static const LandingGlyph bubble = LandingGlyph(
    '<path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z"/>',
    stroke: 1.8,
  );
  static const LandingGlyph bell = LandingGlyph(
    '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/>'
    '<path d="M10 20a2 2 0 0 0 4 0"/>',
    stroke: 1.8,
  );
  static const LandingGlyph clock = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
    stroke: 1.8,
  );
  static const LandingGlyph card = LandingGlyph(
    '<rect x="3" y="5" width="18" height="14" rx="2.5"/>'
    '<path d="M3 10h18M7 15h4"/>',
    stroke: 1.8,
  );
  static const LandingGlyph receipt = LandingGlyph(
    '<path d="M6 3h12v18l-3-2-3 2-3-2-3 2z"/><path d="M9 8h6M9 12h6"/>',
    stroke: 1.8,
  );
  static const LandingGlyph shield = LandingGlyph(
    '<path d="M12 3l8 3v6c0 4.5-3.4 8.3-8 9-4.6-.7-8-4.5-8-9V6z"/>',
    stroke: 1.8,
  );
  static const LandingGlyph download = LandingGlyph(
    '<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>',
    stroke: 1.8,
  );
  static const LandingGlyph phone = LandingGlyph(
    '<rect x="7" y="3" width="10" height="18" rx="2"/><path d="M3 9v6M21 9v6"/>',
    stroke: 1.8,
  );
  static const LandingGlyph play = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M10 8.5l5 3.5-5 3.5z"/>',
    stroke: 1.8,
  );
  static const LandingGlyph voice = LandingGlyph(
    '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0014 0M12 18v3"/>',
    stroke: 1.8,
  );
  static const LandingGlyph key = LandingGlyph(
    '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M16 7l3 3M14 9l2 2"/>',
    stroke: 1.8,
  );
  static const LandingGlyph search = LandingGlyph(
    '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
  );
  static const LandingGlyph brand = LandingGlyph(
    '<rect x="4" y="4" width="16" height="16" rx="4"/>'
    '<path d="M9 12h6M12 9v6"/>',
    stroke: 1.8,
  );
  static const LandingGlyph document = LandingGlyph(
    '<path d="M7 3.5h7l4 4v13H7z"/><path d="M14 3.5v4h4"/>'
    '<path d="M10 12.5h5M10 16h5"/>',
    stroke: 1.8,
  );
  static const LandingGlyph save = LandingGlyph(
    '<path d="M12 4v11"/><path d="M7.5 10.5L12 15l4.5-4.5"/>'
    '<path d="M5 20h14"/>',
    stroke: 1.8,
  );
}

/// The boards' 44px glass back circle.
class SettingsBackCircle extends StatelessWidget {
  const SettingsBackCircle({required this.label, this.onPressed, super.key});

  /// "Back to Settings", "Back to Profile".
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      semanticLabel: label,
      onTap: onPressed ?? () => Navigator.of(context).maybePop(),
      builder: (BuildContext context, bool pressed) => Container(
        width: LandingSize.hit,
        height: LandingSize.hit,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          shape: BoxShape.circle,
        ),
        child: const LandingIcon(SettingsGlyphs.back, size: 18),
      ),
    );
  }
}

/// A Settings sub-page (LandingSettingsProfile / Posting / App / Account):
/// the back circle, the mono eyebrow and the Manrope title, then the page's
/// sections 22 apart on black. Pushed full-screen, with its own safe area.
class SettingsSubPage extends StatelessWidget {
  const SettingsSubPage({
    required this.title,
    required this.children,
    this.eyebrow = 'Settings',
    this.backLabel = 'Back to Settings',
    this.onRefresh,
    super.key,
  });

  final String title;
  final String eyebrow;
  final String backLabel;
  final List<Widget> children;

  /// Pull to refresh, where the page's reads can be re-run.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final Widget list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SettingsBackCircle(label: backLabel),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: SettingsTitleBlock(eyebrow: eyebrow, title: title),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 22),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
    return LandingScaffold(
      body: onRefresh == null
          ? list
          : RefreshIndicator(
              color: LandingColors.white,
              backgroundColor: LandingColors.inkCardTop,
              onRefresh: onRefresh!,
              child: list,
            ),
    );
  }
}

/// The boards' title block — the eyebrow in JetBrains Mono 13/19 ink 55,
/// then the title in Manrope 32 / 1.04 / 800 / −0.045em.
class SettingsTitleBlock extends StatelessWidget {
  const SettingsTitleBlock({
    required this.eyebrow,
    required this.title,
    super.key,
  });

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          eyebrow,
          style: LandingType.mono(
            13,
            lineHeight: 19,
            color: LandingColors.ink55,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            title,
            style: LandingType.display(32, em: -0.045, height: 1.04),
          ),
        ),
      ],
    );
  }
}

/// A group on the Settings home: its name in mono, then a glass card of
/// rows with hairlines between them.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.title, required this.rows, super.key});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: LandingType.mono(
                13,
                weight: FontWeight.w500,
                lineHeight: 19,
                color: LandingColors.ink62,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            border: Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < rows.length; i++) ...<Widget>[
                if (i > 0)
                  const Divider(
                    color: LandingColors.hairline,
                    height: 1,
                    thickness: 1,
                  ),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One row of the Settings home: the icon tile, the label, what it is set
/// to (from the user's own data, or nothing) and a chevron.
class SettingsNavRow extends StatelessWidget {
  const SettingsNavRow({
    required this.glyph,
    required this.label,
    required this.onTap,
    this.value,
    this.leading,
    super.key,
  });

  final LandingGlyph glyph;
  final String label;
  final String? value;
  final VoidCallback onTap;

  /// In place of the glyph — Plexa's mark.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      semanticLabel: value == null ? label : '$label, $value',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 100),
          opacity: pressed ? 0.7 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: LandingColors.dockTile,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: leading ?? LandingIcon(glyph, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      lineHeight: 20,
                    ),
                  ),
                ),
                if (value != null && value!.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: Text(
                      value!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(
                        14,
                        lineHeight: 18,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                const LandingIcon(
                  SettingsGlyphs.chevron,
                  size: 16,
                  color: LandingColors.ink55,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A switch row — the App / Posting boards': the title in 16/700, its
/// sentence in 13/1.45 ink 62, and the 52×32 switch.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.below,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Anything under the sentence (a stale-notice line, a withdraw button).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      lineHeight: 20,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: LandingType.body(
                        13,
                        height: 1.45,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                  if (below != null) ...<Widget>[
                    const SizedBox(height: 8),
                    below!,
                  ],
                ],
              ),
            ),
            const SizedBox(width: 14),
            LandingSwitch(value: value, onChanged: onChanged, label: title),
          ],
        ),
      ),
    );
  }
}

/// A row on a sub-page's card with a pill on the right (App board's
/// "Install the app" / "Product guides").
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    required this.title,
    required this.action,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      lineHeight: 20,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: LandingType.body(
                        13,
                        height: 1.45,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            action,
          ],
        ),
      ),
    );
  }
}

/// The Profile board's in-page divider.
class SettingsRule extends StatelessWidget {
  const SettingsRule({super.key});

  @override
  Widget build(BuildContext context) =>
      const Divider(color: LandingColors.hairline, height: 1, thickness: 1);
}
