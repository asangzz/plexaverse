import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/post_review.dart';
import 'compose_bits.dart';

/// The review, updated as you type — the web's `ReviewLine` on the
/// LandingWriteEditing board's glass row: a dot, one summary line, and the
/// fixes under it. The app also keeps its score out of 100.
///
/// Suggestions only: it never rewrites the user's words.
class PostOptimizerCard extends StatelessWidget {
  const PostOptimizerCard({required this.content, super.key});

  final String content;

  /// The board's summary line for [review].
  static String summaryOf(PostReview review) {
    final int n = review.errors.length;
    if (review.ok) return 'Review: passes the writing rules';
    return 'Review, updated as you type: ${n == 1 ? '1 fix' : '$n fixes'}';
  }

  @override
  Widget build(BuildContext context) {
    final bool empty = content.trim().isEmpty;
    final PostReview? review = empty ? null : reviewManualPost(content);

    return ComposeGlassRow(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (review == null)
            Text(
              'Start typing to see the review.',
              style: LandingType.body(
                14,
                height: 1.5,
                color: LandingColors.ink62,
              ),
            )
          else ...<Widget>[
            Semantics(
              liveRegion: true,
              child: Row(
                children: <Widget>[
                  ComposeDot(review.ok ? LandingColors.live : LandingColors.xp),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      summaryOf(review),
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    label: 'Score ${review.score} out of 100',
                    child: ExcludeSemantics(
                      child: Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            TextSpan(
                              text: '${review.score}',
                              style: LandingType.mono(
                                14,
                                weight: FontWeight.w600,
                                color: review.ok
                                    ? LandingColors.live
                                    : LandingColors.xp,
                              ),
                            ),
                            TextSpan(
                              text: '/100',
                              style: LandingType.mono(
                                12,
                                color: LandingColors.ink55,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final String error in review.errors)
              Padding(
                padding: const EdgeInsets.only(left: 18, top: 4),
                child: Text(
                  error,
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            if (!review.ok) ...<Widget>[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Text(
                  'Suggestions only — your own words are never rewritten for '
                  'you.',
                  style: LandingType.small,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
