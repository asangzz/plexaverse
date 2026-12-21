import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/discover_controllers.dart';

/// The comment sheet (LandingDiscoverComment / Back / Counted): Plexa drafts,
/// the member copies it and posts it on LinkedIn themselves, then says so.
/// LinkedIn lets no app comment for a person, so nothing here posts.
class DiscoverCommentSheet extends ConsumerStatefulWidget {
  const DiscoverCommentSheet({required this.post, super.key});

  final DiscoverPost post;

  static Future<void> show(BuildContext context, DiscoverPost post) =>
      LandingSheet.show<void>(
        context,
        builder: (BuildContext _) => DiscoverCommentSheet(post: post),
      );

  @override
  ConsumerState<DiscoverCommentSheet> createState() =>
      _DiscoverCommentSheetState();
}

class _DiscoverCommentSheetState extends ConsumerState<DiscoverCommentSheet> {
  final TextEditingController _text = TextEditingController();

  /// The last draft taken into the field — a newer one replaces the text.
  int _taken = 0;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    Future<void>.microtask(() {
      if (!mounted) return;
      final DiscoverCommentController c = ref.read(
        discoverCommentControllerProvider(widget.post.id).notifier,
      );
      final DiscoverCommentState s = ref.read(
        discoverCommentControllerProvider(widget.post.id),
      );
      if (widget.post.myComment != null) {
        c.openDone();
      } else if (s.draft == null && !s.drafting) {
        c.draft();
      } else if (s.draft != null) {
        _take(s);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _take(DiscoverCommentState s) {
    if (s.draft == null || s.draftSeq == _taken) return;
    _taken = s.draftSeq;
    _text.text = s.draft!;
  }

  Future<void> _copyAndOpen() async {
    final String comment = _text.text.trim();
    if (comment.isEmpty) return;
    await ClipboardPolicy.copyNonSensitive(comment);
    if (!mounted) return;
    final bool opened = await openLinkKeepingClipboard(
      ref,
      widget.post.linkedinUrl,
    );
    if (!mounted) return;
    if (!opened) {
      showLandingToast(
        context,
        'Your comment is copied. Open the post on LinkedIn and paste it.',
      );
    }
    ref
        .read(discoverCommentControllerProvider(widget.post.id).notifier)
        .toBack();
  }

  @override
  Widget build(BuildContext context) {
    final String id = widget.post.id;
    ref.listen<DiscoverCommentState>(discoverCommentControllerProvider(id), (
      DiscoverCommentState? _,
      DiscoverCommentState next,
    ) {
      _take(next);
      final PlanRefusal? no = next.refusal;
      if (no != null) {
        ref.read(discoverCommentControllerProvider(id).notifier).clearRefusal();
        final NavigatorState nav = Navigator.of(context);
        final BuildContext root = nav.context;
        nav.pop();
        PlanLimitSheet.show(root, no);
      }
    });
    final DiscoverCommentState s = ref.watch(
      discoverCommentControllerProvider(id),
    );
    final String first = widget.post.author.firstName;
    return switch (s.step) {
      CommentStep.write => _write(s, first),
      CommentStep.back => _back(s, first),
      CommentStep.done => _done(s, first),
    };
  }

  Widget _write(DiscoverCommentState s, String first) {
    final DiscoverCommentController c = ref.read(
      discoverCommentControllerProvider(widget.post.id).notifier,
    );
    final int n = _text.text.characters.length;
    return LandingSheet(
      title: 'Comment on $first’s post',
      description: 'Plexa drafts it. You post it on LinkedIn yourself.',
      footer: <Widget>[
        PrimaryButton(
          label: 'Copy & open LinkedIn',
          icon: LandingIcons.copy,
          expand: true,
          semanticLabel:
              'Copy & open LinkedIn: copies your comment and opens $first’s '
              'post',
          onPressed: s.drafting || _text.text.trim().isEmpty
              ? null
              : _copyAndOpen,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.post.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: LandingType.small,
          ),
          const SizedBox(height: 16),
          LandingField(
            label: 'Your comment',
            controller: _text,
            multiline: true,
            minLines: 4,
            enabled: !s.drafting,
            hint: s.drafting
                ? 'Plexa is writing…'
                : '$n/200 · edit it to sound like you',
            error: s.draftError,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final DiscoverAngle a in DiscoverAngle.values)
                ChipToggle(
                  label: a.label,
                  pressed: s.angle == a,
                  showCheck: false,
                  onPressed: s.drafting || s.angle == a
                      ? null
                      : () => c.draft(angle: a),
                ),
            ],
          ),
          const SizedBox(height: 8),
          QuietButton(
            label: 'Another',
            icon: LandingIcons.retry,
            busy: s.drafting,
            onPressed: s.drafting
                ? null
                : () => c.draft(avoid: _text.text.trim()),
          ),
        ],
      ),
    );
  }

  Widget _back(DiscoverCommentState s, String first) {
    final DiscoverCommentController c = ref.read(
      discoverCommentControllerProvider(widget.post.id).notifier,
    );
    return LandingSheet(
      title: 'Did you post it?',
      description:
          'Your comment was copied and $first’s post opened on LinkedIn. '
          'Tell us once it is under the post.',
      footer: <Widget>[
        PrimaryButton(
          label: 'I’ve posted it',
          expand: true,
          busy: s.claiming,
          onPressed: s.claiming ? null : c.claim,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingPanel(
            tone: PanelTone.glass,
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Text(
              _text.text,
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Only tap “I’ve posted it” once it is on LinkedIn. Comments are '
            'checked.',
            style: LandingType.small,
          ),
          if (s.claimError != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              s.claimError!,
              style: LandingType.body(14, color: LandingColors.error),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: <Widget>[
              QuietButton(
                label: 'Open the post again',
                icon: LandingIcons.external,
                onPressed: () =>
                    openLinkAndReport(context, ref, widget.post.linkedinUrl),
              ),
              QuietButton(label: 'Back to the draft', onPressed: c.toWrite),
            ],
          ),
        ],
      ),
    );
  }

  Widget _done(DiscoverCommentState s, String first) {
    final DiscoverClaimResult? r = s.result;
    final DiscoverMyComment? mine = widget.post.myComment;
    final bool counted = r?.counted ?? mine?.counted ?? false;
    final int points = r?.points ?? mine?.points ?? 0;
    final int? n = r?.n;
    final int perDay = r?.today.perDay ?? 0;
    return LandingSheet(
      title: counted && points > 0 ? '+$points XP · counted' : 'Saved',
      footer: <Widget>[
        PrimaryButton(
          label: 'Back to the feed',
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (r?.reasonText != null) ...<Widget>[
            Text(r!.reasonText!, style: LandingType.bodyText),
            const SizedBox(height: 8),
          ],
          if (counted && n != null && perDay > 0) ...<Widget>[
            Text(
              'Comment $n of $perDay for today’s valuable comments.',
              style: LandingType.bodyText,
            ),
            const SizedBox(height: 8),
          ],
          Text(
            '$first is told you commented, so they can reply on LinkedIn.',
            style: LandingType.small,
          ),
        ],
      ),
    );
  }
}
