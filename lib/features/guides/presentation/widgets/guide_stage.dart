import 'package:flutter/material.dart';

import '../../../../core/theme/landing/landing_tokens.dart';
import '../../../../core/theme/landing/landing_type.dart';
import '../../domain/linkedin_guides.dart';

/// One step of a guide, drawn (the web's `components/guides/GuideScene.tsx`).
/// A neutral mock screen — no LinkedIn logo, no brand blue — inside a phone or
/// a browser frame, with a ring and a finger on the thing to tap. Plexaverse's
/// own screens are drawn dark, so the learner can tell "this is in Plexa" from
/// "this is on LinkedIn".
///
/// Decoration only: the step's words are read from the caption under it, so
/// the whole stage is excluded from semantics.
class GuideStage extends StatefulWidget {
  const GuideStage({
    required this.scene,
    required this.device,
    required this.stepKey,
    required this.playing,
    super.key,
  });

  final GuideScene scene;
  final GuideDevice device;

  /// Changes with every step, so the new scene fades in.
  final String stepKey;

  /// False while paused: the ring and the finger stop where they are.
  final bool playing;

  @override
  State<GuideStage> createState() => _GuideStageState();
}

class _GuideStageState extends State<GuideStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool get _still => MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(GuideStage old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_still) {
      _pulse
        ..stop()
        ..value = 0.5;
    } else if (widget.playing) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool inPlexa =
        widget.scene is GuidePlexaScene || widget.scene is GuideUploadScene;
    final Widget body = _Pulse(
      animation: _pulse,
      child: AnimatedSwitcher(
        duration: _still ? Duration.zero : const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOut,
        transitionBuilder: (Widget child, Animation<double> a) =>
            FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.02),
                  end: Offset.zero,
                ).animate(a),
                child: child,
              ),
            ),
        child: KeyedSubtree(
          key: ValueKey<String>(widget.stepKey),
          child: _SceneBody(scene: widget.scene, device: widget.device),
        ),
      ),
    );

    if (widget.device == GuideDevice.phone) {
      return ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: Container(
            decoration: BoxDecoration(
              color: LandingColors.black,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFF2A2A2E), width: 6),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: body),
                Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 56,
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2A2E),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ExcludeSemantics(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2A2A2E)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              color: const Color(0xFFE9E9EE),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: <Widget>[
                  for (final Color c in const <Color>[
                    Color(0xFFFF5F57),
                    Color(0xFFFEBC2E),
                    Color(0xFF28C840),
                  ]) ...<Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  const SizedBox(width: 2),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: LandingColors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        inPlexa ? 'plexaverse.com' : 'linkedin.com',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LandingType.body(10, color: _mute),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 16 / 10,
              child: ColoredBox(color: LandingColors.black, child: body),
            ),
          ],
        ),
      ),
    );
  }
}

const Color _ink = Color(0xFF1D1D1F);
const Color _mute = Color(0xFF6E6E73);
const Color _line = Color(0xFFD9D9DE);
const Color _page = Color(0xFFF2F2F4);
const LinearGradient _soft = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[Color(0xFFECEBFF), Color(0xFFDCDAF7)],
);
const LinearGradient _face = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[Color(0xFFD9D6FF), Color(0xFFA9A1F5)],
);

/// Hands the pulse to every [_Tap] under it.
class _Pulse extends InheritedWidget {
  const _Pulse({required this.animation, required super.child});
  final Animation<double> animation;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Pulse>()!.animation;

  @override
  bool updateShouldNotify(_Pulse old) => old.animation != animation;
}

/// The ring and the finger on what to tap; the child alone when it is not
/// the target.
class _Tap extends StatelessWidget {
  const _Tap({required this.on, required this.child, this.radius = 999});

