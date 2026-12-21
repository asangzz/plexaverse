import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_icon.dart';
import '../motion/app_haptics.dart';

/// `md`: at least 44px (the default). `lg`: at least 52px — a page's main
/// call to action.
enum LandingButtonSize { md, lg }

/// Tracks a press so a control can show its pressed fill (the web's hover).
class LandingPressable extends StatefulWidget {
  const LandingPressable({
    required this.builder,
    required this.onTap,
    this.semanticLabel,
    this.isButton = true,
    this.selected,
    this.enabled = true,
    this.onLongPress,
    super.key,
  });

  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final bool enabled;

  @override
  State<LandingPressable> createState() => _LandingPressableState();
}

class _LandingPressableState extends State<LandingPressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v && mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final bool live = widget.enabled && widget.onTap != null;
    return Semantics(
      button: widget.isButton,
      enabled: live,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: live ? (_) => _set(true) : null,
        onTapUp: live ? (_) => _set(false) : null,
        onTapCancel: live ? () => _set(false) : null,
        onTap: live ? widget.onTap : null,
        onLongPress: live ? widget.onLongPress : null,
        child: widget.builder(context, _pressed && live),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 16,
    height: 16,
    child: CircularProgressIndicator(strokeWidth: 2, color: color),
  );
}

enum _Look { primary, ghost, quiet }

class _KitButton extends StatelessWidget {
  const _KitButton({
    required this.look,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.size = LandingButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.semanticLabel,
  });

  final _Look look;
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final LandingButtonSize size;
  final LandingGlyph? icon;
  final LandingGlyph? trailingIcon;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    final bool lg = size == LandingButtonSize.lg;
    final double minHeight = lg ? LandingSize.hitLarge : LandingSize.hit;
    final double padX = switch (look) {
      _Look.primary => lg ? 28 : 24,
      _Look.ghost => lg ? 24 : 20,
      _Look.quiet => lg ? 20 : 16,
    };
    final double fontSize = switch (look) {
      _Look.primary => 16,
      _ => lg ? 16 : 15,
    };
    final Color fg = switch (look) {
      _Look.primary => LandingColors.lavenderInk,
      _Look.ghost => LandingColors.white,
      _Look.quiet => LandingColors.ink62,
    };

    return LandingPressable(
      onTap: enabled ? onPressed : null,
      semanticLabel: semanticLabel,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) {
        final Color fill = switch (look) {
          _Look.primary => LandingColors.white,
          _Look.ghost =>
            pressed ? LandingColors.ghostHover : LandingColors.glass,
          _Look.quiet =>
            pressed ? const Color(0x12FFFFFF) : const Color(0x00000000),
        };
        final Color text = look == _Look.quiet && pressed
            ? LandingColors.white
            : fg;
        final Widget row = Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (busy) ...<Widget>[_Spinner(text), const SizedBox(width: 8)],
            if (!busy && icon != null) ...<Widget>[
              LandingIcon(icon!, size: 18, color: text),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: LandingType.body(
                  fontSize,
                  weight: look == _Look.quiet
                      ? FontWeight.w600
                      : FontWeight.w700,
                  height: 1.2,
                  color: text,
                ),
              ),
            ),
            if (trailingIcon != null) ...<Widget>[
              const SizedBox(width: 8),
              LandingIcon(trailingIcon!, size: 18, color: text),
            ],
          ],
        );
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: enabled || busy ? 1 : 0.5,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: BoxConstraints(minHeight: minHeight),
            padding: EdgeInsets.symmetric(horizontal: padX, vertical: 10),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(999),
              border: look == _Look.ghost
                  ? Border.all(color: LandingColors.ghostLine)
                  : null,
              boxShadow: look == _Look.primary && pressed
                  ? LandingSurfaces.primaryGlow
                  : null,
            ),
            child: row,
          ),
        );
      },
    );
  }
}

/// The one white pill of a view.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.size = LandingButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Working: disabled, with a small spinner before the label. Keep the
  /// label — "Saving…" reads better than a bare spinner.
  final bool busy;
  final LandingButtonSize size;
  final LandingGlyph? icon;
  final LandingGlyph? trailingIcon;

  /// Fill the row's width (a full-width call to action).
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _KitButton(
    look: _Look.primary,
    label: label,
    // The main button of a view ticks (the web's `data-haptic="tap"`).
    onPressed: switch (onPressed) {
      final VoidCallback press => () {
        AppHaptics.tap();
        press();
      },
      null => null,
    },
    busy: busy,
    size: size,
    icon: icon,
    trailingIcon: trailingIcon,
    expand: expand,
    semanticLabel: semanticLabel,
  );
}

