import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/engagement_repository.dart';
import '../../../../core/ui/tour_anchor.dart';

/// One connection target: who to look for, and the note already written.
///
/// The web counterpart is the connection card in `app/(dashboard)/connections/
/// page.tsx` — a numbered status chip, `{role} @ {company}`, a monospaced
/// search query, the note in italic quotes with a `{len}/280` counter, and a
/// Send Request button that copies the note and opens LinkedIn's people search
/// in a side drawer.
///
/// ## What changed, and why
///
/// * **No drawer.** The web's panel becomes a hand-off to the LinkedIn app:
///   "Copy & open LinkedIn" copies the note and opens the people search,
///   "Find people" opens it without claiming the card as sent.
/// * **The premium badge is a pill, not a red-on-amber chip.** In Zave, amber
///   is the "needs your attention" signal, which is exactly what a direct-
///   message card is: it behaves differently from the other four.
/// * **The card does not tint green when sent.** Status is the dot and its
///   label, as everywhere else in this app.
///
/// The note is deliberately NOT editable here, matching the web: these notes
/// are written against LinkedIn's 280-character cap and the counter exists to
/// warn when the model overshot it.
class ConnectionCard extends StatefulWidget {
  const ConnectionCard({
    required this.index,
    required this.target,
    required this.onCopyNote,
    required this.onOpenSearch,
    super.key,
  });

  /// Zero-based. Displayed as `index + 1`, as on the web.
  final int index;

  final ConnectionTarget target;
  final VoidCallback onCopyNote;

  /// Opens LinkedIn's people search for this target.
  ///
  /// Was "Copy search". The web opens `connection.linkedinSearchUrl` here;
  /// the app only copied the raw query because it had no launcher.
  final VoidCallback onOpenSearch;

  @override
  State<ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends State<ConnectionCard> {
  /// The web's 2000ms "Copied!" reset.
  bool _justCopied = false;

  Future<void> _copy() async {
    widget.onCopyNote();
    if (!mounted) return;
    setState(() => _justCopied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _justCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    final ConnectionTarget target = widget.target;

    return TourAnchor(
      id: 'connection-card',
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                LandingLabel('TARGET ${widget.index + 1}', size: 12),
                const Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: target.isSent
                        ? LandingColors.live
                        : LandingColors.tickOff,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  target.isSent ? 'Sent' : 'Not yet',
                  style: LandingType.body(
                    13,
                    weight: FontWeight.w600,
                    color: target.isSent
                        ? LandingColors.live
                        : LandingColors.ink50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(target.role, style: LandingType.cardTitle),
            const SizedBox(height: 4),
            Text(
              target.company,
              style: LandingType.body(
                15,
                weight: FontWeight.w600,
                color: LandingColors.lavender,
              ),
            ),

            if (target.isDirectMessage) ...<Widget>[
              const SizedBox(height: 12),
              const Align(
                alignment: Alignment.centerLeft,
                child: LandingChip(
                  label: 'Direct message · premium profile',
                  dot: LandingColors.xp,
                ),
              ),
            ],

            const SizedBox(height: 16),
            const LandingLabel('SEARCH LINKEDIN FOR', size: 12),
            const SizedBox(height: 8),
            LandingPanel(
              tone: PanelTone.plain,
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: SelectableText(
                target.searchQuery,
                style: LandingType.mono(13, color: LandingColors.ink88),
              ),
            ),

            const SizedBox(height: 16),
            const LandingLabel('THE NOTE', size: 12),
            const SizedBox(height: 8),
            LandingPanel(
              tone: PanelTone.lavender,
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Text(
                target.note,
                style: LandingType.body(
                  15,
                  color: LandingColors.lavenderInk,
                ).copyWith(fontStyle: FontStyle.italic),
              ),
            ),
            if (target.showsNoteCounter) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                '${target.note.length} / ${ConnectionTarget.noteLimit}',
                style: LandingType.mono(
                  12,
                  // Gold near and past the cap: a warning, not a failure.
                  color: target.isNoteNearLimit
                      ? LandingColors.xp
                      : LandingColors.ink45,
                ),
              ),
            ],

            const SizedBox(height: 16),
            // Stacked, not side by side: two labelled buttons in a row cannot
            // fit either label on a 375-point phone.
            TourAnchor(
              id: 'connection-action',
              child: GhostButton(
                label: _justCopied ? 'Copied' : 'Copy & open LinkedIn',
                icon: _justCopied ? LandingIcons.check : LandingIcons.copy,
                expand: true,
                onPressed: target.note.isEmpty ? null : _copy,
              ),
            ),
            const SizedBox(height: 10),
            QuietButton(
              label: 'Find people',
              icon: LandingIcons.search,
              // Gated on the resolved URL, not on `searchQuery`: a target
              // can carry the server's URL with an empty query, and that
              // one is perfectly openable.
              onPressed: target.searchUrl == null ? null : widget.onOpenSearch,
            ),
          ],
        ),
      ),
    );
  }
}
