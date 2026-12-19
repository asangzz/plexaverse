import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/calendar_month.dart';
import '../../domain/calendar_post.dart';
import '../calendar_status_ui.dart';
import 'calendar_kit.dart';

/// The pending backlog — missed approvals and drafts — as the web's
/// `PendingRail` groups it.
///
/// The web pins the rail as a column left of the grid and, on a phone, hides
/// it behind an "N pending" pill. Here it is a sideways strip above the grid:
/// the backlog stays next to the days it is meant to be moved onto, and a tap
/// on a card puts the grid into pick-a-day mode.
///
/// Drawn full width: it pads its own words to the gutter and lets the cards
/// scroll from edge to edge.
class CalendarPendingStrip extends StatelessWidget {
  const CalendarPendingStrip({
    required this.pending,
    required this.onPick,
    super.key,
  });

  final List<CalendarPost> pending;

  /// The user wants to put this post on a day. The page takes it from here.
  final ValueChanged<CalendarPost> onPick;

  @override
  Widget build(BuildContext context) {
    final List<CalendarPost> missed = pending
        .where(
          (CalendarPost p) => p.status == CalendarPostStatus.pendingApproval,
        )
        .toList(growable: false);
    final List<CalendarPost> drafts = pending
        .where((CalendarPost p) => p.status == CalendarPostStatus.draft)
        .toList(growable: false);

    if (missed.isEmpty && drafts.isEmpty) {
      // The web rail's own empty state.
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: LandingSize.gutter),
        child: CalendarEmpty(
          dot: LandingColors.live,
          label: 'All caught up',
          title: 'Nothing waiting',
          body: 'No drafts or missed approvals.',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (missed.isNotEmpty)
          _PendingGroup(
            title: 'Missed approvals',
            // The web says "Drag onto a date to reschedule". There is no drag
            // here, so the hint names the gesture that does exist.
            hint: 'Tap to pick a day',
            posts: missed,
            onPick: onPick,
          ),
        if (missed.isNotEmpty && drafts.isNotEmpty) const SizedBox(height: 20),
        if (drafts.isNotEmpty)
          _PendingGroup(
            title: 'Drafts',
            hint: 'Tap to pick a day',
            posts: drafts,
            onPick: onPick,
          ),
      ],
    );
  }
}

class _PendingGroup extends StatelessWidget {
  const _PendingGroup({
    required this.title,
    required this.hint,
    required this.posts,
    required this.onPick,
  });

  final String title;
  final String hint;
  final List<CalendarPost> posts;
  final ValueChanged<CalendarPost> onPick;

  @override
  Widget build(BuildContext context) {
    // Wide enough to read two lines of a post, narrow enough that the next
    // card peeks in — which is what says the strip scrolls at all.
    final double cardWidth = MediaQuery.sizeOf(context).width * 0.66;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: LandingSize.gutter),
          child: CalendarSectionLabel(title, trailing: hint),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: LandingSize.gutter),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < posts.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 12),
                  SizedBox(
                    width: cardWidth,
                    child: _PendingCard(
                      post: posts[i],
                      onTap: () => onPick(posts[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.post, required this.onTap});

  final CalendarPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ({Color color, String label, String description}) signal =
        calendarSignal(post.status);
    final String text = truncate(post.displayText, 110);

    return LandingPressable(
      onTap: onTap,
      semanticLabel: '${signal.label}. $text. Pick a day for it',
      builder: (BuildContext context, bool pressed) => AnimatedContainer(
        duration: calendarMotion(context, const Duration(milliseconds: 180)),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: pressed ? LandingColors.ghostLine : LandingColors.glassLine,
          ),
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CalendarDot(signal.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      signal.label,
                      style: LandingType.body(
                        13,
                        weight: FontWeight.w600,
                        color: LandingColors.ink88,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                text,
                style: LandingType.body(
                  15,
                  height: 1.5,
                  color: LandingColors.ink62,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
