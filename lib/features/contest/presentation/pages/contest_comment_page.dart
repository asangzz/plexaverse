import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/presentation/widgets/quiz_plexa.dart';
import '../../application/comment_level_controllers.dart';
import '../../application/contest_controllers.dart';
import '../../domain/contest_repository.dart';
import '../widgets/comment/blank_comment.dart';
import '../widgets/comment/comment_chrome.dart';
import '../widgets/comment/comment_words.dart';
import '../widgets/comment/word_bank.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// **The daily comment level** — the web's `/contest/comment`.
///
/// A real post by a top voice in the learner's field, and a comment on it
/// with three to five words missing. The words wait in a bank below, with
/// three that fit nowhere. Check grades the whole sequence: right first time
/// pays the level; a miss shows the right words and loses the day's XP, but
/// the learner can still finish — the comment is theirs to post either way.
/// Once it is right, "Comment on LinkedIn" copies it and opens the post. We
/// never post it for them.
///
/// ## The path first
///
/// The level's read writes the day's row and may spend a model call, and the
/// server does not gate it, so nothing is read until the path says the level
/// is open — `CommentLevelController`. Until the path answers, this shows
/// the skeleton; a level the path shows locked shows "Not open yet" without
/// a request.
///
/// ## The answers are the server's
///
/// No file here compares a pick with a right word. The bank arrives without
/// its key, and the right words reach the phone only in a submission's
/// answer, blank by blank.
class ContestCommentPage extends ConsumerWidget {
  const ContestCommentPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Back from LinkedIn, the gate and the standing are read again.
    ref.watch(contestResumeRefreshProvider);
    final AsyncValue<CommentLevelState> read = ref.watch(
      commentLevelControllerProvider,
    );

    if (read.hasError && !read.isLoading) {
      return LevelSheet(
        gap: 24,
        children: <Widget>[
          const LevelBack(),
          LevelLoadError(
            title: 'Could not load the comment level',
            message: contestMessage(read.error!),
            onRetry: () => ref.invalidate(commentLevelControllerProvider),
          ),
        ],
      );
    }

    return switch (read.value) {
      null || CommentLevelWaiting() => const _CommentSkeleton(),
      CommentLevelLocked(:final String detail) => LevelSheet(
        gap: 24,
        children: <Widget>[
          const LevelBack(),
          const LevelHeader(
            kicker: kCommentEyebrow,
            title: 'Comment on a top voice',
          ),
          LevelLocked(detail: detail),
        ],
      ),
      CommentLevelReady(:final CommentLevelView level) =>
        level.status == CommentLevelStatus.done && level.comment != null
            ? _Done(level: level)
            : _playable(level)
            ? _Player(level: level)
            : _Unavailable(level: level),
    };
  }

  static bool _playable(CommentLevelView level) =>
      level.status == CommentLevelStatus.open &&
      (level.template?.isNotEmpty ?? false) &&
      (level.blankCount ?? 0) > 0 &&
      level.bank.isNotEmpty;
}

/// No level to play today, and why — in the web's words.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.level});

  final CommentLevelView level;

  @override
  Widget build(BuildContext context) {
    final CommentUnavailableWords words = commentUnavailableWords(level.reason);
    return LevelSheet(
      gap: 24,
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: kCommentEyebrow,
          title: words.title,
          lead: words.line,
        ),
        if (level.reason == CommentLevelReason.notJoined)
          Align(
            alignment: Alignment.centerLeft,
            child: GhostButton(
              label: 'Open your levels',
              onPressed: () => context.go(ZaveRoutes.contest),
            ),
          ),
      ],
    );
  }
}

/// The word-bank player, full screen on black: the web's `QuizHeader`, the
/// comment with its blanks, the bank, and the `ResultBar` fixed at the foot.
class _Player extends ConsumerWidget {
  const _Player({required this.level});

  final CommentLevelView level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommentPlay play = ref.watch(commentLevelActionsProvider);
    final CommentLevelActions actions = ref.read(
      commentLevelActionsProvider.notifier,
    );
    final int blankCount = level.blankCount ?? 0;
    final CommentSubmitResult? graded = play.graded;
    // Gone if the day's first try already missed, or this one was it.
    final bool firstTryGone =
        level.firstTry == CommentFirstTry.wrong || (graded?.firstTry ?? false);
    final String? error = play.error;

