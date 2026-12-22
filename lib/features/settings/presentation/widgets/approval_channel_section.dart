import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/settings_controllers.dart';
import '../../application/settings_write_controller.dart';
import '../../domain/settings_entities.dart';
import 'settings_section.dart';

/// **Approvals** — where the daily post goes for your sign-off (the Posting
/// board's "Send approvals to").
///
/// The board draws a segmented pill; a tap on a segment IS the choice, so it
/// saves on tap rather than parking the decision behind a second button.
///
/// WhatsApp DOES deliver now — a number is connected under Connected
/// Accounts and the Saturday planner notice goes to it. What this section no
/// longer does is ask for that number: "which way do you want to be told" and
/// "prove this phone is yours" are two different questions, and the web split
/// them for that reason. Choosing WhatsApp here with no number connected says
/// so in one amber line and points at the list above, rather than looking
/// like it worked.
class ApprovalChannelSection extends ConsumerWidget {
  const ApprovalChannelSection({required this.preferences, super.key});

  final UserPreferences preferences;

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    String channel,
  ) async {
    final SettingsWriteController writes = ref.read(
      settingsWriteControllerProvider.notifier,
    );
    // Same second belt the original carried: a chip tap IS the save, so a
    // double tap must not become two writes.
    if (writes.isBusy(SettingsWrite.approvalChannel)) return;
    if (channel == _shown(preferences.approvalChannel)) return;
    final String? failure = await writes.saveApprovalChannel(channel);
    if (!context.mounted) return;
    showSettingsMessage(
      context,
      failure ??
          'Saved — approvals go to '
              '${channel == 'whatsapp' ? 'WhatsApp' : 'Slack'}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String current = _shown(preferences.approvalChannel);
    final bool saving = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.approvalChannel),
      ),
    );

    return SettingsSection(
      title: 'Approvals',
      lead: 'Where Plexa asks you to approve a post before it goes out.',
      boxed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ChannelPicker(
            current: current,
            onSelect: saving ? null : (String c) => _select(context, ref, c),
          ),
          // The web's line, when the chosen channel has nothing connected
          // to it: nothing would arrive.
          if (_notConnected(ref, current)) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              'No ${current == 'whatsapp' ? 'WhatsApp number' : 'Slack workspace'} '
              'is connected yet, so nothing will arrive. Connect one under '
              'Connected accounts.',
              style: LandingType.body(
                14,
                height: 1.5,
                color: const Color(0xFFFFD166),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The web offers WhatsApp and Slack only; any other stored channel (an old
/// `email`) reads as Slack, as the web's ApprovalsSection reads it.
String _shown(String channel) => channel == 'whatsapp' ? 'whatsapp' : 'slack';

/// Whether the chosen channel has nothing connected — known only once its
/// connection has been read; an unread or failed read says nothing.
bool _notConnected(WidgetRef ref, String channel) {
  if (channel == 'whatsapp') {
    return switch (ref.watch(whatsAppControllerProvider)) {
      AsyncData<WhatsAppConnection>(:final WhatsAppConnection value) =>
        !value.isLive,
      _ => false,
    };
  }
  return switch (ref.watch(slackControllerProvider)) {
    AsyncData<SlackConnection>(:final SlackConnection value) =>
      !value.isConnected,
    _ => false,
  };
}

/// The board's "Send approvals to" control — one glass pill, the chosen
/// option in white.
class _ChannelPicker extends StatelessWidget {
  const _ChannelPicker({required this.current, required this.onSelect});

  final String current;
  final ValueChanged<String>? onSelect;

  static const List<(String, String)> _options = <(String, String)>[
    ('whatsapp', 'WhatsApp'),
    ('slack', 'Slack'),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Send approvals to',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < _options.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: LandingPressable(
                  selected: current == _options[i].$1,
                  semanticLabel: _options[i].$2,
                  onTap: onSelect == null
                      ? null
                      : () => onSelect!(_options[i].$1),
                  builder: (BuildContext context, bool pressed) {
                    final bool on = current == _options[i].$1;
                    return ExcludeSemantics(
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on
                              ? LandingColors.white
                              : (pressed ? LandingColors.ghostHover : null),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _options[i].$2,
                          style: LandingType.body(
                            15,
                            weight: FontWeight.w700,
                            lineHeight: 20,
                            color: on
                                ? LandingColors.black
                                : LandingColors.ink88,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
