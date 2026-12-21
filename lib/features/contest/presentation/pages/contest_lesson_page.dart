import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../application/contest_controllers.dart';
import '../../application/lesson_controllers.dart';
import '../../application/skip_controllers.dart';
import '../../domain/contest_dates.dart';
import '../../domain/contest_repository.dart';
import '../../domain/contest_words.dart';
import '../../domain/lesson_parts.dart';
import '../../domain/lesson_rules.dart';
import '../widgets/lesson/checkpoint_view.dart';
import '../widgets/lesson/lesson_question.dart';
import '../widgets/lesson/lesson_score.dart';
import '../widgets/lesson/lesson_shell.dart';
import '../widgets/lesson/lesson_steps.dart';
import '../widgets/lesson/lesson_summary.dart';
import '../widgets/lesson/lesson_ui.dart';
import '../widgets/lesson/part_intro.dart';
import '../widgets/lesson/skip_sheet.dart';
import '../widgets/lesson/skipped_parts.dart';

/// **Today's lesson** — the web's `/levels/lesson` (`ContestQuiz.tsx`), on
/// the LandingLesson boards.
///
/// The round's set questions for the learner's band and five written for
/// their own work, interleaved by the server — the page counts whatever it
/// is sent. Everything this page decides about the lesson is on [LessonRun];
/// read its doc before changing what happens when. What the page holds
/// itself is only the visit's: which parts were started (each part opens on
/// its start screen until then) and the skip sheet.
///
/// ## The screens
///
/// The outline while the lesson is opened; "Couldn’t load today’s lesson";
/// the no-lesson screens (no round, not entered, not started, ended, no
/// lesson today); and, once there is a lesson: a part's start, one question
/// at a time, a checkpoint between parts, the parked screen when every part
/// left is skipped, and the day's result.
///
/// ## `?part=k`
///
/// A skipped part's node opens `/levels/lesson?part=k`: the visit starts on
/// that part when it is open or skipped, else where a plain visit would.
///
/// ## No shell
///
/// The lesson is a full-screen player on the black ground with its own ✕,
/// as on the web.
class ContestLessonPage extends ConsumerStatefulWidget {
  const ContestLessonPage({this.part, super.key});

  /// The part asked for, 1-based — `?part=k`. Null for a plain visit.
  final int? part;

  @override
  ConsumerState<ContestLessonPage> createState() => _ContestLessonPageState();
}

class _ContestLessonPageState extends ConsumerState<ContestLessonPage> {
  /// The parts (0-based) started on this visit, for [_startedDay].
  final Set<int> _started = <int>{};
  String? _startedDay;

  /// The part (1-based) the skip sheet is asking about.
  int? _asking;
  String? _skipError;

  @override
  void initState() {
    super.initState();
    ref.read(lessonRunProvider.notifier).request(widget.part);
  }

  @override
  void didUpdateWidget(ContestLessonPage old) {
    super.didUpdateWidget(old);
    if (old.part != widget.part) {
      ref.read(lessonRunProvider.notifier).request(widget.part);
    }
  }

  void _quit() => context.go(ZaveRoutes.contest);

