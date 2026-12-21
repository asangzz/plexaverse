import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// One section of a Settings sub-page, in the Landing boards' shape
/// (LandingSettingsPosting / LandingSettingsApp): a Manrope heading, the
/// section's sentence in ink, and its controls on a glass card.
///
/// The public API is unchanged since the Zave version — the profile feature's
/// Public profile section renders through it too.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.child,
    this.lead,
    this.padded = true,
    this.boxed = true,
    super.key,
  });

  final String title;

  /// The section's one sentence under its heading.
  final String? lead;

  final Widget child;

  /// The card's own padding. False for a child that draws edge to edge.
  final bool padded;

  /// On a glass card (the boards' Posting and App sections) or straight on
  /// the page (the Profile board's fields).
  final bool boxed;

  /// The space between two sections — the boards' `gap: 22`.
  static double get gap => 22;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(header: true, child: SettingsHeading(title)),
        if (lead != null) ...<Widget>[
          const SizedBox(height: 10),
          SettingsPara(lead!),
        ],
        const SizedBox(height: 10),
        if (boxed)
          SettingsCard(padding: padded ? null : EdgeInsets.zero, child: child)
        else
          child,
      ],
    );
  }
}

/// A section heading — Manrope 20 / 800 / −0.035em.
class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: LandingType.display(20, em: -0.035, lineHeight: 24));
}

/// A section's sentence — 15 / 1.55, ink 62.
class SettingsPara extends StatelessWidget {
  const SettingsPara(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: LandingType.body(
      15,
      height: 1.55,
      color: color ?? LandingColors.ink62,
    ),
  );
}

/// A small line under a control — 13 / 1.5, ink 62.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {this.color, this.align, super.key});

  final String text;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: LandingType.body(
      13,
      height: 1.5,
      color: color ?? LandingColors.ink62,
    ),
  );
}

/// The boards' settings card: glass, a hairline, 26px corners.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.child,
    this.padding,
    this.dashed = false,
    super.key,
  });

  final Widget child;

  /// Default 16 all round.
  final EdgeInsetsGeometry? padding;

  /// The boards' empty box: no fill, a ghost-line border.
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dashed ? null : LandingColors.glass,
        border: Border.all(
          color: dashed ? LandingColors.ghostLine : LandingColors.glassLine,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: child,
    );
  }
}

/// A transient note at the foot of the screen.
void showSettingsMessage(BuildContext context, String text) =>
    showLandingToast(context, text);

/// Where one connection stands.
enum ConnectionStatus {
  /// Connected and working.
  live,

  /// Connected but needs the user (expired, opted out).
  attention,

  /// Not connected.
  absent,
}

extension ConnectionStatusX on ConnectionStatus {
  /// The status dot's colour, in the kit's palette.
  Color get color => switch (this) {
    ConnectionStatus.live => LandingColors.live,
    ConnectionStatus.attention => LandingColors.xp,
    ConnectionStatus.absent => LandingColors.ink45,
  };
}

/// One connection row — the Posting board's account row: a 36px icon tile,
/// the name in 16/700, one line under it in 13/1.45 ink 62, and its control.
class ConnectionRow extends StatelessWidget {
  const ConnectionRow({
    required this.name,
    required this.status,
    required this.detail,
    required this.icon,
    this.badge,
    this.trailing,
    this.secondary,
    super.key,
  });

  final String name;
  final ConnectionStatus status;
  final String detail;

  /// The row's mark, drawn at 18px in the icon tile.
  final LandingGlyph icon;

  /// "Personal" / "Company" beside the name.
  final String? badge;

  /// The row's control — Connect, Reconnect, Disconnect.
  final Widget? trailing;

  /// A second line of controls under the row.
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: <Widget>[
                SettingsIconTile(child: LandingIcon(icon, size: 18)),
                const SizedBox(width: 12),
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              name,
                              style: LandingType.body(
                                16,
                                weight: FontWeight.w700,
                                lineHeight: 20,
                              ),
                            ),
                            if (badge != null)
                              Text(
                                badge!,
                                style: LandingType.mono(
                                  12,
                                  color: LandingColors.ink55,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: <Widget>[
                            if (status != ConnectionStatus.absent) ...<Widget>[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: status.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                detail,
                                style: LandingType.body(
                                  13,
                                  height: 1.45,
                                  color: LandingColors.ink62,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 12),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
        if (secondary != null) ...<Widget>[
          const SizedBox(height: 8),
          secondary!,
        ],
      ],
    );
  }
}

/// The boards' 36px icon tile — 12px corners on the dock's tile colour.
class SettingsIconTile extends StatelessWidget {
  const SettingsIconTile({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: LandingColors.dockTile,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

/// The hairline between two rows of a card.
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 4),
    child: Divider(color: LandingColors.hairline, height: 1, thickness: 1),
  );
}

/// Something the app cannot do here, said plainly — a glass note.
class UnavailableNote extends StatelessWidget {
  const UnavailableNote({required this.message, this.title, super.key});

  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Text(
              title!,
              style: LandingType.body(
                15,
                weight: FontWeight.w700,
                lineHeight: 20,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            message,
            style: LandingType.body(
              14,
              height: 1.5,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _maybeBoxed({required bool boxed, required Widget child}) =>
    boxed ? SettingsCard(child: child) : child;

/// A section's place while it loads — skeleton lines, never figures.
class SectionSkeleton extends StatelessWidget {
  const SectionSkeleton({this.lines = 2, this.boxed = false, super.key});

  final int lines;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    return _maybeBoxed(
      boxed: boxed,
      child: LandingSkeletonGroup(
        label: 'Loading',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int i = 0; i < lines; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              FractionallySizedBox(
                widthFactor: (0.9 - i * 0.15).clamp(0.4, 0.9),
                child: const LandingSkeleton(height: 16, radius: 8),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A read that failed, and the way to try it again.
class SectionError extends StatelessWidget {
  const SectionError({
    required this.onRetry,
    this.message,
    this.boxed = false,
    super.key,
  });

  final VoidCallback onRetry;
  final String? message;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    return _maybeBoxed(
      boxed: boxed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              message ?? "We couldn't load this.",
              style: LandingType.body(
                15,
                weight: FontWeight.w700,
                lineHeight: 20,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SettingsPillButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}

/// The boards' small ghost pill — 44 tall, 0 18 padding, 14/700. The
/// Connect / Reconnect / Change / Replay buttons. [white] is the boards'
/// one white pill on a row ("Install").
class SettingsPillButton extends StatelessWidget {
  const SettingsPillButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.white = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool white;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final Color fg = white ? LandingColors.lavenderInk : LandingColors.white;
    return LandingPressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: semanticLabel,
      builder: (BuildContext context, bool pressed) => AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: enabled || busy ? 1 : 0.5,
        child: Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: white
                ? LandingColors.white
                : (pressed ? LandingColors.ghostHover : LandingColors.glass),
            border: white ? null : Border.all(color: LandingColors.ghostLine),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (busy) ...<Widget>[
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: LandingType.body(
                  14,
                  weight: FontWeight.w700,
                  lineHeight: 18,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
