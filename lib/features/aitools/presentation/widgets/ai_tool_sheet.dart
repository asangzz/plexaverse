import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The chrome every sheet in this slice sits in — the Landing kit's sheet
/// surface (the ink gradient, 32px top corners, the hairline), with the
/// drag handle these free-form sheets keep.
///
/// The web renders these as centred modals that collapse to one stacked
/// column on a phone; a bottom sheet is that same shape in a phone's grammar.
/// It caps at 90% of the screen so the page behind stays visible.
class AiToolSheet extends StatelessWidget {
  const AiToolSheet({required this.children, super.key});

  final List<Widget> children;

  /// Opens [child] as a sheet. `isScrollControlled` so a sheet with a text
  /// field can lift clear of the keyboard.
  static Future<T?> show<T>(BuildContext context, Widget child) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xB3000000),
      isScrollControlled: true,
      builder: (BuildContext _) => child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // A field under the keyboard is a field the user cannot see.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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

/// The drag handle: a hairline pill.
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
