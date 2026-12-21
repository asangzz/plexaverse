import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/links/plexaverse.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../../../core/ui/widgets/open_link.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../levels_page_words.dart';

/// The card a level opens, across the lane under its disc (LandingMain,
/// LandingLevelsStates1, LandingLevelsSkips; the web's `NodeCard.tsx`).
///
/// ## A locked level still opens its card
///
/// Tapping a future day and seeing nothing would read as broken. The card
/// says what the level holds and what it pays, and its button is disabled —
/// the one thing a locked level cannot do is start. A level of today waiting
/// on an earlier one says which: its detail is the server's "Unlocks after
/// Lesson part 3 of 3".
///
/// ## Where the button goes is not decided here
///
/// [onOpen] is the chain's, which dispatches on the level's kind. The card
/// only decides whether there is anywhere to go ([canOpen]).
///
/// ## The current level can be skipped — after saying what it costs
///
/// The one node the server marks `canSkip` carries "Skip this level" under
/// its button (owner, 17 Nov 2026). It first turns the card into the
/// boards' confirm step: what the skip costs, in the learner's own figures
/// ([skipConsequences]), then "Skip for now" or "Go back". [skipHidden]
/// covers a card opened again within the double-tap guard's window.
///
/// ## A removed claim links to its appeal
///
/// A revoked level's card offers "See removed claims and appeals" — the web
/// page, opened in the browser (the app has no appeal form of its own).
class NodeCard extends ConsumerStatefulWidget {
  const NodeCard({
    required this.node,
    required this.dayName,
    required this.onOpen,
    this.onSkip,
    this.onClose,
    this.skipping = false,
    this.skipError,
    this.skipHidden = false,
    this.level,
    this.streak,
    super.key,
  });

  final PathNode node;

  /// "Wed · Day 17" — the kicker's first part.
  final String dayName;

  /// Its number in the day — "Level 2" in the kicker. Null leaves it out.
  final int? level;
  final VoidCallback onOpen;

  /// Skip this level, once confirmed. Null: no Skip on this card.
  final VoidCallback? onSkip;

  /// Escape closes the card.
  final VoidCallback? onClose;

  /// The skip is being sent.
  final bool skipping;

  /// The server's sentence for a refused skip of this level.
  final String? skipError;

  /// The double-tap guard is cooling down after a skip: no Skip right now.
  final bool skipHidden;

  /// The learner's days in a row, for what skipping a lesson part costs.
  final int? streak;

  @override
  ConsumerState<NodeCard> createState() => _NodeCardState();
}

const Color _wrong = Color(0xFFFF9592);

class _NodeCardState extends ConsumerState<NodeCard> {
  bool _confirming = false;

  @override
  void didUpdateWidget(NodeCard old) {
    super.didUpdateWidget(old);
    if (old.node.id != widget.node.id) _confirming = false;
  }

  /// A level outside the gate (open all week, the follow level) is never
  /// skipped, even were the server to mark it.
  bool get _showSkip =>
      widget.node.canSkip &&
      !isOutsideGate(widget.node) &&
      !widget.skipHidden &&
      widget.onSkip != null;

