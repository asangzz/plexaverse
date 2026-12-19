import 'package:flutter/material.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_buttons.dart';
import 'landing_icon.dart';

/// The kit's dialog as a phone sheet (web: `Dialog` in
/// components/landing/kit/dialog.tsx, `size` sheet): an ink card rising from
/// the foot with 32px top corners over black/70, a Manrope 22px title, an
/// optional description, a close button, the body, and an optional footer
/// under a hairline.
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

  /// Actions under a hairline, right-aligned.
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
      barrierColor: const Color(0xB3000000),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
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
            border: Border(
              top: BorderSide(color: LandingColors.hairline),
              left: BorderSide(color: LandingColors.hairline),
              right: BorderSide(color: LandingColors.hairline),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                          22,
                                          em: -0.02,
                                          height: 1.2,
                                        ),
                                      ),
                              ),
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
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: child,
                  ),
                ),
                if (footer != null && footer!.isNotEmpty)
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: LandingColors.hairline),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: footer!,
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
      footer: <Widget>[
        QuietButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        PrimaryButton(
          label: confirmLabel,
          onPressed: () => Navigator.of(ctx).pop(true),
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