  Future<void> _skip(int k) async {
    final LessonRun actions = ref.read(lessonRunProvider.notifier);
    setState(() => _skipError = null);
    final String? route = await actions.skipPart(k);
    if (!mounted) return;
    final LessonProblem? p = ref.read(lessonRunProvider).problem;
    if (route != null) {
      setState(() => _asking = null);
      context.go(route);
    } else if (p != null && p.skip) {
      setState(() => _skipError = p.message);
    } else {
      setState(() => _asking = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The standing and the path re-read when the app comes back — the result
    // and its next level read both.
    ref.watch(contestResumeRefreshProvider);
    final LessonRunState run = ref.watch(lessonRunProvider);
    final LessonRun actions = ref.read(lessonRunProvider.notifier);

    final TodayQuiz? quiz = run.quiz;
    // The round's rules, only when they are this lesson's round's (the web's
    // `sameRound`); the timezone is the round's either way.
    final LessonRules? fetched = ref.watch(lessonRulesProvider).value;
    final LessonRules? rules =
        fetched != null && quiz != null && fetched.contestId == quiz.contestId
        ? fetched
        : null;
    final String? timezone = fetched?.timezone;
    if (quiz?.dayKey != _startedDay) {
      _startedDay = quiz?.dayKey;
      _started.clear();
    }

    final Widget screen;
    if (quiz == null) {
      final String? failed = run.loadError;
      screen = failed == null
          ? LessonSkeleton(
              label: run.work == LessonWork.opening
                  ? 'Getting today’s lesson ready'
                  : 'Loading today’s lesson',
              writing: run.work == LessonWork.opening,
              onQuit: _quit,
            )
          : _LoadError(message: failed, onRetry: actions.retry, onQuit: _quit);
    } else if (!quiz.isReady || run.questions.isEmpty) {
      screen = _NoLesson(quiz: quiz, onQuit: _quit);
    } else {
      screen = switch (run.at) {
        AtScore() => _Score(run: run, actions: actions, onQuit: _quit),
        AtParked() => _Parked(run: run, actions: actions, onQuit: _quit),
        AtQuestion(:final int index) => _player(
          run,
          index,
          actions,
          rules: rules,
          timezone: timezone,
        ),
      };
    }

    final int? asking = _asking;
    return Scaffold(
      backgroundColor: LandingColors.black,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: asking == null
                ? screen
                : ExcludeSemantics(child: IgnorePointer(child: screen)),
          ),
          if (asking != null)
            Positioned.fill(
              child: LessonSkipSheet(
                part: asking,
                streak: ref.watch(contestOverviewProvider).value?.entry?.streak,
                keptAnswers:
                    asking - 1 < run.partStates.length &&
                    run.partStates[asking - 1].answeredInPart > 0,
                error: _skipError,
                timezone: timezone,
                busy: run.work == LessonWork.skipping,
                onSkip: () => _skip(asking),
                onCancel: () => setState(() {
                  _asking = null;
                  _skipError = null;
                }),
              ),
            ),
        ],
      ),
    );
  }

  /// A question — or its part's start screen, or the checkpoint over it.
  Widget _player(
    LessonRunState run,
    int index,
    LessonRun actions, {
    required LessonRules? rules,
    required String? timezone,
  }) {
    final LessonPart? checkpoint = run.shownCheckpoint;
    final List<PublicQuizItem> questions = run.questions;
    final List<LessonPart> parts = lessonPartBounds(questions.length);
    final bool canSkip =
        run.quiz?.dayKey != null &&
        !ref.watch(skipCooldownProvider) &&
        run.work == null;
    final ContestPath? path = ref.watch(contestPathProvider).value;
    final int? streak = ref.watch(contestOverviewProvider).value?.entry?.streak;
    final bool skipping = run.work == LessonWork.skipping;
    final TodayQuiz? q = run.quiz;
    final bool scoring = !(q?.scoringPaused ?? false);
    final String? band = q?.band;
    // What a right answer pays at today's band, from the round's rules.
    final int? perRight = band == null ? null : rules?.byBand[band];

    void ask(int k) => setState(() {
      _asking = k;
      _skipError = null;
    });

    CheckpointPart doneOf(LessonPart p) {
      int right = 0;
      int xp = 0;
      for (int j = p.start; j < p.end; j++) {
        final LessonAnswer? a = run.answers[questions[j].id];
        if (a == null) continue;
        if (a.correct) right++;
        xp += a.pointsApplied ?? 0;
      }
      return CheckpointPart(
        part: p.index + 1,
        right: right,
        size: p.size,
        xp: xp,
      );
    }

    bool fullyAnswered(LessonPart p) => <int>[
      for (int j = p.start; j < p.end; j++) j,
    ].every((int j) => run.answers.containsKey(questions[j].id));

    final LessonPartView? here = run.partAt(index);

    // A part's start screen: the part is open, nothing in it is answered,
    // and it was not started on this visit. A skipped part opens without it.
    if (checkpoint == null &&
        here != null &&
        here.state == LessonPartState.today &&
        here.answeredInPart == 0 &&
        !_started.contains(here.index)) {
      final TodayQuiz quiz = run.quiz!;
      final int k = here.index + 1;
      return PartIntro(
        part: k,
        parts: parts.length,
        size: here.size,
        total: questions.length,
        level: lessonPartLevel(path, k),
        done: <CheckpointPart>[
          for (final LessonPart p in parts)
            if (p.index != here.index && fullyAnswered(p)) doneOf(p),
        ],
        paused: quiz.scoringPaused,
        setOnly: (quiz.started ?? false) && quiz.ownQuestions == 0,
        ownInPart: <PublicQuizItem>[
          for (int j = here.start; j < here.end; j++) questions[j],
        ].where((PublicQuizItem q) => q.isOwn).length,
        streak: streak,
        right: perRight,
        wrongSet: rules?.wrongSet,
        wrongOwn: rules?.wrongOwn,
        timezone: timezone,
        onStart: () => setState(() => _started.add(here.index)),
        onQuit: _quit,
        onSkip: canSkip ? () => ask(k) : null,
        skipping: skipping,
      );
    }

    // "Skip this part": only on the open part, before the question is
    // answered, with nothing in flight, and not just after a skip.
    final bool skipHere =
        canSkip &&
        checkpoint == null &&
        here != null &&
        here.state == LessonPartState.today &&
        !run.answers.containsKey(questions[index].id);

    // Not keyed per question — see [LessonQuestion].
    final Widget question = LessonQuestion(
      run: run,
      index: index,
      onPick: actions.pick,
      onCheck: actions.answer,
      onNext: actions.next,
      onQuit: _quit,
      onSkipPart: skipHere ? () => ask(here.index + 1) : null,
      rules: rules,
    );
    if (checkpoint == null) return question;
    final int nextIndex = checkpoint.index + 1;
    final bool nextOpen =
        nextIndex < run.partStates.length &&
        run.partStates[nextIndex].state == LessonPartState.today;
    final LessonPart next = parts[nextIndex];
    final CheckpointPart thisPart = doneOf(checkpoint);
    final int nextLeft = <int>[
      for (int j = next.start; j < next.end; j++) j,
    ].where((int j) => !run.answers.containsKey(questions[j].id)).length;
    final int rightSoFar = run.answers.values
        .where((LessonAnswer a) => a.correct)
        .length;
    final FinishBonus? bonus = q?.finishBonus;

    return Stack(
      children: <Widget>[
        // Inert under the checkpoint: it is a modal, and nothing behind it
        // may take a tap or be read out. Kept so Plexa's take carries on.
        Positioned.fill(
          child: ExcludeSemantics(child: IgnorePointer(child: question)),
        ),
        Positioned.fill(
          child: CheckpointView(
            part: checkpoint.index + 1,
            parts: parts.length,
            right: thisPart.right,
            size: checkpoint.size,
            xp: thisPart.xp,
            soFar: <CheckpointPart>[
              for (final LessonPart p in parts)
                if (fullyAnswered(p)) doneOf(p),
            ],
            nextLeft: nextLeft,
            nextUpTo: scoring && perRight != null ? perRight * nextLeft : null,
            finishUpTo: scoring && streak != null
                ? finishUpTo(
                    rules,
                    finishBonus: bonus == null
                        ? null
                        : (points: bonus.points, minCorrect: bonus.minCorrect),
                    rightSoFar: rightSoFar,
                    left: questions.length - run.answers.length,
                    streakAfter: streak + 1,
                  )
                : null,
            timezone: timezone,
            nextLevel: lessonPartLevel(path, nextIndex + 1)?.n,
            streak: streak,
            onContinue: () {
              setState(() => _started.add(nextIndex));
              actions.next();
            },
            onQuit: _quit,
            onSkipNext: canSkip && nextOpen ? () => ask(nextIndex + 1) : null,
            skipping: skipping,
          ),
        ),
      ],
    );
  }
}