  void _escape() {
    if (_confirming) return setState(() => _confirming = false);
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final Widget card = _confirming && _showSkip
        ? _confirm(context)
        : _card(context);
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _escape,
      },
      child: Focus(
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          scopesRoute: false,
          child: card,
        ),
      ),
    );
  }

  /// The card over the lane: black under its tone, so no disc shows
  /// through, with the boards' drop shadow.
  Widget _frame({required PanelTone tone, required Widget child}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: LandingColors.black,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0xF2000000),
              offset: Offset(0, 24),
              blurRadius: 60,
              spreadRadius: -20,
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          child: LandingPanel(
            tone: tone,
            radius: 24,
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      );

  Widget _error() => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      liveRegion: true,
      child: SizedBox(
        width: double.infinity,
        child: Text(
          widget.skipError!,
          textAlign: TextAlign.center,
          style: LandingType.body(13, color: _wrong),
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) {
    final PathNode node = widget.node;
    final bool opens = canOpen(node);
    final bool earned = isFinished(node.state);
    final String kicker = <String>[
      widget.dayName,
      if (widget.level != null) 'Level ${widget.level}',
      cardKindWord(node.kind),
    ].where((String s) => s.isNotEmpty).join(' · ');
    final TextStyle line = LandingType.body(
      14,
      height: 1.5,
      color: LandingColors.ink88,
    );

    return _frame(
      tone: PanelTone.ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            kicker,
            style: LandingType.mono(
              12,
              lineHeight: 16,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              node.title,
              style: LandingType.display(
                18,
                weight: FontWeight.w800,
                height: 1.25,
              ),
            ),
          ),
          if (node.detail case final String detail
              when detail.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(detail, style: line.copyWith(color: LandingColors.ink62)),
          ],
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(text: nodeStateWord(node)),
                if (node.points > 0) ...<InlineSpan>[
                  const TextSpan(text: ' · '),
                  TextSpan(
                    text: '+${formatCount(node.points)} XP',
                    style: earned
                        ? const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: LandingColors.xp,
                          )
                        : const TextStyle(color: LandingColors.ink62),
                  ),
                ],
              ],
            ),
            style: line,
          ),
          const SizedBox(height: 16),
          if (opens)
            _WhitePill(label: actionWord(node), onTap: widget.onOpen)
          else
            _DisabledPill(
              node.state == PathNodeState.locked ? 'Locked' : 'Nothing to open',
            ),
          if (_showSkip) ...<Widget>[
            const SizedBox(height: 6),
            _UnderlinedLink(
              label: kSkipLabel,
              hint: kSkipNote,
              onTap: widget.skipping
                  ? null
                  : () => setState(() => _confirming = true),
            ),
            SizedBox(
              width: double.infinity,
              child: Text(
                kSkipNote,
                textAlign: TextAlign.center,
                style: LandingType.body(
                  13,
                  height: 1.55,
                  color: LandingColors.ink62,
                ),
              ),
            ),
          ],
          if (node.state == PathNodeState.revoked) ...<Widget>[
            const SizedBox(height: 6),
            _UnderlinedLink(
              label: 'See removed claims and appeals',
              link: true,
              onTap: () =>
                  openLinkAndReport(context, ref, plexaverseLevelsAppealsUrl),
            ),
          ],
          if (widget.skipError != null) _error(),
        ],
      ),
    );
  }

  Widget _confirm(BuildContext context) {
    final PathNode node = widget.node;
    final int? level = widget.level;
    final String? xp = node.points > 0
        ? '${formatCount(node.points)} XP'
        : (node.kind == PathNodeKind.planWeek ? '0 XP' : null);
    final String kicker = <String>[
      if (level != null) 'Level $level',
      node.title,
      ?xp,
    ].join(' · ');
    return _frame(
      tone: PanelTone.night,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            kicker,
            style: LandingType.mono(
              13,
              height: 1.35,
              color: LandingColors.lavender,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              level != null
                  ? 'Skip Level $level for now?'
                  : 'Skip this level for now?',
              style: LandingType.display(
                22,
                weight: FontWeight.w800,
                height: 1.08,
                em: -0.035,
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (final (int i, String l) in skipConsequences(
            node,
            streak: widget.streak,
          ).indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            Text(
              l,
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: widget.skipping ? 'Skipping…' : 'Skip for now',
            busy: widget.skipping,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: widget.skipping ? null : widget.onSkip,
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: QuietButton(
              label: 'Go back',
              onPressed: () => setState(() => _confirming = false),
            ),
          ),
          if (widget.skipError != null) _error(),
        ],
      ),
    );
  }
}

/// The card's white action pill, 44px tall.
class _WhitePill extends StatelessWidget {
  const _WhitePill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (BuildContext context, bool pressed) => AnimatedOpacity(
      opacity: pressed ? 0.85 : 1,
      duration: const Duration(milliseconds: 120),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: LandingColors.white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: LandingType.display(
            15,
            weight: FontWeight.w700,
            color: LandingColors.lavenderInk,
          ),
        ),
      ),
    ),
  );
}

/// A level that does not open: a dimmed glass pill.
class _DisabledPill extends StatelessWidget {
  const _DisabledPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: false,
    label: label,
    excludeSemantics: true,
    child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Text(
        label,
        style: LandingType.display(
          15,
          weight: FontWeight.w700,
          color: LandingColors.ink62,
        ),
      ),
    ),
  );
}

/// "Skip this level", "See removed claims and appeals": an underlined line,
/// 44px tall.
class _UnderlinedLink extends StatelessWidget {
  const _UnderlinedLink({
    required this.label,
    required this.onTap,
    this.hint,
    this.link = false,
  });

  final String label;
  final String? hint;
  final bool link;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: !link,
    link: link,
    enabled: onTap != null,
    label: label,
    hint: hint,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        alignment: Alignment.center,
        child: Opacity(
          opacity: onTap == null ? 0.6 : 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style:
                LandingType.body(
                  14,
                  weight: FontWeight.w600,
                  color: LandingColors.ink88,
                ).copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: const Color(0x66FFFFFF),
                ),
          ),
        ),
      ),
    ),
  );
}
