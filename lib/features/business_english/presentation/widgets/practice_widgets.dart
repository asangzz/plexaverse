import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/coach_state.dart';
import '../../domain/practice.dart';

/// `m:ss`.
String clockLabel(int seconds) {
  final int m = seconds ~/ 60;
  final int s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// The web's mic-off icon, as a board-style line glyph.
const LandingGlyph micOffGlyph = LandingGlyph(
  '<path d="M3 3l18 18"/><path d="M9 9v2a3 3 0 0 0 5.1 2.1"/>'
  '<path d="M15 9.3V5a3 3 0 0 0-5.9-.7"/>'
  '<path d="M19 10v1a7 7 0 0 1-.6 2.8M5 10v1a7 7 0 0 0 11.2 5.6"/>'
  '<path d="M12 18v4"/>',
  stroke: 1.8,
);

const LandingGlyph _hangUpGlyph = LandingGlyph(
  '<path d="M3 15.5c5-4.7 13-4.7 18 0l-2.4 2.4-3.3-1.6v-2.6a10 10 0 0 0-6.6 0'
  'v2.6l-3.3 1.6z"/>',
  stroke: 1.8,
);

/// The web's KIND_STYLE, on the Landing palette.
Color upgradeKindColor(String kind) => switch (kind) {
  'grammar' => LandingColors.xp,
  'vocabulary' => LandingColors.sky,
  'tone' => LandingColors.magenta,
  'clarity' => LandingColors.live,
  _ => LandingColors.lavender,
};

class PracticeStat extends StatelessWidget {
  const PracticeStat({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $value',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingLabel(label, size: 12),
          const SizedBox(height: 4),
          Text(value, style: LandingType.display(22, weight: FontWeight.w800)),
        ],
      ),
    ),
  );
}

/// One phrase Plexa suggested: what was said, struck through; the better line;
/// why.
class UpgradeCard extends StatelessWidget {
  const UpgradeCard({required this.upgrade, this.meta, super.key});

  final PracticeUpgrade upgrade;
  final String? meta;

