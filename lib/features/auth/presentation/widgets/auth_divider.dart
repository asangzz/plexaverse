import 'package:flutter/widgets.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The "or continue with email" rule between the Google pill and the form
/// (LandingSignIn / LandingSignUp): two 1px glass lines, the words between
/// them in JetBrains Mono 13px / 18px, white/55, 12px either side. Sentence
/// case, never uppercased. Decorative — the fields name themselves.
class AuthDivider extends StatelessWidget {
  const AuthDivider({this.label = 'or continue with email', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final Widget line = Container(height: 1, color: LandingColors.glassLine);

    return ExcludeSemantics(
      child: Row(
        children: <Widget>[
          Expanded(child: line),
          const SizedBox(width: 12),
          Text(
            label,
            style: LandingType.mono(
              13,
              lineHeight: 18,
              color: LandingColors.ink55,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: line),
        ],
      ),
    );
  }
}
