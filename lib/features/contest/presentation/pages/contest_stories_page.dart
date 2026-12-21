import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/motion/app_haptics.dart';
import '../../application/habit_level_controllers.dart';
import '../../domain/habit_level_repository.dart';
import '../../domain/contest_failures.dart';
import '../../domain/contest_path.dart';
import '../../domain/habit_level_words.dart';
import '../widgets/habit/habit_parts.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';

/// `/contest/stories` — Sunday's "Add this week's stories" (owner, 3 Dec
/// 2026; the web's `StoriesCheckin`). Plexa asks four questions; each answer
/// is filed in the Substance Bank, and the level is done once the week has
/// two.
class ContestStoriesPage extends ConsumerStatefulWidget {
  const ContestStoriesPage({super.key});

  @override
  ConsumerState<ContestStoriesPage> createState() => _StoriesState();
}

class _StoriesState extends ConsumerState<ContestStoriesPage> {
  final TextEditingController _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<HabitLevelView> level = ref.watch(
      habitLevelProvider(HabitKind.stories),
    );
    final HabitLevelView? view = level.value;
    if (view != null) {
      // Plexa opens with the first question once the level is known.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(storiesCheckinProvider.notifier).start(view);
      });
    }
    return LevelSheet(
      onRefresh: () async {
        ref.invalidate(habitLevelProvider(HabitKind.stories));
      },
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'Sunday · Your stories',
          title: 'Add this week’s stories',
          points: view?.points,
          lead:
              'Two real things from your week. Your posts this week are '
              'written from them, so Plexa never has to invent one.',
        ),
        level.when(
          loading: () => const HabitLoading(),
          error: (Object e, StackTrace _) => LevelLoadError(
            title: 'Could not load the level',
            message: contestMessage(e),
            onRetry: () =>
                ref.invalidate(habitLevelProvider(HabitKind.stories)),
          ),
          data: (HabitLevelView v) => v.status == HabitStatus.unavailable
              ? HabitUnavailable(view: v)
              : _CheckIn(view: v, draft: _draft),
        ),
      ],
    );
  }
}

class _CheckIn extends ConsumerWidget {
  const _CheckIn({required this.view, required this.draft});

  final HabitLevelView view;
  final TextEditingController draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final StoriesCheckinState s = ref.watch(storiesCheckinProvider);
    final StoriesCheckin actions = ref.read(storiesCheckinProvider.notifier);
    final int required = view.progress.required > 0
        ? view.progress.required
        : 2;
    final int added = actions.added(view).clamp(0, required);
    final bool done = view.isDone || s.paid != null;
    final CheckinPrompt? prompt = s.prompt;
    final String? points = habitPointsLine(view);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  LevelDot(
                    tone: done ? LevelTone.live : LevelTone.waiting,
                    label: '$added of $required added',
                  ),
                  if (done && (s.paid ?? 0) > 0)
                    LevelXp(points: s.paid!)
                  else if (points != null)
                    Text(points, style: LevelType.meta),
                ],
              ),
              const SizedBox(height: 12),
              Semantics(
                label: 'Stories added this week',
                value: '$added of $required',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: required == 0 ? 0 : added / required,
                    minHeight: 8,
                    backgroundColor: LandingColors.glass,
                    color: LandingColors.live,
                  ),
                ),
              ),
              if (done) ...<Widget>[
                const SizedBox(height: 16),
                const LevelNext(from: PathNodeKind.stories),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final CheckinTurn t in s.turns) _Bubble(turn: t),
                  ],
                ),
              ),
              if (prompt != null) ...<Widget>[
                const SizedBox(height: 12),
                LandingField(
                  label: prompt.ask,
                  hideLabel: true,
                  controller: draft,
                  placeholder: 'In your own words…',
                  multiline: true,
                  minLines: 3,
                  maxLength: kStoryMaxChars,
                  error: s.error,
                  enabled: !s.busy,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    PrimaryButton(
                      label: s.busy ? 'Saving…' : 'Send',
                      busy: s.busy,
                      onPressed: () async {
                        final bool sent = await actions.send(draft.text, view);
                        if (sent) draft.clear();
                      },
                    ),
                    GhostButton(
                      label: 'Skip this question',
                      onPressed: s.busy ? null : actions.skipQuestion,
                    ),
                  ],
                ),
              ],
              if (s.settleError case final String e) ...<Widget>[
                const SizedBox(height: 12),
                LevelAlert(message: e),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        LevelTextLink(
          label: 'Your stories stay in your Substance Bank',
          onTap: () => context.push(ZaveRoutes.persona),
        ),
        if (!done) const ContestSkipLevel(kind: PathNodeKind.stories),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn});

  final CheckinTurn turn;

  @override
  Widget build(BuildContext context) {
    final bool mine = !turn.fromPlexa;
    return _ReplyTick(active: !mine, child: _align(context, mine));
  }

  Widget _align(BuildContext context, bool mine) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: mine ? LandingColors.lavender : LandingColors.glass,
              borderRadius: BorderRadius.circular(22),
              border: mine ? null : Border.all(color: LandingColors.glassLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (!mine)
                  Text(
                    'Plexa',
                    style: LandingType.mono(12, color: LandingColors.lavender),
                  ),
                Semantics(
                  label: mine ? 'You: ${turn.text}' : turn.text,
                  excludeSemantics: true,
                  child: Text(
                    turn.text,
                    style: LandingType.body(
                      15,
                      height: 1.5,
                      color: mine
                          ? const Color(0xFF0B0830)
                          : LandingColors.ink88,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Plexa replied: one tick, only soon after the learner's own tap and once
/// per run of bubbles (the web's `usePlexaReplyHaptic`).
class _ReplyTick extends StatefulWidget {
  const _ReplyTick({required this.child, this.active = true});

  final Widget child;
  final bool active;

  @override
  State<_ReplyTick> createState() => _ReplyTickState();
}

class _ReplyTickState extends State<_ReplyTick> {
  @override
  void initState() {
    super.initState();
    if (widget.active) AppHaptics.reply();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
