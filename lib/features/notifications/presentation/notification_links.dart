import '../../../core/router/zave_routes.dart';

/// Where tapping a notice goes. The server writes the web's links
/// (`/levels/lesson`, `/discover/activity`, `/<handle>`, `/settings` …) and
/// the app has a screen for only some of them; pushing one it does not have
/// lands on "Page not found". So a link is resolved first:
///
/// - [NoticeInApp] — an app screen (the web's `/levels/…` through the
///   router's own [ZaveRoutes.levelsAlias]);
/// - [NoticeOnWeb] — a page only the web has (the levels' rules), opened on
///   www.plexaverse.com as the shell's menu footer links are;
/// - [NoticeNowhere] — no link, or one this table does not know: the tap only
///   marks the notice read.
sealed class NoticeTarget {
  const NoticeTarget();
}

final class NoticeInApp extends NoticeTarget {
  const NoticeInApp(this.route);
  final String route;

  @override
  bool operator ==(Object other) =>
      other is NoticeInApp && other.route == route;

  @override
  int get hashCode => route.hashCode;

  @override
  String toString() => 'NoticeInApp($route)';
}

final class NoticeOnWeb extends NoticeTarget {
  const NoticeOnWeb(this.url);
  final String url;

  @override
  bool operator ==(Object other) => other is NoticeOnWeb && other.url == url;

  @override
  int get hashCode => url.hashCode;

  @override
  String toString() => 'NoticeOnWeb($url)';
}

final class NoticeNowhere extends NoticeTarget {
  const NoticeNowhere();

  @override
  bool operator ==(Object other) => other is NoticeNowhere;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'NoticeNowhere()';
}

const String _site = 'https://www.plexaverse.com';

/// Web paths that are app screens under the same address.
const Set<String> _sameInApp = <String>{
  ZaveRoutes.posts,
  ZaveRoutes.planner,
  ZaveRoutes.accounts,
  ZaveRoutes.settings,
  ZaveRoutes.pricing,
  ZaveRoutes.schedules,
  ZaveRoutes.calendar,
  ZaveRoutes.persona,
  ZaveRoutes.comments,
  ZaveRoutes.roadmap,
  ZaveRoutes.roadmapAboutOdyssey,
  ZaveRoutes.roadmapHeadlineHook,
  ZaveRoutes.roadmapBannerBlueprint,
  ZaveRoutes.titleCreator,
  ZaveRoutes.journeyComplete,
  ZaveRoutes.companyAnalytics,
  ZaveRoutes.companyAutoComment,
  ZaveRoutes.companyAdvocacy,
  ZaveRoutes.companyBanner,
  ZaveRoutes.profile,
  ZaveRoutes.connections,
  ZaveRoutes.topics,
  ZaveRoutes.create,
  ZaveRoutes.companyPost,
  ZaveRoutes.headshots,
  ZaveRoutes.notifications,
};

/// Web paths the app shows elsewhere.
const Map<String, String> _renamed = <String, String>{
  '/dashboard': ZaveRoutes.contest,
  '/schedule': ZaveRoutes.schedules,
  // The app's old name for the journey (older pushes and the mock inbox).
  '/odyssey': ZaveRoutes.roadmap,
  ZaveRoutes.seasonComplete: ZaveRoutes.journeyComplete,
};

/// The levels' pages that exist only on the web. The appeals are the app's
/// own page now: a removal notice opens the removed claim there, read-only
/// with its reason, the XP taken and the appeal.
const Set<String> _levelsOnWeb = <String>{'rules'};

/// Money words in a /settings notice's title — the web's MONEY_TITLE, the
/// same rule the inbox files a notice under "Money" by.
final RegExp _moneyTitle = RegExp(
  r'autopay|refund|invoice|credit note|voucher|tax|₹|free month|payment|debit',
  caseSensitive: false,
);

/// A tax document's notice (an invoice, a credit note, a refund voucher).
final RegExp _documentTitle = RegExp(
  r'invoice|credit note|voucher|tax',
  caseSensitive: false,
);

/// The Plan & billing card a money notice is about. The server writes a plain
/// `/settings` for every money notice, so the title says which (as the inbox
/// reads it); a `#…` section, when there is one, wins.
String? _billingFocus(String fragment, String? title) {
  switch (fragment) {
    case 'debit' || 'invoices' || 'gst' || 'allowances':
      return fragment;
    case 'billing':
      return null;
  }
  final String t = title ?? '';
  if (fragment.isNotEmpty || !_moneyTitle.hasMatch(t)) return null;
  if (_documentTitle.hasMatch(t)) return 'invoices';
  if (RegExp(r'free month', caseSensitive: false).hasMatch(t)) {
    return 'allowances';
  }
  return 'debit';
}

