import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/presentation/widgets/chat_bubbles.dart';
import '../../domain/onboarding_repository.dart';
import 'onboarding_glyphs.dart';
import '../../../../core/ui/motion/app_haptics.dart';

/// The thread's geometry, as the phone boards draw it (LandingOnb*): Plexa's
/// bubbles up to 88% of the column, the user's up to 78%, the user's face
/// 32px and Plexa's 36px.
class ChatLaneMetrics {
  const ChatLaneMetrics._();

  /// The column the thread is drawn in: the screen less its 16px gutters.
  static double column(BuildContext context) =>
      MediaQuery.sizeOf(context).width - LandingSize.gutter * 2;

  /// The widest a user bubble or a reply row may be.
  static double userWidth(BuildContext context) => column(context) * 0.78;

  /// The widest a Plexa bubble may be.
  static double botWidth(BuildContext context) => column(context) * 0.88;

  static const double botFace = 36;
  static const double userFace = 32;
}

/// A line split at its first sentence — the web's `splitAsk`: the question
/// as the heading, the rest as the paragraph under it. Joined back with one
/// space it is the line, character for character.
({String title, String? detail}) splitAsk(String line) {
  final RegExpMatch? m = RegExp(r'^(.+?[.?!])\s+(\S[\s\S]*)$').firstMatch(line);
  if (m == null) return (title: line, detail: null);
  return (title: m.group(1)!, detail: m.group(2));
}

/// Lines that report something that happened rather than something the user
/// said ("Opening LinkedIn…", "Connected as …"). The boards draw them in the
/// user's lane all the same; only a screen reader is not told "You:".
bool _isStatusLine(String text) =>
    text == 'Opening LinkedIn…' ||
    text == 'Connected' ||
    text.startsWith('Connected as ');

/// One line in the thread, in the landing look.
///
/// Plexa's: the mono "Plexa" over the first of a run, the glass bubble cut
/// at the top left. The user's: the lavender bubble cut at the top right,
/// their face beside the first of a run, and the green-dot chip under it
/// when the line carries one ("Uploaded", "Role set").
class ChatMessageRow extends StatelessWidget {
  const ChatMessageRow({
    required this.message,
    required this.grouped,
    this.showBotAvatar = true,
    this.userFace,
    super.key,
  });

  final ChatMessage message;

  /// The line before was in the same lane: no face and no "Plexa" again
  /// (a spacer keeps the column), so a run reads as one turn.
  final bool grouped;

  /// Plexa's avatar beside her lines. Off where she is on screen as the
  /// mascot — and the spacer goes with it. The web's `showBotAvatar`.
  final bool showBotAvatar;

  /// The user's face, beside the first of their run.
  final Widget? userFace;

  bool get _isBot => message.role == ChatRole.bot;

