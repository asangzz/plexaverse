import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Opens one of the planner's full-height sheets (a day's details, the
/// newsletter) over the month.
Future<T?> showPlannerSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0x00000000),
  barrierColor: const Color(0xB3000000),
  builder: builder,
);

/// The frame of a planner sheet (LandingPlannerArticle's header): a 44 close
/// circle, the mono line of what this is, and an optional action on the
/// right; the body scrolls under it and [footer] stays at the foot.
class PlannerSheetFrame extends StatelessWidget {
  const PlannerSheetFrame({
    required this.title,
    required this.closeLabel,
    required this.child,
    this.action,
    this.footer,
    super.key,
  });

  /// "Thu 17 Dec · Newsletter".
  final String title;
  final String closeLabel;

  /// A 44-point icon button.
  final Widget? action;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: LandingColors.black,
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: <Widget>[
                  LandingIconButton(
                    glyph: LandingIcons.close,
                    label: closeLabel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LandingType.mono(14, color: LandingColors.ink62),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  action ?? const SizedBox(width: LandingSize.hit),
                ],
              ),
            ),
            Expanded(child: child),
            ?footer,
          ],
        ),
      ),
    ),
  );
}
