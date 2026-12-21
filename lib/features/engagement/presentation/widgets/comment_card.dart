import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/engagement_repository.dart';
import '../../../../core/ui/tour_anchor.dart';

/// One drafted comment, editable, with its copy action.
///
/// The web counterpart is the comment card in `app/(dashboard)/comments/
/// page.tsx`: a numbered status chip, the "Find a post about:" line, a
/// textarea, and a Copy Comment button that also opens LinkedIn's search in a
/// side drawer.
///
/// ## Three deliberate departures
///
/// 1. **The card does not turn green when sent.** The web tints the whole
///    surface `#00DC82/5`. Here the status is carried by the dot and its
///    label, the way every other list row in this app carries one.
/// 2. **Two actions, not a drawer.** "Copy & open LinkedIn" does what the
///    web's copy-then-open-the-panel does; "Find posts" opens the same search
///    without copying and without marking the card sent, which is the web's
///    separate `openSearch`.
/// 3. **Copy is a ghost button, not the primary one.** One white button per
///    screen, and on this screen that is "Finish step".
///
/// The edit-then-teach behaviour IS ported: when the user rewrites a draft and
/// leaves the field, the new text goes to `/ai/style-memory`. That is the
/// mechanism behind the product's "sounds like me" claim, and the web fires it
/// on the textarea's blur for exactly the same reason.
class CommentCard extends StatefulWidget {
  const CommentCard({
    required this.index,
    required this.draft,
    required this.onChanged,
    required this.onEditFinished,
    required this.onCopyComment,
    required this.onOpenSearch,
    super.key,
  });

  /// Zero-based. Displayed as `index + 1`, as on the web.
  final int index;

  final CommentDraft draft;

  final ValueChanged<String> onChanged;

  /// The field lost focus — teach the edit if there is one.
  final VoidCallback onEditFinished;

  final VoidCallback onCopyComment;

  /// Opens LinkedIn's post search for this draft's keywords.
  ///
  /// Was "Copy search", which handed the user the terms and left them to find
  /// LinkedIn's search box themselves. The web has always opened the search
  /// (`openSearch` in its comments page); the app only copied because it had
  /// no launcher.
  final VoidCallback onOpenSearch;

  @override
  State<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<CommentCard> {
  late final TextEditingController _text = TextEditingController(
    text: widget.draft.comment,
  );
  final FocusNode _node = FocusNode();

  /// The last 2 seconds' worth of "Copied!", matching the web's 2000ms reset.
  bool _justCopied = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    // Blur is the teach trigger, exactly as on the web. It must survive the
    // keyboard being dismissed by a tap elsewhere, which is why this hangs off
    // the focus node rather than off a submit action — a multi-line field has
    // no submit.
    if (!_node.hasFocus) widget.onEditFinished();
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChange);
    _node.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    widget.onCopyComment();
    if (!mounted) return;
    setState(() => _justCopied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _justCopied = false);
  }

  @override
  Widget build(BuildContext context) {
    final CommentDraft draft = widget.draft;
    final int length = _text.text.length;

    final bool over = length > CommentDraft.charLimit;

    return TourAnchor(
      id: 'comment-card',
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                LandingLabel('COMMENT ${widget.index + 1}', size: 12),
                const Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: draft.isSent
                        ? LandingColors.live
                        : LandingColors.tickOff,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  draft.isSent ? 'Deployed' : 'Not yet',
                  style: LandingType.body(
                    13,
                    weight: FontWeight.w600,
                    color: draft.isSent
                        ? LandingColors.live
                        : LandingColors.ink50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // The web's "Find a post about: {targetPostTitle}". This is a KIND
            // of post, not a real one — nothing in the product knows which post
            // the user will land on.
            const LandingLabel('FIND A POST ABOUT', size: 12),
            const SizedBox(height: 4),
            Text(draft.targetPostTitle, style: LandingType.body(15)),
            const SizedBox(height: 16),

            LandingField(
              label: 'Your comment',
              hideLabel: true,
              placeholder: 'Your comment',
              controller: _text,
              focusNode: _node,
              multiline: true,
              minLines: 3,
              maxLines: 6,
              onChanged: (String value) {
                widget.onChanged(value);
                // Only the counter depends on the raw length.
                setState(() {});
              },
            ),
            const SizedBox(height: 6),
            Text(
              '$length / ${CommentDraft.charLimit}',
              style: LandingType.mono(
                12,
                // Gold past the limit: a warning, not a failure.
                color: over ? LandingColors.xp : LandingColors.ink45,
              ),
            ),

            const SizedBox(height: 16),
            // Stacked, not side by side: two labelled buttons in a row cannot
            // fit either label on a 375-point phone.
            TourAnchor(
              id: 'comment-action',
              child: GhostButton(
                label: _justCopied ? 'Copied' : 'Copy & open LinkedIn',
                icon: _justCopied ? LandingIcons.check : LandingIcons.copy,
                expand: true,
                onPressed: draft.hasText ? _copy : null,
              ),
            ),
            const SizedBox(height: 10),
            QuietButton(
              label: 'Find posts',
              icon: LandingIcons.search,
              onPressed: draft.searchKeywords.isEmpty
                  ? null
                  : widget.onOpenSearch,
            ),
          ],
        ),
      ),
    );
  }
}
