import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/landing/landing_tokens.dart';
import '../../theme/landing/landing_type.dart';
import 'landing_buttons.dart';
import 'landing_icon.dart';

/// "Required" / "Optional" beside a label — words, never colour alone.
enum LandingFieldTag { required, optional }

/// The kit's text field, as the boards draw every `<input>` (LandingSignIn,
/// LandingAuthStates, LandingSettingsProfile …; web: the boards' 52px fields,
/// e.g. components/profile/account/edit-styles.ts): a visible label (14/20,
/// white/62, 6px above), a 52px field — the glass line on glass, 20px
/// corners, 18px in — an optional 18px line icon at its left (the text then
/// starts 48px in), an optional 44px control at its right (4px in: the
/// password eye, a clear or copy button), a hint and an error in words. A
/// focused field's edge is white/40; an invalid one is red.
class LandingField extends StatefulWidget {
  const LandingField({
    required this.label,
    this.controller,
    this.hint,
    this.error,
    this.tag,
    this.placeholder,
    this.hideLabel = false,
    this.obscure = false,
    this.multiline = false,
    this.minLines = 4,
    this.maxLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.icon,
    this.suffix,
    this.height = LandingSize.fieldHeight,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? error;
  final LandingFieldTag? tag;
  final String? placeholder;

  /// Keep the label for screen readers only (the context already names it).
  final bool hideLabel;

  /// A password: drawn with the kit's show / hide eye.
  final bool obscure;

  /// A text area (at least 120px, grows; one that starts at one line starts
  /// at the field's height).
  final bool multiline;
  final int minLines;
  final int? maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  /// False for a link or a handle (the web's `spellCheck={false}`): no
  /// autocorrect, and no suggestion strip.
  final bool autocorrect;
  final bool enableSuggestions;

  /// The board's 18px line icon inside the field's left edge (mail, lock,
  /// person, link …). Decorative: the label names the field.
  final LandingGlyph? icon;

  /// A 44px control inside the field's right edge (ignored on a password,
  /// which draws its own eye). Give it its own label.
  final Widget? suffix;

  /// The field's height: 52 on most boards; 48 on a compact form
  /// (LandingSignUp). Ignored for a text area.
  final double height;

  @override
  State<LandingField> createState() => _LandingFieldState();
}

class _LandingFieldState extends State<LandingField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final bool hasError = widget.error != null && widget.error!.isNotEmpty;
    OutlineInputBorder edge(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
      borderSide: BorderSide(color: c),
    );
    final Color idle = hasError ? LandingColors.red : LandingColors.fieldEdge;
    final bool lead = widget.icon != null;
    final Widget? trailing = widget.obscure
        ? LandingIconButton(
            glyph: LandingIcons.eye,
            tone: LandingIconButtonTone.ghost,
            iconSize: 18,
            label: _hidden ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _hidden = !_hidden),
          )
        : widget.suffix;
    // 16px text at 1.25 is 20px tall: centred in the field's height, less
    // its 1px edges.
    final double padY = widget.multiline
        ? 16
        : ((widget.height - 22) / 2).clamp(8, 40).toDouble();

