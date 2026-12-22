import 'package:flutter/painting.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/landing/landing_kit.dart';
import '../domain/notification_models.dart' show NoticeStatus;
import 'notification_links.dart';

// How a notification is said on the Landing-style notifications page — the
// app's copy of the web's lib/notification-display.ts. Everything is read off
// what an inbox row already holds (its route, type and title); a route this
// table does not know gets no category and no button, and the whole card
// still opens it.

/// The type that asks the reader to act — the web's `needsAction`: the
/// server's `error` and `warning` (a post that did not go out, a LinkedIn
/// sign-in to renew, a removed level, a plan on hold). `post_failed` is the
/// app's own category for the same thing on an FCM push.
bool notificationNeedsAction(String type) =>
    type == 'error' || type == 'warning' || type == 'post_failed';

/// The 8px dot beside "New": red for a failure, gold for something waiting
/// or to do, green for everything else (the web's `dotColour`). Decorative —
/// the words carry the meaning.
Color notificationDotColor(String type) => switch (type) {
  'error' || 'post_failed' => LandingColors.red,
  'warning' ||
  'task' ||
  'post_scheduled' ||
  'mission_complete' ||
  'xp_earned' => LandingColors.xp,
  _ => LandingColors.live,
};

/// Money words in a /settings notice's title (AutoPay, a refund, a tax
/// document) — the web's MONEY_TITLE.
final RegExp _moneyTitle = RegExp(
  r'autopay|refund|invoice|credit note|voucher|tax|₹|free month|payment|debit',
  caseSensitive: false,
);

String? _pathOf(String? route) {
  if (route == null || route.trim().isEmpty) return null;
  final Uri? uri = Uri.tryParse(route.trim());
  if (uri == null) return null;
  final String path = uri.path.replaceAll(RegExp(r'/+$'), '');
  return path.isEmpty ? '/' : path;
}

bool _under(String path, String root) =>
    path == root || path.startsWith('$root/');

/// The first-day notice (LandingNotifEmpty's "It's your first day"), written
/// once when onboarding finishes — the web's FIRST_DAY_TITLE.
const String kFirstDayTitle = 'It’s your first day';

/// A public page, `/<handle>` (a new follower): what the links table opens as
/// someone's page.
bool _isPublicPage(String? route) => switch (resolveNotificationLink(route)) {
  NoticeInApp(:final String route) => route.startsWith('/u/'),
  _ => false,
};

/// Our own top-level pages, which are never someone's public page: the
/// web's RESERVED_HANDLES (lib/profile-handle.ts) word for word, plus the
/// app's old /odyssey. The web's `notificationDisplay` gives these no
/// category; a handle containing "plexaverse" is reserved there too.
const Set<String> _ourPages = <String>{
  'about',
  'accounts',
  'admin',
  'api',
  'business-english',
  'calendar',
  'comments',
  'company-advocacy',
  'company-analytics',
  'company-auto-comment',
  'company-banner',
  'company-post',
  'components',
  'connections',
  'contact',
  'create',
  'dashboard',
  'discover',
  'festive',
  'for-business',
  'growth-hacks',
  'headshots',
  'journey-complete',
  'levels',
  'login',
  'oauth',
  'onboarding',
  'open',
  'persona',
  'personal-branding-guide',
  'placement',
  'planner',
  'plexa',
  'posts',
  'pricing',
  'privacy',
  'refund-policy',
  'reimagine',
  'reset-password',
  'roadmap',
  'schedules',
  'season-complete',
  'settings',
  'shipping-policy',
  'studio',
  'styleguide',
  'template-creator',
  'terms',
  'title-creator',
  'topics',
  'zave-style-guide',
  'well-known',
  'opengraph-image',
  'twitter-image',
  'icon',
  'apple-icon',
  'manifest',
  'robots',
  'sitemap',
  'favicon',
  'monitoring',
  'images',
  'videos',
  'fonts',
  'sw',
  'static',
  'assets',
  'public',
  'contest',
  'contests',
  'learn',
  'season',
  'journey',
  'mcp',
  'chatgpt',
  'www',
  'plexaverse',
  'help',
  'support',
  'logout',
  'signup',
  'signin',
  'sign-in',
  'sign-up',
  'register',
  'u',
  'profile',
  'profiles',
  'me',
  'cv',
  'follow',
  'follows',
  'followers',
  'following',
  'newsletter',
  'newsletters',
  'feed',
  'explore',
  'search',
  'home',
  'app',
  'apps',
  'auth',
  'account',
  'billing',
  'invoices',
  'notifications',
  'messages',
  'inbox',
  'blog',
  'news',
  'careers',
  'jobs',
  'team',
  'legal',
  'security',
  'status',
  'docs',
  'developers',
  'download',
  'downloads',
  'invite',
  'invites',
  'refer',
  'referral',
  'referrals',
  'leaderboard',
  'hall-of-fame',
  'shoutout',
  'rules',
  'appeals',
  'faq',
  'contact-us',
  'users',
  'user',
  'handle',
  'handles',
  'mobile',
  'ios',
  'android',
  'analytics',
  'upgrade',
  'checkout',
  'pay',
  'payment',
  'payments',
  'subscribe',
  'unsubscribe',
  'verify',
  'reset',
  'password',
  'callback',
  'webhook',
  'webhooks',
  'cron',
  'health',
  'tasks',
  'test',
  'demo',
  'official',
  'staff',
  'moderator',
  'mod',
  'root',
  'system',
  'null',
  'undefined',
  'anonymous',
  'guest',
  'owner',
  'founder',
  'team-plexaverse',
  'plexaverse-team',
  'guide',
  'guides',
  'write',
  'steal',
  'structures',
  'checkin',
  'check-in',
  'first-comment',
  'headline',
  'ideas',
  'idea-pool',
  'import',
  'reach',
  'odyssey',
};

