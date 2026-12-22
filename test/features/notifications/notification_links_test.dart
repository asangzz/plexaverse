import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/notifications/presentation/notification_links.dart';

/// Every link the server writes on a notice (notification-templates.ts and
/// the services beside it) resolves to an app screen, a web page, or
/// nothing — never a push the router cannot match.
void main() {
  NoticeTarget r(String? link) => resolveNotificationLink(link);

  test('the levels open the app’s own screens through the router’s alias', () {
    expect(r('/levels'), const NoticeInApp('/contest'));
    expect(r('/levels/lesson'), const NoticeInApp('/contest/lesson'));
    expect(
      r('/levels/lesson?part=2'),
      const NoticeInApp('/contest/lesson?part=2'),
    );
    expect(r('/contest/comment'), const NoticeInApp('/contest/comment'));
    // The guides are an app screen now (21 Dec 2026).
    expect(r('/levels/guides'), const NoticeInApp('/contest/guides'));
    // A levels page the app does not have: the levels page itself.
    expect(r('/levels/no-such-page'), const NoticeInApp('/contest'));
  });

  test(
    'a removal notice opens the app’s appeals; the rules open on the web',
    () {
      // The revoke and the appeal-decision notices link /levels/appeals: the
      // removed claim, read-only with its reason, the XP taken and the appeal.
      expect(r('/levels/appeals'), const NoticeInApp('/contest/appeals'));
      expect(r('/contest/appeals'), const NoticeInApp('/contest/appeals'));
      expect(
        r('/levels/rules'),
        const NoticeOnWeb('https://www.plexaverse.com/levels/rules'),
      );
    },
  );

  test('money notices open Plan & billing on the card they are about', () {
    NoticeTarget m(String title, [String link = '/settings']) =>
        resolveNotificationLink(link, title: title);
    expect(
      m('UPI AutoPay: ₹399 on 9 Dec'),
      const NoticeInApp('/settings/billing?section=debit'),
    );
    expect(
      m('UPI AutoPay is paused'),
      const NoticeInApp('/settings/billing?section=debit'),
    );
    expect(
      m('Refund on its way'),
      const NoticeInApp('/settings/billing?section=debit'),
    );
    expect(
      m('Invoice PX/2627/000001'),
      const NoticeInApp('/settings/billing?section=invoices'),
    );
    expect(
      m('Credit note PXC/2627/000002'),
      const NoticeInApp('/settings/billing?section=invoices'),
    );
    expect(
      m('You earned a free month'),
      const NoticeInApp('/settings/billing?section=allowances'),
    );
    // A section in the link wins; old #billing opens the page at its top.
    expect(
      m('Anything', '/settings#gst'),
      const NoticeInApp('/settings/billing?section=gst'),
    );
    expect(
      m('Anything', '/settings#billing'),
      const NoticeInApp('/settings/billing'),
    );
    expect(
      m('Anything', '/settings/billing#invoices'),
      const NoticeInApp('/settings/billing?section=invoices'),
    );
    // Not money: Settings itself.
    expect(
      m("We couldn't learn your writing style"),
      const NoticeInApp('/settings'),
    );
    expect(
      m('Auto-post paused — you missed approving the last 3 posts'),
      const NoticeInApp('/settings'),
    );
  });

  test('Discover opens in the app', () {
    expect(r('/discover'), const NoticeInApp('/discover'));
    expect(r('/discover/activity'), const NoticeInApp('/discover/activity'));
    expect(r('/discover/people'), const NoticeInApp('/discover/people'));
    expect(r('/discover/settings'), const NoticeInApp('/discover/settings'));
    expect(r('/discover/member/k1'), const NoticeInApp('/discover/member/k1'));
    expect(r('/discover/somewhere/else'), const NoticeInApp('/discover'));
  });

  test('a public page and its articles open in the app', () {
    expect(r('/asha-rao'), const NoticeInApp('/u/asha-rao'));
    expect(
      r('https://www.plexaverse.com/asha-rao'),
      const NoticeInApp('/u/asha-rao'),
    );
    expect(
      r('/asha-rao/newsletter/a1'),
      const NoticeInApp('/u/asha-rao/newsletter/a1'),
    );
  });

  test('app screens under the same address open in the app', () {
    for (final String path in <String>[
      '/planner',
      '/pricing',
      '/accounts',
      '/schedules',
      '/calendar',
      '/persona',
      '/settings',
      '/title-creator',
      '/journey-complete',
      '/company-analytics',
      '/roadmap/about-odyssey',
      '/roadmap/headline-hook',
      '/roadmap/banner-blueprint',
      '/posts/abc123',
    ]) {
      expect(r(path), NoticeInApp(path), reason: path);
    }
    expect(
      r('/comments?context=golden_hour&postId=p1'),
      const NoticeInApp('/comments?context=golden_hour&postId=p1'),
    );
  });

  test('Settings links open its screens, billing at the named card', () {
    expect(r('/settings#billing'), const NoticeInApp('/settings/billing'));
    expect(
      r('/settings/billing#debit'),
      const NoticeInApp('/settings/billing?section=debit'),
    );
    expect(
      r('https://www.plexaverse.com/settings/billing#invoices'),
      const NoticeInApp('/settings/billing?section=invoices'),
    );
    expect(
      r('/settings/billing#allowances'),
      const NoticeInApp('/settings/billing?section=allowances'),
    );
    expect(
      r('/settings#gst'),
      const NoticeInApp('/settings/billing?section=gst'),
    );
    expect(
      r('/settings/billing#nothing'),
      const NoticeInApp('/settings/billing'),
    );
    // Profile & voice, Posting and App open at the named section, as the
    // web's `#voice`, `#auto-post` and `#timezone` scroll to it.
    expect(
      r('/settings/profile#voice'),
      const NoticeInApp('/settings/profile?section=voice'),
    );
    expect(
      r('/settings/posting#auto-post'),
      const NoticeInApp('/settings/posting?section=auto-post'),
    );
    expect(
      r('/settings/app#timezone'),
      const NoticeInApp('/settings/app?section=timezone'),
    );
    expect(r('/settings/app'), const NoticeInApp('/settings/app'));
    expect(
      r('/settings#export'),
      const NoticeInApp('/settings/privacy?section=export'),
    );
    expect(
      r('/settings/privacy#delete-account'),
      const NoticeInApp('/settings/privacy?section=delete-account'),
    );
    expect(r('/settings/unknown'), const NoticeInApp('/settings'));
  });

  test('a section anchor is dropped; old names land on today’s screens', () {
    expect(r('/posts#top'), const NoticeInApp('/posts'));
    expect(r('/dashboard'), const NoticeInApp('/contest'));
    expect(r('/schedule'), const NoticeInApp('/schedules'));
    expect(r('/odyssey'), const NoticeInApp('/roadmap'));
  });

  test('our own full URL is read for its path; another host is not opened', () {
    expect(
      r('https://www.plexaverse.com/levels/lesson'),
      const NoticeInApp('/contest/lesson'),
    );
    expect(r('https://example.com/planner'), const NoticeNowhere());
  });

  test('no link, or one the app cannot place, goes nowhere', () {
    expect(r(null), const NoticeNowhere());
    expect(r('   '), const NoticeNowhere());
    expect(r('/'), const NoticeNowhere());
    expect(r('/admin/contest'), const NoticeNowhere());
    expect(r('/some/deep/page'), const NoticeNowhere());
  });
}
