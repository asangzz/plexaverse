import 'package:go_router/go_router.dart';

import '../../../core/router/zave_routes.dart';

/// Opens a notice's in-app [route] without stacking a second copy of a tab.
///
/// A notice usually points at a tab (`/levels` → the Levels tab, `/planner`,
/// `/profile` …). Pushing a tab's route on top of the shell that already
/// shows it builds the shell's pages twice, and the navigator stops on a
/// duplicate page key — the app froze when a notice pointing at Levels was
/// tapped in the inbox (found on a phone, 22 Dec 2026). So a route inside
/// the tab shell is GONE to, as tapping the tab would; any other screen is
/// pushed on top, so Back still returns to where the notice was tapped.
void openNoticeRoute(GoRouter router, String route) {
  Uri uri = Uri.parse(route);
  // `/levels/…` is only a redirect to the Levels tab (`/contest/…`); decide
  // on where it lands, not on the alias.
  if (uri.path == ZaveRoutes.levels ||
      uri.path.startsWith('${ZaveRoutes.levels}/')) {
    uri = Uri.parse(ZaveRoutes.levelsAlias(uri));
  }
  final String target = uri.toString();
  if (isInTabShell(router, uri)) {
    router.go(target);
  } else {
    router.push<void>(target);
  }
}

/// True when [uri] resolves to a screen inside the tab shell.
bool isInTabShell(GoRouter router, Uri uri) {
  try {
    return router.configuration
        .findMatch(uri)
        .matches
        .any((RouteMatchBase m) => m is ShellRouteMatch);
  } on Object {
    return false;
  }
}