/// Which part of the product a notice is from: "Posts", "Levels", "Money",
/// "Your page" or "Settings" — or null for a route this table does not know.
String? notificationCategory({required String? route, required String title}) {
  final String? path = _pathOf(route);
  if (path == null) return null;
  // Exactly the web's `notificationDisplay` routes: /roadmap, /odyssey,
  // /analytics, a bare /posts and /schedule are left uncategorised there, so
  // they are here.
  if (_under(path, '/levels') || _under(path, '/contest')) {
    return 'Levels';
  }
  if (path.startsWith('/posts/') ||
      _under(path, '/planner') ||
      _under(path, '/comments') ||
      path == '/accounts' ||
      path == '/schedules' ||
      path == '/calendar' ||
      path == '/persona') {
    return 'Posts';
  }
  if (path == '/pricing') return 'Money';
  if (path == '/settings') {
    return _moneyTitle.hasMatch(title) ? 'Money' : 'Settings';
  }
  if (!path.substring(1).contains('/') &&
      !_ourPages.contains(path.substring(1)) &&
      !path.contains('plexaverse') &&
      _isPublicPage(route)) {
    return 'Your page';
  }
  return null;
}

/// The button under a notice that needs doing, as the web words it — null
/// for any other notice (the whole card opens its route).
class NotificationAction {
  const NotificationAction(this.label, {this.primary = false});

  final String label;

  /// The white pill: the one thing the reader must do (reconnect LinkedIn).
  final bool primary;
}

NotificationAction? notificationAction({
  required String? route,
  required String type,
  required String title,
  bool timePassed = false,
}) {
  final String? path = _pathOf(route);
  if (path == null) return null;
  // The board's white "Start Level 1" — only while the first day lasts.
  if (path == '/levels' && title == kFirstDayTitle) {
    return timePassed
        ? null
        : const NotificationAction('Start Level 1', primary: true);
  }
  if (!notificationNeedsAction(type)) return null;
  if (path == '/levels/appeals' || path == '/contest/appeals') {
    return const NotificationAction('See why and appeal');
  }
  if (path == '/accounts') {
    return const NotificationAction('Reconnect LinkedIn', primary: true);
  }
  if (path.startsWith('/posts/')) {
    return const NotificationAction('Open the post');
  }
  if (_under(path, '/planner')) {
    return const NotificationAction('Open the Planner');
  }
  if (path == '/schedules') {
    return const NotificationAction('Open your schedule');
  }
  if (path == '/calendar') {
    return const NotificationAction('Open the calendar');
  }
  if (path == '/pricing') return const NotificationAction('See what to do');
  if (path == '/settings') {
    return NotificationAction(
      _moneyTitle.hasMatch(title) ? 'See it in Settings' : 'Open Settings',
    );
  }
  return null;
}

/// "8:00 am" today; "Tue 24 Nov, 9:01 am" on any other day — the viewer's
/// own clock (the web's `noticeTime`).
String notificationTime(DateTime at, DateTime now) {
  final DateTime local = at.toLocal();
  final DateTime today = now.toLocal();
  final String time = DateFormat('h:mm a').format(local).toLowerCase();
  final bool sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  if (sameDay) return time;
  return '${DateFormat('EEE d MMM').format(local)}, $time';
}

/// The outcome line after its green "Done" (the web's `outcomeLine`):
/// ": LinkedIn published it at 2:05 pm." today, "… on Tue 24 Nov, 9:01 am"
/// on another day, ": LinkedIn is connected again." for an account.
String noticeOutcomeRest(NoticeStatus status, DateTime now) {
  if (status.outcomeKind == 'published') {
    final DateTime? at = status.outcomeAt;
    final String when = at == null ? '' : notificationTime(at, now);
    final String said = when.isEmpty
        ? ''
        : when.contains(',')
        ? ' on $when'
        : ' at $when';
    return ': LinkedIn published it$said.';
  }
  return ': LinkedIn is connected again.';
}

/// "Posts · 8:00 am", "8:00 am" with no category, "… · read" once read.
String notificationMeta(String? category, String when, {bool read = false}) =>
    <String>[
      ?category,
      if (when.isNotEmpty) when,
      if (read) 'read',
    ].join(' · ');