    final Widget field = TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      obscureText: widget.obscure && _hidden,
      keyboardType: widget.multiline
          ? TextInputType.multiline
          : widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      inputFormatters: widget.inputFormatters,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      minLines: widget.multiline ? widget.minLines : 1,
      maxLines: widget.multiline ? widget.maxLines : 1,
      maxLength: widget.maxLength,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      cursorColor: LandingColors.white,
      style: LandingType.body(16, height: widget.multiline ? 1.6 : 1.25),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: LandingColors.glass,
        hintText: widget.placeholder,
        hintStyle: LandingType.body(16, color: LandingColors.ink50),
        counterText: '',
        constraints: widget.multiline && widget.minLines > 1
            ? const BoxConstraints(minHeight: 120)
            : BoxConstraints(minHeight: widget.height),
        contentPadding: EdgeInsets.fromLTRB(
          lead ? 0 : 18,
          padY,
          trailing != null ? 0 : 18,
          padY,
        ),
        prefixIcon: lead
            ? Padding(
                padding: const EdgeInsets.only(left: 18, right: 12),
                child: LandingIcon(
                  widget.icon!,
                  size: 18,
                  color: LandingColors.ink62,
                ),
              )
            : null,
        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 18,
        ),
        border: edge(idle),
        enabledBorder: edge(idle),
        focusedBorder: edge(
          hasError ? LandingColors.red : LandingColors.fieldEdgeFocus,
        ),
        disabledBorder: edge(LandingColors.fieldEdge),
        suffixIcon: trailing != null
            ? Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: trailing,
              )
            : null,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 56,
          minHeight: LandingSize.hit,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (!widget.hideLabel) ...<Widget>[
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(widget.label, style: LandingType.fieldLabel),
              if (widget.tag != null) LandingTagChip(widget.tag!),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Opacity(
          opacity: widget.enabled ? 1 : 0.5,
          child: Semantics(
            label: widget.hideLabel ? widget.label : null,
            child: field,
          ),
        ),
        if (widget.hint != null && !hasError) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            widget.hint!,
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink55,
            ),
          ),
        ],
        if (hasError) ...<Widget>[
          const SizedBox(height: 8),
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

/// "Required" / "Optional" chip.
class LandingTagChip extends StatelessWidget {
  const LandingTagChip(this.tag, {super.key});

  final LandingFieldTag tag;

  @override
  Widget build(BuildContext context) {
    final bool req = tag == LandingFieldTag.required;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: req ? const Color(0x1FFFFFFF) : null,
        borderRadius: BorderRadius.circular(999),
        border: req ? null : Border.all(color: LandingColors.ghostLine),
      ),
      child: Text(
        req ? 'Required' : 'Optional',
        style: LandingType.body(
          12,
          weight: FontWeight.w600,
          color: req ? LandingColors.white : LandingColors.ink62,
        ),
      ),
    );
  }
}

/// A checkbox row: a 22px box (white/40 edge, lavender when ticked, a dark
/// check), the label in white/88 beside it, an optional description. The
/// whole row is the hit area, at least 44px.
class LandingCheckRow extends StatelessWidget {
  const LandingCheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.tag,
    this.labelWidget,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? description;
  final LandingFieldTag? tag;

  /// A label with links in it (legal copy). [label] still names the box for
  /// screen readers.
  final Widget? labelWidget;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onChanged != null;
    return MergeSemantics(
      child: Semantics(
        checked: value,
        enabled: enabled,
        label: labelWidget != null ? label : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onChanged!(!value) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Opacity(
                      opacity: enabled ? 1 : 0.5,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: value
                              ? LandingColors.lavender
                              : const Color(0x0AFFFFFF),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            width: 2,
                            color: value
                                ? LandingColors.lavender
                                : LandingColors.fieldLine,
                          ),
                        ),
                        child: value
                            ? const Center(
                                child: LandingIcon(
                                  LandingIcons.check,
                                  size: 16,
                                  color: LandingColors.lavenderInk,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ExcludeSemantics(
                          excluding: labelWidget != null,
                          child:
                              labelWidget ??
                              Text.rich(
                                TextSpan(
                                  text: label,
                                  children: <InlineSpan>[
                                    if (tag != null)
                                      TextSpan(
                                        text: tag == LandingFieldTag.required
                                            ? '  Required'
                                            : '  Optional',
                                        style: LandingType.body(
                                          12,
                                          weight: FontWeight.w600,
                                          color: LandingColors.ink62,
                                        ),
                                      ),
                                  ],
                                ),
                                style: LandingType.body(
                                  14,
                                  height: 1.7,
                                  color: LandingColors.ink88,
                                ),
                              ),
                        ),
                        if (description != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            description!,
                            style: LandingType.body(
                              13,
                              height: 1.6,
                              color: LandingColors.ink55,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The boards' on / off switch (LandingSettingsApp): a 52 × 32 track with 3px
/// of padding and a 26px knob — lavender track and a lavender-ink knob when
/// on. The row around it names it.
class LandingSwitch extends StatelessWidget {
  const LandingSwitch({
    required this.value,
    required this.onChanged,
    this.label,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  /// Off: white/16 track, white knob.
  static const Color _offTrack = Color(0x29FFFFFF);
  static const Color _offKnob = LandingColors.white;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: 52,
          height: LandingSize.hit,
          child: Center(
            child: Opacity(
              opacity: enabled ? 1 : 0.5,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                height: 32,
                padding: const EdgeInsets.all(3),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value ? LandingColors.lavender : _offTrack,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: value ? LandingColors.lavenderInk : _offKnob,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
