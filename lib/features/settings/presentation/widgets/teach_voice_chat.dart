import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/domain/chat_bubble.dart';
import '../../../plexa/presentation/widgets/chat_bubbles.dart';
import '../../application/teach_voice_controller.dart';

/// "Teach my voice" as a conversation with Plexa — the web's TeachVoiceChat,
/// opened from Settings → Your voice. A sheet from the foot of the screen;
/// the conversation state lives on [TeachVoiceController] and goes when the
/// sheet closes.
class TeachVoiceChat extends ConsumerStatefulWidget {
  const TeachVoiceChat({super.key});

  static Future<void> open(BuildContext context) => LandingSheet.show<void>(
    context,
    builder: (BuildContext _) => const TeachVoiceChat(),
  );

  @override
  ConsumerState<TeachVoiceChat> createState() => _TeachVoiceChatState();
}

class _TeachVoiceChatState extends ConsumerState<TeachVoiceChat> {
  // Held here, not in the composer: the dock swaps the composer for the
  // typing line on every Plexa reply, and the draft must survive that.
  final TextEditingController _draft = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(teachVoiceControllerProvider.notifier).start();
    });
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  Future<void> _send() async {
    final bool saved = await ref
        .read(teachVoiceControllerProvider.notifier)
        .submitSample(_draft.text);
    if (saved && mounted) _draft.clear();
  }

  @override
  Widget build(BuildContext context) {
    final TeachVoiceState s = ref.watch(teachVoiceControllerProvider);
    ref.listen(
      teachVoiceControllerProvider.select(
        (TeachVoiceState v) => (v.bubbles.length, v.typing),
      ),
      (_, _) => _toEnd(),
    );
    final MediaQueryData mq = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: 'Teach Plexa my writing voice',
        child: Container(
          height: mq.size.height * 0.86,
          decoration: const BoxDecoration(
            color: LandingColors.black,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: LandingColors.hairline),
              left: BorderSide(color: LandingColors.hairline),
              right: BorderSide(color: LandingColors.hairline),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: <Widget>[
                _Header(line: s.headerLine),
                const Divider(height: 1, color: LandingColors.hairline),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    children: <Widget>[
                      for (int i = 0; i < s.bubbles.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ChatBubbleView(
                            key: ValueKey<String>(s.bubbles[i].id),
                            bubble: s.bubbles[i],
                            isGroupStart:
                                i == 0 ||
                                s.bubbles[i - 1].role != s.bubbles[i].role,
                          ),
                        ),
                      if (s.typing)
                        TypingBubble(
                          collapseAvatar:
                              s.bubbles.isNotEmpty &&
                              s.bubbles.last.role == ChatRole.bot,
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: LandingColors.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: _dock(s),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dock(TeachVoiceState s) {
    final TeachVoiceController c = ref.read(
      teachVoiceControllerProvider.notifier,
    );
    if (s.typing) return const _Hint('Plexa is typing…');
    switch (s.step) {
      case TeachVoiceStep.greeting:
        return const _Hint('One moment…');
      case TeachVoiceStep.choice:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            PrimaryButton(
              label: 'Upload screenshots',
              icon: LandingIcons.image,
              onPressed: c.chooseScreenshots,
            ),
            GhostButton(label: 'Write a sample', onPressed: c.chooseWrite),
            if (s.canDecline)
              QuietButton(
                label: 'Not now',
                onPressed: () => Navigator.of(context).pop(),
              ),
          ],
        );
      case TeachVoiceStep.screenshots:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            PrimaryButton(
              label: 'Choose up to 5 screenshots',
              icon: LandingIcons.image,
              busy: s.sending,
              onPressed: s.sending ? null : c.pickScreenshots,
            ),
            QuietButton(label: 'Write instead', onPressed: c.chooseWrite),
          ],
        );
      case TeachVoiceStep.write:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: LandingField(
                label: 'Your writing',
                hideLabel: true,
                controller: _draft,
                placeholder: 'Type 2–3 sentences in your own voice…',
                multiline: true,
                minLines: 1,
                maxLines: 5,
                maxLength: 3000,
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(width: 10),
            PrimaryButton(
              label: 'Send',
              busy: s.sending,
              onPressed: s.sending ? null : _send,
            ),
          ],
        );
      case TeachVoiceStep.done:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            PrimaryButton(label: 'Teach me more', onPressed: c.teachMore),
            GhostButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
    child: Row(
      children: <Widget>[
        const BotAvatar(size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Plexa',
                style: LandingType.body(
                  14,
                  weight: FontWeight.w700,
                  color: LandingColors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                line,
                style: LandingType.mono(
                  11,
                  lineHeight: 15,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
        QuietButton(
          label: 'Close',
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: LandingSize.hit,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: LandingType.body(13, color: LandingColors.ink62),
      ),
    ),
  );
}
