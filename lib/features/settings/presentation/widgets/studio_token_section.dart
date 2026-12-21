import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/account_extras_controller.dart';
import 'settings_section.dart';

/// Settings → More → Studio API token: the token the Plexa Studio Figma
/// plugin signs in with — the web's StudioTokenSettings. Shown only when
/// asked for, hidden until then, and replaced (the old one stops working) by
/// "Make a new token".
class StudioTokenSection extends ConsumerStatefulWidget {
  const StudioTokenSection({super.key});

  @override
  ConsumerState<StudioTokenSection> createState() => _StudioTokenSectionState();
}

class _StudioTokenSectionState extends ConsumerState<StudioTokenSection> {
  bool _visible = false;

  Future<void> _copy(String token) async {
    await Clipboard.setData(ClipboardData(text: token));
    if (mounted) showLandingToast(context, 'Copied');
  }

  Future<void> _renew() async {
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .newStudioToken();
    if (mounted && r.message != null) showLandingToast(context, r.message!);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<String?> token = ref.watch(studioTokenControllerProvider);
    final bool renewing = ref.watch(
      accountExtrasWriteProvider.select(
        (Set<String> open) => open.contains(AccountExtrasKey.token),
      ),
    );
    final String? value = token.value;
    return SettingsSection(
      title: 'Studio API token',
      lead:
          'Paste it into the Plexa Studio Figma plugin. Keep it to yourself: '
          'anyone with it can use Studio as you.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (value == null) ...<Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: token.isLoading ? 'Getting it…' : 'Show my token',
                size: LandingButtonSize.lg,
                busy: token.isLoading,
                onPressed: token.isLoading
                    ? null
                    : () => ref
                          .read(studioTokenControllerProvider.notifier)
                          .reveal(),
              ),
            ),
            if (token.hasError) ...<Widget>[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: SettingsNote(
                  token.error.toString(),
                  color: LandingColors.error,
                ),
              ),
            ],
          ] else ...<Widget>[
            Text(
              'Your token',
              style: LandingType.body(
                14,
                weight: FontWeight.w700,
                lineHeight: 18,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: LandingColors.glass,
                border: Border.all(color: LandingColors.glassLine),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SelectableText(
                      _visible ? value : '•' * 24,
                      style: LandingType.mono(14),
                    ),
                  ),
                  LandingIconButton(
                    glyph: LandingIcons.eye,
                    label: _visible ? 'Hide token' : 'Show token',
                    onPressed: () => setState(() => _visible = !_visible),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                PrimaryButton(label: 'Copy', onPressed: () => _copy(value)),
                GhostButton(
                  label: 'Make a new token',
                  busy: renewing,
                  onPressed: renewing ? null : _renew,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
