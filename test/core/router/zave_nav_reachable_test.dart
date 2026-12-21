import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/access/feature_access.dart';
import 'package:plexaverse/core/router/zave_destinations.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/core/ui/landing/landing_dock.dart';

/// Nothing the web offers is unreachable on mobile.
///
/// The app is the web's phone app: a dock of five sections (Levels, Planner,
/// Write, Roadmap, Profile) and a menu drawer with every other page. Between
/// them they must cover [visibleDestinations] for every brand and role — a
/// page in neither is a page nobody can open.
void main() {
  Set<String> dockRoutes(BrandType? brand) => <String>{
    for (final DockSection s in DockSection.values) dockRouteOf(s, brand),
  };

  for (final BrandType? brand in <BrandType?>[null, ...BrandType.values]) {
    for (final String? role in <String?>[null, 'user', 'admin']) {
      test('dock ∪ menu covers every visible page for $brand/$role', () {
        final Set<String> reachable = <String>{
          ...dockRoutes(brand),
          ...menuDestinations(
            role: role,
            brandType: brand,
          ).map((ZaveDestination d) => d.route),
        };
        for (final ZaveDestination d in visibleDestinations(
          role: role,
          brandType: brand,
        )) {
          expect(reachable, contains(d.route), reason: d.label);
        }
      });

      test('the menu never repeats a dock page for $brand/$role', () {
        for (final ZaveDestination d in menuDestinations(
          role: role,
          brandType: brand,
        )) {
          expect(dockSectionOf(d.route), isNull, reason: d.label);
        }
      });
    }
  }

  test('every branch is a dock page', () {
    for (final String branch in tabRoutes) {
      expect(dockSectionOf(branch), isNotNull, reason: branch);
    }
  });

  test('Write follows the brand, as the web dock does', () {
    expect(
      dockRouteOf(DockSection.write, BrandType.personal),
      ZaveRoutes.create,
    );
    expect(
      dockRouteOf(DockSection.write, BrandType.company),
      ZaveRoutes.companyPost,
    );
    expect(dockRouteOf(DockSection.write, null), ZaveRoutes.create);
  });

  test('the menu reads in the web menu\'s order with its words', () {
    final List<String> routes = menuDestinations(
      role: 'user',
      brandType: BrandType.personal,
    ).map((ZaveDestination d) => d.route).toList();
    expect(routes, <String>[
      ZaveRoutes.discover,
      ZaveRoutes.posts,
      ZaveRoutes.businessEnglish,
      ZaveRoutes.persona,
      ZaveRoutes.calendar,
      ZaveRoutes.settings,
    ]);
    for (final String r in routes) {
      expect(menuDetails[r], isNotNull, reason: r);
      expect(menuGlyphs[r], isNotNull, reason: r);
    }
  });

  test('Home is gone, as it is from the web menu', () {
    expect(
      zaveDestinations.map((ZaveDestination d) => d.route),
      isNot(contains(ZaveRoutes.dashboard)),
    );
  });
}
