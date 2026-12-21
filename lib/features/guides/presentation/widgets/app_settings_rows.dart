import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../settings/presentation/widgets/settings_page_kit.dart';
import '../../../settings/presentation/widgets/settings_section.dart';
import '../../application/app_settings_controllers.dart';

/// Settings → App → On this phone → Vibration (the web's `HapticsSetting`).
class VibrationSettingRow extends ConsumerWidget {
  const VibrationSettingRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool on = ref.watch(hapticsSettingProvider).value ?? true;
    return SettingsSwitchRow(
      title: 'Vibration',
      subtitle:
          'A short tap on main buttons and tabs, and when Plexa replies. On '
          'this phone only.',
      value: on,
      onChanged: (bool next) =>
          ref.read(hapticsSettingProvider.notifier).set(enabled: next),
    );
  }
}

/// Settings → App → More → Product guides: Replay clears the account's
/// record of page tours, so each plays again as its page opens.
class ProductGuidesSection extends ConsumerWidget {
  const ProductGuidesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool busy = ref.watch(replayGuidesProvider);
    return SettingsSection(
      title: 'More',
      child: SettingsActionRow(
        title: 'Product guides',
        subtitle: 'See the short walkthroughs again, as you open each page.',
        action: GhostButton(
          label: 'Replay',
          busy: busy,
          onPressed: busy
              ? null
              : () async {
                  final bool done = await ref
                      .read(replayGuidesProvider.notifier)
                      .replay();
                  if (!context.mounted) return;
                  showSettingsMessage(
                    context,
                    done
                        ? 'Guides reset. They’ll show again as you open each '
                              'page.'
                        : 'Could not reset the guides. Try again.',
                  );
                },
        ),
      ),
    );
  }
}
