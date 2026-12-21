import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/push_registration.dart';
import 'push_setting_row.dart';

/// "Get instant alerts" — the web sheet's push opt-in
/// (NotificationPanel.tsx), a live extra after the board's list.
///
/// Shown only while push is off on this phone and can still be turned on:
/// never once it is on, never when the OS has refused (only the phone's
/// Settings can lift that — Settings → App says so), never on a build without
/// push, and not again this run after "Not now".
class PushAlertsCard extends ConsumerWidget {
  const PushAlertsCard({super.key});

  /// Whether the card would draw, for the page's spacing.
  static bool showsFor(PushSetting? setting, {required bool dismissed}) =>
      setting != null &&
      !dismissed &&
      (!setting.on || setting.busy) &&
      !setting.blocked &&
      !setting.unavailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PushSetting? setting = ref.watch(pushSettingControllerProvider).value;
    final bool dismissed = ref.watch(pushCardDismissedProvider);
    if (!showsFor(setting, dismissed: dismissed)) {
      return const SizedBox.shrink();
    }
    final bool busy = setting!.busy;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0x0FFFFFFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x1AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Get instant alerts',
            style: LandingType.body(16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Turn on notifications on this phone for post approvals, your '
            'lesson reminder and replies to your comments.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              PrimaryButton(
                label: busy ? 'Enabling…' : 'Enable',
                busy: busy,
                onPressed: busy ? null : () => unawaited(_enable(context, ref)),
              ),
              QuietButton(
                label: 'Not now',
                onPressed: busy
                    ? null
                    : () => ref
                          .read(pushCardDismissedProvider.notifier)
                          .dismiss(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _enable(BuildContext context, WidgetRef ref) async {
    final PushSetting after = await ref
        .read(pushSettingControllerProvider.notifier)
        .set(enabled: true);
    if (!context.mounted) return;
    showLandingToast(
      context,
      after.on
          ? 'Notifications are on for this phone.'
          : after.blocked
          ? kPushBlockedLine
          : 'Notifications could not be turned on. Try again.',
    );
  }
}
