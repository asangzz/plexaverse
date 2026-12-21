import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/onboarding_repository.dart';
import 'onboarding_chrome.dart';
import 'onboarding_glyphs.dart';

/// The voice step — the web's `ToneInput`, stacked, as LandingOnbVoice
/// draws it: a night panel with the mono "Your sentences" over the box, the
/// examples AFTER it as a way to start, then the white "Save and continue".
///
/// Tapping an example **fills the box with its sample**: a starting draft
/// the user edits, not a mode they select — so the example whose sample is
/// in the box shows as picked, and editing a word unpicks it.
///
/// **The draft is owned by the caller.** The panel is swapped for the typing
/// hint whenever Plexa replies, which throws away local state — and the way a
/// too-short sample is rejected IS a bot line. The controller holds it.
///
/// There is still no SKIP: this is the last place the user's own voice can
/// be captured.
class TonePanel extends StatefulWidget {
  const TonePanel({
    required this.value,
    required this.onChanged,
    required this.onSubmit,
    this.onUseScreenshot,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;

  /// The web's quiet "Upload screenshots instead", under the button.
  final VoidCallback? onUseScreenshot;

  @override
  State<TonePanel> createState() => _TonePanelState();
}

class _TonePanelState extends State<TonePanel> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  /// The web's send gate. The REAL floor is 20 characters and lives in the
  /// controller, which rejects a short sample with a bot line rather than a
  /// dead button — five is only enough to stop an empty submit.
  static const int _minToSend = 5;

  @override
  void didUpdateWidget(TonePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The caller owns the text, so an external change (an example tap, or
    // the clear-on-success) has to reach the field.
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSend => _controller.text.trim().length >= _minToSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        OnboardingPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
          gap: 10,
          children: <Widget>[
            ExcludeSemantics(
              child: Text(
                'Your sentences',
                style: LandingType.mono(
                  14,
                  lineHeight: 20,
                  color: LandingColors.ink62,
                ),
              ),
            ),
            LandingField(
              label: 'Your sentences',
              hideLabel: true,
              controller: _controller,
              multiline: true,
              minLines: 4,
              maxLines: 8,
              placeholder:
                  'For example: what you worked on this week, and why it '
                  'mattered.',
              textCapitalization: TextCapitalization.sentences,
              onChanged: (String v) {
                widget.onChanged(v);
                setState(() {});
              },
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Not sure what to write? Start from an example, then make it '
                'yours:',
                style: LandingType.body(
                  13,
                  height: 1.5,
                  color: LandingColors.ink62,
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final TonePreset preset in TonePreset.values)
                  _ExamplePill(
                    title: preset.title,
                    picked: widget.value == preset.sample,
                    onTap: () => widget.onChanged(preset.sample),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: 'Save and continue',
          onPressed: _canSend ? () => widget.onSubmit(_controller.text) : null,
        ),
        if (widget.onUseScreenshot != null) ...<Widget>[
          const SizedBox(height: 12),
          Center(
            child: QuietButton(
              label: 'Upload screenshots instead',
              icon: OnboardingGlyphs.image,
              onPressed: widget.onUseScreenshot,
            ),
          ),
        ],
      ],
    );
  }
}

/// An example: a 44px glass pill with its words; picked, the lavender line
/// and tint and a check.
class _ExamplePill extends StatelessWidget {
  const _ExamplePill({
    required this.title,
    required this.picked,
    required this.onTap,
  });

  final String title;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
      selected: picked,
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: picked
              ? const Color(0x24B8B0FF)
              : pressed
              ? LandingColors.ghostHover
              : LandingColors.glass,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: picked ? LandingColors.lavender : LandingColors.glassLine,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              style: LandingType.body(
                14,
                weight: FontWeight.w600,
                color: LandingColors.ink88,
              ),
            ),
            if (picked) ...<Widget>[
              const SizedBox(width: 8),
              const LandingIcon(
                LandingIcons.check,
                size: 14,
                color: LandingColors.lavender,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
