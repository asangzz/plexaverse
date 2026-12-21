import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/topic.dart';

/// One AI suggestion, with the action that turns it into a real topic.
///
/// **The button is a ghost, not the white primary.** The web makes every "Add
/// to My Topics" an indigo filled button, which on a phone would put three
/// solid buttons on screen at once. Zave allows one primary action per screen
/// and that one is "Add Topic" in the header; these three are the same verb
/// offered three times, so they take the secondary treatment.
///
/// The card is otherwise the web's: name, three lines of description, the
/// keywords the model proposed, then the action.
class SuggestedTopicCard extends StatelessWidget {
  const SuggestedTopicCard({
    required this.topic,
    required this.onAdd,
    required this.busy,
    super.key,
  });

  final SuggestedTopic topic;
  final VoidCallback onAdd;

  /// True while THIS card's add is in flight. Passed per card rather than as a
  /// page-wide flag so two adds in quick succession do not both spin.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(topic.name, style: LandingType.cardTitle),
          if (topic.description.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              topic.description,
              style: LandingType.body(15, color: LandingColors.ink62),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (topic.keywords.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String keyword in topic.keywords)
                  LandingChip(label: '#$keyword'),
              ],
            ),
          ],
          const SizedBox(height: 16),
          GhostButton(
            label: 'Add to My Topics',
            icon: LandingIcons.plus,
            expand: true,
            busy: busy,
            onPressed: busy ? null : onAdd,
          ),
        ],
      ),
    );
  }
}
