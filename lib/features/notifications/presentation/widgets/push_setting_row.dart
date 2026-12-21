import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../settings/presentation/widgets/settings_page_kit.dart';
import '../../application/push_registration.dart';

/// The web's `PUSH_LINE` (components/settings/screens/AppSettings.tsx).
const String kPushLine =
    'Post approvals, your lesson reminder and replies to your comments.';

/// What a refused OS permission means on a phone.
const String kPushBlockedLine =
    'Blocked on this phone. Allow notifications for Plexaverse in your '
    'phone’s Settings, then come back.';

/// Settings → App → On this phone → Notifications (the web's `PushRow`).
///
/// Per phone, like the web's per browser: switching on asks the OS (its
/// prompt the first time) and registers this install; off forgets it.
/// A refused permission shows "Blocked" — only the phone's Settings can lift
/// it — and a build without push shows "Unavailable".
class PushSettingRow extends ConsumerWidget {
  const PushSettingRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PushSetting? setting = ref.watch(pushSettingControllerProvider).value;
    if (setting != null && (setting.blocked || setting.unavailable)) {
      return SettingsActionRow(
        title: 'Notifications',
        subtitle: setting.blocked
            ? kPushBlockedLine
            : 'This version of the app can’t show notifications.',
        action: Text(
          setting.blocked ? 'Blocked' : 'Unavailable',
          style: LandingType.body(
            14,
            weight: FontWeight.w600,
            color: LandingColors.ink62,
          ),
        ),
      );
    }
    final bool on = setting?.on ?? false;
    final bool busy = setting?.busy ?? false;
    return SettingsSwitchRow(
      title: 'Notifications',
      subtitle: busy
          ? (on ? 'Turning off…' : 'Turning on…')
          : '$kPushLine On this phone.',
      value: on,
      onChanged: setting == null || busy
          ? null
          : (bool next) => unawaited(_set(context, ref, enabled: next)),
    );
  }

  static Future<void> _set(
    BuildContext context,
    WidgetRef ref, {
    required bool enabled,
  }) async {
    final PushSetting after = await ref
        .read(pushSettingControllerProvider.notifier)
        .set(enabled: enabled);
    if (!context.mounted || !enabled || after.on) return;
    showLandingToast(
      context,
      after.blocked
          ? kPushBlockedLine
          : 'Notifications could not be turned on. Try again.',
    );
  }
}
