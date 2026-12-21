import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Chrome shared by every Studio bottom sheet, in the Landing kit: the ink
/// sheet surface, 32px top corners, the hairline and a drag handle.
///
/// The phone's stand-in for the web editor's two 280px floating side panels,
/// which cannot coexist on a 375px viewport (280 + 280 + 32 = 592). One sheet
/// at a time, opened from the header, is the honest translation.
class StudioSheet extends StatelessWidget {
  const StudioSheet({
    required this.children,
    this.padBottomInset = false,
    super.key,
  });

  final List<Widget> children;

  /// Adds the keyboard inset. Set it on a sheet that contains a text field —
  /// without it the composer sits underneath the keyboard.
  final bool padBottomInset;

  /// Opens [child] as a Studio sheet: transparent behind the surface, the
  /// kit's dim barrier, scroll-controlled so a field can lift clear of the
  /// keyboard.
  static Future<T?> show<T>(BuildContext context, WidgetBuilder builder) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xB3000000),
      isScrollControlled: true,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: padBottomInset ? MediaQuery.viewInsetsOf(context).bottom : 0,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        decoration: const BoxDecoration(
          gradient: LandingSurfaces.ink,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(
            top: BorderSide(color: LandingColors.hairline),
            left: BorderSide(color: LandingColors.hairline),
            right: BorderSide(color: LandingColors.hairline),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Center(child: _Grabber()),
                const SizedBox(height: 20),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => Container(
    height: 4,
    width: 40,
    decoration: BoxDecoration(
      color: LandingColors.ghostLine,
      borderRadius: BorderRadius.circular(999),
    ),
  );
}

/// A sheet's or a section's heading: the mono label, then a Manrope title.
class StudioHeading extends StatelessWidget {
  const StudioHeading({required this.label, this.title, super.key});

  final String label;
  final String? title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      LandingLabel(label, size: 13),
      if (title != null) ...<Widget>[
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(
            title!,
            style: LandingType.display(
              22,
              weight: FontWeight.w700,
              em: -0.02,
              height: 1.2,
            ),
          ),
        ),
      ],
    ],
  );
}

/// The quiet sentence under a heading.
TextStyle get studioBodyStyle =>
    LandingType.body(15, height: 1.55, color: LandingColors.ink62);

/// The small print: sizes, dates, footnotes.
TextStyle get studioCaptionStyle =>
    LandingType.body(13, height: 1.45, color: LandingColors.ink50);

/// A failure sentence: the kit's error colour.
TextStyle get studioErrorStyle =>
    LandingType.body(14, height: 1.45, color: LandingColors.error);

/// The glass card every Studio row sits in. Tappable when [onTap] is set; a
/// [focused] card carries the lavender edge (the layer the preview outlines).
class StudioCard extends StatelessWidget {
  const StudioCard({
    required this.child,
    this.onTap,
    this.focused = false,
    this.padding = const EdgeInsets.all(18),
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool focused;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget card(bool down) => AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: padding,
      decoration: BoxDecoration(
        color: down ? LandingColors.ghostHover : LandingColors.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: focused ? LandingColors.lavender : LandingColors.glassLine,
          width: focused ? 1.5 : 1,
        ),
      ),
      child: child,
    );

    if (onTap == null) return card(false);
    return LandingPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      builder: (BuildContext _, bool down) => card(down),
    );
  }
}

/// A small status dot.
class StudioDot extends StatelessWidget {
  const StudioDot(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A block used while something loads — the kit's skeleton at the size the
/// content will take.
class StudioSkeleton extends StatelessWidget {
  const StudioSkeleton({required this.height, super.key});

  final double height;

  @override
  Widget build(BuildContext context) =>
      LandingSkeleton(height: height, radius: 24);
}

/// The one card this slice uses for every "nothing here / it failed / it is
/// not available" state.
///
/// One widget rather than three because the three differ only in their words:
/// the dot colour names the status (the XP amber waits, ink-45 is inert, the
/// kit's error red failed) and the optional action is the only control.
class StudioNotice extends StatelessWidget {
  const StudioNotice({
    required this.kicker,
    required this.title,
    this.body,
    this.dotColor = LandingColors.ink45,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String kicker;
  final String title;
  final String? body;
  final Color dotColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// A failure.
  const StudioNotice.failure({
    required this.title,
    this.body,
    this.actionLabel = 'Try again',
    required this.onAction,
    super.key,
  }) : kicker = 'Could not load',
       dotColor = LandingColors.error;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingChip(label: kicker, dot: dotColor),
        const SizedBox(height: 14),
        Semantics(
          liveRegion: dotColor == LandingColors.error,
          child: Text(
            title,
            style: LandingType.body(17, weight: FontWeight.w700, height: 1.3),
          ),
        ),
        if (body != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(body!, style: studioBodyStyle),
        ],
        if (actionLabel != null && onAction != null) ...<Widget>[
          const SizedBox(height: 16),
          GhostButton(label: actionLabel!, onPressed: onAction),
        ],
      ],
    ),
  );
}

/// States, in plain words, that a control cannot work yet and why.
///
/// Used where a screen's surface is genuinely built but the endpoint or the
/// platform capability behind it does not exist on mobile. A dead control that
/// LOOKS live is the failure mode this exists to prevent.
class StudioUnavailable extends StatelessWidget {
  const StudioUnavailable({
    required this.title,
    required this.reason,
    this.detail,
    super.key,
  });

  final String title;

  /// What is missing, named exactly — an endpoint path, or a capability.
  final String reason;

  /// What the user can do instead, when there is something.
  final String? detail;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 20,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          // Onto the first line's optical centre.
          padding: EdgeInsets.only(top: 6),
          // The XP amber: waiting on something, not broken.
          child: StudioDot(LandingColors.xp),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Not available yet',
                style: LandingType.mono(12, color: LandingColors.ink50),
              ),
              const SizedBox(height: 6),
              Text(title, style: LandingType.body(15, weight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(reason, style: studioBodyStyle.copyWith(fontSize: 14)),
              if (detail != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(detail!, style: studioCaptionStyle),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