/// The day's questions as numbered steps, each answered one a tap from its
/// answer again.
LessonSteps _steps(LessonRunState run, LessonRun actions) => LessonSteps(
  questions: run.questions,
  answers: run.answers,
  at: run.at,
  isReachable: run.isReachable,
  locked: run.isBusy,
  onGo: (int i) => actions.go(AtQuestion(i)),
);

/// The day, finished.
class _Score extends StatelessWidget {
  const _Score({
    required this.run,
    required this.actions,
    required this.onQuit,
  });

  final LessonRunState run;
  final LessonRun actions;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    final TodayQuiz quiz = run.quiz!;
    final List<PublicQuizItem> questions = run.questions;
    final int total = questions.length;
    final int parts = lessonPartBounds(total).length;
    final List<LessonLearnt> learnt = <LessonLearnt>[
      for (int i = 0; i < total; i++)
        if (run.answers[questions[i].id] case final LessonAnswer a)
          LessonLearnt(
            questions[i],
            a,
            number: i + 1,
            part: parts > 1 ? (partOf(i, total)?.index ?? 0) + 1 : null,
          ),
    ];
    return LessonScore(
      quiz: quiz,
      total: total,
      rightCount: run.correctCount,
      answers: <LessonAnswer>[for (final LessonLearnt l in learnt) l.answer],
      learnt: learnt,
      steps: _steps(run, actions),
      onQuit: onQuit,
    );
  }
}

