import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/ui/landing/landing_kit.dart';
import '../application/notification_controllers.dart';
import 'widgets/notification_card.dart';

// ── Public helper ────────────────────────────────────────────────────────

/// Opens the end drawer that hosts [NotificationDrawer]. Call from a bell
/// button inside a `Scaffold` that declares `endDrawer: const NotificationDrawer()`.
void openNotificationDrawer(BuildContext context) {
  HapticFeedback.selectionClick();
  Scaffold.of(context).openEndDrawer();
}

// ── Drawer ─────────────────────────────────────────────────────────────────

/// The notification inbox drawer (Plexaverse product feature — RULINGS #15),
/// on the Landing kit: a black panel with the same rows as the full
/// notifications page (`NotificationsPage`).
///
/// Reads the persisted Drift inbox via [notificationInboxProvider]; mark read
/// / mark all read go through [NotificationReads] (they belong to the
/// account, so they reach the server as well as the cache); clear all and
/// swipe to delete write straight through the [NotificationDao].
class NotificationDrawer extends ConsumerWidget {
  const NotificationDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<NotificationsTableData>> inbox = ref.watch(
      notificationInboxProvider,
    );
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // Watched so the read controller outlives a mark-read on its way to the
    // server.
    ref.watch(notificationReadsProvider);
    final NotificationReads reads = ref.read(
      notificationReadsProvider.notifier,
    );
    final List<NotificationsTableData> items =
        inbox.value ?? const <NotificationsTableData>[];
    final bool anyNew = items.any((NotificationsTableData n) => !n.isRead);
    final DateTime now = clock.now();

    return Drawer(
      width: screenWidth * 0.8,
      backgroundColor: LandingColors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(LandingSize.panelRadius),
        ),
        side: BorderSide(color: LandingColors.hairline),
      ),
      child: DefaultTextStyle(
        style: LandingType.body(15, color: LandingColors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _DrawerHeader(
              anyNew: anyNew,
              onMarkAll: reads.markAllRead,
              onClearAll: () async {
                final bool ok = await showLandingConfirm(
                  context,
                  title: 'Clear all notifications?',
                  confirmLabel: 'Clear all',
                );
                if (ok) {
                  await ref
                      .read(appDatabaseProvider)
                      .notificationDao
                      .clearAll();
                }
              },
              onSimulate: kDebugMode
                  ? () => ref
                        .read(notificationIngestorProvider.notifier)
                        .simulate()
                  : null,
            ),
            Expanded(
              child: inbox.when(
                loading: () => const SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: NotificationsLoading(),
                ),
                error: (_, _) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: NotificationsLoadError(
                    onRetry: () => ref.invalidate(notificationInboxProvider),
                  ),
                ),
                data: (List<NotificationsTableData> rows) => rows.isEmpty
                    ? const SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
                        child: NotificationsEmptyUpdates(),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, int i) {
                          final NotificationsTableData n = rows[i];
                          return NotificationCard(
                            key: ValueKey<int>(n.id),
                            notification: n,
                            now: now,
                            isNew: !n.isRead,
                            lead: i == 0,
                            // The drawer marks a notice read; it opens nothing.
                            onTap: () {
                              if (!n.isRead) reads.markRead(n);
                            },
                            onDelete: () => ref
                                .read(appDatabaseProvider)
                                .notificationDao
                                .deleteNotification(n.id),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ───────────────────────────────────────────────────────────────

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.anyNew,
    required this.onMarkAll,
    required this.onClearAll,
    this.onSimulate,
  });

  final bool anyNew;
  final VoidCallback onMarkAll;
  final VoidCallback onClearAll;

  /// Debug-only simulate action (null in release).
  final VoidCallback? onSimulate;

  @override
  Widget build(BuildContext context) {
    final double topPad = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, topPad + 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Notifications',
                    style: LandingType.display(
                      26,
                      weight: FontWeight.w800,
                      em: -0.04,
                      height: 1.08,
                    ),
                  ),
                ),
              ),
              LandingIconButton(
                glyph: LandingIcons.close,
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              QuietButton(
                label: 'Mark all read',
                onPressed: anyNew
                    ? () {
                        HapticFeedback.selectionClick();
                        onMarkAll();
                      }
                    : null,
              ),
              QuietButton(
                label: 'Clear all',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onClearAll();
                },
              ),
              if (onSimulate != null)
                QuietButton(label: 'Simulate', onPressed: onSimulate),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Bell icon with badge ────────────────────────────────────────────────────

/// Drop-in bell for any header. Watches [unreadNotificationCountProvider]
/// and draws the kit's badge; taps open the end drawer.
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int count = ref
        .watch(unreadNotificationCountProvider)
        .maybeWhen(data: (int c) => c, orElse: () => 0);
    return LandingIconButton(
      glyph: LandingIcons.bell,
      label: count > 0 ? 'Notifications, $count new' : 'Notifications',
      badge: count > 0,
      onPressed: () => openNotificationDrawer(context),
    );
  }
}