/// The glass pill — every secondary action.
class GhostButton extends StatelessWidget {
  const GhostButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.size = LandingButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final LandingButtonSize size;
  final LandingGlyph? icon;
  final LandingGlyph? trailingIcon;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _KitButton(
    look: _Look.ghost,
    label: label,
    onPressed: onPressed,
    busy: busy,
    size: size,
    icon: icon,
    trailingIcon: trailingIcon,
    expand: expand,
    semanticLabel: semanticLabel,
  );
}

/// Text only, in a 44px pill hit area ("Skip this level", "Sign out").
class QuietButton extends StatelessWidget {
  const QuietButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.size = LandingButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final LandingButtonSize size;
  final LandingGlyph? icon;
  final LandingGlyph? trailingIcon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _KitButton(
    look: _Look.quiet,
    label: label,
    onPressed: onPressed,
    busy: busy,
    size: size,
    icon: icon,
    trailingIcon: trailingIcon,
    semanticLabel: semanticLabel,
  );
}

enum LandingIconButtonTone { glass, ghost, white }

/// A round icon-only button, 44 × 44. [label] is required: the icon is
/// decorative, so the label is the button's only name.
class LandingIconButton extends StatelessWidget {
  const LandingIconButton({
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.tone = LandingIconButtonTone.glass,
    this.size = 44,
    this.iconSize = 20,
    this.badge = false,
    super.key,
  });

  final LandingGlyph glyph;
  final String label;
  final VoidCallback? onPressed;
  final LandingIconButtonTone tone;
  final double size;
  final double iconSize;

  /// The board's gold dot (an unread notification).
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onPressed,
      semanticLabel: label,
      builder: (BuildContext context, bool pressed) {
        final (Color fill, Color fg, Border? border) = switch (tone) {
          LandingIconButtonTone.glass => (
            pressed ? LandingColors.ghostHover : LandingColors.glass,
            pressed ? LandingColors.white : LandingColors.ink88,
            Border.all(
              color: pressed
                  ? LandingColors.ghostLine
                  : LandingColors.glassLine,
            ),
          ),
          LandingIconButtonTone.ghost => (
            pressed ? const Color(0x12FFFFFF) : const Color(0x00000000),
            pressed ? LandingColors.white : LandingColors.ink62,
            null,
          ),
          LandingIconButtonTone.white => (
            pressed ? const Color(0xE6FFFFFF) : LandingColors.white,
            LandingColors.lavenderInk,
            null,
          ),
        };
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: border,
                  ),
                  child: Center(
                    child: LandingIcon(glyph, size: iconSize, color: fg),
                  ),
                ),
              ),
              if (badge)
                Positioned(
                  top: 9,
                  right: 10.5,
                  child: Container(
                    width: 7.5,
                    height: 7.5,
                    decoration: const BoxDecoration(
                      color: LandingColors.xp,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A toggle chip (Tone, Length, a filter). A pressed chip is filled lavender,
/// bold, and shows a check — never colour alone. At least 44px tall.
class ChipToggle extends StatelessWidget {
  const ChipToggle({
    required this.label,
    required this.pressed,
    required this.onPressed,
    this.showCheck = true,
    super.key,
  });

  final String label;
  final bool pressed;
  final VoidCallback? onPressed;

  /// The boards' Teach / Story / Opinion pills show no check; most toggles do.
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onPressed,
      selected: pressed,
      builder: (BuildContext context, bool down) {
        final Color fg = pressed
            ? LandingColors.lavenderInk
            : LandingColors.ink88;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: pressed ? LandingSurfaces.lavender : null,
            color: pressed
                ? null
                : down
                ? LandingColors.ghostHover
                : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: pressed ? null : Border.all(color: LandingColors.ghostLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (pressed && showCheck) ...<Widget>[
                LandingIcon(LandingIcons.check, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: LandingType.body(
                  14,
                  weight: pressed ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