  @override
  Widget build(BuildContext context) {
    if (_isBot) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (showBotAvatar) ...<Widget>[
            grouped
                ? const _FaceSpacer(ChatLaneMetrics.botFace)
                : const PlexaAvatar(),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: ChatLaneMetrics.botWidth(context),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (!grouped) ...<Widget>[
                    const PlexaLabel(),
                    const SizedBox(height: 8),
                  ],
                  _BotBubble(text: message.text),
                  if (message.badge != null) ...<Widget>[
                    const SizedBox(height: 8),
                    LandingChip(label: message.badge!, dot: LandingColors.live),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    final bool status = _isStatusLine(message.text);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ChatLaneMetrics.userWidth(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Semantics(
                  label: status ? message.text : 'You: ${message.text}',
                  child: ExcludeSemantics(
                    child: UserBubble(text: message.text),
                  ),
                ),
                if (message.badge != null) ...<Widget>[
                  const SizedBox(height: 6),
                  LandingChip(label: message.badge!, dot: LandingColors.live),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (grouped || userFace == null)
          const _FaceSpacer(ChatLaneMetrics.userFace)
        else
          userFace!,
      ],
    );
  }
}

/// The mono "Plexa" over the first line of her run.
class PlexaLabel extends StatelessWidget {
  const PlexaLabel({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Plexa',
    style: LandingType.mono(13, lineHeight: 18, color: LandingColors.ink62),
  );
}

class _BotBubble extends StatefulWidget {
  const _BotBubble({required this.text});

  final String text;

  @override
  State<_BotBubble> createState() => _BotBubbleState();
}

class _BotBubbleState extends State<_BotBubble> {
  @override
  void initState() {
    super.initState();
    // Plexa replied: one tick, only soon after the user's own tap and once
    // per run of bubbles (the web's usePlexaReplyHaptic).
    AppHaptics.reply();
  }

  @override
  Widget build(BuildContext context) {
    final String text = widget.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Text(
        text,
        style: LandingType.body(15, height: 1.5, color: LandingColors.ink88),
      ),
    );
  }
}

/// The user's lavender bubble, cut at the top right.
class UserBubble extends StatelessWidget {
  const UserBubble({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: const BoxDecoration(
        gradient: LandingSurfaces.lavender,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(6),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Text(
        text,
        style: LandingType.body(
          15,
          weight: FontWeight.w700,
          height: 1.5,
          color: LandingColors.lavenderInk,
        ),
      ),
    );
  }
}

/// The current question, drawn as the page's heading (the web's current
/// ask): the mono "Plexa" over it unless the step leaves it bare, the
/// question in Manrope at the board's size, and the paragraph under it.
class OnboardingAsk extends StatelessWidget {
  const OnboardingAsk({
    required this.title,
    this.detail,
    this.label = true,
    this.size,
    super.key,
  });

  final String title;
  final String? detail;

  /// "Plexa" over it. Finishing up draws the line bare.
  final bool label;

  /// The board's size for this question (24, 26 or 28). Otherwise 28, or 24
  /// for a question over 60 characters.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final double fontSize = size ?? (title.length > 60 ? 24 : 28);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (label) ...<Widget>[const PlexaLabel(), const SizedBox(height: 8)],
          Semantics(
            header: true,
            child: Text(
              title,
              style: LandingType.display(fontSize, em: -0.04, height: 1.08),
            ),
          ),
          if (detail != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              detail!,
              style: LandingType.body(
                15,
                height: 1.7,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Plexa's avatar — the SAME one the Plexa chat uses, not a lookalike.
class PlexaAvatar extends StatelessWidget {
  const PlexaAvatar({super.key});

  @override
  Widget build(BuildContext context) =>
      const BotAvatar(size: ChatLaneMetrics.botFace);
}

/// The signed-in user's round photo beside their lines — their initials on
/// the kit's ring when there is no photo, and a glass disc with the person
/// glyph until the account has been read (never a stand-in name).
class OnboardingUserFace extends StatelessWidget {
  const OnboardingUserFace({this.url, this.name, super.key});

  final String? url;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final bool known =
        (url != null && url!.isNotEmpty) ||
        (name != null && name!.trim().isNotEmpty);
    return ExcludeSemantics(
      child: known
          ? AvatarFace(size: ChatLaneMetrics.userFace, url: url, name: name)
          : Container(
              width: ChatLaneMetrics.userFace,
              height: ChatLaneMetrics.userFace,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: LandingColors.glass,
                border: Border.all(color: LandingColors.glassLine),
              ),
              child: const LandingIcon(
                OnboardingGlyphs.user,
                size: 16,
                color: LandingColors.ink62,
              ),
            ),
    );
  }
}

/// Holds a face's column open on a grouped line, so the bubbles above and
/// below stay on the same edge.
class _FaceSpacer extends StatelessWidget {
  const _FaceSpacer(this.size);

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}

/// Plexa typing: three lavender dots in her glass bubble, each rising and
/// brightening a beat after the last (the web's 0.8 s, 0.18 s apart). Still
/// under reduced motion.
class TypingRow extends StatefulWidget {
  const TypingRow({
    required this.grouped,
    this.showBotAvatar = true,
    super.key,
  });

  final bool grouped;

  /// See [ChatMessageRow.showBotAvatar].
  final bool showBotAvatar;

  @override
  State<TypingRow> createState() => _TypingRowState();
}

class _TypingRowState extends State<TypingRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Plexa is typing',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            if (widget.showBotAvatar) ...<Widget>[
              widget.grouped
                  ? const _FaceSpacer(ChatLaneMetrics.botFace)
                  : const PlexaAvatar(),
              const SizedBox(width: 12),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: LandingColors.glass,
                border: Border.all(color: LandingColors.glassLine),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < 3; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 4),
                    _Dot(controller: _controller, index: i),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.controller, required this.index});

  final AnimationController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        if (!controller.isAnimating) {
          return Opacity(opacity: 0.6, child: child);
        }
        // y: [0, -4, 0] and opacity: [0.3, 1, 0.3], 0.18 s behind the last.
        final double phase = (controller.value - index * 0.225) % 1.0;
        final double t = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
        return Transform.translate(
          offset: Offset(0, -4 * t),
          child: Opacity(opacity: 0.3 + 0.7 * t, child: child),
        );
      },
      child: Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: LandingColors.lavender,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