  final bool on;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    final Animation<double> a = _Pulse.of(context);
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (BuildContext context, Widget? child) {
        final double t = a.value;
        // ringPulse: 3px → 6px and back, fading as it grows.
        final double wave = t < 0.5 ? t * 2 : (1 - t) * 2;
        // fingerTap: in from the corner (0–30%), press (30–45%), hold.
        final double inT = (t / 0.3).clamp(0.0, 1.0);
        final double press = t < 0.3
            ? 1
            : t < 0.45
            ? 1 - 0.22 * ((t - 0.3) / 0.15)
            : t < 0.6
            ? 0.78 + 0.22 * ((t - 0.45) / 0.15)
            : 1;
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Color.lerp(
                      LandingColors.lavender,
                      const Color(0x8CB8B0FF),
                      wave,
                    )!,
                    spreadRadius: 3 + 3 * wave,
                  ),
                ],
              ),
              child: child,
            ),
            Positioned(
              right: -8,
              bottom: -12,
              child: Opacity(
                opacity: inT,
                child: Transform.translate(
                  offset: Offset(16 * (1 - inT), 16 * (1 - inT)),
                  child: Transform.scale(
                    scale: press,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: const Color(0xEBFFFFFF),
                        shape: BoxShape.circle,
                        border: Border.all(color: _ink, width: 2),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x59000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {this.solid = false, this.dark = false});

  final String label;
  final bool solid;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final Color fg = dark
        ? const Color(0xFF4B3FD1)
        : solid
        ? LandingColors.white
        : _ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark
            ? LandingColors.white
            : solid
            ? _ink
            : null,
        border: dark || solid ? null : Border.all(color: _ink),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: LandingType.body(10.5, weight: FontWeight.w700, color: fg),
      ),
    );
  }
}

Widget _avatar([double size = 26]) => Container(
  width: size,
  height: size,
  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: _face),
);

Widget _lines(int n, [List<double> widths = const <double>[1, 0.94, 0.7]]) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < n; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: 6),
          FractionallySizedBox(
            widthFactor: widths[i % widths.length],
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: _line,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ],
    );

Widget _card(Widget child, {EdgeInsets padding = const EdgeInsets.all(12)}) =>
    Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: LandingColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );

Text _b(String s, double size) => Text(
  s,
  maxLines: 2,
  overflow: TextOverflow.ellipsis,
  style: LandingType.body(size, weight: FontWeight.w700, color: _ink),
);

class _SceneBody extends StatelessWidget {
  const _SceneBody({required this.scene, required this.device});

  final GuideScene scene;
  final GuideDevice device;

