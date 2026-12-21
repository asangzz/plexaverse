import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/studio_editor_controller.dart';
import '../../application/studio_editor_state.dart';
import '../../domain/ai_designer.dart';
import '../../domain/studio_design.dart';
import 'design_canvas.dart';
import 'studio_shared.dart';

/// **AI Designer** — the web's `AIDesignerPanel`, as a sheet.
///
/// On the web this is one of two 280px rails flanking the canvas. Two rails do
/// not fit a 375px viewport, so on a phone it is a sheet opened from the
/// header: the conversation scrolls, the composer is pinned above the
/// keyboard, and each assistant turn that produced a design shows it and
/// offers to use it.
///
/// **Applying is a tap, never automatic.** The model rewrites the whole poster
/// each turn; adopting a suggestion the moment it lands would throw away
/// whatever the user had just typed into their text layers. The web has the
/// same Apply button for the same reason.
///
/// The web also accepts reference-image attachments (it downscales them to
/// 1024px and sends them as data URLs). That needs a photo picker the app does
/// not ship; the sheet says so rather than showing a paperclip that opens
/// nothing.
class AiDesignerSheet extends ConsumerStatefulWidget {
  const AiDesignerSheet({required this.designId, super.key});

  final String designId;

  @override
  ConsumerState<AiDesignerSheet> createState() => _AiDesignerSheetState();
}

class _AiDesignerSheetState extends ConsumerState<AiDesignerSheet> {
  final TextEditingController _input = TextEditingController();

  /// The web's own starter prompts, verbatim.
  static const List<String> _suggestions = <String>[
    'Instagram post announcing an AI webinar',
    'Bold product launch poster — neon + black',
    'Minimal quote poster in cream & charcoal',
    'Gold price drop alert with glitchy tech vibe',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<AiDesignerTurn> turns = ref.watch(
      aiDesignerProvider(widget.designId),
    );
    final bool busy = turns.any((AiDesignerTurn t) => t.pending);

    return StudioSheet(
      padBottomInset: true,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(child: LandingLabel('AI Designer', size: 13)),
            if (turns.isNotEmpty)
              LandingIconButton(
                glyph: LandingIcons.close,
                label: 'Clear the conversation',
                tone: LandingIconButtonTone.ghost,
                onPressed: () => ref
                    .read(aiDesignerProvider(widget.designId).notifier)
                    .clear(),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (turns.isEmpty) ...<Widget>[
          const StudioHeading(label: 'Start here', title: 'Describe a poster.'),
          const SizedBox(height: 8),
          Text(
            'It writes the whole design — page, shapes, words and images. You '
            'decide whether to use it.',
            style: studioBodyStyle,
          ),
          const SizedBox(height: 20),
          const LandingLabel('Try', size: 13),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String suggestion in _suggestions)
                ChipToggle(
                  label: suggestion,
                  pressed: false,
                  showCheck: false,
                  onPressed: () => _input.text = suggestion,
                ),
            ],
          ),
        ] else
          for (final AiDesignerTurn turn in turns) ...<Widget>[
            _TurnBubble(turn: turn, designId: widget.designId),
            const SizedBox(height: 12),
          ],

        const SizedBox(height: 20),
        LandingField(
          label: 'Your prompt',
          hideLabel: true,
          controller: _input,
          placeholder: busy ? 'Designing…' : 'Describe the poster…',
          enabled: !busy,
          multiline: true,
          minLines: 2,
          maxLines: 4,
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Send',
          expand: true,
          busy: busy,
          onPressed: busy ? null : _send,
        ),

        const SizedBox(height: 20),
        const StudioUnavailable(
          title: 'Attaching a reference image',
          reason:
              'The web lets you drop a screenshot for the model to copy. '
              'The mobile designer endpoint takes a prompt only, so there is '
              'nowhere to send one yet.',
        ),
      ],
    );
  }

  void _send() {
    final String prompt = _input.text.trim();
    if (prompt.isEmpty) return;

    final StudioEditorState? editor = ref
        .read(studioEditorProvider(widget.designId))
        .value;

    _input.clear();
    ref
        .read(aiDesignerProvider(widget.designId).notifier)
        .send(
          prompt,
          canvas: editor?.data.canvas ?? const StudioCanvas(),
          // Sending the current design is what makes "make it more minimal"
          // mean anything — without it every turn starts from nothing.
          currentDesign: editor?.data,
        );
  }
}

/// One turn.
///
/// The user's turns sit on the right in the kit's lavender bubble (the
/// boards' own message colour); the designer's on the left in glass, with a
/// dot that names how the turn went.
class _TurnBubble extends ConsumerWidget {
  const _TurnBubble({required this.turn, required this.designId});

  final AiDesignerTurn turn;
  final String designId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (turn.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.8,
          ),
          child: Semantics(
            label: 'You',
            child: LandingPanel(
              tone: PanelTone.lavender,
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                turn.content,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w600,
                  height: 1.45,
                  color: LandingColors.lavenderInk,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (turn.pending) {
      return Semantics(
        liveRegion: true,
        child: StudioCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              const StudioDot(LandingColors.lavender),
              const SizedBox(width: 10),
              Text('Designing your poster…', style: studioBodyStyle),
            ],
          ),
        ),
      );
    }

    return StudioCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StudioDot(turn.failed ? LandingColors.error : LandingColors.live),
              const SizedBox(width: 10),
              const Expanded(child: LandingLabel('AI Designer', size: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              turn.content,
              style: turn.failed
                  ? studioErrorStyle
                  : LandingType.body(
                      15,
                      height: 1.5,
                      color: LandingColors.ink88,
                    ),
            ),
          ),
          if (turn.design != null) ...<Widget>[
            const SizedBox(height: 14),
            DesignCanvas(data: turn.design!),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Use this design',
              expand: true,
              onPressed: () {
                ref
                    .read(studioEditorProvider(designId).notifier)
                    .applyDesign(turn.design!);
                Navigator.of(context).pop();
              },
            ),
          ],
        ],
      ),
    );
  }
}