    return Scaffold(
      backgroundColor: LandingColors.black,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(
              // A column, not a lazy list: the picks live in the
              // controller, but the bank must never be torn down mid-tap.
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        CommentPlayerHeader(
                          progress: blankCount == 0
                              ? 0
                              : play.filled / blankCount,
                          onQuit: () => context.go(ZaveRoutes.contest),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  const Expanded(child: _PlayerTitle()),
                                  const SizedBox(width: 16),
                                  QuizPlexa(
                                    take: graded != null
                                        ? 'comment-wrong'
                                        : 'comment',
                                    mood: graded != null
                                        ? QuizMood.wrong
                                        : QuizMood.inspect,
                                  ),
                                ],
                              ),
                              if (level.post
                                  case final CommentPost post) ...<Widget>[
                                const SizedBox(height: 24),
                                CommentPostCard(
                                  author: post.author,
                                  firstLine: post.firstLine,
                                ),
                              ],
                              if (level.firstTry == CommentFirstTry.wrong &&
                                  graded == null) ...<Widget>[
                                const SizedBox(height: 24),
                                Text(
                                  kFirstTryMissedNote,
                                  style: LevelType.meta,
                                ),
                              ],
                              const SizedBox(height: 24),
                              BlankComment(
                                parts: splitTemplate(
                                  level.template ?? '',
                                  blankCount,
                                ),
                                words: <String?>[
                                  for (final int? i in play.slots)
                                    i == null ? null : level.bank[i],
                                ],
                                verdicts: graded?.blanks,
                                onTakeBack: play.frozen
                                    ? null
                                    : actions.takeBack,
                              ),
                              const SizedBox(height: 24),
                              WordBank(
                                bank: level.bank,
                                used: play.used,
                                onPick: play.frozen ? null : actions.place,
                              ),
                              if (error != null) ...<Widget>[
                                const SizedBox(height: 24),
                                LevelAlert(message: error),
                              ],
                              // The current level can be skipped (17 Nov
                              // 2026); it stays open today.
                              const ContestSkipLevel(
                                kind: PathNodeKind.comment,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            CommentResultBar(
              missLine: graded == null
                  ? null
                  : (firstTryGone ? kWrongLine : kFixLine),
              busy: play.busy,
              canCheck: play.full && !play.busy,
              onCheck: actions.check,
              onTryAgain: actions.tryAgain,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerTitle extends StatelessWidget {
  const _PlayerTitle();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          kCommentEyebrow,
          style: LandingType.body(
            13,
            weight: FontWeight.w500,
            color: LandingColors.ink55,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(
            'Complete the comment',
            style: LandingType.display(26, em: -0.04, height: 1.08),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap the words in order to fill the blanks.',
          style: LevelType.meta,
        ),
      ],
    );
  }
}

/// The finished comment: copy it, open the post, back to the path.
class _Done extends ConsumerWidget {
  const _Done({required this.level});

  final CommentLevelView level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CommentPlay play = ref.watch(commentLevelActionsProvider);
    final CommentLevelActions actions = ref.read(
      commentLevelActionsProvider.notifier,
    );
    final String comment = level.comment ?? '';
    final String? url = commentPostUrl(level);
    final CommentHandOff handOff = play.handOff;
    final bool refused = handOff == CommentHandOff.refused;
    final int? paid = level.pointsApplied;

    /// Copied and on its way to LinkedIn: the level is finished, so the app
    /// goes back to the path (the owner's call, 11 Nov 2026). Not when the
    /// copy was refused — the comment is still needed on screen.
    Future<void> act() async {
      final CommentHandOff outcome = await actions.handOff();
      if (outcome == CommentHandOff.copied && context.mounted) {
        context.go(ZaveRoutes.contest);
      }
    }

    /// After a failed open the comment is already on the clipboard, so the
    /// post opening now finishes the level as the pill would have. After a
    /// refused copy it only opens the post.
    Future<void> openPost() async {
      final bool opened = await actions.openPost();
      if (opened && handOff == CommentHandOff.notOpened && context.mounted) {
        context.go(ZaveRoutes.contest);
      }
    }

    return LevelSheet(
      children: <Widget>[
        const LevelHeader(
          kicker: '$kCommentEyebrow · done',
          title: 'Your comment is ready',
          lead: 'Post it under the original, in your own name.',
          beside: QuizPlexa(
            take: 'comment-done',
            mood: QuizMood.correct,
            react: true,
            height: 112,
          ),
        ),
        if (level.post case final CommentPost post)
          CommentPostCard(author: post.author, firstLine: post.firstLine),
        Semantics(
          label: 'Your comment',
          container: true,
          explicitChildNodes: true,
          child: LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Your comment', style: LevelType.meta),
                const SizedBox(height: 12),
                // Once a copy is refused the plain sentence is shown, ready
                // to select and copy by hand.
                if (!refused &&
                    level.template != null &&
                    level.answers.isNotEmpty)
                  FinishedComment(
                    parts: splitTemplate(level.template!, level.answers.length),
                    answers: level.answers,
                    comment: comment,
                  )
                else
                  SelectableText(
                    comment,
                    style: LandingType.body(16, height: 1.7),
                  ),
                if (paid != null && paid != 0) ...<Widget>[
                  const SizedBox(height: 12),
                  LevelXp(points: paid),
                ],
                if (level.firstTry == CommentFirstTry.wrong) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(kNoXpTodayLine, style: LevelType.meta),
                ],
              ],
            ),
          ),
        ),
        const WatchHow(guide: GuideId.comment),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            PrimaryButton(
              label: 'Comment on LinkedIn',
              // It copies, then opens: the web's pill shows both.
              icon: LandingIcons.copy,
              trailingIcon: LandingIcons.external,
              busy: play.busy,
              onPressed: act,
            ),
            if (_statusLine(handOff) case final String line) ...<Widget>[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(line, style: LevelType.meta),
              ),
            ],
            if ((refused || handOff == CommentHandOff.notOpened) &&
                url != null) ...<Widget>[
              const SizedBox(height: 32),
              GhostButton(
                label: 'Open post',
                trailingIcon: LandingIcons.external,
                onPressed: openPost,
              ),
            ],
            if (url == null) ...<Widget>[
              const SizedBox(height: 32),
              Text(
                'The post’s link is not available, so open it from your LinkedIn feed.',
                style: LevelType.meta,
              ),
            ],
          ],
        ),
        const LevelBack(),
      ],
    );
  }

  static String? _statusLine(CommentHandOff handOff) => switch (handOff) {
    CommentHandOff.idle => null,
    CommentHandOff.copied => kCopiedLine,
    CommentHandOff.refused =>
      'Your phone did not let us copy it. The comment is above — select it and copy it yourself, then open the post.',
    CommentHandOff.notOpened =>
      '$kCopiedLine. LinkedIn did not open — open the post below.',
  };
}

