import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_controllers.dart';
import '../widgets/connections_section.dart';
import '../widgets/settings_page_kit.dart';
import '../widgets/settings_section.dart';

/// **Accounts** — the web's `/accounts`.
///
/// The same connections as Settings → Posting, in the same Landing rows: the
/// web's `/accounts` is a strict subset (only `linkedinAccounts[0]`, no
/// company-page linking, no Google Calendar), so this route renders the
/// superset rather than a second, smaller design. The route is kept because
/// it is a deep link (`/accounts`) that must resolve on both platforms.
class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<UserPreferences> preferences = ref.watch(
      preferencesControllerProvider,
    );

    return SettingsSubPage(
      title: 'Accounts',
      eyebrow: 'Connected accounts',
      backLabel: 'Back',
      onRefresh: () async {
        ref
          ..invalidate(linkedinAccountsControllerProvider)
          ..invalidate(slackControllerProvider)
          ..invalidate(calendarControllerProvider);
        await ref.read(linkedinAccountsControllerProvider.future);
      },
      children: <Widget>[
        // The brand type only decides which LinkedIn rows show. While it is
        // still loading it is passed as null, which is the web's own "show
        // both, badged" state — not a guess.
        ConnectionsSection(brandType: preferences.value?.brandType),
        const SettingsCard(
          child: SettingsNote(
            'Linked the wrong account? Disconnect it in the web app, then '
            'connect again here. If LinkedIn signs you in automatically, '
            'sign out of LinkedIn first so you can choose a different '
            'account.',
          ),
        ),
      ],
    );
  }
}
