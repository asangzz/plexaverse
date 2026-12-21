import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/tour_anchor.dart';
import '../../domain/compose_draft.dart';
import '../../domain/compose_models.dart';
import '../compose_words.dart';
import 'compose_bits.dart';

/// The board's notes placeholder.
const String notesPlaceholder =
    'The problem, what you did, what changed (for example: a report you '
    'rebuilt).';

/// "What the post is for": Teach / Story / Opinion — optional, one at a time,
/// a second tap clears it. The web's `RoleChips`.
class RoleChips extends StatelessWidget {
  const RoleChips({
    required this.role,
    required this.onRoleChange,
    required this.disabled,
    super.key,
  });

  final PostRole? role;
  final ValueChanged<PostRole?> onRoleChange;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'What the post is for',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final PostRole r in PostRole.values)
            ChipToggle(
              label: r.label,
              pressed: role == r,
              showCheck: false,
              onPressed: disabled
                  ? null
                  : () => onRoleChange(role == r ? null : r),
            ),
        ],
      ),
    );
  }
}

/// "Your notes" — the night panel the post is written from (LandingCreate).
class NotesCard extends StatelessWidget {
  const NotesCard({
    required this.controller,
    required this.onChanged,
    required this.isGenerating,
    required this.hasContent,
    required this.canWrite,
    required this.onWrite,
    this.progress,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool isGenerating;

  /// The draft already holds text: the button reads Rewrite.
  final bool hasContent;

  /// There are notes to write from.
  final bool canWrite;
  final VoidCallback onWrite;

  /// "Generating post content...", "Designing your poster..." — null when idle.
  final String? progress;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.night,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ComposeMonoLabel('Your notes'),
          const SizedBox(height: 14),
          // What the Write tour's "Or just tell Plexa" points at.
          TourAnchor(
            id: 'write-composer',
            child: Semantics(
              textField: true,
              label: 'Your notes',
              hint:
                  'The more specific this is, the closer the result sounds '
                  'to you.',
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                enabled: !isGenerating,
                minLines: 4,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: LandingColors.white,
                style: LandingType.body(16, height: 1.6),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: notesPlaceholder,
                  hintMaxLines: 4,
                  hintStyle: LandingType.body(
                    16,
                    height: 1.6,
                    color: LandingColors.ink55,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Wraps rather than squeezes: a pill's label never breaks.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              // Every AI write also designs a portrait poster.
              const LandingChip(label: 'Poster · 4:5'),
              TourAnchor(
                id: 'create-generate',
                child: GhostButton(
                  label: isGenerating
                      ? 'Writing…'
                      : hasContent
                      ? 'Rewrite'
                      : 'Write it',
                  size: LandingButtonSize.lg,
                  busy: isGenerating,
                  onPressed: canWrite && !isGenerating ? onWrite : null,
                ),
              ),
            ],
          ),
          // One live line, always mounted, so the first message is read out.
          Semantics(
            liveRegion: true,
            child: progress == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      _ellipsis(progress!),
                      style: LandingType.body(
                        13,
                        height: 1.6,
                        color: const Color(0xCCFFFFFF),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The controller writes "..."; the boards write "…".
String _ellipsis(String s) =>
    s.endsWith('...') ? '${s.substring(0, s.length - 3)}…' : s;

/// "How Plexa writes it" — tone, length, the poster's style and a reference
/// post. The web's `WritingOptions`, a glass fieldset under the notes.
class WritingOptions extends StatelessWidget {
  const WritingOptions({
    required this.tone,
    required this.onToneChange,
    required this.length,
    required this.onLengthChange,
    required this.posterStyles,
    required this.posterTag,
    required this.onPosterTagChange,
    required this.referenceController,
    required this.showReference,
    required this.onShowReferenceChange,
    required this.isGenerating,
    super.key,
  });

  final ComposeTone tone;
  final ValueChanged<ComposeTone> onToneChange;
  final ComposeLength length;
  final ValueChanged<ComposeLength> onLengthChange;

  /// Only the styles the server can draw (`live > 0`).
  final List<PosterTagOption> posterStyles;
  final String? posterTag;
  final ValueChanged<String?> onPosterTagChange;
  final TextEditingController referenceController;
  final bool showReference;
  final ValueChanged<bool> onShowReferenceChange;
  final bool isGenerating;

  @override
  Widget build(BuildContext context) {
    VoidCallback? gate(VoidCallback f) => isGenerating ? null : f;
    return Semantics(
      container: true,
      label: 'How Plexa writes it',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(LandingSize.panelRadius),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const ComposeMonoLabel('How Plexa writes it'),
              const SizedBox(height: 4),
              Text(
                'The more specific your notes, the closer the post sounds '
                'to you.',
                style: LandingType.small,
              ),
              const SizedBox(height: 16),
              _Group(
                label: 'Tone',
                children: <Widget>[
                  for (final ComposeTone t in ComposeTone.values)
                    ChipToggle(
                      label: t.label,
                      pressed: tone == t,
                      showCheck: false,
                      onPressed: gate(() => onToneChange(t)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _Group(
                label: 'Length',
                children: <Widget>[
                  for (final ComposeLength l in ComposeLength.values)
                    ChipToggle(
                      label: l.label,
                      pressed: length == l,
                      showCheck: false,
                      onPressed: gate(() => onLengthChange(l)),
                    ),
                ],
              ),
              if (posterStyles.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                _Group(
                  label: 'Poster style',
                  children: <Widget>[
                    ChipToggle(
                      label: 'None',
                      pressed: posterTag == null,
                      showCheck: false,
                      onPressed: gate(() => onPosterTagChange(null)),
                    ),
                    for (final PosterTagOption o in posterStyles)
                      ChipToggle(
                        label: o.label,
                        pressed: posterTag == o.tag,
                        showCheck: false,
                        onPressed: gate(() => onPosterTagChange(o.tag)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              if (!showReference)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: const Offset(-16, 0),
                    child: QuietButton(
                      label: 'Use a post as a reference',
                      icon: LandingIcons.plus,
                      onPressed: gate(() => onShowReferenceChange(true)),
                    ),
                  ),
                )
              else
                _Reference(
                  controller: referenceController,
                  enabled: !isGenerating,
                  onRemove: () {
                    referenceController.clear();
                    onShowReferenceChange(false);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: LandingType.body(
                  13,
                  weight: FontWeight.w600,
                  color: LandingColors.ink62,
                ),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Reference extends StatelessWidget {
  const _Reference({
    required this.controller,
    required this.enabled,
    required this.onRemove,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Reference post', style: LandingType.fieldLabel),
            ),
            Transform.translate(
              offset: const Offset(16, 0),
              child: QuietButton(
                label: 'Remove',
                onPressed: enabled ? onRemove : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LandingField(
          label: 'Reference post',
          hideLabel: true,
          controller: controller,
          enabled: enabled,
          multiline: true,
          minLines: 4,
          maxLines: 8,
          placeholder: 'Paste a post whose structure you want to borrow…',
          hint:
              'I’ll borrow its shape and pacing for this post only — not its '
              'words, and not your saved voice.',
        ),
      ],
    );
  }
}
