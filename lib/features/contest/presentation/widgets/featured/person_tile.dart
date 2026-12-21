import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../../core/ui/widgets/open_link.dart';
import '../../../../../core/ui/zave/zave_kit.dart'
    show ZaveImage, ZaveImageTone;
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/linkedin_profile_url.dart';

/// One featured person: photo, name, headline, and "View on LinkedIn". The
/// web's `PersonTile`.
///
/// ## The link is re-checked here
///
/// The server sends only `https://www.linkedin.com/in/<slug>` links, and this
/// still runs each through [profileHref] before it can be opened: a link on
/// someone else's card is the one place a bad row would do harm, so it is
/// checked at the last step too. It is handed to the OS, which opens it in
/// LinkedIn's app where there is one — never fetched by this app.
///
/// ## No figure, ever
///
/// No XP and, for the week's learners, no place: the tile has no slot for
/// either. The Hall of Fame passes [rank] for a winner who also agreed to
/// the leaderboard, and null for one who did not.
class PersonTile extends ConsumerWidget {
  const PersonTile({
    required this.person,
    this.rank,
    this.row = false,
    super.key,
  });

  final FeaturedPerson person;

  /// The place a Hall of Fame winner finished in. Never given for the week's
  /// learners.
  final int? rank;

  /// The aside's row look (Learners of the week beside the levels): a
  /// smaller ringed photo and no tile behind it.
  final bool row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String name = person.name.trim().isEmpty
        ? 'A Plexaverse learner'
        : person.name.trim();
    final String? headline = person.headline?.trim();
    final String? href = profileHref(person.linkedinUrl);
    final int? place = rank;
    final Widget content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(top: row ? 2 : 0),
          child: PersonAvatar(
            name: name,
            image: person.image,
            diameter: row ? 40 : 48,
            ringed: row,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (place != null)
                Semantics(
                  label: 'Place ${formatCount(place)}',
                  excludeSemantics: true,
                  child: Text(
                    '#${formatCount(place)}',
                    style:
                        LandingType.display(
                          13,
                          weight: FontWeight.w700,
                          color: LandingColors.lavender,
                        ).copyWith(
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                  ),
                ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LandingType.body(
                  row ? 15 : 16,
                  weight: row ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (headline != null && headline.isNotEmpty)
                Text(
                  headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(
                    row ? 13 : 14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              if (href != null) _ProfileLink(name: name, href: href),
            ],
          ),
        ),
      ],
    );
    if (row) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: content,
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: content,
    );
  }
}

/// The photo, round — or the name's first letter where there is none, or
/// where it is not https. Shared with the follow level's cards.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    required this.name,
    required this.image,
    this.diameter = 48,
    this.ringed = false,
    super.key,
  });

  final String name;
  final String? image;

  /// The circle's size.
  final double diameter;

  /// The aside's blue ring (2px of black, then 2px of sky), as the web
  /// draws a week's learner.
  final bool ringed;

  @override
  Widget build(BuildContext context) {
    final String? src = image;
    final double size = diameter;
    final BoxDecoration ring = BoxDecoration(
      shape: BoxShape.circle,
      color: ringed ? const Color(0x1AFFFFFF) : LandingColors.glass,
      border: ringed ? null : Border.all(color: LandingColors.glassLine),
    );
    Widget face;
    if (src != null && src.startsWith('https://')) {
      face = Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: ring,
        child: ZaveImage(source: src, tone: ZaveImageTone.quiet),
      );
    } else {
      final String initial = name.trim().isEmpty
          ? '·'
          : name.trim().characters.first.toUpperCase();
      face = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: ring,
        child: Text(
          initial,
          style: LandingType.display(
            ringed ? 16 : 18,
            color: LandingColors.ink88,
          ),
        ),
      );
    }
    if (ringed) {
      face = Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFF4FC3FF),
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: LandingColors.black,
          ),
          child: face,
        ),
      );
    }
    return ExcludeSemantics(child: face);
  }
}

/// "View on LinkedIn" — the checked profile link, handed to the OS.
class _ProfileLink extends ConsumerWidget {
  const _ProfileLink({required this.name, required this.href});

  final String name;
  final String href;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      link: true,
      label: 'View $name on LinkedIn',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => openLinkAndReport(context, ref, href),
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(
              'View on LinkedIn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.body(14, weight: FontWeight.w600).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: const Color(0x66FFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
