import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Says, in as many words, that something the web can do is not wired here
/// yet — and why. A dead control that silently does nothing is the failure
/// this note exists to avoid. Drawn in the Landing kit: the XP amber dot for
/// "waiting on something", never the error red.
class AiToolNote extends StatelessWidget {
  const AiToolNote({required this.message, this.title, super.key});

  /// Optional heading, when the note is the whole content of a panel.
  final String? title;

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          // Onto the first line's optical centre.
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: LandingColors.xp,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (title != null) ...<Widget>[
                Text(
                  title!,
                  style: LandingType.body(15, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                message,
                style: LandingType.body(
                  14,
                  height: 1.55,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [AiToolNote] inside a glass row, for when it sits among controls rather
/// than as a whole card's content.
class AiToolNoteRow extends StatelessWidget {
  const AiToolNoteRow({required this.message, this.title, super.key});

  final String? title;
  final String message;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 20,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    child: AiToolNote(title: title, message: message),
  );
}
