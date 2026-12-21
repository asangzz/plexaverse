import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../../../../core/storage/app_database.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../notification_visuals.dart';

// The notifications page's pieces (LandingNotifications, LandingNotifEmpty,
// LandingNotifStates1–3), built only from the Landing kit. The page and the
// shell's drawer both draw their rows with [NotificationCard].

/// The board's bin, for the swipe-to-delete background (the kit has none).
const LandingGlyph _trash = LandingGlyph(
  '<path d="M4.5 7h15"/><path d="M9.5 7V5h5v2"/>'
  '<path d="M6.5 7l1 12.5h9l1-12.5"/><path d="M10.5 11v5M13.5 11v5"/>',
  stroke: 1.8,
);

/// One notice, drawn as the board draws it:
///
/// * the first row of Updates, while new — the nightCorner panel (32px,
///   16/18/18);
/// * any other new row — glass, 24px, the glass line (16/18);
/// * a read row — the hairline only.
///
/// The meta line carries the dot and "New" while new, then the category and
/// the time ("Posts · 8:00 am"), and "· read" on a read row of Updates. A
/// notice that needs doing carries its button under the message; any other
/// card is itself the control. A swipe from the right deletes it when
/// [onDelete] is given — offered to screen readers as a "Delete" action too.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    required this.notification,
    required this.now,
    required this.onTap,
    this.isNew = false,
    this.lead = false,
    this.showRead = false,
    this.onAction,
    this.onDelete,
    this.timePassed = false,
    this.outcome,
    super.key,
  });

  /// The "Time passed" chip: the notice asked for something, its window is
  /// over and it was not done.
  final bool timePassed;

  /// The read row's outcome line after its green "Done" (e.g. ": LinkedIn
  /// published it at 2:05 pm."): it takes the message's place and the
  /// button goes.
  final String? outcome;

  final NotificationsTableData notification;
  final DateTime now;
  final bool isNew;
  final bool lead;

  /// End the meta line with "read" (a read row under Updates).
  final bool showRead;
  final VoidCallback onTap;

  /// Opens the route through the notice's button. Null draws no button.
  final VoidCallback? onAction;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final NotificationsTableData n = notification;
    final String? category = notificationCategory(
      route: n.payload,
      title: n.title,
    );
    final String meta = notificationMeta(
      category,
      notificationTime(n.receivedAt, now),
      read: !isNew && showRead,
    );
    final NotificationAction? action = onAction == null || outcome != null
        ? null
        : notificationAction(
            route: n.payload,
            type: n.type,
            title: n.title,
            timePassed: timePassed,
          );
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final List<String> said = <String>[
      if (timePassed) 'Time passed',
      if (isNew) 'New',
      if (meta.isNotEmpty) meta,
      n.title,
      if (outcome != null)
        'Done$outcome'
      else if (n.body.trim().isNotEmpty)
        n.body.trim(),
    ];

    Widget words(bool pressed) => ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _MetaLine(
            isNew: isNew,
            type: n.type,
            meta: meta,
            timePassed: timePassed,
          ),
          const SizedBox(height: 6),
          Text(
            n.title,
            style: LandingType.body(
              16,
              weight: isNew ? FontWeight.w700 : FontWeight.w600,
              height: 1.4,
              color: isNew ? LandingColors.white : LandingColors.ink88,
            ),
          ),
          if (outcome != null) ...<Widget>[
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: 'Done',
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w700,
                      height: 1.6,
                      color: LandingColors.live,
                    ),
                  ),
                  TextSpan(text: outcome),
                ],
              ),
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ] else if (n.body.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              n.body.trim(),
              style: LandingType.body(
                14,
                height: 1.6,
                color: isNew ? LandingColors.ink88 : LandingColors.ink62,
              ),
            ),
          ],
        ],
      ),
    );

    Widget body(bool pressed) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        words(pressed),
        if (action != null) ...<Widget>[
          const SizedBox(height: 12),
          if (action.primary)
            PrimaryButton(
              label: action.label,
              onPressed: onAction,
              size: LandingButtonSize.lg,
              expand: true,
            )
          else
            GhostButton(
              label: action.label,
              onPressed: onAction,
              size: LandingButtonSize.lg,
              expand: true,
            ),
        ],
      ],
    );

    Widget card = LandingPressable(
      onTap: onTap,
      semanticLabel: said.join('. '),
      builder: (BuildContext context, bool pressed) {
        if (isNew && lead) {
          return LandingPanel(
            tone: PanelTone.nightCorner,
            radius: LandingSize.panelRadius,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: body(pressed),
          );
        }
        return AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: isNew
                ? (pressed ? LandingColors.ghostHover : LandingColors.glass)
                : (pressed ? const Color(0x0AFFFFFF) : const Color(0x00000000)),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isNew ? LandingColors.glassLine : LandingColors.hairline,
            ),
          ),
          child: body(pressed),
        );
      },
    );

    final VoidCallback? delete = onDelete;
    if (delete == null) return card;

    card = Semantics(
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        const CustomSemanticsAction(label: 'Delete'): delete,
      },
      child: card,
    );

    return Dismissible(
      key: ValueKey<int>(n.id),
      direction: DismissDirection.endToStart,
      movementDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      resizeDuration: reduceMotion ? null : const Duration(milliseconds: 300),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: const Color(0x33FF5A5F),
          borderRadius: BorderRadius.circular(lead && isNew ? 32 : 24),
          border: Border.all(color: const Color(0x66FF5A5F)),
        ),
        child: const LandingIcon(_trash, size: 22, color: LandingColors.error),
      ),
      onDismissed: (_) => delete(),
      child: card,
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.isNew,
    required this.type,
    required this.meta,
    this.timePassed = false,
  });

  final bool isNew;
  final String type;
  final String meta;
  final bool timePassed;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: <Widget>[
      if (timePassed) const _Chip('Time passed'),
      if (isNew) ...<Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: notificationDotColor(type),
            shape: BoxShape.circle,
          ),
        ),
        const NewChip(),
      ],
      if (meta.isNotEmpty)
        Text(
          meta,
          style: LandingType.body(
            13,
            color: isNew ? LandingColors.ink62 : LandingColors.ink55,
          ),
        ),
    ],
  );
}

