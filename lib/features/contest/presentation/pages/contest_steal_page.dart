import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/habit_level_controllers.dart';
import '../../domain/habit_level_repository.dart';
import '../../domain/contest_failures.dart';
import '../../domain/contest_path.dart';
import '../../domain/habit_level_words.dart';
import '../widgets/habit/habit_parts.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';

/// Which way the post is shared: pasted, or a screenshot. UI-only.
final stealModeProvider = NotifierProvider.autoDispose<_StealMode, bool>(
  _StealMode.new,
);

class _StealMode extends Notifier<bool> {
  /// True: a screenshot.
  @override
  bool build() => false;

  void set(bool screenshot) => state = screenshot;
}

/// `/contest/steal` — Tuesday's "Steal a post's structure" (owner, 3 Dec
/// 2026; the web's `StealStructure`). Paste a post that worked, or upload a
/// screenshot; Plexa keeps only its SHAPE. Never another person's numbers.
class ContestStealPage extends ConsumerStatefulWidget {
  const ContestStealPage({super.key});

  @override
  ConsumerState<ContestStealPage> createState() => _StealPageState();
}

class _StealPageState extends ConsumerState<ContestStealPage> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<HabitLevelView> level = ref.watch(
      habitLevelProvider(HabitKind.steal),
    );
    final HabitLevelView? view = level.value;
    return LevelSheet(
      onRefresh: () async =>
          ref.invalidate(habitLevelProvider(HabitKind.steal)),
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'Tuesday · Steal a structure',
          title: 'Steal a post’s structure',
          points: view?.points,
          lead:
              'Find a post that worked in your field. Plexa keeps only its '
              'shape — the hook, the order of its parts, its length — so you '
              'can write your own story in it.',
        ),
        level.when(
          loading: () => const HabitLoading(),
          error: (Object e, StackTrace _) => LevelLoadError(
            title: 'Could not load the level',
            message: contestMessage(e),
            onRetry: () => ref.invalidate(habitLevelProvider(HabitKind.steal)),
          ),
          data: (HabitLevelView v) => _Body(view: v, text: _text),
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view, required this.text});

  final HabitLevelView view;
  final TextEditingController text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final StealState s = ref.watch(stealActionsProvider);
    final StealActions actions = ref.read(stealActionsProvider.notifier);
    final bool screenshot = ref.watch(stealModeProvider);
    final bool done = view.isDone || s.paid != null;
    final StealResult? result = s.result;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (view.status == HabitStatus.unavailable) ...<Widget>[
          HabitUnavailable(view: view),
          const SizedBox(height: 16),
        ],
        if (done) ...<Widget>[
          HabitDone(
            label: 'Structure saved to your library',
            view: view,
            paid: s.paid,
            from: PathNodeKind.steal,
          ),
          const SizedBox(height: 16),
        ],
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final bool shot in const <bool>[false, true])
                    Semantics(
                      selected: screenshot == shot,
                      child: shot == screenshot
                          ? PrimaryButton(
                              label: shot
                                  ? 'Upload a screenshot'
                                  : 'Paste the post',
                              onPressed: () {},
                            )
                          : GhostButton(
                              label: shot
                                  ? 'Upload a screenshot'
                                  : 'Paste the post',
                              onPressed: () => ref
                                  .read(stealModeProvider.notifier)
                                  .set(shot),
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (!screenshot)
                LandingField(
                  label: 'The post’s text, as it appears on LinkedIn',
                  controller: text,
                  placeholder: 'Paste the whole post here…',
                  multiline: true,
                  minLines: 6,
                  maxLength: kStealMaxChars,
                )
              else ...<Widget>[
                Text(
                  'A screenshot of the post (PNG, JPEG, WebP or HEIC, up to '
                  '8 MB)',
                  style: LevelType.meta,
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: s.image == null
                      ? 'Choose a screenshot'
                      : 'Chosen: ${s.image!.name}',
                  onPressed: s.reading ? null : actions.chooseImage,
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Only the structure is kept. The post’s words and the '
                'screenshot are not stored.',
                style: LevelType.meta,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: s.reading ? 'Reading…' : 'Read its structure',
                busy: s.reading,
                onPressed: () =>
                    actions.read(text: text.text, useImage: screenshot),
              ),
              if (s.error case final String e) ...<Widget>[
                const SizedBox(height: 12),
                HabitRefusal(message: e, plan: s.plan),
              ],
            ],
          ),
        ),
        if (result != null) ...<Widget>[
          const SizedBox(height: 16),
          _DraftCard(result: result),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: PrimaryButton(
              label: s.saved
                  ? 'Saved'
                  : s.saving
                  ? 'Saving…'
                  : 'Save to my structures',
              busy: s.saving,
              onPressed: s.saved
                  ? null
                  : () async {
                      await actions.save(
                        settle: view.status == HabitStatus.open,
                      );
                      text.clear();
                    },
            ),
          ),
          if (s.saveError case final String e) ...<Widget>[
            const SizedBox(height: 12),
            LevelAlert(message: e),
          ],
        ],
        if (!done) const ContestSkipLevel(kind: PathNodeKind.steal),
      ],
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.result});

  final StealResult result;

  @override
  Widget build(BuildContext context) {
    final StolenStructure d = result.draft;
    final StructureMatch? m = result.match;
    return Semantics(
      label: 'The structure Plexa read',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(d.hookLabel, style: LevelType.kicker),
            const SizedBox(height: 4),
            Text(d.name, style: LevelType.cardTitle),
            const SizedBox(height: 4),
            Text(d.hookLine, style: LevelType.body),
            const SizedBox(height: 12),
            HabitSteps(
              steps: <String>[
                for (final StructureStep st in d.steps)
                  '${st.label} — ${st.guide}',
              ],
            ),
            Text(d.lengthLine, style: LevelType.meta),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  const TextSpan(
                    text: 'Why it worked: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: d.whyItWorked),
                ],
              ),
              style: LevelType.body,
            ),
            if (m != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Same shape as “${m.name}” · ${m.savedLine ?? m.sourceLine}',
                style: LevelType.meta,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
