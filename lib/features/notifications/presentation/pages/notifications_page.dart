import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/storage/app_database.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/notification_controllers.dart';
import '../../application/push_registration.dart';
import '../../domain/notification_models.dart' show NoticeStatus;
import '../../../../core/ui/widgets/open_link.dart';
import '../notification_links.dart';
import '../open_notice_route.dart';
import '../notification_visuals.dart';
import '../widgets/notification_card.dart';
import '../widgets/push_alerts_card.dart';

/// Read notices stay under Updates for this long (the web's
/// UPDATES_READ_DAYS).
const Duration _updatesReadWindow = Duration(days: 7);

enum _NoticeTab { updates, activity }

/// **Notifications** — the boards LandingNotifications, LandingNotifEmpty and
/// LandingNotifStates1–3, and the web's notifications sheet
/// (components/notifications/NotificationPanel.tsx), as a full page.
///
/// Reads the same inbox as the shell's drawer ([notificationInboxProvider]:
/// the server synced into the Drift cache) and keeps every one of the
/// drawer's actions — mark one read, mark all read, swipe to delete, clear
/// all, the debug "simulate" — and adds what the web does: tapping a notice
/// opens where it points, and a notice that needs doing carries its button.
///
/// Updates holds everything unread and the read notices of the last week;
/// Activity holds everything read.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  _NoticeTab _tab = _NoticeTab.updates;
  bool _markingAll = false;
  bool _clearing = false;

  /// Rows swiped away, hidden at once while the delete reaches the cache (a
  /// dismissed row must leave the tree on the same frame).
  final Set<int> _removed = <int>{};

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ZaveRoutes.contest);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(notificationSyncProvider);
    try {
      await ref.read(notificationSyncProvider.future);
    } on Object {
      // The sync swallows its own failures; the cached page stands.
    }
  }

  void _retry() => ref.invalidate(notificationInboxProvider);

  Future<void> _markAll() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await ref.read(notificationReadsProvider.notifier).markAllRead();
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _markRead(NotificationsTableData n) {
    if (n.isRead) return;
    unawaited(ref.read(notificationReadsProvider.notifier).markRead(n));
  }

  /// Read it, then go where it points — the web's `openNotification`. The
  /// server writes the web's links, so each is resolved first: an app screen
  /// is pushed, a page only the web has opens there, and a link the app does
  /// not know only marks the notice read (never "Page not found").
  void _open(NotificationsTableData n) {
    _markRead(n);
    switch (resolveNotificationLink(n.payload, title: n.title)) {
      case NoticeInApp(:final String route):
        openNoticeRoute(GoRouter.of(context), route);
      case NoticeOnWeb(:final String url):
        unawaited(openLinkAndReport(context, ref, url));
      case NoticeNowhere():
        break;
    }
  }

  Future<void> _delete(NotificationsTableData n) async {
    setState(() => _removed.add(n.id));
    await ref
        .read(appDatabaseProvider)
        .notificationDao
        .deleteNotification(n.id);
    if (mounted) showLandingToast(context, 'Notification deleted.');
  }

  Future<void> _clearAll() async {
    final bool ok = await showLandingConfirm(
      context,
      title: 'Clear all notifications?',
      confirmLabel: 'Clear all',
    );
    if (!ok || !mounted) return;
    setState(() => _clearing = true);
    try {
      await ref.read(appDatabaseProvider).notificationDao.clearAll();
      if (mounted) showLandingToast(context, 'Notifications cleared.');
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the read controller alive while a mark-read is on its way to the
    // server.
    ref.watch(notificationReadsProvider);
    final AsyncValue<List<NotificationsTableData>> inbox = ref.watch(
      notificationInboxProvider,
    );
    final DateTime now = clock.now();
    final Map<String, NoticeStatus> statuses = ref.watch(
      noticeStatusesProvider,
    );
    NoticeStatus? statusOf(NotificationsTableData n) =>
        n.remoteId == null ? null : statuses[n.remoteId];
    bool passed(NotificationsTableData n) => statusOf(n)?.timePassed ?? false;
    final List<NotificationsTableData> all =
        (inbox.value ?? const <NotificationsTableData>[])
            .where((NotificationsTableData n) => !_removed.contains(n.id))
            .toList(growable: false);
    // A notice whose time has passed is never "new" (the web's rule): the
    // count leaves it out and it files under Activity.
    final int newCount = all
        .where((NotificationsTableData n) => !n.isRead && !passed(n))
        .length;
    final bool loading = !inbox.hasValue && !inbox.hasError;
    final bool failed = !inbox.hasValue && inbox.hasError;

    final DateTime recentFrom = now.subtract(_updatesReadWindow);
    final List<NotificationsTableData> updates = all
        .where(
          (NotificationsTableData n) =>
              !passed(n) && (!n.isRead || !n.receivedAt.isBefore(recentFrom)),
        )
        .toList(growable: false);
    final List<NotificationsTableData> activity = all
        .where((NotificationsTableData n) => n.isRead || passed(n))
        .toList(growable: false);
    final List<NotificationsTableData> shown = _tab == _NoticeTab.updates
        ? updates
        : activity;

    return LandingScaffold(
      bottomSafe: true,
      header: LandingBackHeader(
        onBack: _back,
        trailing: _MarkAllRead(
          enabled: newCount > 0 && !_markingAll && !loading,
          busy: _markingAll,
          onTap: _markAll,
        ),
      ),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          children: <Widget>[
            const _Title(),
            const SizedBox(height: 14),
            if (loading)
              const NotificationsLoading()
            else if (failed)
              NotificationsLoadError(onRetry: _retry)
            else ...<Widget>[
              LandingPillTabs<_NoticeTab>(
                label: 'Notifications',
                selected: _tab,
                onSelect: (_NoticeTab t) => setState(() => _tab = t),
                tabs: <LandingTab<_NoticeTab>>[
                  LandingTab<_NoticeTab>(
                    _NoticeTab.updates,
                    newCount > 0 ? 'Updates · $newCount new' : 'Updates',
                  ),
                  const LandingTab<_NoticeTab>(_NoticeTab.activity, 'Activity'),
                ],
              ),
              const SizedBox(height: 14),
              if (shown.isEmpty)
                _tab == _NoticeTab.updates
                    ? NotificationsEmptyUpdates(
                        onSettings: () => context.push(ZaveRoutes.settings),
                      )
                    : const NotificationsEmptyActivity()
              else
                for (int i = 0; i < shown.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 10),
                  _row(
                    shown[i],
                    index: i,
                    now: now,
                    status: statusOf(shown[i]),
                  ),
                ],
              // Live extras, after the board's list: the web's push opt-in
              // (only while push is off and can be turned on), clearing the
              // inbox, and the debug "simulate" the drawer always had.
              if (PushAlertsCard.showsFor(
                ref.watch(pushSettingControllerProvider).value,
                dismissed: ref.watch(pushCardDismissedProvider),
              )) ...<Widget>[
                const SizedBox(height: 18),
                const PushAlertsCard(),
              ],
              if (all.isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                Center(
                  child: QuietButton(
                    label: 'Clear all',
                    busy: _clearing,
                    onPressed: _clearing ? null : _clearAll,
                  ),
                ),
              ],
              if (kDebugMode) ...<Widget>[
                const SizedBox(height: 6),
                Center(
                  child: QuietButton(
                    label: 'Simulate a notification',
                    onPressed: () => ref
                        .read(notificationIngestorProvider.notifier)
                        .simulate(),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(
    NotificationsTableData n, {
    required int index,
    required DateTime now,
    NoticeStatus? status,
  }) {
    final bool updates = _tab == _NoticeTab.updates;
    final bool timePassed = status?.timePassed ?? false;
    final bool isNew = updates && !n.isRead && !timePassed;
    final String? outcome = status != null && status.done
        ? noticeOutcomeRest(status, now)
        : null;
    final bool hasAction =
        outcome == null &&
        notificationAction(
              route: n.payload,
              type: n.type,
              title: n.title,
              timePassed: timePassed,
            ) !=
            null;
    return NotificationCard(
      key: ValueKey<int>(n.id),
      notification: n,
      now: now,
      isNew: isNew,
      lead: updates && index == 0,
      showRead: updates && n.isRead,
      // A notice with a button opens through the button; the card then only
      // marks it read (one control per notice, as on the web).
      onTap: hasAction ? () => _markRead(n) : () => _open(n),
      onAction: () => _open(n),
      onDelete: () => _delete(n),
      // "Time passed" only on a notice that asked for something and was
      // not done (the web's `showsTimePassed`).
      timePassed: timePassed && hasAction,
      outcome: outcome,
    );
  }
}

/// The board's title: Manrope 36 / 1.02 / 800 / -0.045em. The kit's
/// `LandingPageTitle` sets its heading in Urbanist, so the page sets its own.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Notifications',
      style: LandingType.display(
        36,
        weight: FontWeight.w800,
        em: -0.045,
        height: 1.02,
      ),
    ),
  );
}

/// "Mark all read" at the header's right: 15 / 600 white/88 at a 44px hit,
/// always drawn, quiet (white/55) when nothing is new.
class _MarkAllRead extends StatelessWidget {
  const _MarkAllRead({
    required this.enabled,
    required this.busy,
    required this.onTap,
  });

  final bool enabled;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    enabled: enabled,
    semanticLabel: 'Mark all read',
    builder: (BuildContext context, bool pressed) => ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LandingSize.hit,
        minWidth: LandingSize.hit,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Center(
          widthFactor: 1,
          child: ExcludeSemantics(
            child: Text(
              busy ? 'Marking…' : 'Mark all read',
              style: LandingType.body(
                15,
                weight: FontWeight.w600,
                color: !enabled && !busy
                    ? LandingColors.ink55
                    : pressed
                    ? LandingColors.white
                    : LandingColors.ink88,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