/// Every part left is skipped and none was asked for: what is still open,
/// each skipped part, and the next level.
class _Parked extends StatelessWidget {
  const _Parked({
    required this.run,
    required this.actions,
    required this.onQuit,
  });

  final LessonRunState run;
  final LessonRun actions;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    final List<int> skipped = <int>[
      for (final LessonPartView p in run.partStates)
        if (p.state == LessonPartState.skipped) p.index + 1,
    ];
    return LessonFrame(
      header: LessonPlainHeader(label: 'Today’s lesson', onClose: onQuit),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      content: <Widget>[
        SkippedPartsView(
          parts: skipped,
          onDo: (int k) {
            if (k < 1 || k > run.partStates.length) return;
            final int? i = run.firstOpenIn(run.partStates[k - 1]);
            if (i != null) actions.go(AtQuestion(i));
          },
        ),
        _steps(run, actions),
      ],
    );
  }
}

/// A lesson with nothing to answer: no round, not entered, not started,
/// ended, or no lesson today — the web's `LessonUnavailable` on the
/// LandingLessonNone board. The status words are the web's, verbatim.
class _NoLesson extends StatelessWidget {
  const _NoLesson({required this.quiz, required this.onQuit});

  final TodayQuiz quiz;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    // A ready lesson with no questions, or a status this build does not
    // know, reads as the quietest one.
    final (String title, String? line) = switch (quiz.status) {
      QuizStatus.noContest => (
        'New levels are on the way',
        'The levels reset between rounds, and the next round starts soon. Its lessons will show up on your levels page.',
      ),
      QuizStatus.notJoined => ('Open your levels first', null),
      QuizStatus.upcoming => (
        'Not open yet',
        'The daily lesson opens on the first day of the round.',
      ),
      QuizStatus.ended => (
        'This round has ended',
        'The daily lesson closed with it. The next round’s lessons will show up on your levels page.',
      ),
      QuizStatus.noQuizToday ||
      QuizStatus.ready => ('No lesson today', noQuizLine(quiz)),
    };
    final bool notJoined = quiz.status == QuizStatus.notJoined;
    final bool noneToday =
        quiz.status == QuizStatus.noQuizToday ||
        quiz.status == QuizStatus.ready;
    final String? band = quiz.band;
    final String kicker =
        quiz.status == QuizStatus.noQuizToday && band != null && band.isNotEmpty
        ? '$band · Lesson'
        : 'Lesson';
    final TextStyle lineStyle = LandingType.body(
      16,
      height: 1.6,
      color: LandingColors.ink88,
    );

