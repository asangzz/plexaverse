import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/linkedin_guides.dart';
import 'guide_stage.dart';

/// Opens the "Watch how" player over everything (the web's `GuidePlayer`;
/// the LandingGuidePlayer / LandingGuideEnd boards), full screen.
Future<void> showGuidePlayer(BuildContext context, GuideId id) {
  return showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    barrierColor: const Color(0xCC000000),
    transitionDuration: MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (BuildContext ctx, _, _) => GuidePlayer(guideId: id),
    transitionBuilder: (BuildContext ctx, Animation<double> a, _, Widget c) =>
        FadeTransition(opacity: a, child: c),
  );
}

/// The device in hand: the app is on a phone, so the phone's steps — unless
/// the screen is a computer's width (a large tablet), as the web decides.
GuideDevice defaultGuideDevice(BuildContext context) =>
    MediaQuery.of(context).size.width >= 1024
    ? GuideDevice.computer
    : GuideDevice.phone;

const LandingGlyph _pause = LandingGlyph('<path d="M8 5v14M16 5v14"/>');
const LandingGlyph _prev = LandingGlyph('<path d="M15 18l-6-6 6-6"/>');
const LandingGlyph _next = LandingGlyph('<path d="M9 6l6 6-6 6"/>');

/// A guide, step by step: each scene for [guideStepDuration], a bar per step,
/// the step's line under it, and pause / previous / next. After the last
/// step: "That's all N steps", the list, Done and Watch again.
///
/// With reduced motion it does not play on its own and nothing moves: the
/// learner steps through. Escape closes, Space pauses and ← → move a step
/// on a keyboard.
class GuidePlayer extends StatefulWidget {
  const GuidePlayer({required this.guideId, super.key});

  final GuideId guideId;

  @override
  State<GuidePlayer> createState() => _GuidePlayerState();
}

