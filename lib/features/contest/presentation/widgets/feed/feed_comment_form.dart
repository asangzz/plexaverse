import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/feed_comments_controllers.dart';
import '../../../domain/contest_links.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/contest_words.dart';
import '../level_sheet/level_sheet.dart';
import 'feed_words.dart';
import 'sent_links.dart';

/// ONE link field: "Comment k of 5". The web's `Form` in `FeedComments.tsx`.
///
/// The link is checked with the server's own rule against today's links —
/// on leaving the field and on send, not while typing — so a wrong one is
/// flagged in its field before anything is sent. A refusal the server still
/// makes (a comment sent on an earlier day, a race) shows in the same place.
/// After a send the field clears and moves on to the next comment, with a
/// short confirmation.
///
/// The warning about false claims sits BEFORE the button, with the real
/// penalty in it: the learner reads what a false link costs before they can
/// send one.
class FeedCommentForm extends ConsumerStatefulWidget {
  const FeedCommentForm({
    required this.view,
    required this.sent,
    this.linkPoints,
    super.key,
  });

  final FeedCommentsView view;

  /// Today's links so far — the read's, moved on by the last send.
  final List<String> sent;
  final List<int>? linkPoints;

  @override
  ConsumerState<FeedCommentForm> createState() => _FeedCommentFormState();
}

class _FeedCommentFormState extends ConsumerState<FeedCommentForm> {
  final TextEditingController _link = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// The field has been left, or a send was tried: from then on it says
  /// what is wrong with the link, not before.
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (!_focus.hasFocus && !_touched) setState(() => _touched = true);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _touched = true);
    final bool sent = await ref
        .read(feedCommentsActionsProvider.notifier)
        .send(_link.text);
    if (!sent || !mounted) return;
    _link.clear();
    setState(() => _touched = false);
  }

  @override
  Widget build(BuildContext context) {
    final FeedCommentsSend send = ref.watch(feedCommentsActionsProvider);
    final FeedCommentsView view = widget.view;
    final int perDay = view.perDay;
    final int k = widget.sent.length + 1;
    // On a ten-comment day this form is the own half: count only the pasted
    // links (the web's Form).
    final FeedCommentsHalves? halves = view.halves;
    final int ownSent = halves != null
        ? widget.sent.length - halves.discover.sent
        : widget.sent.length;
    final int ownCap = halves != null ? halves.own.cap : perDay;
    final int ownK = ownSent + 1;
    final String fieldLabel = halves != null
        ? 'Your comment $ownK of $ownCap'
        : 'Comment $k of $perDay';
    final FeedCommentLinkProblem? problem = _touched
        ? checkFeedCommentLink(_link.text, widget.sent)
        : null;
    final String? error = problem != null
        ? feedProblemText(problem)
        : send.error;
    final String shares = feedSharesLine(view);
    final FeedCommentSubmitResult? last = send.last;
    final TextStyle strong = LandingType.body(
      14,
      weight: FontWeight.w700,
      height: 1.5,
    );

    return Semantics(
      label: 'Your comments, one at a time',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              halves != null
                  ? 'Your own · $ownSent of $ownCap'
                  : 'Your $perDay comments, one at a time',
              style: LevelType.cardTitle,
            ),
            if (halves != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                'Leave a comment that adds something anywhere on LinkedIn, '
                'then paste the link to it here.',
                style: LandingType.body(15, height: 1.5),
              ),
            ],
            const SizedBox(height: 4),
            Text(kFeedHowLine, style: LevelType.meta),
            if (shares.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(shares, style: LevelType.meta),
            ],
            if (last != null && last.n == widget.sent.length) ...<Widget>[
              const SizedBox(height: 20),
              Semantics(
                liveRegion: true,
                child: Text(
                  'Comment ${last.n} sent'
                  '${last.pointsApplied > 0 ? ' · +${formatCount(last.pointsApplied)} XP' : ''}'
                  '.${ownK <= ownCap ? ' Now comment ${halves != null ? ownK : k}.' : ''}',
                  style: LandingType.body(
                    14,
                    weight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(fieldLabel, style: strong),
            const SizedBox(height: 6),
            LevelLinkField(
              label: fieldLabel,
              controller: _link,
              focusNode: _focus,
              error: error,
              placeholder: 'https://www.linkedin.com/feed/update/…',
              onChanged: (_) {
                ref.read(feedCommentsActionsProvider.notifier).clearError();
                // Re-checked as it changes once it has been left — the line
                // must not keep naming a problem the learner just fixed.
                if (_touched) setState(() {});
              },
              onSubmitted: (_) => _send(),
            ),
            const SizedBox(height: 20),
            FeedWarning(penalty: view.penalty),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Send comment ${halves != null ? ownK : k}',
              busy: send.busy,
              onPressed: _send,
            ),
            if (widget.sent.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text(
                'Sent today · ${widget.sent.length} of $perDay',
                style: strong,
              ),
              const SizedBox(height: 8),
              SentLinks(
                links: widget.sent,
                points: widget.linkPoints,
                label: 'Comments sent today',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "We check these." — the false-claim rule with the real penalty, in a
/// red-edged box: 18px corners, the danger red at 8%. The web's `Warning`.
class FeedWarning extends StatelessWidget {
  const FeedWarning({required this.penalty, super.key});

  final int penalty;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'We check these',
      container: true,
      explicitChildNodes: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LevelColors.wrongDot.withValues(alpha: 0.08),
          border: Border.all(color: LevelColors.wrongDot),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          feedWarningLine(penalty),
          style: LandingType.body(15, weight: FontWeight.w600, height: 1.55),
        ),
      ),
    );
  }
}
