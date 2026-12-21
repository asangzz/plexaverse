import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_buttons.dart';

/// The kit's dialog as a phone sheet, as every board's sheet draws it
/// (LandingBillingStop, LandingBillingGst, LandingBillingAllowances …): an
/// ink card rising from the foot over black/70 — 32px top corners, the
/// glass line along its top, 12px / 18px / 22px in, a 40x4 grab handle, a
/// Manrope 26px title, the words under it in 15px white/62, the body, and
/// the actions stacked full width (the main one first), 14px between each.
///
/// The boards draw no close button: the handle is it (a 44px "Close" target
/// for a screen reader and a tap), and a swipe down or a tap outside closes
/// it too. [showClose] false drops even that, for a sheet that must be
/// answered.
class LandingSheet extends StatelessWidget {
  const LandingSheet({
    required this.title,
    required this.child,
    this.description,
    this.footer,
    this.hideTitle = false,
    this.closeLabel = 'Close',
    this.showClose = true,
    super.key,
  });

  final String title;
  final String? description;
  final Widget child;

  /// The actions, stacked full width with 10px between them; a
  /// [PrimaryButton] is drawn first, as on the boards.
  final List<Widget>? footer;

  /// Keep the title for screen readers only.
  final bool hideTitle;
  final String closeLabel;
  final bool showClose;

  /// Shows [sheet] from the foot of the screen.
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool dismissible = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      useSafeArea: true,
      backgroundColor: const Color(0x00000000),
      // The boards' scrim: black/72.
      barrierColor: const Color(0xB8000000),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final List<Widget> actions = <Widget>[
      ...?footer?.whereType<PrimaryButton>(),
      ...?footer?.where((Widget w) => w is! PrimaryButton),
    ];
    const Widget handle = SizedBox(
      width: 40,
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LandingColors.tickOff,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height - 24,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LandingSurfaces.ink,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(top: BorderSide(color: LandingColors.glassLine)),
          ),
          child: SafeArea(
            top: false,
            child: Stack(
              children: <Widget>[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // The handle: 12px from the top edge, the title 14px under
                    // it (the boards' `padding: 12px …; gap: 14px`). Its 44px
                    // "Close" target is laid over it below, so the target never
                    // pushes the title down.
                    const Padding(
                      padding: EdgeInsets.only(top: 12, bottom: 14),
                      child: Center(child: handle),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          18,
                          0,
                          18,
                          actions.isEmpty ? 22 : 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Semantics(
                              header: true,
                              child: hideTitle
                                  ? Semantics(
                                      label: title,
                                      child: const SizedBox.shrink(),
                                    )
                                  : Text(
                                      title,
                                      style: LandingType.display(
                                        26,
                                        weight: FontWeight.w800,
                                        em: -0.04,
                                        height: 1.08,
                                      ),
                                    ),
                            ),
                            if (description != null) ...<Widget>[
                              SizedBox(height: hideTitle ? 0 : 14),
                              Text(
                                description!,
                                style: LandingType.body(
                                  15,
                                  height: 1.6,
                                  color: LandingColors.ink62,
                                ),
                              ),
                            ],
                            if (child is! SizedBox ||
                                (child as SizedBox).height != 0) ...<Widget>[
                              const SizedBox(height: 14),
                              child,
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (actions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                        // The boards' sheet buttons are 52px: a kit button
                        // that names no size takes `lg` here.
                        child: LandingButtonSizeScope(
                          size: LandingButtonSize.lg,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (
                                int i = 0;
                                i < actions.length;
                                i++
                              ) ...<Widget>[
                                if (i > 0) const SizedBox(height: 10),
                                actions[i],
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (showClose)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Semantics(
                        button: true,
                        label: closeLabel,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const SizedBox(
                            width: 88,
                            height: LandingSize.hit,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A confirm sheet: title, words, a quiet "cancel" and the one primary action.
/// Returns true when confirmed.
Future<bool> showLandingConfirm(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? description,
  String cancelLabel = 'Not now',
}) async {
  final bool? ok = await LandingSheet.show<bool>(
    context,
    builder: (BuildContext ctx) => LandingSheet(
      title: title,
      description: description,
      // The boards' confirm (LandingBillingStop): the action first, white,
      // then the way back as a glass pill.
      footer: <Widget>[
        PrimaryButton(
          label: confirmLabel,
          size: LandingButtonSize.lg,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        GhostButton(
          label: cancelLabel,
          size: LandingButtonSize.lg,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ],
      child: const SizedBox.shrink(),
    ),
  );
  return ok ?? false;
}

/// A quiet notice at the foot of the screen in the kit's ink — the web's
/// toast. Words only; never the only place an error is said.
void showLandingToast(BuildContext context, String message) {
  final ScaffoldMessengerState? m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  m
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LandingColors.inkCardTop,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: LandingColors.glassLine),
        ),
        content: Text(
          message,
          style: LandingType.body(15, height: 1.5, color: LandingColors.ink88),
        ),
      ),
    );
}