class _GuidePlayerState extends State<GuidePlayer>
    with SingleTickerProviderStateMixin {
  late final Guide _guide = guideById(widget.guideId);
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: guideStepDuration)
        ..addStatusListener((AnimationStatus s) {
          if (s == AnimationStatus.completed) _go(_index + 1);
        });
  final FocusNode _focus = FocusNode(debugLabel: 'guide player');

  GuideDevice? _device;
  int _index = 0;
  bool _playing = false;
  bool _ended = false;
  bool _started = false;

  bool get _still => MediaQuery.of(context).disableAnimations;
  List<GuideStep> get _steps =>
      guideSteps(_guide, _device ?? GuideDevice.phone);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _device = defaultGuideDevice(context);
    _playing = !_still;
    if (_playing) _clock.forward(from: 0);
  }

  @override
  void dispose() {
    _clock.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _go(int i) {
    final int n = _steps.length;
    setState(() {
      if (i >= n) {
        _ended = true;
        _playing = false;
        _clock.stop();
        return;
      }
      _ended = false;
      _index = i < 0 ? 0 : i;
      _clock.value = 0;
      if (_playing) _clock.forward(from: 0);
    });
  }

  void _togglePlay() {
    if (_ended) return;
    setState(() {
      _playing = !_playing;
      if (_playing) {
        _clock.forward();
      } else {
        _clock.stop();
      }
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _ended = false;
      _playing = !_still;
      _clock.value = 0;
      if (_playing) _clock.forward(from: 0);
    });
  }

  void _switchDevice(GuideDevice d) {
    if (d == _device) return;
    setState(() {
      _device = d;
      _index = 0;
      _ended = false;
      _clock.value = 0;
      if (_playing) _clock.forward(from: 0);
    });
  }

  void _close() => Navigator.of(context).pop();

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    if (_ended) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.space) {
      _togglePlay();
    } else if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
      _go(_index + 1);
    } else if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _go(_index - 1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final List<GuideStep> steps = _steps;
    final int n = steps.length;
    final GuideStep step = steps[_index.clamp(0, n - 1)];
    final GuideDevice device = _device ?? GuideDevice.phone;
    final bool phoneStage = device == GuideDevice.phone && !_guide.computerOnly;
    final double screenH = MediaQuery.of(context).size.height;
    final double phoneW = ((screenH - 440) * 0.5625).clamp(170.0, 240.0);

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: _guide.title,
          child: LandingScaffold(
            bottomSafe: true,
            header: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Watch how',
                          style: LandingType.mono(
                            12,
                            color: LandingColors.ink55,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            _guide.title,
                            style: LandingType.display(
                              20,
                              em: -0.03,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  LandingIconButton(
                    glyph: LandingIcons.close,
                    label: 'Close the guide',
                    iconSize: 18,
                    onPressed: _close,
                  ),
                ],
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              children: <Widget>[
                if (_guide.computerOnly)
                  Text(
                    _guide.phoneNote ?? '',
                    style: LandingType.body(
                      14,
                      height: 1.5,
                      color: const Color(0xB8FFFFFF),
                    ),
                  )
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _DeviceToggle(
                      device: device,
                      onChanged: _switchDevice,
                    ),
                  ),
                const SizedBox(height: 16),
                if (_ended)
                  ..._endScreen(steps)
                else ...<Widget>[
                  Center(
                    child: SizedBox(
                      width: phoneStage ? phoneW : double.infinity,
                      child: GuideStage(
                        scene: step.scene,
                        device: phoneStage
                            ? GuideDevice.phone
                            : GuideDevice.computer,
                        stepKey: '${device.name}-$_index',
                        playing: _playing,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Bars(count: n, index: _index, clock: _clock, still: _still),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 88),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Step ${_index + 1} of $n',
                            style: LandingType.mono(
                              13,
                              color: LandingColors.lavender,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.title,
                            style: LandingType.display(
                              20,
                              em: -0.03,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step.line,
                            style: LandingType.body(
                              16,
                              height: 1.5,
                              color: const Color(0xCCFFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      _Round(
                        glyph: _prev,
                        label: 'Previous step',
                        onPressed: _index == 0 ? null : () => _go(_index - 1),
                      ),
                      const SizedBox(width: 12),
                      LandingIconButton(
                        glyph: _playing ? _pause : LandingIcons.play,
                        label: _playing ? 'Pause' : 'Play',
                        tone: LandingIconButtonTone.white,
                        size: 56,
                        iconSize: 22,
                        onPressed: _togglePlay,
                      ),
                      const SizedBox(width: 12),
                      _Round(
                        glyph: _next,
                        label: _index == n - 1 ? 'Finish' : 'Next step',
                        onPressed: () => _go(_index + 1),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _endScreen(List<GuideStep> steps) => <Widget>[
    Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'That’s all ${steps.length} steps',
            style: LandingType.display(24, em: -0.03),
          ),
          const SizedBox(height: 4),
          Text(
            'Now do it on LinkedIn, then come back here.',
            style: LandingType.body(15, color: const Color(0xB8FFFFFF)),
          ),
        ],
      ),
    ),
    const SizedBox(height: 20),
    _StepList(steps: steps),
    const SizedBox(height: 20),
    PrimaryButton(label: 'Done', expand: true, onPressed: _close),
    const SizedBox(height: 12),
    GhostButton(label: 'Watch again', expand: true, onPressed: _restart),
  ];
}

class _Round extends StatelessWidget {
  const _Round({required this.glyph, required this.label, this.onPressed});

  final LandingGlyph glyph;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.4 : 1,
    child: LandingIconButton(
      glyph: glyph,
      label: label,
      size: 48,
      onPressed: onPressed,
    ),
  );
}

/// "Phone" | "Computer" — the steps for which device.
class _DeviceToggle extends StatelessWidget {
  const _DeviceToggle({required this.device, required this.onChanged});

  final GuideDevice device;
  final ValueChanged<GuideDevice> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Show the steps for',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final GuideDevice d in GuideDevice.values)
              LandingPressable(
                selected: d == device,
                onTap: () => onChanged(d),
                builder: (BuildContext context, bool pressed) => Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: d == device ? LandingColors.white : null,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    d == GuideDevice.phone ? 'Phone' : 'Computer',
                    style: LandingType.body(
                      13,
                      weight: FontWeight.w700,
                      color: d == device
                          ? LandingColors.lavenderInk
                          : LandingColors.ink62,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One bar per step: the passed ones full, the current one filling with the
/// clock, the rest empty.
class _Bars extends StatelessWidget {
  const _Bars({
    required this.count,
    required this.index,
    required this.clock,
    required this.still,
  });

  final int count;
  final int index;
  final Animation<double> clock;
  final bool still;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: clock,
        builder: (BuildContext context, _) => Row(
          children: <Widget>[
            for (int i = 0; i < count; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 4,
                    child: Stack(
                      children: <Widget>[
                        const Positioned.fill(
                          child: ColoredBox(color: Color(0x29FFFFFF)),
                        ),
                        FractionallySizedBox(
                          widthFactor: i < index
                              ? 1
                              : i > index
                              ? 0
                              : still
                              ? 1
                              : clock.value,
                          child: const ColoredBox(color: LandingColors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({required this.steps});

  final List<GuideStep> steps;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      for (int i = 0; i < steps.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 20,
                child: Text(
                  '${i + 1}',
                  style: LandingType.mono(
                    13,
                    lineHeight: 21,
                    color: LandingColors.ink50,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  steps[i].title,
                  style: LandingType.body(
                    15,
                    height: 1.4,
                    color: const Color(0xB8FFFFFF),
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