const Set<String> _billingFragments = <String>{
  'billing',
  'debit',
  'invoices',
  'gst',
  'allowances',
};

/// A public page's handle — the web's handle shape. Every page of the site
/// is a reserved handle, so a single segment that is no app screen and has
/// this shape is someone's page (the server writes `/<handle>` for a new
/// follower). It opens in the app's own page (`/u/<handle>`).
final RegExp _handle = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

final RegExp _postId = RegExp(r'^/posts/[^/]+$');

/// [title] is the notice's own title: a money notice links a plain
/// `/settings`, and its title is what says it is about billing (the web's
/// notificationDisplay files it under "Money" the same way).
NoticeTarget resolveNotificationLink(String? link, {String? title}) {
  final String raw = link?.trim() ?? '';
  if (raw.isEmpty) return const NoticeNowhere();
  final Uri? parsed = Uri.tryParse(raw);
  if (parsed == null) return const NoticeNowhere();

  // A full URL is read for its path only when it is our own site; any other
  // host is not ours to open from a notice.
  if (parsed.hasScheme || parsed.host.isNotEmpty) {
    final String host = parsed.host.toLowerCase();
    if (host != 'www.plexaverse.com' && host != 'plexaverse.com') {
      return const NoticeNowhere();
    }
  }

  final String path = parsed.path.replaceAll(RegExp(r'/+$'), '');
  if (path.isEmpty || !path.startsWith('/')) return const NoticeNowhere();
  final List<String> segments = path
      .split('/')
      .where((String s) => s.isNotEmpty)
      .toList(growable: false);
  final Map<String, String> query = parsed.queryParameters;
  // A fragment names a section of a web page; the app's screen opens at its
  // top — except Plan & billing, whose cards a money notice opens on.
  String inApp(String to) =>
      Uri(path: to, queryParameters: query.isEmpty ? null : query).toString();

  // The levels: `/levels/…` is the web's address since 24 Nov 2026 and
  // `/contest/…` the older one.
  if (segments.first == 'levels' || segments.first == 'contest') {
    if (segments.length == 2 && _levelsOnWeb.contains(segments[1])) {
      return NoticeOnWeb('$_site/levels/${segments[1]}');
    }
    return NoticeInApp(
      ZaveRoutes.levelsAlias(
        Uri(path: path, queryParameters: query.isEmpty ? null : query),
      ),
    );
  }

  // Discover has its screens in the app (owner, 14–15 Dec 2026): the feed,
  // People, Activity, Settings and one member. Anything else under it opens
  // the feed rather than "Page not found".
  if (segments.first == 'discover') {
    if (segments.length == 3 && segments[1] == 'member') {
      return NoticeInApp(ZaveRoutes.discoverMemberOf(segments[2]));
    }
    return NoticeInApp(switch (segments.length == 2 ? segments[1] : '') {
      'people' => ZaveRoutes.discoverPeople,
      'activity' => ZaveRoutes.discoverActivity,
      'settings' => ZaveRoutes.discoverSettings,
      _ => ZaveRoutes.discover,
    });
  }

  // Money: Plan & billing, on the card the notice is about (the web's
  // `/settings/billing#debit` …, and old `/settings#billing` links).
  final String fragment = parsed.fragment.toLowerCase();
  if (path == '/settings/billing' ||
      (path == ZaveRoutes.settings &&
          (_billingFragments.contains(fragment) ||
              (fragment.isEmpty && _moneyTitle.hasMatch(title ?? ''))))) {
    return NoticeInApp(
      ZaveRoutes.settingsBillingAt(_billingFocus(fragment, title)),
    );
  }

  final String? renamed = _renamed[path];
  if (renamed != null) return NoticeInApp(inApp(renamed));
  if (_sameInApp.contains(path) || _postId.hasMatch(path)) {
    return NoticeInApp(inApp(path));
  }

  if (segments.length == 1 &&
      segments.first.length >= 3 &&
      segments.first.length <= 30 &&
      _handle.hasMatch(segments.first)) {
    return NoticeInApp(ZaveRoutes.publicProfile(segments.first));
  }

  // An article on a public page opens in the app too.
  if (segments.length == 3 &&
      segments[1] == 'newsletter' &&
      segments.first.length >= 3 &&
      segments.first.length <= 30 &&
      _handle.hasMatch(segments.first)) {
    return NoticeInApp(ZaveRoutes.publicArticle(segments.first, segments[2]));
  }

  return const NoticeNowhere();
}
