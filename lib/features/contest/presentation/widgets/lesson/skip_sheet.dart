import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_words.dart';
import '../../../domain/lesson_rules.dart';
import 'lesson_ui.dart';

/// "Skip part k for now?" — the web's `SkipSheet.tsx`: what a skip costs,
/// that the part stays open, and the two ways out. Drawn by the page over
/// the screen it was asked from; a tap on the dim, Back or "Keep going"
/// cancels.
class LessonSkipSheet extends StatelessWidget {
  const LessonSkipSheet({
    required this.part,
    required this.streak,
    required this.keptAnswers,
    required this.error,
    required this.busy,
    required this.onSkip,
    required this.onCancel,
    this.timezone,
    super.key,
  });

  /// The round's timezone: "stays open until 12:00 am IST".
  final String? timezone;

  /// 1-based.
  final int part;

  /// Days in a row, when the overview is in.
  final int? streak;

  /// The part already holds answers — they are kept.
  final bool keptAnswers;

  /// Why the last try failed.
  final String? error;
  final bool busy;
  final VoidCallback onSkip;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final int? s = streak;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && !busy) onCancel();
      },
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Semantics(
              label: 'Keep going',
              button: true,
              child: GestureDetector(
                onTap: busy ? null : onCancel,
                child: const ColoredBox(color: Color(0xB3000000)),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Semantics(
                    scopesRoute: true,
                    namesRoute: true,
                    explicitChildNodes: true,
                    label: 'Skip part $part for now?',
                    child: LandingPanel(
                      tone: PanelTone.nightCorner,
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              'Skip part $part for now?',
                              style: LandingType.display(
                                26,
                                em: -0.04,
                                height: 1.08,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s != null && s > 0
                                ? 'Your ${formatCount(s)} ${s == 1 ? 'day' : 'days'} in a row need every part of today’s lesson.'
                                : 'A day in a row needs every part of today’s lesson.',
                            style: LandingType.body(
                              16,
                              height: 1.6,
                              color: LandingColors.ink88,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Part $part stays open ${untilDayEnd(timezone)}.'
                            '${keptAnswers ? ' The answers you gave in it are kept.' : ''}',
                            style: LandingType.body(
                              15,
                              height: 1.6,
                              color: LandingColors.ink62,
                            ),
                          ),
                          Semantics(
                            liveRegion: true,
                            child: error == null
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Text(
                                      error!,
                                      style: LandingType.body(
                                        14,
                                        height: 1.5,
                                        color: LandingColors.error,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 12),
                          LessonWhitePill(
                            label: busy ? 'Skipping…' : 'Skip for now',
                            busy: busy,
                            onPressed: onSkip,
                          ),
                          const SizedBox(height: 6),
                          LessonQuietLink(
                            label: 'Keep going',
                            center: true,
                            onTap: busy ? null : onCancel,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
