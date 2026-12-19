import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/failure.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';

// The calendar's own pieces, built only from the Landing kit. Shared by
// Calendar and Schedules so both screens set their title, their notices and
// their section labels the same way.

/// Words for a failed write: the server's own message when it sent one
/// (wrapped by the error interceptor as a [Failure]), else a plain line —
/// never an exception's `toString`.
String calendarErrorWords(Object error) {
  final Object inner = error is DioException ? (error.error ?? error) : error;
  if (inner is Failure) {
    final String? message = inner.message?.trim();
    if (message != null && message.isNotEmpty) return message;
    if (inner is NetworkFailure || inner is TimeoutFailure) {
      return 'Check your connection and try again.';
    }
  }
  return 'Something went wrong. Try again in a moment.';
}

/// Back: pop, or — opened from a link with nothing beneath it — the levels,
/// the signed-in home.
void calendarBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(ZaveRoutes.contest);
  }
}

/// Motion that steps aside for "reduce motion".
Duration calendarMotion(BuildContext context, Duration d) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;

/// A page's title as the sub-page boards set it: a mono kicker over a Manrope
/// 36 / 1.02 / 800 / -0.045em heading.
///
/// The kit's `LandingPageTitle` sets its heading in Urbanist, which is not
/// what the boards draw, so the calendar sets its own with
/// [LandingType.display].
class CalendarPageTitle extends StatelessWidget {
  const CalendarPageTitle({required this.title, this.kicker, super.key});

  final String title;
  final String? kicker;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (kicker != null) ...<Widget>[
        Text(kicker!, style: LandingType.mono(14, color: LandingColors.ink50)),
        const SizedBox(height: 6),
      ],
      Semantics(
        header: true,
        child: Text(
          title,
          style: LandingType.display(
            36,
            weight: FontWeight.w800,
            em: -0.045,
            height: 1.02,
          ),
        ),
      ),
    ],
  );
}

/// A status dot. Decorative: the words beside it carry the meaning.
class CalendarDot extends StatelessWidget {
  const CalendarDot(this.color, {this.size = 8, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

/// The kit's `LandingChip` that never overflows: the same glass pill and
/// optional status dot, but words that do not fit end in an ellipsis — for a
/// topic name the user wrote, or a status beside a time on a narrow row.
class CalendarTextChip extends StatelessWidget {
  const CalendarTextChip(this.label, {this.dot, super.key});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (dot != null) ...<Widget>[
          CalendarDot(dot!),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LandingType.body(
              13,
              weight: FontWeight.w600,
              color: LandingColors.ink88,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A section's mono label, with optional quiet words at the right.
class CalendarSectionLabel extends StatelessWidget {
  const CalendarSectionLabel(this.label, {this.trailing, super.key});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(child: Semantics(header: true, child: LandingLabel(label))),
      if (trailing != null)
        Text(
          trailing!,
          style: LandingType.body(13, color: LandingColors.ink55),
        ),
    ],
  );
}

/// A one-off state on the page — an error, the pick-a-day mode, a write in
/// flight — as a glass panel: a dot and a bold line, the words under it, and
/// an optional action. Always words; the dot only repeats them.
class CalendarNotice extends StatelessWidget {
  const CalendarNotice({
    required this.dot,
    required this.title,
    this.body,
    this.action,
    this.live = false,
    super.key,
  });

  final Color dot;
  final String title;
  final String? body;
  final Widget? action;

  /// Announce it when it appears (errors and progress).
  final bool live;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: live,
    container: true,
    child: LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              CalendarDot(dot),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: LandingType.body(15, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (body != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              body!,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
          if (action != null) ...<Widget>[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}

/// An empty or failed state: a mono label, a Manrope line and quiet words,
/// with an optional action, on the ink panel.
class CalendarEmpty extends StatelessWidget {
  const CalendarEmpty({
    required this.title,
    this.label,
    this.body,
    this.action,
    this.dot,
    super.key,
  });

  final String? label;
  final String title;
  final String? body;
  final Widget? action;
  final Color? dot;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.ink,
    radius: 28,
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Row(
            children: <Widget>[
              if (dot != null) ...<Widget>[
                CalendarDot(dot!),
                const SizedBox(width: 8),
              ],
              Flexible(child: LandingLabel(label!)),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Text(title, style: LandingType.h3),
        if (body != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(body!, style: LandingType.bodyText),
        ],
        if (action != null) ...<Widget>[const SizedBox(height: 20), action!],
      ],
    ),
  );
}

/// Glyphs the kit does not carry, drawn in its line style.
abstract final class CalendarGlyphs {
  /// A bin — "Delete".
  static const LandingGlyph trash = LandingGlyph(
    '<path d="M4.5 7h15M9.5 7V4.5h5V7"/>'
    '<path d="M6.5 7l1 12.5h9l1-12.5"/><path d="M10 11v5M14 11v5"/>',
    stroke: 1.8,
  );

  /// A calendar with an arrow out — "Move to another day".
  static const LandingGlyph move = LandingGlyph(
    '<rect x="3.5" y="5" width="13" height="14.5" rx="2.5"/>'
    '<path d="M3.5 10h13M7.5 3v4M12.5 3v4"/>'
    '<path d="M14 15h7M18.5 12.5 21 15l-2.5 2.5"/>',
    stroke: 1.8,
  );
}