  @override
  Widget build(BuildContext context) {
    final Color kind = upgradeKindColor(upgrade.kind);
    return Semantics(
      container: true,
      label:
          '${upgrade.kind}. You said: ${upgrade.said}. Better: '
          '${upgrade.better}. ${upgrade.why}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: kind.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    upgrade.kind,
                    style: LandingType.mono(12, color: kind),
                  ),
                ),
                if (meta != null) ...<Widget>[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      meta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: LandingType.body(12, color: LandingColors.ink50),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              upgrade.said,
              style: LandingType.body(14, color: LandingColors.ink50).copyWith(
                decoration: TextDecoration.lineThrough,
                decorationColor: LandingColors.red.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              upgrade.better,
              style: LandingType.body(
                15,
                weight: FontWeight.w700,
                color: LandingColors.live,
              ),
            ),
            if (upgrade.why.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                upgrade.why,
                style: LandingType.body(
                  13,
                  height: 1.45,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ScenarioTile extends StatelessWidget {
  const ScenarioTile({
    required this.scenario,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final PracticeScenario scenario;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    selected: selected,
    builder: (BuildContext context, bool pressed) => AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: selected ? LandingSurfaces.lavender : null,
        color: selected
            ? null
            : (pressed ? LandingColors.ghostHover : LandingColors.glass),
        borderRadius: BorderRadius.circular(20),
        border: selected ? null : Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  scenario.label,
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    color: selected
                        ? LandingColors.lavenderInk
                        : LandingColors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  scenario.blurb,
                  style: LandingType.body(
                    13,
                    height: 1.4,
                    color: selected
                        ? LandingColors.lavenderInk.withValues(alpha: 0.75)
                        : LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            const LandingIcon(
              LandingIcons.check,
              color: LandingColors.lavenderInk,
            ),
        ],
      ),
    ),
  );
}

/// The red End call button. The kit has no destructive button, so it is drawn
/// here on the kit's pressable with the kit's red.
class HangUpButton extends StatelessWidget {
  const HangUpButton({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onPressed,
    builder: (BuildContext context, bool pressed) => Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed
              ? LandingColors.red.withValues(alpha: 0.8)
              : LandingColors.red,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const LandingIcon(_hangUpGlyph, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'End call',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LandingType.button,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Plexa's presence on the call: breathes while it talks, glows green while
/// the user does. Still under reduced motion.
class PlexaOrb extends StatefulWidget {
  const PlexaOrb({
    required this.coachSpeaking,
    required this.userSpeaking,
    required this.connecting,
    super.key,
  });

  final bool coachSpeaking;
  final bool userSpeaking;
  final bool connecting;

  @override
  State<PlexaOrb> createState() => _PlexaOrbState();
}

class _PlexaOrbState extends State<PlexaOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _moving =>
      widget.coachSpeaking || widget.userSpeaking || widget.connecting;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PlexaOrb old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_moving && !still) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color glow = widget.userSpeaking
        ? LandingColors.live
        : LandingColors.violet;
    return ExcludeSemantics(
      child: SizedBox(
        width: 144,
        height: 144,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (BuildContext context, Widget? _) {
            final double t = Curves.easeInOut.transform(_pulse.value);
            final double scale = widget.coachSpeaking
                ? 1 + 0.08 * t
                : widget.connecting
                ? 1 - 0.04 * t
                : widget.userSpeaking
                ? 1.04
                : 1;
            return Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Container(
                  width: 144,
                  height: 144,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: glow.withValues(alpha: 0.30 + 0.25 * t),
                        blurRadius: 48,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          LandingColors.nightGlow1,
                          LandingColors.nightGlow2,
                          LandingColors.nightGlow3,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The live transcript. Not saved; a live region so a screen reader hears
/// each turn.
class LiveTranscript extends StatelessWidget {
  const LiveTranscript({required this.turns, super.key});

  final List<CoachTurn> turns;

  @override
  Widget build(BuildContext context) {
    if (turns.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          'The conversation will appear here.',
          style: LandingType.body(14, color: LandingColors.ink45),
        ),
      );
    }
    final List<CoachTurn> shown = turns.length > 12
        ? turns.sublist(turns.length - 12)
        : turns;
    return Semantics(
      liveRegion: true,
      child: Column(
        children: <Widget>[
          for (final CoachTurn t in shown)
            Align(
              alignment: t.isYou ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                constraints: const BoxConstraints(maxWidth: 280),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: t.isYou
                      ? LandingColors.violet.withValues(alpha: 0.30)
                      : LandingColors.glass,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Opacity(
                  opacity: t.finalText ? 1 : 0.7,
                  child: Text(
                    t.text.isEmpty ? '…' : t.text,
                    style: LandingType.body(14, height: 1.45),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SessionSummaryCard extends StatelessWidget {
  const SessionSummaryCard({required this.summary, super.key});

  final PracticeSession summary;

  @override
  Widget build(BuildContext context) {
    final int n = summary.upgrades.length;
    final int? secs = summary.durationSeconds;
    return LandingPanel(
      tone: PanelTone.nightCorner,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text('Nice work.', style: LandingType.cardTitle),
          ),
          const SizedBox(height: 4),
          Text(
            '${scenarioOf(summary.scenario).label}'
            '${secs != null && secs > 0 ? ' · ${clockLabel(secs)}' : ''}'
            ' · $n ${n == 1 ? 'upgrade' : 'upgrades'}',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
          const SizedBox(height: 14),
          if (n == 0)
            Text(
              'Plexa had nothing to flag this time — that was already '
              'sounding professional.',
              style: LandingType.body(
                14,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            )
          else
            for (final PracticeUpgrade u in summary.upgrades)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: UpgradeCard(upgrade: u),
              ),
        ],
      ),
    );
  }
}

/// Every upgrade from recent calls, newest first (the web keeps 30).
class Phrasebook extends StatelessWidget {
  const Phrasebook({required this.sessions, super.key});

  final List<PracticeSession> sessions;

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _date(String iso) {
    final DateTime? d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? '' : '${d.day} ${_months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final List<(PracticeUpgrade, String)> entries = <(PracticeUpgrade, String)>[
      for (final PracticeSession s in sessions)
        for (final PracticeUpgrade u in s.upgrades)
          (u, '${scenarioOf(s.scenario).label} · ${_date(s.startedAt)}'),
    ].take(30).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Your phrasebook',
            style: LandingType.body(20, weight: FontWeight.w800, em: -0.02),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Every upgrade from your recent calls, newest first.',
          style: LandingType.body(14, color: LandingColors.ink62),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          LandingPanel(
            tone: PanelTone.glass,
            padding: const EdgeInsets.all(20),
            child: Text(
              'Upgrades from each call collect here.',
              textAlign: TextAlign.center,
              style: LandingType.body(14, color: LandingColors.ink50),
            ),
          )
        else
          for (final (PracticeUpgrade u, String meta) in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: UpgradeCard(upgrade: u, meta: meta),
            ),
      ],
    );
  }
}
