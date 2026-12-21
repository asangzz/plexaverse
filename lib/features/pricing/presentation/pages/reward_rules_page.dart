import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/consistency_reward.dart';

/// "How the consistency reward works" — the plan step's sub-screen
/// (LandingOnbRewardRules; the web's `RewardRulesScreen`), opened from "How
/// it works and the rules" on the reward card and closed with Back or "Got
/// it".
///
/// **The words are the rule's own.** Every paragraph is the server's words
/// for the consent (`GET /billing/consistency-reward`) — the why, sentence by
/// sentence, the conditions with the live line and minimum days, the claims
/// rule and the plan step's note — set under the board's six headings
/// ([rewardRuleSections]). A consent is only as good as the words it was
/// given to, so nothing here is reworded.
///
/// Pushed over the plan step, not a route of its own: the step underneath
/// keeps its state. Billing copy: no game words.
class RewardRulesPage extends StatelessWidget {
  const RewardRulesPage({
    required this.words,
    required this.planStepNote,
    super.key,
  });

  final ConsistencyRewardWords words;
  final String planStepNote;

  @override
  Widget build(BuildContext context) {
    final List<({String title, String body})> sections = rewardRuleSections(
      words,
      planStepNote,
    );
    return LandingScaffold(
      bottomSafe: true,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Row(
          children: <Widget>[
            LandingIconButton(
              glyph: LandingIcons.back,
              label: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'How the consistency reward works',
                  style: LandingType.mono(
                    14,
                    lineHeight: 20,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        key: const Key('reward-rules'),
        padding: const EdgeInsets.fromLTRB(16, 49, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < sections.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 15),
              Semantics(
                header: true,
                child: Text(
                  sections[i].title,
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sections[i].body,
                style: LandingType.body(
                  15,
                  lineHeight: 24,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ],
        ),
      ),
      bottom: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: LandingColors.black,
          border: Border(top: BorderSide(color: LandingColors.hairline)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
          child: PrimaryButton(
            label: 'Got it',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
    );
  }
}
