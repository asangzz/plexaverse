import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// The pieces the sign-in boards draw that the kit does not: the boards'
/// field with its icon, the glass notice, the white pill pinned in the
/// bottom bar, the quiet link under it, the spinner. Every value is the
/// boards' inline CSS (LandingSignIn, LandingSignUp, LandingAuthSignInError,
/// LandingAuthStates) and the live web's `app/login/LoginClient.tsx`, which
/// draws them the same way on phones.
///
/// They are not in the kit because the boards draw them differently from the
/// kit's own: the kit's field is 54px with a white/40 edge and no icon; the
/// boards' sign-in field is 52px (48px on sign up) with the glass edge and an
/// 18px icon 18px in. The kit's primary pill is 52px; the boards' bar pill is
/// 54px and fades to 0.6 while it works.

/// The boards' icons this group draws, as the boards draw them.
abstract final class AuthGlyphs {
  /// The struck eye once the password shows (web `EyeIcon struck`).
  static const LandingGlyph eyeStruck = LandingGlyph(
    '<path d="M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5'
    'S2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/><path d="M4 4l16 16"/>',
    stroke: 1.8,
  );

  /// LandingSignUp's gift, on "Have a referral code?".
  static const LandingGlyph gift = LandingGlyph(
    '<rect x="3.5" y="8" width="17" height="4.5" rx="1.2"/>'
    '<path d="M5.5 12.5V19a1.5 1.5 0 0 0 1.5 1.5h10a1.5 1.5 0 0 0 1.5-1.5'
    'v-6.5"/><path d="M12 8v12.5"/>'
    '<path d="M12 8c-1-2.6-2.8-4.2-4.6-4.2a2.1 2.1 0 0 0 0 4.2z"/>'
    '<path d="M12 8c1-2.6 2.8-4.2 4.6-4.2a2.1 2.1 0 0 1 0 4.2z"/>',
    stroke: 1.8,
  );

  /// LandingAuthStates' busy arc ("Signing in").
  static const LandingGlyph spinner = LandingGlyph(
    '<path d="M12 3a9 9 0 1 0 9 9"/>',
    stroke: 2.2,
  );

  /// The info mark — "already has an account" (lavender), "cancelled"
  /// (white/88).
  static const LandingGlyph info = LandingGlyph(
    '<circle cx="12" cy="12" r="9"/><path d="M12 11v5.5"/>'
    '<path d="M12 7.5h.01"/>',
  );

  /// LandingAuthStates' "Cannot reach Plexaverse." mark.
  static const LandingGlyph offline = LandingGlyph(
    '<path d="M3 3l18 18"/><path d="M8.5 16.5a5 5 0 0 1 7 0"/>'
    '<path d="M5 12.8a10 10 0 0 1 5-2.6"/>'
    '<path d="M19 12.8a10 10 0 0 0-2.7-1.9"/>'
    '<path d="M2 9a15 15 0 0 1 4.2-2.6"/>'
    '<path d="M22 9a15 15 0 0 0-9-3.5"/><path d="M12 20h.01"/>',
  );

  /// The unlock gate's mark (the app's own; no board draws the gate).
  static const LandingGlyph fingerprint = LandingGlyph(
    '<path d="M12 10a2 2 0 0 0-2 2c0 1.02-.1 2.51-.26 4"/>'
    '<path d="M14 13.12c0 2.38 0 6.38-1 8.88"/>'
    '<path d="M17.29 21.02c.12-.6.43-2.3.5-3.02"/>'
    '<path d="M2 12a10 10 0 0 1 18-6"/><path d="M2 16h.01"/>'
    '<path d="M21.8 16c.2-2 .131-5.354 0-6"/>'
    '<path d="M5 19.5C5.5 18 6 15 6 12a6 6 0 0 1 .34-2"/>'
    '<path d="M8.65 22c.21-.66.45-1.32.57-2"/>'
    '<path d="M9 6.8a6 6 0 0 1 9 5.2v2"/>',
    stroke: 1.8,
  );
}

/// Which icon sits inside a field's left edge.
enum AuthFieldIcon { name, email, password, gift }

