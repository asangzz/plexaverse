import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_buttons.dart';
import 'landing_icon.dart';

/// The kit's dialog as a phone sheet — the web's `Dialog` with
/// `variant="sheet"` (components/landing/kit/dialog.tsx) at phone width: an
/// ink card rising from the foot over the dimmed page, 32px top corners, the
/// glass line along its top, a header 24px in with the Manrope 22px title
/// (8px down) and the words under it in 15px white/62, and the 44px glass
/// close X at its right (`-mr-2 -mt-1`), then the body.
///
/// The X, Escape (the system back), a swipe down and a tap outside close it.
/// [showClose] false hides the X, as the web's `dismissible={false}` does,
/// for a sheet that must be answered.
///
/// Phone-adapted, not from the web: the actions are stacked full width (the
/// main one first), 10px apart, where the web's footer is a right-aligned row.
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
  /// [PrimaryButton] is drawn first.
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
      // The web's backdrop: black/70.
      barrierColor: const Color(0xB3000000),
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
    final bool hasBody = child is! SizedBox || (child as SizedBox).height != 0;
    final Widget heading = Semantics(
      header: true,
      child: hideTitle
          ? Semantics(label: title, child: const SizedBox.shrink())
          : Text(
              title,
              style: LandingType.display(
                22,
                weight: FontWeight.w800,
                em: -0.02,
                height: 1.2,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The web's header: `px-6 pt-6 pb-2`, the title block `pt-2`,
                // the X pulled up and out by `-mt-1 -mr-2`.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              heading,
                              if (description != null) ...<Widget>[
                                SizedBox(height: hideTitle ? 0 : 8),
                                Text(
                                  description!,
                                  style: LandingType.body(
                                    15,
                                    height: 1.65,
                                    color: LandingColors.ink62,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (showClose) ...<Widget>[
                        const SizedBox(width: 16),
                        LandingIconButton(
                          glyph: LandingIcons.close,
                          label: closeLabel,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ],
                  ),
                ),
                if (hasBody)
                  Flexible(
                    child: SingleChildScrollView(
                      // The web's body: `px-6 pb-6 pt-2`.
                      padding: EdgeInsets.fromLTRB(
                        24,
                        8,
                        24,
                        actions.isEmpty ? 24 : 16,
                      ),
                      child: child,
                    ),
                  )
                else if (actions.isEmpty)
                  const SizedBox(height: 16),
                if (actions.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, hasBody ? 0 : 16, 24, 24),
                    // A kit button that names no size takes `lg` here.
                    child: LandingButtonSizeScope(
                      size: LandingButtonSize.lg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (int i = 0; i < actions.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 10),
                            actions[i],
                          ],
                        ],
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