/// The board's small glass "New" chip (min 26, 0 10, 12.5 / 600).
class NewChip extends StatelessWidget {
  const NewChip({super.key});

  @override
  Widget build(BuildContext context) => const _Chip('New');
}

/// The meta line's glass chip — "New", "Time passed".
class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  // No `alignment`: a Container that aligns its child grows to the widest it
  // may be, and inside the meta line's Wrap that is the whole card.
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 26),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: LandingColors.glassLine),
    ),
    child: Text(
      label,
      style: LandingType.body(
        12.5,
        weight: FontWeight.w600,
        color: LandingColors.ink88,
      ),
    ),
  );
}

/// LandingNotifEmpty's dashed card: a title and a line, inside a dashed 24px
/// ghost-line edge (the kit has no dashed surface).
class NotificationsDashedCard extends StatelessWidget {
  const NotificationsDashedCard({
    required this.title,
    required this.body,
    super.key,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _DashedEdge(),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: LandingType.body(16, weight: FontWeight.w700, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DashedEdge extends CustomPainter {
  const _DashedEdge();

  static const double _radius = 24;
  static const double _dash = 6;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = LandingColors.ghostLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(_radius),
        ),
      );
    for (final PathMetric metric in edge.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
        d += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedEdge oldDelegate) => false;
}

/// The empty Updates list (LandingNotifEmpty), word for word.
class NotificationsEmptyUpdates extends StatelessWidget {
  const NotificationsEmptyUpdates({this.onSettings, super.key});

  /// "Choose what we tell you" — drawn only when given.
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const NotificationsDashedCard(
        title: 'Nothing needs you right now',
        body:
            'A post waiting for your yes, a LinkedIn connection to renew or a '
            'headline to pick will show here first, and stay until it is done '
            'or its time has passed.',
      ),
      const SizedBox(height: 10),
      const NotificationsDashedCard(
        title: 'No updates yet',
        body:
            'Your evening lesson reminder, posts that went out, debit notices '
            'and new followers of your page will show here.',
      ),
      if (onSettings != null) ...<Widget>[
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: NotificationsTextLink(
            label: 'Choose what we tell you',
            onTap: onSettings!,
          ),
        ),
      ],
    ],
  );
}

/// The empty Activity list (the web's EmptyActivity).
class NotificationsEmptyActivity extends StatelessWidget {
  const NotificationsEmptyActivity({super.key});

  @override
  Widget build(BuildContext context) => const NotificationsDashedCard(
    title: 'Nothing read yet',
    body:
        'Notices you have read stay here for 30 days, with what came of them.',
  );
}

/// The underlined text link (15 / 600, white/88), at a 44px hit.
class NotificationsTextLink extends StatelessWidget {
  const NotificationsTextLink({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (BuildContext context, bool pressed) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: ExcludeSemantics(
            child: Text(
              label,
              style:
                  LandingType.body(
                    15,
                    weight: FontWeight.w600,
                    color: pressed ? LandingColors.white : LandingColors.ink88,
                  ).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: LandingColors.ghostLine,
                  ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// LandingNotifStates1's loading list: the tab bar, a lead card and two rows
/// held in place, and the words said once to a screen reader.
class NotificationsLoading extends StatelessWidget {
  const NotificationsLoading({super.key});

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading your notifications',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: 0.34,
          child: LandingSkeleton(height: 18, radius: 999),
        ),
        const SizedBox(height: 14),
        const LandingPanel(
          tone: PanelTone.nightCorner,
          padding: EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.4,
                child: LandingSkeleton(height: 14, radius: 999),
              ),
              SizedBox(height: 10),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.8,
                child: LandingSkeleton(height: 18, radius: 999),
              ),
              SizedBox(height: 10),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: 0.95,
                child: LandingSkeleton(height: 14, radius: 999),
              ),
              SizedBox(height: 14),
              LandingSkeleton(height: 44, radius: 999),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const LandingSkeleton(height: 96, radius: 24),
        const SizedBox(height: 10),
        const LandingSkeleton(height: 96, radius: 24),
        const SizedBox(height: 14),
        Text(
          'Loading your notifications',
          textAlign: TextAlign.center,
          style: LandingType.body(14, color: LandingColors.ink62),
        ),
      ],
    ),
  );
}

/// LandingNotifStates1's "Couldn't load" alert: the red alert icon, what
/// happened, what to do, and Try again.
class NotificationsLoadError extends StatelessWidget {
  const NotificationsLoadError({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: LandingIcon(
                  LandingIcons.alert,
                  color: LandingColors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Couldn’t load your notifications',
                      style: LandingType.body(
                        15,
                        weight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Check your connection and try again.',
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      PrimaryButton(
        label: 'Try again',
        onPressed: onRetry,
        size: LandingButtonSize.lg,
        expand: true,
      ),
    ],
  );
}
