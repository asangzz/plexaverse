import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// How strong the typed password is. [computeStrength] is behaviour and is
/// unchanged by the restyle.
enum PasswordStrength { empty, tooShort, weak, good, strong }

extension PasswordStrengthX on PasswordStrength {
  double get fraction => switch (this) {
    PasswordStrength.empty => 0.0,
    PasswordStrength.tooShort => 0.33,
    PasswordStrength.weak => 0.50,
    PasswordStrength.good => 0.75,
    PasswordStrength.strong => 1.0,
  };

  /// The kit's one meaningful ramp — the meter's red → green — read at this
  /// step's share of the bar.
  Color get color => this == PasswordStrength.empty
      ? LandingColors.glassLine
      : landingTickColor((fraction * 47).round(), 48);

  String get label => switch (this) {
    PasswordStrength.empty => '',
    PasswordStrength.tooShort => 'Too short',
    PasswordStrength.weak => 'Weak',
    PasswordStrength.good => 'Good',
    PasswordStrength.strong => 'Strong',
  };
}

PasswordStrength computeStrength(String password) {
  if (password.isEmpty) return PasswordStrength.empty;
  if (password.length < 8) return PasswordStrength.tooShort;
  final bool hasUpper = password.contains(RegExp(r'[A-Z]'));
  final bool hasLower = password.contains(RegExp(r'[a-z]'));
  final bool hasDigit = password.contains(RegExp(r'[0-9]'));
  final bool hasSpecial = password.contains(RegExp(r'[^A-Za-z0-9]'));
  final int complexity =
      (hasUpper ? 1 : 0) +
      (hasLower ? 1 : 0) +
      (hasDigit ? 1 : 0) +
      (hasSpecial ? 1 : 0);
  if (password.length >= 10 && complexity >= 3) return PasswordStrength.strong;
  if (complexity >= 2) return PasswordStrength.good;
  return PasswordStrength.weak;
}

/// The strength meter under the create-account password — the app's own
/// (no board draws it), kept as the field's hint: a 4px glass track whose
/// fill takes the kit's red → green ramp, and the step in words at the right
/// (13px, white/62), so the colour is never the only signal.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final PasswordStrength strength = computeStrength(password);
    if (strength == PasswordStrength.empty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        label: 'Password strength: ${strength.label}',
        excludeSemantics: true,
        child: Row(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Stack(
                  children: <Widget>[
                    Container(height: 4, color: LandingColors.glassLine),
                    FractionallySizedBox(
                      widthFactor: strength.fraction,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 4,
                        color: strength.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              strength.label,
              style: LandingType.body(
                13,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
