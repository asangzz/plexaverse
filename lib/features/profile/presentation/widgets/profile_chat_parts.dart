import 'package:flutter/material.dart';

import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/motion/app_haptics.dart';
import '../../../onboarding/presentation/widgets/chat_lane.dart';
import '../../domain/profile_steps.dart';

/// The pieces every LinkedIn profile step's chat is drawn with (the web's
/// components/contest/tasks/profile/chat.tsx and controls.tsx): Plexa's
/// question, her short notes, what the learner said, the text to copy, the
/// LinkedIn steps and the "ask Plexa to change it" row.

/// One line of the step's conversation.
class StepChatLine {
  const StepChatLine.plexa(this.text, {this.lead}) : you = false;
  const StepChatLine.you(this.text) : you = true, lead = null;

  final bool you;
  final String? lead;
  final String text;
}

/// The four steps as one bar (the web's StepProgress): a done step white,
/// the step on screen filling lavender as far as its questions have gone
/// ([progress], 0–1), the rest dim. Read as "Profile as a landing page, 4
/// steps".
class StepProgressBar extends StatelessWidget {
  const StepProgressBar({
    required this.view,
    required this.step,
    this.progress = 0,
    super.key,
  });

  final ProfileLevelsView? view;
  final String step;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final double fill = progress.clamp(0.0, 1.0);
    final List<String> spoken = <String>[];
    final List<Widget> bars = <Widget>[];
    for (int i = 0; i < profileStepOrder.length; i++) {
      final String s = profileStepOrder[i];
      final bool current = s == step;
      final bool done = view?.isDone(s) ?? false;
      final double width = current
          ? (done ? 1 : (fill < 0.08 ? 0.08 : fill))
          : done
          ? 1
          : 0;
      spoken.add(
        '${i + 1} ${profileStepWord(s)}'
        '${current && (view?.isToday(s) ?? false) ? ' · today' : ''}'
        '${done ? ', done' : ''}',
      );
      if (i > 0) bars.add(const SizedBox(width: 6));
      bars.add(
        Expanded(
          child: Container(
            height: 6,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: LandingColors.dockTile,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                widthFactor: width,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: current && !done
                        ? LandingColors.lavender
                        : LandingColors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      label: 'Profile as a landing page, 4 steps: ${spoken.join('; ')}',
      child: ExcludeSemantics(child: Row(children: bars)),
    );
  }
}

/// Plexa's question for the stage, and what goes under it.
class PlexaAsks extends StatelessWidget {
  const PlexaAsks({
    required this.title,
    this.sub,
    this.said,
    this.children = const <Widget>[],
    super.key,
  });

  final String title;
  final String? sub;

  /// What the learner answered before this question, drawn as their bubble.
  final String? said;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _ReplyTick(child: _column(context));

  Widget _column(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (said != null && said!.trim().isNotEmpty) ...<Widget>[
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              label: 'You: $said',
              child: ExcludeSemantics(child: UserBubble(text: said!)),
            ),
          ),
          const SizedBox(height: 16),
        ],
        OnboardingAsk(title: title, detail: sub, size: 24),
        for (final Widget c in children) ...<Widget>[
          const SizedBox(height: 16),
          c,
        ],
      ],
    );
  }
}

/// A short line from Plexa under the question: a change made, a problem.
class PlexaNote extends StatelessWidget {
  const PlexaNote({required this.text, this.lead, this.after, super.key});

  final String? lead;
  final String text;

  /// A link under it ("Add a story").
  final Widget? after;

  @override
  Widget build(BuildContext context) => _ReplyTick(child: _note());

  Widget _note() {
    return Semantics(
      liveRegion: true,
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  if (lead != null)
                    TextSpan(
                      text: '$lead ',
                      style: LandingType.body(15, weight: FontWeight.w600),
                    ),
                  TextSpan(text: text),
                ],
              ),
              style: LandingType.body(
                15,
                height: 1.55,
                color: LandingColors.ink88,
              ),
            ),
            if (after != null) ...<Widget>[const SizedBox(height: 8), after!],
          ],
        ),
      ),
    );
  }
}

/// The conversation so far: the learner's asks and Plexa's answers.
class StepChatLines extends StatelessWidget {
  const StepChatLines(this.lines, {super.key});

  final List<StepChatLine> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final StepChatLine l in lines) ...<Widget>[
          if (l.you)
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                label: 'You: ${l.text}',
                child: ExcludeSemantics(child: UserBubble(text: l.text)),
              ),
            )
          else
            PlexaNote(lead: l.lead, text: l.text),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// A mono caption over a panel ("Your new headline").
