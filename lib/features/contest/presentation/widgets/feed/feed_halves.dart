import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/router/zave_routes.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../discover/presentation/widgets/discover_parts.dart'
    show kDiscoverGlyph;
import '../../../../guides/domain/linkedin_guides.dart';
import '../../../../guides/presentation/widgets/watch_how.dart';
import '../../../domain/contest_tasks.dart';

const LandingGlyph _chatGlyph = LandingGlyph(
  '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  stroke: 1.8,
);

/// A ten-comment day's two halves (the web's HalvesCard): Discover's and the
/// learner's own, each with its pips. With nothing in Discover today, only
/// the own row, and a line saying every comment can be the learner's own.
class FeedHalvesCard extends StatelessWidget {
  const FeedHalvesCard({required this.halves, this.pointsApplied, super.key});

  final FeedCommentsHalves halves;
  final int? pointsApplied;

  @override
  Widget build(BuildContext context) {
    final int total = halves.discover.sent + halves.own.sent;
    final int cap = halves.discover.cap + halves.own.cap;
    final bool discoverEmpty =
        halves.discover.cap == 0 && halves.discover.sent == 0;
    return Semantics(
      container: true,
      label: 'Today’s comments',
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Today’s comments',
                    style: LandingType.mono(12, color: LandingColors.ink62),
                  ),
                ),
                Text(
                  '$total of $cap',
                  style: LandingType.body(14, weight: FontWeight.w700),
                ),
                if ((pointsApplied ?? 0) > 0)
                  Text(
                    ' · $pointsApplied XP',
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w700,
                      color: LandingColors.xp,
                    ),
                  ),
              ],
            ),
            if (discoverEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Discover has no members’ posts for you today — all '
                '${halves.own.cap} can be your own.',
                style: LandingType.small,
              ),
            ],
            if (!discoverEmpty)
              _HalfRow(
                discover: true,
                title: 'From Discover',
                sub: 'Members’ posts · Plexa drafts',
                half: halves.discover,
              ),
            _HalfRow(
              discover: false,
              title: 'Your own',
              sub: 'Anywhere on LinkedIn · paste the link',
              half: halves.own,
            ),
          ],
        ),
      ),
    );
  }
}

class _HalfRow extends StatelessWidget {
  const _HalfRow({
    required this.discover,
    required this.title,
    required this.sub,
    required this.half,
  });

  final bool discover;
  final String title;
  final String sub;
  final FeedCommentsHalf half;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: discover ? LandingSurfaces.lavender : null,
                color: discover ? null : LandingColors.glass,
                border: discover
                    ? null
                    : Border.all(color: LandingColors.glassLine),
              ),
              child: ExcludeSemantics(
                child: LandingIcon(
                  discover ? kDiscoverGlyph : _chatGlyph,
                  size: 18,
                  color: discover
                      ? LandingColors.lavenderInk
                      : LandingColors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: LandingType.body(15, weight: FontWeight.w700),
                  ),
                  Text(sub, style: LandingType.small),
                ],
              ),
            ),
            Text(
              '${half.sent} of ${half.cap}',
              style: LandingType.body(14, weight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              for (int i = 0; i < half.cap; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: i < half.sent
                          ? (discover
                                ? LandingColors.lavender
                                : const Color(0xB8FFFFFF))
                          : LandingColors.tickOff,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// "Comment on members’ posts" — the way into Discover while its half has
/// room (the web's DiscoverCard).
class FeedDiscoverCard extends StatelessWidget {
  const FeedDiscoverCard({required this.halves, super.key});

  final FeedCommentsHalves halves;

  @override
  Widget build(BuildContext context) {
    final int left = (halves.discover.cap - halves.discover.sent).clamp(
      0,
      1 << 20,
    );
    if (left == 0) return const SizedBox.shrink();
    return LandingPanel(
      tone: PanelTone.nightCorner,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Discover · ${halves.discover.sent} of ${halves.discover.cap}',
            style: LandingType.mono(12, color: LandingColors.ink62),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const ExcludeSemantics(
                child: LandingIcon(kDiscoverGlyph, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Comment on members’ posts',
                    style: LandingType.h3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${left == 1 ? 'One more.' : '$left more.'} Plexa drafts each '
            'one; you post it on LinkedIn and tap “I’ve posted it”. One per '
            'member a day.',
            style: LandingType.bodyText,
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Open Discover',
            onPressed: () => context.push(ZaveRoutes.discover),
          ),
          const SizedBox(height: 12),
          const WatchHow(
            guide: GuideId.discoverComment,
            variant: WatchHowVariant.pill,
          ),
        ],
      ),
    );
  }
}

/// Discover's way in on a five-comment day (the web's DiscoverBox): a
/// comment posted from there and marked "I've posted it" lands here as one
/// of today's, with no link to paste.
class FeedDiscoverBox extends StatelessWidget {
  const FeedDiscoverBox({super.key});

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Or comment from Discover', style: LandingType.h3),
        ),
        const SizedBox(height: 8),
        Text(
          'Posts by Plexaverse members who post regularly, with a comment '
          'drafted for you. Post it on LinkedIn, tap “I’ve posted it”, and it '
          'counts here — no link to paste. One per member a day.',
          style: LandingType.bodyText,
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Open Discover',
          onPressed: () => context.push(ZaveRoutes.discover),
        ),
      ],
    ),
  );
}

/// The learner's own half is in; the rest come from Discover.
class FeedOwnHalfFull extends StatelessWidget {
  const FeedOwnHalfFull({required this.cap, super.key});

  final int cap;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingChip(label: 'Your own $cap are in', dot: LandingColors.live),
          const SizedBox(height: 8),
          Text(
            'The rest of today’s comments come from members’ posts in '
            'Discover.',
            style: LandingType.bodyText,
          ),
        ],
      ),
    ),
  );
}

/// Whether the Levels page draws [DiscoverShortcut]: a ten-comment day, the
/// level open, and Discover's half with room.
bool discoverShortcutShows(FeedCommentsView? v) {
  final FeedCommentsHalf? half = v?.halves?.discover;
  return v != null &&
      v.status == FeedCommentsStatus.open &&
      half != null &&
      half.sent < half.cap;
}

/// The way into Discover from the top of today's levels (the web's
/// DiscoverShortcut). Draw it only when [discoverShortcutShows].
class DiscoverShortcut extends StatelessWidget {
  const DiscoverShortcut({required this.view, super.key});

  final FeedCommentsView view;

  @override
  Widget build(BuildContext context) {
    final FeedCommentsHalf half = view.halves!.discover;
    final int open = half.open.clamp(0, half.cap - half.sent);
    final String line =
        '${open > 0 ? '${open == 1 ? '1 member’s post' : '$open members’ posts'} to comment on · ' : ''}'
        '${half.sent} of ${half.cap} today';
    return LandingPressable(
      onTap: () => context.push(ZaveRoutes.discover),
      semanticLabel: 'Discover. $line',
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: pressed ? const Color(0x24B8B0FF) : const Color(0x14B8B0FF),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x57B8B0FF)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LandingSurfaces.lavender,
              ),
              child: const LandingIcon(
                kDiscoverGlyph,
                size: 20,
                color: LandingColors.lavenderInk,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Discover',
                      style: LandingType.body(15, weight: FontWeight.w700),
                    ),
                    Text(line, style: LandingType.small),
                  ],
                ),
              ),
            ),
            const LandingIcon(
              LandingIcons.chevronRight,
              size: 16,
              color: LandingColors.ink50,
            ),
          ],
        ),
      ),
    );
  }
}
