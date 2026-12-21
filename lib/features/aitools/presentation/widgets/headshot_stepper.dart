import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/headshot_session.dart';

/// The four-node progress strip above the headshot wizard, in the Landing
/// kit: the current step is solid white with black numerals, a done step is
/// the live green with a check, a step ahead is glass. It scrolls
/// horizontally, as the web's does, because four labelled nodes do not fit
/// across a phone.
class HeadshotStepper extends StatelessWidget {
  const HeadshotStepper({required this.current, super.key});

  final HeadshotStep current;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: LandingSize.hit,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: HeadshotStep.values.length,
        separatorBuilder: (BuildContext _, int _) => Center(
          child: Container(
            height: 1,
            width: 16,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: LandingColors.ghostLine,
          ),
        ),
        itemBuilder: (BuildContext _, int index) {
          final HeadshotStep step = HeadshotStep.values[index];
          final bool done = index < current.index;
          final bool now = step == current;
          return _Node(step: step, index: index, done: done, now: now);
        },
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.step,
    required this.index,
    required this.done,
    required this.now,
  });

  final HeadshotStep step;
  final int index;
  final bool done;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final Color fg = now
        ? LandingColors.black
        : (done ? LandingColors.live : LandingColors.ink50);

    return Semantics(
      label:
          'Step ${index + 1}, ${step.label}'
          '${now ? ', current' : (done ? ', done' : '')}',
      selected: now,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: now ? LandingColors.white : LandingColors.glass,
              shape: BoxShape.circle,
              border: Border.all(
                color: now
                    ? LandingColors.white
                    : (done ? LandingColors.live : LandingColors.glassLine),
              ),
            ),
            child: Center(
              child: done
                  ? const LandingIcon(
                      LandingIcons.check,
                      size: 16,
                      color: LandingColors.live,
                    )
                  : Text(
                      '${index + 1}',
                      style: LandingType.mono(13, color: fg),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            step.label,
            style: LandingType.body(
              14,
              weight: now ? FontWeight.w600 : FontWeight.w400,
              color: now ? LandingColors.white : LandingColors.ink50,
            ),
          ),
        ],
      ),
    );
  }
}