/// The boards' field: a 14px white/62 label, then a 52px field (48px when
/// [compact], as LandingSignUp draws it) — 20px corners, the glass edge on
/// glass, its 18px icon 18px in, the text 48px in. A password carries the
/// 44px eye 4px from the right edge. Focused, the edge turns lavender (the
/// states boards' focus); refused, red.
///
/// An error from the form's own checks is said in words under the field, as
/// the kit's field says it.
class AuthField extends StatefulWidget {
  const AuthField({
    required this.label,
    required this.icon,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.error,
    this.invalid = false,
    this.compact = false,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final AuthFieldIcon icon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;

  /// The form's own check, in words under the field (edges it red too).
  final String? error;

  /// Refused by the server without a line of its own (the sign-in error
  /// board's password): edged red, the notice above says why.
  final bool invalid;

  /// LandingSignUp's tighter field: 48px tall, 4px under its label.
  final bool compact;

  /// A password, with the show / hide eye.
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  static LandingGlyph _glyph(AuthFieldIcon icon) => switch (icon) {
    AuthFieldIcon.name => LandingIcons.profile,
    AuthFieldIcon.email => LandingIcons.mail,
    AuthFieldIcon.password => LandingIcons.lock,
    AuthFieldIcon.gift => AuthGlyphs.gift,
  };

  @override
  Widget build(BuildContext context) {
    final bool hasError = widget.error != null && widget.error!.isNotEmpty;
    final bool red = hasError || widget.invalid;
    final double height = widget.compact ? 48 : 52;
    // 16px Urbanist at 1.25 is a 20px line; the rest is padding.
    final double padY = (height - 20) / 2;

    OutlineInputBorder edge(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
      borderSide: BorderSide(color: c),
    );

    final Widget field = TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: widget.obscure && _hidden,
      enableSuggestions: !widget.obscure,
      autocorrect: widget.obscure ? false : widget.autocorrect,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
      textCapitalization: widget.textCapitalization,
      maxLength: widget.maxLength,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      cursorColor: LandingColors.white,
      style: LandingType.body(16, height: 1.25),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: LandingColors.glass,
        hintText: widget.placeholder,
        hintStyle: LandingType.body(
          16,
          height: 1.25,
          color: LandingColors.ink55,
        ),
        counterText: '',
        constraints: BoxConstraints(minHeight: height, maxHeight: height),
        contentPadding: EdgeInsets.fromLTRB(
          0,
          padY,
          widget.obscure ? 0 : 18,
          padY,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 18, right: 12),
          child: LandingIcon(
            _glyph(widget.icon),
            size: 18,
            color: LandingColors.ink62,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 48),
        suffixIcon: widget.obscure
            ? Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: LandingIconButton(
                  glyph: _hidden ? LandingIcons.eye : AuthGlyphs.eyeStruck,
                  tone: LandingIconButtonTone.ghost,
                  iconSize: 18,
                  label: _hidden ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              )
            : null,
        suffixIconConstraints: const BoxConstraints(minWidth: 56),
        border: edge(red ? LandingColors.red : LandingColors.glassLine),
        enabledBorder: edge(red ? LandingColors.red : LandingColors.glassLine),
        focusedBorder: edge(red ? LandingColors.red : LandingColors.lavender),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The field's node carries the label; the drawn one is for the eye.
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: LandingType.body(
              14,
              lineHeight: 20,
              color: LandingColors.ink62,
            ),
          ),
        ),
        SizedBox(height: widget.compact ? 4 : 6),
        Semantics(label: widget.label, child: field),
        if (hasError) ...<Widget>[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.error!,
              style: LandingType.body(
                13,
                weight: FontWeight.w600,
                height: 1.6,
                color: LandingColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// What a notice is about — it picks the icon, its colour, and whether it is
/// an alert or news.
enum AuthNoticeKind { error, badCredentials, exists, offline, cancelled }

/// One notice: what the states boards draw above the fields.
@immutable
class AuthNoticeData {
  const AuthNoticeData(this.kind, this.title, {this.body, this.hint});

  /// LandingAuthSignInError, word for word, with the live web's neutral
  /// line under it: the server answers a Google-only email exactly as a
  /// wrong password, so nothing may tell the two apart.
  static const AuthNoticeData badCredentials = AuthNoticeData(
    AuthNoticeKind.badCredentials,
    'That email or password is not right.',
    body: 'Check them and try again, or reset your password.',
    hint: 'Signed up with Google? Use Continue with Google.',
  );

  static const AuthNoticeData exists = AuthNoticeData(
    AuthNoticeKind.exists,
    'This email already has an account.',
    body: 'Sign in with it, or use another email.',
  );

  static const AuthNoticeData offline = AuthNoticeData(
    AuthNoticeKind.offline,
    'Cannot reach Plexaverse.',
    body: 'Check your connection and try again. What you typed is kept.',
  );

  static const AuthNoticeData cancelled = AuthNoticeData(
    AuthNoticeKind.cancelled,
    'Google sign-in was cancelled. Nothing was created.',
  );

  const AuthNoticeData.error(String title) : this(AuthNoticeKind.error, title);

  final AuthNoticeKind kind;
  final String title;
  final String? body;
  final String? hint;

  @override
  bool operator ==(Object other) =>
      other is AuthNoticeData &&
      other.kind == kind &&
      other.title == title &&
      other.body == body &&
      other.hint == hint;

  @override
  int get hashCode => Object.hash(kind, title, body, hint);
}

/// The states boards' notice: glass, 20px corners, the glass edge, 14px × 16px
/// in (16px all round when it carries an action); a 20px icon, a 15px bold
/// title, 14px lines under it in white/62. Announced when it appears.
class AuthNotice extends StatelessWidget {
  const AuthNotice({required this.notice, this.action, super.key});

  final AuthNoticeData notice;

  /// Drawn under the words (the "already has an account" notice's "Sign in
  /// instead").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (LandingGlyph glyph, Color colour) = switch (notice.kind) {
      AuthNoticeKind.offline => (AuthGlyphs.offline, LandingColors.red),
      AuthNoticeKind.exists => (AuthGlyphs.info, LandingColors.lavender),
      AuthNoticeKind.cancelled => (AuthGlyphs.info, LandingColors.ink88),
      AuthNoticeKind.error ||
      AuthNoticeKind.badCredentials => (LandingIcons.alert, LandingColors.red),
    };
    final TextStyle line = LandingType.body(
      14,
      height: 1.5,
      color: LandingColors.ink62,
    );

    final Widget words = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: LandingIcon(glyph, size: 20, color: colour),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                notice.title,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              if (notice.body != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(notice.body!, style: line),
              ],
              if (notice.hint != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(notice.hint!, style: line),
              ],
            ],
          ),
        ),
      ],
    );

    return Container(
      padding: action == null
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
          : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(liveRegion: true, container: true, child: words),
          if (action != null) ...<Widget>[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// The boards' busy arc, turning (still when motion is unwelcome).
class AuthSpinner extends StatefulWidget {
  const AuthSpinner({
    this.size = 18,
    this.color = LandingColors.lavenderInk,
    super.key,
  });

  final double size;
  final Color color;

  @override
  State<AuthSpinner> createState() => _AuthSpinnerState();
}

class _AuthSpinnerState extends State<AuthSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _turn,
    child: LandingIcon(
      AuthGlyphs.spinner,
      size: widget.size,
      color: widget.color,
    ),
  );
}

