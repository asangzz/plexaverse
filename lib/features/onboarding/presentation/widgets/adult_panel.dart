import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'onboarding_chrome.dart';

/// The web's ADULT_DECLARATION_LABEL (lib/adult.ts).
const String kAdultDeclarationLabel = 'I am 18 or older.';

/// Onboarding's 18+ step (LandingOnbAdult; the web's AdultStep): the box
/// alone, Continue full width under it — disabled, with the reason in words,
/// until the box is ticked. No skip; "I’m under 18" is a quiet link under it.
class AdultPanel extends StatefulWidget {
  const AdultPanel({
    required this.onContinue,
    required this.onUnder18,
    this.busy = false,
    this.error,
    super.key,
  });

  final VoidCallback onContinue;
  final VoidCallback onUnder18;
  final bool busy;
  final String? error;

  @override
  State<AdultPanel> createState() => _AdultPanelState();
}

class _AdultPanelState extends State<AdultPanel> {
  bool _ticked = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The board's night panel holds the box alone: 18px in, 26px at
        // the foot (LandingOnbAdult; the web's phone AdultStep).
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              LandingCheckRow(
                label: kAdultDeclarationLabel,
                value: _ticked,
                onChanged: widget.busy
                    ? null
                    : (bool v) => setState(() => _ticked = v),
              ),
              if (widget.error != null) ...<Widget>[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.error!,
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w600,
                      height: 1.6,
                      color: LandingColors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: widget.busy ? 'Saving…' : 'Continue',
          busy: widget.busy,
          onPressed: _ticked && !widget.busy ? widget.onContinue : null,
        ),
        if (!_ticked) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            'Tick the box to continue.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              13,
              height: 1.55,
              color: LandingColors.ink62,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Center(
          child: QuietButton(
            label: 'I’m under 18',
            onPressed: widget.busy ? null : widget.onUnder18,
          ),
        ),
      ],
    );
  }
}

/// "I’m under 18" (LandingOnbUnder18): setup stops. Delete the account now
/// (the same erasure as Settings), log out, or say it was a mistake.
class Under18Panel extends StatelessWidget {
  const Under18Panel({
    required this.onDelete,
    required this.onLogout,
    required this.onMistake,
    super.key,
  });

  final VoidCallback onDelete;
  final VoidCallback onLogout;
  final VoidCallback onMistake;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The night panel holds only what happens now (the web's phone
        // Under18Panel): 18px in, 26px at the foot.
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
          child: Text(
            'You can delete your account now, with the data we hold about '
            'you. Or you can log out.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OnboardingWidePill(
          label: 'Delete my account and data',
          onPressed: onDelete,
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: <Widget>[
            GhostButton(
              label: 'Log out',
              icon: LandingIcons.signOut,
              onPressed: onLogout,
            ),
            QuietButton(label: 'I chose this by mistake', onPressed: onMistake),
          ],
        ),
      ],
    );
  }
}