/// The player's shape while the level is read — and while the path decides
/// whether it may be. The ✕ is the real one: a slow open must never leave
/// someone without a way back. The web's `CommentSkeleton`, with its Check
/// at the foot.
class _CommentSkeleton extends StatelessWidget {
  const _CommentSkeleton();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LandingColors.black,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      CommentPlayerHeader(
                        progress: 0,
                        onQuit: () => context.go(ZaveRoutes.contest),
                      ),
                      const Expanded(
                        child: LandingSkeletonGroup(
                          label: 'Getting today’s post ready',
                          child: _SkeletonBody(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            CommentResultBar(
              missLine: null,
              busy: false,
              canCheck: false,
              onCheck: () {},
              onTryAgain: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBody extends StatelessWidget {
  const _SkeletonBody();

  @override
  Widget build(BuildContext context) {
    Widget line(double factor, {double height = 12}) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: factor,
      child: LandingSkeleton(height: height),
    );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const LandingSkeleton(width: 160, height: 12),
                  const SizedBox(height: 8),
                  line(0.7, height: 22),
                  const SizedBox(height: 8),
                  line(0.55),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const LandingSkeleton(width: 86, height: 96, radius: 18),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LandingColors.hairline, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const LandingSkeleton(width: 120, height: 12),
              const SizedBox(height: 10),
              line(1),
              const SizedBox(height: 10),
              line(0.8),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (int i = 0; i < 4; i++) ...<Widget>[
              LandingSkeleton(width: 56.0 + (i % 2) * 40, height: 16),
              Container(
                width: 84,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x33FFFFFF), width: 2),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (int i = 0; i < 7; i++)
              LandingSkeleton(
                width: (70 + (i * 37) % 50).toDouble(),
                height: 44,
                radius: 12,
              ),
          ],
        ),
      ],
    );
  }
}