/// The boards' white pill in the bottom bar: 54px, the lavender ink, 16px
/// bold. Disabled it fades to 0.5; working, to 0.6 with the busy arc before
/// its words.
class AuthPrimaryPill extends StatelessWidget {
  const AuthPrimaryPill({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.leading,
    this.minHeight = 54,
    this.semanticHint,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  /// Drawn 12px before the words (the Google mark).
  final Widget? leading;
  final double minHeight;

  /// Why it is disabled, read after its name (the "Tick the required box"
  /// line under it).
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    return Semantics(
      hint: semanticHint,
      child: LandingPressable(
        onTap: enabled ? onPressed : null,
        enabled: enabled,
        builder: (BuildContext context, bool pressed) => AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: busy ? 0.6 : (enabled ? 1 : 0.5),
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              // The kit's white pill when pressed (LandingIconButton white).
              color: pressed ? const Color(0xE6FFFFFF) : LandingColors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (busy) ...<Widget>[
                  const AuthSpinner(),
                  const SizedBox(width: 10),
                ] else if (leading != null) ...<Widget>[
                  leading!,
                  const SizedBox(width: 12),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      height: 1.2,
                      color: LandingColors.lavenderInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sign-in boards' glass Google pill: the ghost edge on glass, white
/// 16px bold, the 20px mark 12px before the words. 52px on sign in, 48px on
/// sign up. Working: "Opening Google…" at 0.6 (LandingAuthStates).
class AuthGooglePill extends StatelessWidget {
  const AuthGooglePill({
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.minHeight = 52,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    return LandingPressable(
      onTap: enabled ? onPressed : null,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) => AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: busy ? 0.6 : (enabled ? 1 : 0.5),
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: LandingColors.ghostLine),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (busy)
                const AuthSpinner(color: LandingColors.white)
              else
                const LandingIcon(LandingIcons.google),
              SizedBox(width: busy ? 10 : 12),
              Flexible(
                child: Text(
                  busy ? 'Opening Google…' : label,
                  textAlign: TextAlign.center,
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The boards' quiet link under the bar's pill ("Use a different email"):
/// 44px tall, 15px semibold white/88, white when pressed.
class AuthQuietLink extends StatelessWidget {
  const AuthQuietLink({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    return LandingPressable(
      onTap: enabled ? onPressed : null,
      enabled: enabled,
      builder: (BuildContext context, bool pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (busy) ...<Widget>[
              const AuthSpinner(size: 16, color: LandingColors.ink88),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w600,
                  height: 1.3,
                  color: pressed ? LandingColors.white : LandingColors.ink88,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The boards' bottom bar: black under a hairline, 16px in, its children
/// [gap] apart.
class AuthBar extends StatelessWidget {
  const AuthBar({
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 14),
    this.gap = 8,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: LandingColors.black,
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// A screen's title as the auth boards set it: Manrope 800, 30px, 1.06,
/// -0.04em.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.text, {this.size = 30, this.textAlign, super.key});

  final String text;
  final double size;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: textAlign,
      style: LandingType.display(size, em: -0.04, height: 1.06),
    ),
  );
}

/// The boards' back circle: 44px glass with the glass edge, the 18px chevron.
class AuthBackHeader extends StatelessWidget {
  const AuthBackHeader({
    required this.onBack,
    this.label = 'Back',
    this.top = 16,
    super.key,
  });

  final VoidCallback onBack;
  final String label;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(16, top, 16, 0),
    child: Row(
      children: <Widget>[
        LandingIconButton(
          glyph: LandingIcons.back,
          iconSize: 18,
          label: label,
          onPressed: onBack,
        ),
      ],
    ),
  );
}
