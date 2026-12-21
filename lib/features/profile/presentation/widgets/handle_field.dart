import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/profile_controllers.dart';
import '../../domain/profile_handle.dart';
import '../../domain/public_profile_words.dart';

/// Where a typed handle stands: the shape rule here, then the server's
/// availability once typing pauses — the web's PublicPageCard and Edit my
/// page share the rule, and so do the app's two forms.
class HandleStatus {
  const HandleStatus({
    required this.typed,
    required this.problem,
    required this.ok,
    required this.checking,
    required this.changed,
  });

  /// The handle as it would be saved.
  final String typed;

  /// Why it cannot be used, in a sentence. Null when nothing is wrong yet.
  final String? problem;

  /// It can be saved: the shape holds and it is free (or it is the current
  /// one).
  final bool ok;
  final bool checking;

  /// It differs from the handle on record.
  final bool changed;
}

/// Reads [raw]'s status; asks the server about [settled] (the field's value
/// once typing paused) only when it differs from [current] and passes the
/// shape rule. [emptyProblem] is said for an empty field that changed.
HandleStatus watchHandleStatus(
  WidgetRef ref, {
  required String raw,
  required String? current,
  required String settled,
  String? emptyProblem,
}) {
  final String typed = normaliseHandle(raw);
  final HandleCheck local = checkHandle(typed);
  final bool changed = typed != (current ?? '');
  final bool needsCheck = local is HandleOk && changed && settled == typed;
  final AsyncValue<HandleAvailability>? asked = needsCheck
      ? ref.watch(handleAvailabilityProvider(settled))
      : null;
  final HandleAvailability? answer = asked?.value;
  final String? problem = typed.isEmpty
      ? (changed ? emptyProblem : null)
      : switch (local) {
          HandleProblem(:final String message) => message,
          HandleOk() when answer != null && !answer.available =>
            answer.message ?? 'That handle is taken. Try another.',
          HandleOk() => null,
        };
  return HandleStatus(
    typed: typed,
    problem: problem,
    ok: local is HandleOk && (!changed || answer?.available == true),
    checking: asked?.isLoading ?? false,
    changed: changed,
  );
}

/// LandingProfileEdit's "Page address": a 52px glass field with the mono
/// `plexaverse.com/` before the handle, and one line under it — the problem,
/// "is free", "Checking…", or the rule.
class HandleField extends StatelessWidget {
  const HandleField({
    required this.label,
    required this.controller,
    required this.status,
    required this.rule,
    this.focusNode,
    this.enabled = true,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final HandleStatus status;

  /// The line shown while nothing else is to be said.
  final String rule;
  final FocusNode? focusNode;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bool bad = status.problem != null;
    final (String help, Color color) = bad
        ? (status.problem!, LandingColors.error)
        : status.ok && status.changed && status.typed.isNotEmpty
        ? ('$kPublicProfileHost${status.typed} is free.', LandingColors.live)
        : status.checking
        ? ('Checking…', LandingColors.ink55)
        : (rule, LandingColors.ink55);
    final OutlineInputBorder edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(
        color: bad ? LandingColors.error : LandingColors.glassLine,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: LandingType.body(
            14,
            lineHeight: 20,
            color: LandingColors.ink62,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          textField: true,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textCapitalization: TextCapitalization.none,
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(40),
            ],
            cursorColor: LandingColors.white,
            style: LandingType.body(16, height: 1.25),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: LandingColors.glass,
              constraints: const BoxConstraints(minHeight: 52),
              contentPadding: const EdgeInsets.fromLTRB(2, 16, 18, 16),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: ExcludeSemantics(
                  child: Text(
                    kPublicProfileHost,
                    style: LandingType.mono(14, color: LandingColors.ink62),
                  ),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(),
              border: edge,
              enabledBorder: edge,
              disabledBorder: edge,
              focusedBorder: edge.copyWith(
                borderSide: BorderSide(
                  color: bad ? LandingColors.error : const Color(0x66FFFFFF),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Text(
            help,
            style: LandingType.body(13, height: 1.6, color: color),
          ),
        ),
      ],
    );
  }
}
