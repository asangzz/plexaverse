import 'package:flutter/material.dart';

import '../../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../level_sheet/level_sheet.dart';
import '../web_link.dart';
import 'feed_words.dart';
import 'sent_links.dart';

/// Today's five are in: what they paid, the links, and the rule they are
/// held to. The web's `Done`.
class FeedCommentsDone extends StatelessWidget {
  const FeedCommentsDone({
    required this.view,
    required this.links,
    required this.paid,
    this.linkPoints,
    super.key,
  });

  final FeedCommentsView view;
  final List<String> links;
  final List<int>? linkPoints;

  /// What the day paid, as far as this screen knows.
  final int paid;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Today’s comments are in',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const LevelDot(
                          tone: LevelTone.live,
                          label: 'Today’s comments are in',
                        ),
                        const SizedBox(height: 8),
                        if (paid > 0)
                          LevelXp(points: paid)
                        else
                          // Paid nothing: paused scoring only if the task is
                          // worth points at all.
                          Text(
                            view.points > 0
                                ? 'Recorded. Your scoring is paused, so no XP was added.'
                                : 'Recorded.',
                            style: LevelType.meta,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                const QuizPlexa(
                  take: 'feed-comments-done',
                  mood: QuizMood.correct,
                  react: true,
                  height: 88,
                ),
              ],
            ),
            if (links.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              SentLinks(links: links, points: linkPoints),
            ],
            const SizedBox(height: 20),
            Text(feedWarningLine(view.penalty), style: LevelType.meta),
            const SizedBox(height: 6),
            Text(
              view.perDay == 5
                  ? 'Five new comments count on each day of the levels.'
                  : '${view.perDay} new comments count on each day of the levels.',
              style: LevelType.meta,
            ),
            const SizedBox(height: 20),
            const Divider(height: 1, thickness: 1, color: Color(0x1FFFFFFF)),
            const SizedBox(height: 20),
            const LevelNext(from: PathNodeKind.feedComments),
          ],
        ),
      ),
    );
  }
}

/// The day was audited and found false: what was taken, and why. Final — a
/// removed day takes no more links. The web's `Revoked`.
class FeedCommentsRevoked extends StatelessWidget {
  const FeedCommentsRevoked({required this.view, super.key});

  final FeedCommentsView view;

  @override
  Widget build(BuildContext context) {
    final int deducted = view.pointsDeducted ?? 0;
    final String? reason = view.revokeReason;
    return LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: const LevelDot(
              tone: LevelTone.wrong,
              label: 'Removed after review',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${reason != null && reason.isNotEmpty ? 'Removed: $reason' : 'Our team found these were not genuine comments.'}'
            '${deducted > 0 ? ' — ${contestXp(-deducted)}' : ''}',
            style: LevelType.body,
          ),
          if (view.links.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            SentLinks(links: view.links),
          ],
          const SizedBox(height: 12),
          // The web's appeal line: a revoke can be appealed once, within its
          // window, on the web's removed claims and appeals page.
          const ContestAppealLine(before: 'Your other days count as usual. '),
        ],
      ),
    );
  }
}

/// "Why every day" — modest, true, and nothing promised.
class FeedWhyPanel extends StatelessWidget {
  const FeedWhyPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text('Why every day', style: LevelType.cardTitle),
          ),
          const SizedBox(height: 12),
          const LevelBullets(items: kFeedWhyPoints),
        ],
      ),
    );
  }
}

/// "What counts as valuable" — and what does not.
class FeedCountsPanel extends StatelessWidget {
  const FeedCountsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return LevelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text('What counts as valuable', style: LevelType.cardTitle),
          ),
          const SizedBox(height: 12),
          Text(
            'A valuable comment adds something to the post:',
            style: LevelType.body,
          ),
          const SizedBox(height: 12),
          const LevelBullets(items: kFeedCountsPoints),
          const SizedBox(height: 12),
          Text(kFeedNotCountsLine, style: LevelType.meta),
        ],
      ),
    );
  }
}
