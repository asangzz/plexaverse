import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/compose_context.dart';
import '../../domain/linkedin_account.dart';

/// Who the post goes out as — the web's `AccountRow` (a glass row: the
/// LinkedIn mark, "LinkedIn Account" or "Company Page", and the state of the
/// connection), with the app's "Publish as" choice under it when there is
/// more than one account.
class LinkedInConnectionPanel extends StatelessWidget {
  const LinkedInConnectionPanel({
    required this.state,
    required this.selectedAccountId,
    required this.onSelectAccount,
    this.onOpenSettings,
    super.key,
  });

  final ComposeContextState state;
  final String? selectedAccountId;
  final ValueChanged<String> onSelectAccount;

  /// Routes to Settings, where LinkedIn is connected. Null hides the link;
  /// the line still says where to go.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final bool isCompany = state.isCompanyBrand;
    final LinkedinAccount? active = state.activeAccount(selectedAccountId);
    final (Color, String, bool) signal = _signal(isCompany, active);
    final List<LinkedinAccount> choices = state.selectableAccounts;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const LandingIcon(
                  LandingIcons.linkedin,
                  size: 20,
                  color: LandingColors.ink62,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isCompany ? 'Company Page' : 'LinkedIn Account',
                        style: LandingType.body(
                          13,
                          weight: FontWeight.w600,
                          color: LandingColors.ink62,
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          if (signal.$3) ...<Widget>[
                            LandingIcon(
                              LandingIcons.check,
                              size: 16,
                              color: signal.$1,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              signal.$2,
                              style: LandingType.body(14, color: signal.$1),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!state.canPublish && onOpenSettings != null) ...<Widget>[
                  const SizedBox(width: 12),
                  GhostButton(
                    label: 'Connect LinkedIn',
                    onPressed: onOpenSettings,
                  ),
                ],
              ],
            ),
            if (choices.length > 1) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'Publish as',
                style: LandingType.body(
                  13,
                  weight: FontWeight.w600,
                  color: LandingColors.ink62,
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                container: true,
                label: 'Publish as',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final LinkedinAccount account in choices)
                      ChipToggle(
                        label: account.displayName,
                        pressed: account.id == active?.id,
                        showCheck: false,
                        onPressed: () => onSelectAccount(account.id),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The line's colour, words, and whether it carries the check.
  (Color, String, bool) _signal(bool isCompany, LinkedinAccount? active) {
    if (isCompany) {
      if (state.companyAccount == null) {
        return (
          LandingColors.xp,
          'Connect a Company LinkedIn account in Settings to publish',
          false,
        );
      }
      return (
        LandingColors.live,
        'Publishing to ${state.companyPageLabel}',
        true,
      );
    }
    if (active == null) {
      return (LandingColors.ink55, 'Not connected', false);
    }
    if (active.needsReconnect) {
      return (
        LandingColors.xp,
        'Reconnect ${active.displayName} — its access expired',
        false,
      );
    }
    return (LandingColors.live, 'Connected as ${active.displayName}', true);
  }
}
