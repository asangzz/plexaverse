import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/pricing.dart';

/// "Refer a friend" — the code, its counter, and the one action (the web's
/// `/pricing` referral section, a glass row at 24px corners).
///
/// The reward is the REFERRER'S only: a month of plan time (30 days) when a
/// friend they referred first subscribes. The friend gets nothing, so the copy
/// promises them nothing. It used to say "both of you get 2,500 XP"; wallet XP
/// was retired on 10 Nov 2026 and the XP-earned counter went with it.
///
/// ## Why this copies a CODE and not a LINK
///
/// The web copies `{window.location.host}/login?ref={code}`. A phone has no
/// `window.location`, and the app knows only its **API** base URL
/// (`…/api/mobile/v1`), which is not the sign-up origin — deriving a public URL
/// from it would produce a link that either 404s or points at the wrong
/// environment. Rather than guess a hostname into a user's WhatsApp message,
/// this copies the code itself and says what to do with it.
class ReferralCard extends StatelessWidget {
  const ReferralCard({
    required this.summary,
    required this.onGenerate,
    super.key,
  });

  final ReferralSummary summary;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return ReferralFrame(
      children: <Widget>[
        if (!summary.hasCode)
          Align(
            alignment: Alignment.centerLeft,
            child: GhostButton(
              label: 'Generate referral code',
              onPressed: onGenerate,
            ),
          )
        else ...<Widget>[
          Text(
            'Your referral code',
            style: LandingType.mono(13, color: LandingColors.ink55),
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: LandingSize.hit),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0x66000000),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: LandingColors.glassLine),
                  ),
                  child: SelectableText(
                    summary.code!,
                    maxLines: 1,
                    style: LandingType.mono(13, color: LandingColors.ink88),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _CopyButton(code: summary.code!),
            ],
          ),
          Text(
            'Share it with a friend. They enter it when they sign up on '
            'plexaverse.com. When they first subscribe, you get a month '
            'free.',
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink55,
            ),
          ),
          if (summary.totalReferrals > 0)
            _Counter(
              value: '${summary.totalReferrals}',
              label: 'Friends referred',
            ),
        ],
      ],
    );
  }
}

/// The referral section's glass row and its heading, shared with the
/// page's "didn't load" state so both read as the same section.
class ReferralFrame extends StatelessWidget {
  const ReferralFrame({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Refer a friend',
              style: LandingType.body(16, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Get a month free when a friend you refer subscribes',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          for (final Widget child in children) ...<Widget>[
            const SizedBox(height: 12),
            child,
          ],
        ],
      ),
    );
  }
}

/// Copy-to-clipboard, with the "Copied" acknowledgement the web shows for two
/// seconds. Stateful because that acknowledgement is the only feedback a copy
/// ever gives.
class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.code});

  final String code;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: _copied,
      child: GhostButton(
        label: _copied ? 'Copied' : 'Copy code',
        icon: _copied ? LandingIcons.check : LandingIcons.copy,
        onPressed: _copy,
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(value, style: LandingType.display(22, weight: FontWeight.w800)),
          Text(label, style: LandingType.body(13, color: LandingColors.ink55)),
        ],
      ),
    );
  }
}