  @override
  Widget build(BuildContext context) {
    final GuideScene s = scene;
    final Widget body = switch (s) {
      GuidePlexaScene() => _plexa(s),
      GuidePostScene() => _post(s),
      GuideFormScene() => _form(s),
      GuideMenuScene() => _menu(s),
      GuideProfileScene() => _profile(s),
      GuideDialogScene() => _dialog(s),
      GuideTabsScene() => _tabs(s),
      GuideKeysScene() => _keys(s),
      GuideUploadScene() => _upload(s),
    };
    // A screen is a window onto a taller page, as on a real phone: at least
    // the stage's height, and whatever does not fit runs off the bottom.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) => ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: box.maxHeight,
          maxHeight: double.infinity,
          child: body,
        ),
      ),
    );
  }

  Widget _inPlexa(List<Widget> children) => Container(
    color: LandingColors.black,
    padding: const EdgeInsets.all(20),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'IN PLEXAVERSE',
          style: LandingType.body(
            10,
            weight: FontWeight.w600,
            em: 0.12,
            color: LandingColors.ink50,
          ),
        ),
        for (final Widget c in children) ...<Widget>[
          const SizedBox(height: 12),
          c,
        ],
      ],
    ),
  );

  Widget _plexa(GuidePlexaScene s) => _inPlexa(<Widget>[
    if (s.text != null)
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          s.text!,
          maxLines: 6,
          overflow: TextOverflow.ellipsis,
          style: LandingType.body(
            11.5,
            height: 1.5,
            color: LandingColors.ink88,
          ),
        ),
      ),
    _Tap(on: s.tapButton, child: _Pill(s.button, dark: true)),
  ]);

  Widget _upload(GuideUploadScene s) => _inPlexa(<Widget>[
    Text(
      s.label,
      textAlign: TextAlign.center,
      style: LandingType.body(11.5, color: const Color(0xCCFFFFFF)),
    ),
    Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x40FFFFFF)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('↑', style: LandingType.body(10)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.file,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.body(11, color: LandingColors.ink88),
            ),
          ),
        ],
      ),
    ),
    _Tap(on: true, child: _Pill(s.button, dark: true)),
  ]);

  Widget _post(GuidePostScene s) {
    const List<String> actions = <String>['Like', 'Comment', 'Repost', 'Send'];
    return Container(
      color: _page,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: <Widget>[
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _avatar(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _b(s.mine ? 'You' : 'Arjun Mehta', 11.5),
                          Text(
                            s.mine
                                ? 'Your post · 2h'
                                : 'Head of Analytics · 3h',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LandingType.body(9.5, color: _mute),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _lines(3),
                const SizedBox(height: 10),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: _soft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.only(top: 8),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: _line)),
                  ),
                  child: _FitRow(
                    children: <Widget>[
                      for (final String a in actions)
                        _Tap(
                          on:
                              a == 'Comment' &&
                              s.target == GuidePostTarget.comment,
                          radius: 6,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 4,
                            ),
                            child: Text(
                              a,
                              style: LandingType.body(
                                9,
                                weight: FontWeight.w600,
                                color: _mute,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (s.comment != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _avatar(20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _page,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  _b('You', 10.5),
                                  _Tap(
                                    on: s.target == GuidePostTarget.commentMenu,
                                    radius: 6,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: _b('⋯', 13),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.comment!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: LandingType.body(
                                  10,
                                  height: 1.45,
                                  color: _ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: 0.5,
            child: _card(
              Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      _avatar(20),
                      const SizedBox(width: 8),
                      Expanded(child: _lines(1, const <double>[0.4])),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _lines(2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dimmed(Widget card) => Container(
    color: _page,
    child: Container(
      color: const Color(0x59000000),
      padding: const EdgeInsets.all(12),
      alignment: Alignment.center,
      child: card,
    ),
  );

  Widget _form(GuideFormScene s) => _dimmed(
    _card(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _b(s.title, 12),
          for (int i = 0; i < s.fields.length; i++) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              s.fields[i].label,
              style: LandingType.body(
                9.5,
                weight: FontWeight.w600,
                color: _mute,
              ),
            ),
            const SizedBox(height: 4),
            _Tap(
              on: i == 0 && s.target == GuideFormTarget.field,
              radius: 8,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: LandingColors.white,
                  border: Border.all(color: _line),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  s.fields[i].value,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(10.5, height: 1.45, color: _ink),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: _Tap(
              on: s.target == GuideFormTarget.button,
              child: _Pill(s.button, solid: true),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _menu(GuideMenuScene s) {
    final Widget list = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: LandingColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 30,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (s.title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
              child: _b(s.title!, 11),
            ),
          for (int i = 0; i < s.items.length; i++)
            _Tap(
              on: i == s.target,
              radius: 8,
              child: Container(
                color: LandingColors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  s.items[i],
                  style: LandingType.body(
                    11,
                    weight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Container(
      color: _page,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) => Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(12),
              child: Opacity(opacity: 0.5, child: _card(_lines(4))),
            ),
            if (device == GuideDevice.phone)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: const Color(0x4D000000),
                  padding: const EdgeInsets.fromLTRB(8, 96, 8, 8),
                  child: list,
                ),
              )
            else
              Positioned(
                right: 16,
                top: 40,
                width: box.maxWidth * 0.55,
                child: list,
              ),
          ],
        ),
      ),
    );
  }

  Widget _pencil(bool on) => _Tap(
    on: on,
    child: SizedBox(
      width: 20,
      height: 20,
      child: Center(
        child: Text('✎', style: LandingType.body(11, color: _ink)),
      ),
    ),
  );

  Widget _profile(GuideProfileScene s) => Container(
    color: _page,
    padding: const EdgeInsets.all(12),
    child: Column(
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            color: LandingColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _Tap(
                on: s.spot == GuideProfileSpot.banner,
                radius: 4,
                child: Container(
                  height: 56,
                  width: double.infinity,
                  decoration: const BoxDecoration(gradient: _soft),
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(8),
                  child: Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: LandingColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text('✎', style: LandingType.body(10, color: _ink)),
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -28),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _face,
                          border: Border.all(
                            color: LandingColors.white,
                            width: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Flexible(child: _b('Arjun Mehta', 12.5)),
                          _pencil(s.spot == GuideProfileSpot.pencil),
                        ],
                      ),
                      Text(
                        'Head of Analytics · Bengaluru',
                        style: LandingType.body(9.5, color: _mute),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (int i = 0; i < s.buttons.length; i++)
                            _Tap(
                              on: s.targetButton == i,
                              child: _Pill(s.buttons[i], solid: i == 0),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (s.section == null)
          Opacity(opacity: 0.5, child: _card(_lines(3)))
        else
          _card(
            Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(child: _b(s.section!, 11.5)),
                    _pencil(s.spot == GuideProfileSpot.section),
                  ],
                ),
                const SizedBox(height: 6),
                _lines(2),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _dialog(GuideDialogScene s) => _dimmed(
    _card(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _b(s.title, 12),
          if (s.body != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: _soft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(s.body!, style: LandingType.body(10, color: _mute)),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: <Widget>[
                for (int i = 0; i < s.buttons.length; i++)
                  _Tap(
                    on: i == s.target,
                    child: _Pill(s.buttons[i], solid: i == 0),
                  ),
              ],
            ),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
    ),
  );

  Widget _tabs(GuideTabsScene s) => Container(
    color: _page,
    padding: const EdgeInsets.all(12),
    alignment: Alignment.topCenter,
    child: _card(
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(child: _b(s.title, 12)),
              if (s.button != null)
                _Tap(
                  on: s.target == GuideTabsTarget.button,
                  child: _Pill(s.button!, solid: true),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _line)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < s.tabs.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 12),
                    _Tap(
                      on: i == s.selected && s.target == GuideTabsTarget.tab,
                      radius: 6,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                        decoration: BoxDecoration(
                          color: LandingColors.white,
                          border: Border(
                            bottom: BorderSide(
                              color: i == s.selected
                                  ? _ink
                                  : const Color(0x00000000),
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          s.tabs[i],
                          style: LandingType.body(
                            10.5,
                            weight: FontWeight.w700,
                            color: i == s.selected ? _ink : _mute,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          for (final String r in s.rows) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                _avatar(18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(r, style: LandingType.body(10.5, color: _ink)),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _keys(GuideKeysScene s) => Container(
    color: _page,
    padding: const EdgeInsets.all(16),
    alignment: Alignment.center,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (int i = 0; i < s.keys.length; i++) ...<Widget>[
              if (i > 0)
                Text(
                  '+',
                  style: LandingType.body(
                    13,
                    weight: FontWeight.w700,
                    color: _mute,
                  ),
                ),
              _Tap(
                on: true,
                radius: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: LandingColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: const Border(
                      bottom: BorderSide(color: _line, width: 3),
                    ),
                  ),
                  child: Text(
                    s.keys[i],
                    style: LandingType.body(
                      12,
                      weight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          s.caption,
          style: LandingType.body(10.5, weight: FontWeight.w600, color: _mute),
        ),
      ],
    ),
  );
}

/// A row spread across the width that shrinks rather than overflows when
/// its words are wider than the screen (a narrow phone, large text).
class _FitRow extends StatelessWidget {
  const _FitRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: box.maxWidth),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: children,
        ),
      ),
    ),
  );
}
