import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';
import '../../application/contest_controllers.dart';
import '../../application/habit_level_controllers.dart';
import '../../domain/habit_level_repository.dart';
import '../../domain/contest_failures.dart';
import '../../domain/contest_path.dart';
import '../../domain/habit_level_words.dart';
import '../widgets/habit/habit_parts.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';

/// `/contest/first-comment?postId=…|?article=…` — "Add your first comment"
/// (owner, 3 Dec 2026; the web's `FirstCommentLevel`). 0 XP. Plexa drafted
/// it; the learner copies it, opens the post, posts it, and says so — the
/// app cannot see who commented.
class ContestFirstCommentPage extends ConsumerWidget {
  const ContestFirstCommentPage({this.postId, this.article, super.key});

  final String? postId;
  final String? article;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool named =
        (postId?.isNotEmpty ?? false) || (article?.isNotEmpty ?? false);
    final FirstCommentTarget target = (postId: postId, article: article);
    final bool isArticle = postId == null && article != null;
    return LevelSheet(
      onRefresh: () async {
        if (named) ref.invalidate(firstCommentProvider(target));
      },
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'LinkedIn · First comment${isArticle ? ' · Article' : ''}',
          title: 'Add your first comment',
          lead:
              'The first comment under your ${isArticle ? 'article' : 'post'} '
              'starts the conversation. Plexa wrote it; you post it on '
              'LinkedIn.',
        ),
        if (named) const WatchHow(guide: GuideId.firstComment),
        if (!named)
          Text(
            'This link does not name a post. Open the level from your path.',
            style: LevelType.meta,
          )
        else
          ref
              .watch(firstCommentProvider(target))
              .when(
                loading: () => const HabitLoading(),
                error: (Object e, StackTrace _) => LevelLoadError(
                  title: 'Could not load your first comment',
                  message: contestMessage(e),
                  onRetry: () => ref.invalidate(firstCommentProvider(target)),
                ),
                data: (FirstCommentView v) => _Body(view: v, target: target),
              ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view, required this.target});

  final FirstCommentView view;
  final FirstCommentTarget target;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FirstCommentActionsState s = ref.watch(
      firstCommentActionsProvider(target),
    );
    final FirstCommentActions actions = ref.read(
      firstCommentActionsProvider(target).notifier,
    );
    final bool done = view.status == HabitStatus.done || s.done;
    final String what = view.isArticle ? 'article' : 'post';
    final String? comment = s.drafted ?? view.comment;
    final String? title = view.title;

    if (view.status == HabitStatus.unavailable) {
      return LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LevelDot(tone: LevelTone.idle, label: 'Not open yet'),
            if (title != null && title.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(title, style: LevelType.cardTitle),
            ],
            const SizedBox(height: 8),
            Text(firstCommentWaitText(view), style: LevelType.body),
            LevelTextLink(
              label: 'Back to the path',
              onTap: () => context.go(ZaveRoutes.contest),
            ),
          ],
        ),
      );
    }
    // Locked behind today's earlier levels: read off the path, never
    // decided here.
    final PathNode? node = ref
        .watch(contestPathProvider)
        .value
        ?.todayNodeFor(PathNodeKind.firstComment, occurrence: view.occurrence);
    if (!done && node != null && node.state == PathNodeState.locked) {
      return LevelLocked(
        detail: node.detail ?? 'Finish or skip today’s earlier levels first',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          label: 'Your first comment',
          container: true,
          explicitChildNodes: true,
          child: LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Under your $what', style: LevelType.meta),
                          if (title != null && title.isNotEmpty)
                            Text(title, style: LevelType.cardTitle),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    LevelDot(
                      tone: done ? LevelTone.live : LevelTone.waiting,
                      label: done ? 'Posted' : 'To post',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (comment != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0x66000000),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: LandingColors.glassLine),
                    ),
                    child: SelectableText(
                      comment,
                      style: LandingType.body(16, height: 1.6),
                    ),
                  )
                else ...<Widget>[
                  Text(
                    'Plexa has no comment drafted for this $what yet.',
                    style: LevelType.body,
                  ),
                  if (view.postId case final String id) ...<Widget>[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GhostButton(
                        label: s.drafting
                            ? 'Drafting…'
                            : 'Ask Plexa to draft one',
                        busy: s.drafting,
                        onPressed: () => actions.draft(id),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    if (comment != null)
                      GhostButton(
                        label: 'Copy comment',
                        onPressed: () async {
                          // The web's copied / copy-failed lines, as a toast
                          // (a SnackBar is announced to screen readers).
                          String said = 'Comment copied';
                          try {
                            await Clipboard.setData(
                              ClipboardData(text: comment),
                            );
                          } on Object {
                            said =
                                'Could not copy. Select the comment and copy '
                                'it yourself.';
                          }
                          if (!context.mounted) return;
                          showLandingToast(context, said);
                        },
                      ),
                    if (view.openUrl case final String url)
                      GhostButton(
                        label: 'Open $what',
                        onPressed: () => openLinkAndReport(context, ref, url),
                      ),
                  ],
                ),
                if (s.error case final String e) ...<Widget>[
                  const SizedBox(height: 12),
                  HabitRefusal(message: e, plan: s.plan),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (done)
          const LevelNext(from: PathNodeKind.firstComment)
        else ...<Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: PrimaryButton(
              label: s.posting ? 'Saving…' : 'I’ve posted it',
              busy: s.posting,
              onPressed: () => actions.markPosted(view.occurrence),
            ),
          ),
          const SizedBox(height: 8),
          Text(kFirstCommentMeta, style: LevelType.meta),
          ContestSkipLevel(
            kind: PathNodeKind.firstComment,
            occurrence: view.occurrence,
          ),
        ],
      ],
    );
  }
}
