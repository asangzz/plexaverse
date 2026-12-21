import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/company_post.dart';
import '../../domain/inbox_comment.dart';
import 'company_formats.dart';

/// One of the company page's posts, in the "Target a Post" list.
///
/// The web keeps this list beside the inbox in a 12-column split and stacks
/// the two panes on a phone — which produces a scroller above a scroller, each
/// with its own max-height. That layout is not ported. On a phone this is a
/// list, and tapping a row opens that post's inbox as its own screen.
class InboxPostRow extends StatelessWidget {
  const InboxPostRow({required this.post, required this.onTap, super.key});

  final CompanyPostItem post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DateTime? published = post.publishedOn;

    return LandingPressable(
      onTap: onTap,
      semanticLabel: 'Open the inbox for this post',
      builder: (BuildContext context, bool pressed) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: pressed ? LandingColors.ghostHover : LandingColors.glass,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    published == null
                        ? 'UNDATED'
                        : companyFullDate.format(published).toUpperCase(),
                    style: LandingType.mono(12, color: LandingColors.ink62),
                  ),
                ),
                if (post.isAdvocated) ...<Widget>[
                  // Amber: queued for the team to amplify.
                  Text(
                    'Featured',
                    style: LandingType.body(13, color: LandingColors.xp),
                  ),
                  const SizedBox(width: 12),
                ],
                if (post.hasComments)
                  Text(
                    '${post.stats.commentCount} Comments',
                    style: LandingType.body(
                      13,
                      color: LandingColors.periwinkle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              post.text,
              style: LandingType.body(15, height: 1.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// One inbound comment with its AI-drafted reply.
///
/// Stateful because the editor owns a [TextEditingController]: the draft in
/// the controller's state is the source of truth for publishing, and this is
/// the local mirror of it. The controller is only overwritten when the state's
/// draft actually diverges from what is typed, so a rebuild mid-sentence does
/// not move the caret.
class InboxCommentCard extends StatefulWidget {
  const InboxCommentCard({
    required this.comment,
    required this.draft,
    required this.reacting,
    required this.reacted,
    required this.alreadyReacted,
    required this.publishing,
    required this.onDraftChanged,
    required this.onReact,
    required this.onPublish,
    super.key,
  });

  final InboxComment comment;
  final String draft;
  final bool reacting;
  final bool reacted;
  final bool alreadyReacted;
  final bool publishing;
  final ValueChanged<String> onDraftChanged;
  final VoidCallback onReact;
  final VoidCallback onPublish;

  @override
  State<InboxCommentCard> createState() => _InboxCommentCardState();
}

class _InboxCommentCardState extends State<InboxCommentCard> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.draft,
  );

  @override
  void didUpdateWidget(InboxCommentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draft != _controller.text) {
      _controller.text = widget.draft;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// What the react control says, from [CommentReaction]'s two label sets.
  String get _reactLabel {
    if (widget.reacting) return 'Reacting…';
    if (widget.alreadyReacted) return 'Already reacted';
    if (widget.reacted) return widget.comment.reaction.doneLabel;
    return widget.comment.reaction.idleLabel;
  }

  /// Green once the reaction landed. Ink-35 for one that was already there
  /// (nothing happened and nothing needs to) and for one not yet sent — the
  /// dot only ever claims the reaction THIS session put on LinkedIn.
  Color get _reactSignal =>
      widget.reacted ? LandingColors.live : LandingColors.ink45;

  bool get _settled => widget.reacted || widget.alreadyReacted;

  @override
  Widget build(BuildContext context) {
    final bool canPublish =
        !widget.publishing && _controller.text.trim().isNotEmpty;

    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  InboxComment.authorFallback.toUpperCase(),
                  style: LandingType.mono(12, color: LandingColors.ink62),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                companyTimestamp.format(widget.comment.receivedAt),
                style: LandingType.body(13, color: LandingColors.ink50),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(widget.comment.text, style: LandingType.body(15, height: 1.5)),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _reactSignal,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              ChipToggle(
                label: _reactLabel,
                pressed: widget.reacted,
                showCheck: false,
                // A settled or in-flight reaction takes no more taps. The chip
                // going inert IS the feedback.
                onPressed: _settled || widget.reacting ? null : widget.onReact,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // The reply editor. Indented and rule-separated, standing in for the
          // web's threaded connector lines — same "this hangs off the comment
          // above" reading, without two hairlines at negative offsets.
          Container(
            padding: const EdgeInsets.only(left: 14),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: LandingColors.ghostLine)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                LandingField(
                  controller: _controller,
                  label: 'Suggested reply',
                  placeholder: 'Drafting reply...',
                  multiline: true,
                  maxLines: 6,
                  minLines: 3,
                  onChanged: (String value) {
                    widget.onDraftChanged(value);
                    // The publish button's enablement reads the controller, so
                    // it has to rebuild as the first character is typed.
                    setState(() {});
                  },
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: GhostButton(
                    label: 'Publish Only This',
                    onPressed: canPublish ? widget.onPublish : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