class PanelCaption extends StatelessWidget {
  const PanelCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: LandingType.mono(12, em: 0.04, color: LandingColors.ink62),
    ),
  );
}

/// Copies [text] and says so; a failed copy is said too.
Future<void> copyStepText(
  BuildContext context,
  String text, {
  String said = 'Copied.',
}) async {
  try {
    await ClipboardPolicy.copyNonSensitive(text);
    if (context.mounted) showLandingToast(context, said);
  } on Object {
    if (context.mounted) {
      showLandingToast(
        context,
        'Copy did not work. Select the text and copy it.',
      );
    }
  }
}

/// The text the learner will paste, selectable, with a copy button.
class CopyPanel extends StatelessWidget {
  const CopyPanel({
    required this.caption,
    required this.text,
    this.copyLabel = 'Copy',
    this.meta,
    this.below = const <Widget>[],
    super.key,
  });

  final String caption;
  final String text;
  final String copyLabel;

  /// "172 of 220" under the text.
  final String? meta;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PanelCaption(caption),
          const SizedBox(height: 10),
          SelectableText(
            text,
            style: LandingType.body(
              16,
              height: 1.55,
              color: LandingColors.white,
            ),
          ),
          if (meta != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              meta!,
              style: LandingType.mono(12, color: LandingColors.ink62),
            ),
          ],
          const SizedBox(height: 14),
          GhostButton(
            label: copyLabel,
            icon: LandingIcons.copy,
            onPressed: () => copyStepText(context, text),
          ),
          for (final Widget b in below) ...<Widget>[
            const SizedBox(height: 14),
            b,
          ],
        ],
      ),
    );
  }
}

/// "Do this on LinkedIn", numbered.
class PasteSteps extends StatelessWidget {
  const PasteSteps(this.steps, {super.key});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              label: '${i + 1}. ${steps[i]}',
              child: ExcludeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: LandingColors.glassLine),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: LandingType.mono(12, color: LandingColors.ink88),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        steps[i],
                        style: LandingType.body(
                          15,
                          height: 1.5,
                          color: LandingColors.ink88,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A quick ask to Plexa ("Shorter").
class AskChip {
  const AskChip(this.label, this.onPressed);

  final String label;
  final VoidCallback onPressed;
}

/// "Ask Plexa to change it": the quick asks and a line of one's own.
class AskPlexaRow extends StatelessWidget {
  const AskPlexaRow({
    required this.controller,
    required this.onSend,
    this.chips = const <AskChip>[],
    this.busy = false,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSend;
  final List<AskChip> chips;
  final bool busy;

  void _send() {
    final String t = controller.text.trim();
    if (t.isEmpty || busy) return;
    controller.clear();
    onSend(t);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (chips.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final AskChip c in chips)
                ChipToggle(
                  label: c.label,
                  pressed: false,
                  showCheck: false,
                  onPressed: busy ? null : c.onPressed,
                ),
            ],
          ),
        const SizedBox(height: 12),
        LandingField(
          label: 'Ask Plexa to change it',
          hideLabel: true,
          controller: controller,
          placeholder: 'Ask Plexa to change it',
          maxLength: refineInstructionMax,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          enabled: !busy,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: QuietButton(
            label: busy ? 'Plexa is changing it…' : 'Send',
            busy: busy,
            onPressed: busy ? null : _send,
          ),
        ),
      ],
    );
  }
}

/// A row of quiet actions under a stage ("Change my pick", Skip).
class QuietActions extends StatelessWidget {
  const QuietActions(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 16,
    runSpacing: 4,
    children: children,
  );
}

/// Plexa working: three bars, read once as [label].
class StepLoading extends StatelessWidget {
  const StepLoading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: LandingSkeletonGroup(
      label: label,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingSkeleton(),
          SizedBox(height: 10),
          LandingSkeleton(width: 220),
          SizedBox(height: 10),
          LandingSkeleton(width: 160),
        ],
      ),
    ),
  );
}

/// Plexa replied: one tick, only soon after the learner's own tap and once
/// per run of bubbles (the web's `usePlexaReplyHaptic` in PlexaAsks and
/// PlexaBubble).
class _ReplyTick extends StatefulWidget {
  const _ReplyTick({required this.child});

  final Widget child;

  @override
  State<_ReplyTick> createState() => _ReplyTickState();
}

class _ReplyTickState extends State<_ReplyTick> {
  @override
  void initState() {
    super.initState();
    AppHaptics.reply();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
