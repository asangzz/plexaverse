import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/topic.dart';

/// One saved topic.
///
/// The web renders these as a responsive grid (1 / 2 / 3 columns); a phone gets
/// the single column, which is the web's own rendering below `md`.
///
/// **The gradient icon chip is dropped.** The web puts a 40px
/// `from-[#5761EB]/30 to-[#00DC82]/30` tile with a green tag glyph beside each
/// name. That is two brand colours spent on decoration, which Zave forbids
/// outright — colour here names one thing only, and on this card the one thing
/// worth naming is whether the topic is active.
///
/// **The card is not tappable.** Neither is the web's: `/topics` has no detail
/// view, no edit control and no delete. Making it tappable would promise a
/// screen that does not exist on either platform.
class TopicCard extends StatelessWidget {
  const TopicCard({required this.topic, super.key});

  final Topic topic;

  /// The web shows the first five keywords and rolls the rest into a "+n more"
  /// chip.
  static const int _visibleKeywords = 5;

  @override
  Widget build(BuildContext context) {
    final List<String> shown = topic.keywords
        .take(_visibleKeywords)
        .toList(growable: false);
    final int overflow = topic.keywords.length - shown.length;
    final String? description = topic.description;

    return LandingPanel(
      tone: PanelTone.glass,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: Text(topic.name, style: LandingType.cardTitle)),
              const SizedBox(width: 12),
              LandingChip(
                label: topic.isActive ? 'Active' : 'Inactive',
                dot: topic.isActive
                    ? LandingColors.live
                    : LandingColors.tickOff,
              ),
            ],
          ),
          if (description != null && description.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              description,
              style: LandingType.body(15, color: LandingColors.ink62),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (shown.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String keyword in shown) LandingChip(label: keyword),
                if (overflow > 0) LandingChip(label: '+$overflow more'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