    return LessonFrame(
      header: LessonPlainHeader(label: 'Lesson', onClose: onQuit),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      content: <Widget>[
        const Center(child: PlexaArt(PlexaArt.meter, width: 190)),
        Text(kicker, style: LandingType.mono(14, color: LandingColors.ink62)),
        Semantics(
          header: true,
          child: Text(
            title,
            style: LandingType.display(30, em: -0.04, height: 1.08),
          ),
        ),
        if (notJoined)
          _NotJoinedLine(style: lineStyle)
        else
          Text(line ?? noQuizLine(quiz), style: lineStyle),
        if (noneToday)
          Text(
            'Your other levels are open.',
            style: LandingType.body(16, color: LandingColors.ink62),
          ),
      ],
      end: <Widget>[
        LessonNextFoot(
          action: notJoined
              ? const NextLevel(
                  route: ZaveRoutes.contest,
                  label: 'Open your levels',
                )
              : null,
        ),
      ],
    );
  }
}

/// Why someone with no place in the round cannot take the lesson yet.
///
/// There is no join step: opening the levels page enters the learner.
/// Someone who arrives here first — from an old link — is sent there. The
/// overview — the same read the levels page makes — decides the line, and
/// its read is itself what enters them.
class _NotJoinedLine extends ConsumerWidget {
  const _NotJoinedLine({required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ContestOverview? overview = ref.watch(contestOverviewProvider).value;
    String line =
        'Open your levels page once and today’s lesson opens here. There is nothing to join.';
    if (overview != null && overview.phase == ContestPhase.upcoming) {
      // Day 1's calendar date as the round counts it — never the start
      // instant through this phone's clock, which reads a day early west of
      // the round's timezone.
      final String starts = dayKeyShort(overview.contest.firstDayKey);
      line =
          'Your levels open on the first day of the round${starts.isEmpty ? '' : ', $starts'}. There is nothing to join.';
    }
    return Text(line, style: style);
  }
}

/// The lesson could not be read at all — the LandingLessonStatesLoad board.
class _LoadError extends StatelessWidget {
  const _LoadError({
    required this.message,
    required this.onRetry,
    required this.onQuit,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return LessonFrame(
      header: LessonQuizHeader(label: 'Lesson', onClose: onQuit),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      content: <Widget>[
        Semantics(
          liveRegion: true,
          container: true,
          child: LandingPanel(
            tone: PanelTone.ink,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: LessonAlertGlyph(),
                ),
                const SizedBox(height: 10),
                Semantics(
                  header: true,
                  child: Text(
                    'Couldn’t load today’s lesson',
                    style: LandingType.display(26, em: -0.04, height: 1.1),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Check your connection. Nothing you did today is lost.',
                  style: LandingType.body(
                    16,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Align(
          alignment: Alignment.centerRight,
          child: PlexaMoment(PlexaMomentClip.oopsWrench, width: 96),
        ),
      ],
      end: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LessonWhitePill(label: 'Try again', onPressed: onRetry),
            const SizedBox(height: 6),
            const LessonBackToToday(),
            const SizedBox(height: 6),
            Text(
              'Today’s lesson stays open $kUntilDayEnd.',
              textAlign: TextAlign.center,
              style: LandingType.body(13, color: LandingColors.ink62),
            ),
          ],
        ),
      ],
    );
  }
}
