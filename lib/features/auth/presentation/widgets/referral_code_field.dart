import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import 'auth_parts.dart';

/// "Have a referral code?" on the create-account form (LandingSignUp): a
/// glass pill with the gift, which opens the "Referral code (optional)"
/// field — the live web's phone form does the same.
///
/// The app needs the field more than the web does: the web also takes the
/// code from `/login?ref=`, which a phone app opened from the store has no
/// way to receive.
///
/// The field says a code was refused only when the server refused it
/// ([errorText]). It no longer ticks a code green for being four letters
/// long — nothing had checked it, so the tick promised what was not known.
class ReferralCodeField extends StatefulWidget {
  const ReferralCodeField({
    required this.controller,
    this.errorText,
    this.onChanged,
    this.autoExpand = false,
    super.key,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool autoExpand;

  @override
  State<ReferralCodeField> createState() => _ReferralCodeFieldState();
}

class _ReferralCodeFieldState extends State<ReferralCodeField> {
  late bool _expanded =
      widget.autoExpand ||
      widget.controller.text.isNotEmpty ||
      widget.errorText != null;
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(ReferralCodeField old) {
    super.didUpdateWidget(old);
    // A refused code opens the field, so the reason is never hidden.
    if (!_expanded && widget.errorText != null) _expanded = true;
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _expand() {
    setState(() => _expanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  /// Uppercases as the user types. `textCapitalization: characters` only
  /// hints the soft keyboard — a hardware keyboard or a paste slipped lower
  /// case through, and the codes are compared case-sensitively server-side.
  static final TextInputFormatter _upperCase = TextInputFormatter.withFunction(
    (TextEditingValue _, TextEditingValue next) =>
        next.copyWith(text: next.text.toUpperCase()),
  );

  @override
  Widget build(BuildContext context) {
    if (_expanded) {
      return AuthField(
        controller: widget.controller,
        focusNode: _focus,
        label: 'Referral code (optional)',
        icon: AuthFieldIcon.gift,
        compact: true,
        placeholder: 'e.g. FRIEND2024',
        error: widget.errorText,
        autocorrect: false,
        maxLength: 64,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: <TextInputFormatter>[_upperCase],
        textInputAction: TextInputAction.done,
        onChanged: widget.onChanged,
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: LandingPressable(
        onTap: _expand,
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingColors.ghostLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const LandingIcon(
                AuthGlyphs.gift,
                size: 18,
                color: LandingColors.white,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Have a referral code?',
                  style: LandingType.body(15, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
