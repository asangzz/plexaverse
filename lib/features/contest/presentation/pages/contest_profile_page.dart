import 'package:flutter/material.dart';

import '../../../profile/presentation/pages/profile_step_chat_page.dart';

/// `/contest/profile?step=…` — a first-week profile level (owner, 3 Dec
/// 2026): the step's chat with Plexa, opened from the levels (Skip offered,
/// a done step on its done screen, "Back to levels"). The chat itself lives
/// with the profile; the Profile page opens the same one at
/// `/profile/linkedin`.
class ContestProfilePage extends StatelessWidget {
  const ContestProfilePage({this.step, super.key});

  final String? step;

  @override
  Widget build(BuildContext context) =>
      ProfileStepChatPage(step: step, origin: ProfileStepOrigin.levels);
}
