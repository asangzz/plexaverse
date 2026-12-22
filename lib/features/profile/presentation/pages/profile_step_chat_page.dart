import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/domain/contest_path.dart';
import '../../../contest/presentation/widgets/skip_level.dart';
import '../../application/free_guide_controllers.dart';
import '../../application/profile_level_controllers.dart';
import '../../domain/free_guide.dart';
import '../../domain/profile_steps.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';
import '../widgets/profile_aside.dart';
import '../widgets/profile_chat_parts.dart';
import '../widgets/profile_kit.dart';

/// Where a step's chat was opened from (the web's `useStepOrigin`).
///
///   • [levels] — a first-week level on the path: Skip is offered, a done
///     step opens on its done screen, and the way out is "Back to levels".
///   • [profile] — the Profile page: nothing to skip, it always opens on the
///     first question (the learner came to change it), "Back to profile".
enum ProfileStepOrigin { levels, profile }

/// One LinkedIn profile step — the headline, the About, the banner or the
/// free guide — as a chat with Plexa (the web's /levels/profile and
/// /profile/linkedin, components/contest/tasks/profile). LinkedIn's API
/// cannot edit a profile, so Plexa writes, the learner pastes, and telling
/// her so (`POST /contest/tasks/profile`) is what finishes the level.
///
/// Plexa never adds a credential or a figure the learner did not give: the
/// rewrites and drafts come from their own material (the server's rule).
class ProfileStepChatPage extends ConsumerStatefulWidget {
  const ProfileStepChatPage({required this.origin, this.step, super.key});

  final ProfileStepOrigin origin;
  final String? step;

  @override
  ConsumerState<ProfileStepChatPage> createState() =>
      _ProfileStepChatPageState();
}

/// Each profile step's "Watch how" guide (the web's STEP_GUIDE).
const Map<String, GuideId> _stepGuide = <String, GuideId>{
  'headline': GuideId.headline,
  'about': GuideId.about,
  'banner': GuideId.banner,
  'guide': GuideId.featuredGuide,
};

class _ProfileStepChatPageState extends ConsumerState<ProfileStepChatPage> {
  /// What the chat on screen has now: the bar's fill and the preview's words.
  final ValueNotifier<ProfileStepPreview> _preview =
      ValueNotifier<ProfileStepPreview>(const ProfileStepPreview());

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  void _leave() {
    if (widget.origin == ProfileStepOrigin.levels) {
      context.go(ZaveRoutes.contest);
      return;
    }
    final NavigatorState nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      context.go(ZaveRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ProfileLevelsView> read = ref.watch(profileLevelsProvider);
    final ProfileLevelsView? view = read.value;
    final String s = profileStepOrder.contains(widget.step)
        ? widget.step!
        : (view?.firstStep() ?? 'headline');
    final ProfileStepOrigin origin = widget.origin;

    ref.listen<ProfileStepWork>(profileStepActionsProvider(s), (
      ProfileStepWork? _,
      ProfileStepWork next,
    ) {
      final PlanRefusal? no = next.refusal;
      if (no == null) return;
      ref.read(profileStepActionsProvider(s).notifier).clear();
      PlanLimitSheet.show(context, no);
    });

    // The web's phone header: Plexa, the step's title, "<step> · n of 4",
    // Watch how, Close — and the bar of the four steps under it.
    final Widget header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SizedBox(
                width: 42,
                child: PlexaArt(PlexaArt.shoutout, width: 42),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        profileStepTitle(s),
                        style: LandingType.display(18, em: -0.03, height: 1.15),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profileStepWord(s)} · '
                      '${profileStepOrder.indexOf(s) + 1}\u00a0of\u00a0'
                      '${profileStepOrder.length}',
                      style: LandingType.mono(
                        12,
                        height: 18 / 12,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                ),
              ),
              if (_stepGuide[s] != null) ...<Widget>[
                const SizedBox(width: 12),
                WatchHow(guide: _stepGuide[s]!, variant: WatchHowVariant.icon),
              ],
              const SizedBox(width: 12),
              LandingIconButton(
                glyph: LandingIcons.close,
                label: 'Close',
                onPressed: _leave,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<ProfileStepPreview>(
            valueListenable: _preview,
            builder: (BuildContext context, ProfileStepPreview p, Widget? _) =>
                StepProgressBar(view: view, step: s, progress: p.progress),
          ),
        ],
      ),
    );

    // The step's chat draws its own log and pinned footer (_StepStage); the
    // loading and failed reads have no footer.
    final Widget chat = view != null
        ? switch (s) {
            'about' => _AboutChat(
              key: ValueKey<String>('about-${origin.name}'),
              view: view,
              origin: origin,
              preview: _preview,
            ),
            'banner' => _BannerChat(
              key: ValueKey<String>('banner-${origin.name}'),
              view: view,
              origin: origin,
              preview: _preview,
            ),
            'guide' => _GuideChat(
              view: view,
              origin: origin,
              preview: _preview,
            ),
            _ => _HeadlineChat(
              key: ValueKey<String>('headline-${origin.name}'),
              view: view,
              origin: origin,
              preview: _preview,
            ),
          }
        : ListView(
            padding: const EdgeInsets.fromLTRB(
              LandingSize.gutter,
              24,
              LandingSize.gutter,
              40,
            ),
            children: <Widget>[
              if (read.hasError)
                ProfileAlert(
                  title: 'Couldn’t load your profile steps',
                  detail: 'Check your connection and try again.',
                )
              else
                const StepLoading('Loading your profile steps'),
              if (read.hasError) ...<Widget>[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: 'Try again',
                    onPressed: () => ref.invalidate(profileLevelsProvider),
                  ),
                ),
              ],
            ],
          );

    return LandingScaffold(
      header: header,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          if (view == null || c.maxWidth < profileAsideMinWidth) {
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: chat,
              ),
            );
          }
          // From a tablet held sideways: the LinkedIn preview beside the
          // chat, as the web draws it from xl.
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: chat,
                    ),
                  ),
                ),
                const SizedBox(width: 32),
                SizedBox(
                  width: 420,
                  child: ValueListenableBuilder<ProfileStepPreview>(
                    valueListenable: _preview,
                    builder:
                        (
                          BuildContext context,
                          ProfileStepPreview p,
                          Widget? _,
                        ) => ProfileAside(step: s, view: view, preview: p),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The way out once a step is done, and the next step (the web's
/// One stage of a step's chat, as the web's ProfileStepShell lays it out:
/// the conversation in a log ANCHORED TO THE BOTTOM, as a chat is (a short
/// question sits just above its answer; `content-end`, `min-h-full`), and
/// the stage's actions in a footer PINNED under it on black, outside the
/// scroll. Keyed per stage, so a new question opens at its top.
class _StepStage extends StatelessWidget {
  const _StepStage({required this.body, required this.footer, super.key});

  final List<Widget> body;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final double safeBottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Semantics(
            label: 'Conversation with Plexa',
            container: true,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) =>
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      LandingSize.gutter,
                      24,
                      LandingSize.gutter,
                      12,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(0, c.maxHeight - 36),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: body,
                      ),
                    ),
                  ),
            ),
          ),
        ),
        if (footer.isNotEmpty)
          ColoredBox(
            color: LandingColors.black,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                LandingSize.gutter,
                4,
                LandingSize.gutter,
                math.max(safeBottom, 14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: footer,
              ),
            ),
          ),
      ],
    );
  }
}

/// DoneFooter): "Back to levels" / "Back to profile", "Next: …", and the
/// step's own "Change it".
class _DoneFooter extends StatelessWidget {
  const _DoneFooter({
    required this.view,
    required this.step,
    required this.origin,
    this.onChange,
    this.changeLabel = 'Change it',
  });

  final ProfileLevelsView view;
  final String step;
  final ProfileStepOrigin origin;
  final VoidCallback? onChange;
  final String changeLabel;

  @override
  Widget build(BuildContext context) {
    final bool levels = origin == ProfileStepOrigin.levels;
    final String? next = view.nextAfter(step, anyDay: !levels);
    final String base = levels
        ? ZaveRoutes.contestProfile
        : ZaveRoutes.profileLinkedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PrimaryButton(
          label: levels ? 'Back to levels' : 'Back to profile',
          expand: true,
          onPressed: () {
            if (levels) {
              context.go(ZaveRoutes.contest);
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go(ZaveRoutes.profile);
            }
          },
        ),
        const SizedBox(height: 12),
        QuietActions(<Widget>[
          if (next != null)
            UnderlinedAction(
              label: 'Next: ${profileStepTitle(next)}',
              onPressed: () => context.replace('$base?step=$next'),
            ),
          if (onChange != null)
            UnderlinedAction(label: changeLabel, onPressed: onChange),
        ]),
      ],
    );
  }
}

/// The level's Skip, only from the levels and only while not done.
class _SkipIfLevel extends StatelessWidget {
  const _SkipIfLevel({required this.origin, required this.done});

  final ProfileStepOrigin origin;
  final bool done;

  @override
  Widget build(BuildContext context) =>
      origin == ProfileStepOrigin.levels && !done
      ? const Center(child: ContestSkipLevel(kind: PathNodeKind.profile))
      : const SizedBox.shrink();
}

/// Plexa's last failure on this step, read aloud when it lands.
class _WorkError extends ConsumerWidget {
  const _WorkError(this.step);

  final String step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? error = ref.watch(profileStepActionsProvider(step)).error;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: PlexaNote(text: error),
    );
  }
}

/// "Saved. Today’s level is finished." — said once the save lands.
class _SavedSaid extends StatelessWidget {
  const _SavedSaid({required this.origin});

  final ProfileStepOrigin origin;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: SavedLine(
      origin == ProfileStepOrigin.levels
          ? 'Saved. Today’s level is finished.'
          : 'Saved.',
    ),
  );
}

// ─── Headline ──────────────────────────────────────────────────────────────

enum _HeadlineStage { now, pick, paste, done }

const List<String> _headlinePaste = <String>[
  'Copy your new headline.',
  'Open your profile and tap the pencil by your name.',
  'Paste it into Headline and save.',
];

class _HeadlineChat extends ConsumerStatefulWidget {
  const _HeadlineChat({
    required this.view,
    required this.origin,
    this.preview,
    super.key,
  });

  final ProfileLevelsView view;
  final ProfileStepOrigin origin;

  /// Told what is on screen: the header's bar and the LinkedIn preview.
  final ValueNotifier<ProfileStepPreview>? preview;

  @override
  ConsumerState<_HeadlineChat> createState() => _HeadlineChatState();
}

class _HeadlineChatState extends ConsumerState<_HeadlineChat> {
  late _HeadlineStage _stage;
  final TextEditingController _pasted = TextEditingController();
  final TextEditingController _own = TextEditingController();
  final TextEditingController _ask = TextEditingController();
  final List<StepChatLine> _lines = <StepChatLine>[];

  /// Options Plexa changed on request, after her rewrites.
  final List<String> _extras = <String>[];
  String? _picked;
  bool _writingOwn = false;
  bool _pasteOpen = false;
  bool _later = false;

  bool get _done => widget.view.isDone('headline');
  ProfileStepActions get _actions =>
      ref.read(profileStepActionsProvider('headline').notifier);

  @override
  void initState() {
    super.initState();
    _stage = _done && widget.origin == ProfileStepOrigin.levels
        ? _HeadlineStage.done
        : _HeadlineStage.now;
    final HeadlineGrade? kept = ref
        .read(profileStepActionsProvider('headline'))
        .grade;
    if (kept != null && kept.rewrites.isNotEmpty) {
      _picked = kept.rewrites.first.text;
    }
    // The web grades once on open while the step is not done (once a day).
    if (!_done) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ProfileStepWork w = ref.read(
          profileStepActionsProvider('headline'),
        );
        if (w.grade == null && w.busy == null && !w.autoRanToday) {
          _grade(null, auto: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _pasted.dispose();
    _own.dispose();
    _ask.dispose();
    super.dispose();
  }

  Future<void> _grade(String? pasted, {bool auto = false}) async {
    final HeadlineGrade? g = await _actions.grade(pasted, auto);
    if (!mounted || g == null) return;
    setState(() {
      _picked ??= g.rewrites.isEmpty ? null : g.rewrites.first.text;
      _pasteOpen = false;
    });
  }

  List<({String text, String meta})> _options(HeadlineGrade? g) {
    final List<HeadlineRewrite> rw = g?.rewrites ?? const <HeadlineRewrite>[];
    return <({String text, String meta})>[
      for (final HeadlineRewrite r in rw)
        (text: r.text, meta: rewriteMeta(r.parts, r.length)),
      for (final String t in _extras)
        if (!rw.any((HeadlineRewrite r) => r.text == t))
          (text: t, meta: rewriteMeta(const <String>[], charCount(t))),
    ];
  }

  String get _chosen => _writingOwn ? _own.text.trim() : (_picked ?? '');

  Future<void> _send(String instruction, [String? shown]) async {
    setState(() => _lines.add(StepChatLine.you(shown ?? instruction)));
    final String current = _chosen.isNotEmpty
        ? _chosen
        : (widget.view.headline ?? '');
    if (current.isEmpty) {
      setState(
        () => _lines.add(
          const StepChatLine.plexa(
            'There is no headline to change yet. Write one, then ask again.',
          ),
        ),
      );
      return;
    }
    final RefinedText? r = await _actions.refine(current, instruction);
    if (!mounted || r == null) return;
    setState(() {
      _extras
        ..remove(r.text)
        ..add(r.text);
      _picked = r.text;
      _writingOwn = false;
      _lines.add(
        const StepChatLine.plexa(
          'It is a new option, and it is picked.',
          lead: 'Changed.',
        ),
      );
    });
  }

  Future<void> _save(String text) async {
    final bool ok = await _actions.save(text);
    if (ok && mounted) setState(() => _stage = _HeadlineStage.done);
  }

  void _go(_HeadlineStage s) => setState(() {
    _stage = s;
    _lines.clear();
    _later = false;
  });

  @override
  Widget build(BuildContext context) {
    final ProfileStepWork w = ref.watch(profileStepActionsProvider('headline'));
    final HeadlineGrade? g = w.grade;
    final bool grading = w.busy == 'grade';
    final String? now = widget.view.headline;
    final List<({String text, String meta})> options = _options(g);
    final String? shownNow = now ?? g?.headline;
    String? orNow(String t) => t.isNotEmpty ? t : shownNow;
    reportStepPreview(
      widget.preview,
      ProfileStepPreview(
        progress: switch (_stage) {
          _HeadlineStage.now => 0.25,
          _HeadlineStage.pick => 0.5,
          _HeadlineStage.paste => 0.75,
          _HeadlineStage.done => 1,
        },
        headline: switch (_stage) {
          _HeadlineStage.done => now ?? shownNow,
          _HeadlineStage.now => shownNow,
          _ => orNow(_chosen),
        },
      ),
    );

    switch (_stage) {
      case _HeadlineStage.now:
        final bool noHeadline = w.errorCode == 'NO_HEADLINE';
        return _StepStage(
          key: const ValueKey<String>('headline-now'),
          body: <Widget>[
            PlexaAsks(
              title: _done
                  ? 'Here’s the headline you saved.'
                  : 'This is your headline now. It’s the first line people read.',
              sub:
                  'I grade every headline on one formula: what you do and who '
                  'you help, proof anyone could check, and a number.',
              children: <Widget>[
                LandingPanel(
                  tone: PanelTone.ink,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const PanelCaption('Your LinkedIn headline now'),
                      const SizedBox(height: 10),
                      Text(
                        now ??
                            (noHeadline
                                ? 'I could not find your headline. Paste it below.'
                                : 'No headline on record yet.'),
                        style: LandingType.body(17, height: 1.45),
                      ),
                      if (grading) ...<Widget>[
                        const SizedBox(height: 14),
                        StepLoading('Plexa is grading your headline'),
                      ] else if (g != null) ...<Widget>[
                        const SizedBox(height: 14),
                        _Verdicts(g),
                      ],
                    ],
                  ),
                ),
                if (_pasteOpen || noHeadline)
                  LandingPanel(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        LandingField(
                          label: 'Paste your headline from LinkedIn',
                          controller: _pasted,
                          maxLength: headlineMax,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GhostButton(
                            label: 'Grade this one',
                            busy: grading,
                            onPressed: _pasted.text.trim().isEmpty || grading
                                ? null
                                : () => _grade(_pasted.text.trim()),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const _WorkError('headline'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: options.isNotEmpty || grading
                  ? 'Write me better ones'
                  : 'Write my new headline',
              expand: true,
              onPressed: grading
                  ? null
                  : () {
                      if (g == null && !w.gradeFailed) _grade(null);
                      _go(_HeadlineStage.pick);
                    },
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              if (!_pasteOpen && !noHeadline)
                UnderlinedAction(
                  label: 'That’s not my headline',
                  onPressed: () => setState(() => _pasteOpen = true),
                ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _HeadlineStage.pick:
        final bool own = _writingOwn || (options.isEmpty && !grading);
        return _StepStage(
          key: const ValueKey<String>('headline-pick'),
          body: <Widget>[
            PlexaAsks(
              title: own
                  ? 'Write it the way you want it.'
                  : 'Pick the one that sounds like you.',
              sub: own
                  ? '${w.gradeFailed && options.isEmpty ? 'I have no rewrites for you right now, so write it here. ' : ''}'
                        'Keep to the formula: what you do and who for, proof, then a number.'
                  : g != null && g.rewrites.isNotEmpty
                  ? rewritesLine(g.rewrites.length)
                  : 'I never add a credential or a figure you didn’t give me.',
              children: <Widget>[
                if (grading && options.isEmpty)
                  StepLoading('Plexa is writing your rewrites')
                else if (own)
                  LandingField(
                    label: 'Your new headline',
                    controller: _own,
                    placeholder: 'Write your new headline',
                    maxLength: headlineMax,
                    onChanged: (_) => setState(() {}),
                  )
                else
                  _RadioCards(
                    label: 'Pick a headline',
                    options: options,
                    value: _picked,
                    onChanged: (String t) => setState(() => _picked = t),
                  ),
                StepChatLines(_lines),
                AskPlexaRow(
                  controller: _ask,
                  busy: w.busy == 'refine',
                  chips: own
                      ? <AskChip>[
                          if (options.isNotEmpty)
                            AskChip(
                              'Back to Plexa’s rewrites',
                              () => setState(() => _writingOwn = false),
                            ),
                        ]
                      : <AskChip>[
                          AskChip(
                            'Shorter',
                            () => _send('Make it shorter.', 'Shorter'),
                          ),
                          AskChip(
                            'Another number',
                            () => _send(
                              'Use a different number from my own material.',
                              'Another number',
                            ),
                          ),
                          AskChip(
                            'Write my own',
                            () => setState(() {
                              _own.text = _chosen.isNotEmpty
                                  ? _chosen
                                  : (now ?? '');
                              _writingOwn = true;
                            }),
                          ),
                        ],
                  onSend: (String t) => _send(t),
                ),
              ],
            ),
            const _WorkError('headline'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'Use this one',
              expand: true,
              onPressed: _chosen.isEmpty
                  ? null
                  : () => setState(() {
                      _stage = _HeadlineStage.paste;
                      _lines.clear();
                    }),
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'Back to my grade',
                onPressed: () => _go(_HeadlineStage.now),
              ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _HeadlineStage.paste:
        final String fin = _chosen;
        return _StepStage(
          key: const ValueKey<String>('headline-paste'),
          body: <Widget>[
            PlexaAsks(
              said: fin,
              title: 'Paste it on LinkedIn, then tell me.',
              sub:
                  'LinkedIn doesn’t let apps edit your profile, so this part '
                  'is yours. It takes a minute.',
              children: <Widget>[
                CopyPanel(
                  caption: 'Your new headline',
                  text: fin,
                  copyLabel: 'Copy headline',
                  meta: countOf(charCount(fin), headlineMax),
                  below: const <Widget>[PasteSteps(_headlinePaste)],
                ),
                if (_later)
                  const PlexaNote(
                    lead: 'Fine — your pick is saved.',
                    text:
                        'Come back today and tap “I’ve pasted it” once it is '
                        'on LinkedIn.',
                  ),
              ],
            ),
            const _WorkError('headline'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'I’ve pasted it',
              expand: true,
              busy: w.busy == 'save',
              onPressed: w.busy != null ? null : () => _save(fin),
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'Change my pick',
                onPressed: () => setState(() => _stage = _HeadlineStage.pick),
              ),
              if (!_later)
                UnderlinedAction(
                  label: 'I’ll do it later',
                  onPressed: () => setState(() => _later = true),
                ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _HeadlineStage.done:
        final String saved = now ?? _chosen;
        return _StepStage(
          key: const ValueKey<String>('headline-done'),
          body: <Widget>[
            PlexaAsks(
              title: w.justSaved
                  ? 'Done. Today’s level is finished.'
                  : 'This one’s done.',
              sub: w.justSaved
                  ? 'Your new headline is saved here. Check it reads right on LinkedIn.'
                  : 'Here’s what you saved — copy it again or change it.',
              children: <Widget>[
                if (w.justSaved) _SavedSaid(origin: widget.origin),
                if (saved.isNotEmpty)
                  CopyPanel(
                    caption: 'Your headline · saved in Plexaverse',
                    text: saved,
                    copyLabel: 'Copy headline',
                  ),
              ],
            ),
          ],
          footer: <Widget>[
            _DoneFooter(
              view: widget.view,
              step: 'headline',
              origin: widget.origin,
              onChange: () {
                _actions.restart();
                _go(_HeadlineStage.now);
              },
            ),
          ],
        );
    }
  }
}

/// The grade's four checks, each passed or not, with Plexa's note.
class _Verdicts extends StatelessWidget {
  const _Verdicts(this.grade);

  final HeadlineGrade grade;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Plexa’s grade',
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final String k in headlineCheckOrder)
            if (grade.checks[k] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        label: grade.checks[k]!.pass ? 'Passed' : 'Missing',
                        child: LandingIcon(
                          grade.checks[k]!.pass
                              ? LandingIcons.check
                              : LandingIcons.close,
                          size: 18,
                          color: grade.checks[k]!.pass
                              ? LandingColors.live
                              : LandingColors.ink55,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(
                                text: '${headlineCheckName[k]}  ',
                                style: LandingType.body(
                                  15,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              TextSpan(text: grade.checks[k]!.note),
                            ],
                          ),
                          style: LandingType.body(
                            15,
                            height: 1.45,
                            color: LandingColors.ink88,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Plexa's options as radio cards: the text and its meta line.
class _RadioCards extends StatelessWidget {
  const _RadioCards({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<({String text, String meta})> options;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final ({String text, String meta}) o in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                inMutuallyExclusiveGroup: true,
                checked: o.text == value,
                button: true,
                child: LandingPressable(
                  onTap: () => onChanged(o.text),
                  selected: o.text == value,
                  builder: (BuildContext context, bool down) => Container(
                    constraints: const BoxConstraints(
                      minHeight: LandingSize.hit,
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: o.text == value
                          ? LandingColors.ghostHover
                          : LandingColors.glass,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: o.text == value
                            ? LandingColors.lavender
                            : LandingColors.glassLine,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(o.text, style: LandingType.body(16, height: 1.45)),
                        const SizedBox(height: 6),
                        Text(
                          o.meta,
                          style: LandingType.mono(
                            12,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── About ─────────────────────────────────────────────────────────────────

enum _AboutStage { ask, check, paste, done }

const List<String> _aboutPaste = <String>[
  'Copy your About.',
  'Open your profile and tap the pencil on About.',
  'Paste it in and save.',
];

class _AboutChat extends ConsumerStatefulWidget {
  const _AboutChat({
    required this.view,
    required this.origin,
    this.preview,
    super.key,
  });

  final ProfileLevelsView view;
  final ProfileStepOrigin origin;

  /// Told what is on screen: the header's bar and the LinkedIn preview.
  final ValueNotifier<ProfileStepPreview>? preview;

  @override
  ConsumerState<_AboutChat> createState() => _AboutChatState();
}

class _AboutChatState extends ConsumerState<_AboutChat> {
  late _AboutStage _stage;
  final TextEditingController _text = TextEditingController();
  final TextEditingController _ask = TextEditingController();
  final List<StepChatLine> _lines = <StepChatLine>[];
  bool _later = false;

  bool get _done => widget.view.isDone('about');
  ProfileStepActions get _actions =>
      ref.read(profileStepActionsProvider('about').notifier);

  @override
  void initState() {
    super.initState();
    // What was on screen earlier today comes back (the web's step memo):
    // the About in the box and the question it was at. A done step opened
    // from the levels still opens on its done screen.
    final ProfileStepWork w = ref.read(profileStepActionsProvider('about'));
    final bool today = w.memoToday;
    final String? keptText = today ? w.aboutText : null;
    final AboutDraft? keptDraft = today ? w.about : null;
    final _AboutStage? keptStage = today
        ? _AboutStage.values
              .where(
                (_AboutStage v) =>
                    v.name == w.aboutStage && v != _AboutStage.done,
              )
              .firstOrNull
        : null;
    _stage = _done && widget.origin == ProfileStepOrigin.levels
        ? _AboutStage.done
        : keptStage ??
              (keptDraft != null || keptText != null
                  ? _AboutStage.check
                  : _AboutStage.ask);
    if (_stage != _AboutStage.ask && _stage != _AboutStage.done) {
      _text.text = keptText ?? widget.view.about ?? keptDraft?.text ?? '';
    }
    _text.addListener(_keepText);
  }

  void _keepText() => _actions.keepAbout(text: _text.text);

  @override
  void dispose() {
    _text.removeListener(_keepText);
    _text.dispose();
    _ask.dispose();
    super.dispose();
  }

  Future<void> _draft() async {
    setState(() => _stage = _AboutStage.check);
    final AboutDraft? d = await _actions.draftAbout();
    if (!mounted) return;
    if (d == null) {
      if (_text.text.trim().isEmpty) {
        setState(() => _stage = _AboutStage.ask);
      }
      return;
    }
    setState(() {
      final bool had = _text.text.trim().isNotEmpty;
      _text.text = d.text;
      if (had) {
        _lines.add(
          const StepChatLine.plexa(
            'Nothing is saved until you tap “I’ve pasted it”.',
            lead: 'Here is a new draft.',
          ),
        );
      }
    });
  }

  Future<void> _send(String instruction, [String? shown]) async {
    setState(() => _lines.add(StepChatLine.you(shown ?? instruction)));
    final String current = _text.text.trim();
    if (current.isEmpty) {
      setState(
        () => _lines.add(
          const StepChatLine.plexa(
            'There is no About to change yet. Draft one or write it, then '
            'ask again.',
          ),
        ),
      );
      return;
    }
    final RefinedText? r = await _actions.refine(current, instruction);
    if (!mounted || r == null) return;
    setState(() {
      _text.text = r.text;
      _lines.add(
        const StepChatLine.plexa('Your About is updated.', lead: 'Changed.'),
      );
    });
  }

  Future<void> _save() async {
    final bool ok = await _actions.save(_text.text.trim());
    if (ok && mounted) setState(() => _stage = _AboutStage.done);
  }

  void _go(_AboutStage s) => setState(() {
    _stage = s;
    _lines.clear();
    _later = false;
  });

  @override
  Widget build(BuildContext context) {
    final ProfileStepWork w = ref.watch(profileStepActionsProvider('about'));
    final bool drafting = w.busy == 'draft';
    final String? saved = widget.view.about;
    // The question it is at, kept for the day (never read back as done).
    if (w.aboutStage != _stage.name || !w.memoToday) {
      final String stage = _stage.name;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _actions.keepAbout(stage: stage);
      });
    }
    final String trimmed = _text.text.trim();
    reportStepPreview(
      widget.preview,
      ProfileStepPreview(
        progress: switch (_stage) {
          _AboutStage.ask => 0.25,
          _AboutStage.check => 0.5,
          _AboutStage.paste => 0.75,
          _AboutStage.done => 1,
        },
        about: _stage == _AboutStage.ask || _stage == _AboutStage.done
            ? saved
            : trimmed.isNotEmpty
            ? trimmed
            : null,
      ),
    );
    final Widget storyLink = UnderlinedAction(
      label: 'Add a story',
      onPressed: () => context.push(ZaveRoutes.persona),
    );

    switch (_stage) {
      case _AboutStage.ask:
        final bool noMaterial = w.errorCode == 'NO_MATERIAL';
        return _StepStage(
          key: const ValueKey<String>('about-ask'),
          body: <Widget>[
            PlexaAsks(
              title: saved != null
                  ? 'Your About is your landing page. Shall I draft a new one?'
                  : 'Your About is your landing page. Shall I draft it?',
              sub:
                  'I write it only from what you told me. It opens with your '
                  'reader’s problem, gives one result anyone could check, and '
                  'says what to do next.',
              children: <Widget>[
                if (saved != null)
                  CopyPanel(
                    caption: 'Your About · saved in Plexaverse',
                    text: saved,
                    copyLabel: 'Copy About',
                    meta: countOf(charCount(saved), aboutMax),
                  ),
                if (noMaterial)
                  PlexaNote(
                    text: w.error ?? 'I need a story of yours first.',
                    after: UnderlinedAction(
                      label: 'Add a story first',
                      onPressed: () => context.push(ZaveRoutes.persona),
                    ),
                  ),
              ],
            ),
            if (!noMaterial) const _WorkError('about'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: saved != null ? 'Draft a new one' : 'Draft it',
              expand: true,
              busy: drafting,
              onPressed: drafting ? null : _draft,
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'I’ll write it myself',
                onPressed: () {
                  _text.text = saved ?? '';
                  _go(_AboutStage.check);
                },
              ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _AboutStage.check:
        final bool hasText = _text.text.trim().isNotEmpty;
        final AboutDraft? d = w.about;
        return _StepStage(
          key: const ValueKey<String>('about-check'),
          body: <Widget>[
            PlexaAsks(
              title: drafting
                  ? 'Drafting your About…'
                  : hasText
                  ? 'Here’s your About. Does it sound like you?'
                  : 'Write your About here.',
              sub: d != null && _text.text == d.text
                  ? 'Change anything that isn’t true before you paste it.'
                  : 'Write it here: open with your reader’s problem, one '
                        'result anyone could check, and what to do next.',
              children: <Widget>[
                if (drafting)
                  StepLoading('Plexa is drafting your About')
                else ...<Widget>[
                  LandingField(
                    label: 'Your About',
                    controller: _text,
                    multiline: true,
                    minLines: 8,
                    maxLength: aboutMax,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (d != null && d.checks.isNotEmpty) _AboutChecks(d.checks),
                  if (d != null && _text.text != d.text)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: UnderlinedAction(
                        label: 'Show Plexa’s draft',
                        onPressed: () => setState(() => _text.text = d.text),
                      ),
                    ),
                ],
                StepChatLines(_lines),
                AskPlexaRow(
                  controller: _ask,
                  busy: w.busy == 'refine',
                  chips: <AskChip>[
                    AskChip(
                      'Add how to reach me',
                      () => _send(
                        'Add one line at the end saying how to reach me.',
                        'Add how to reach me',
                      ),
                    ),
                    AskChip(
                      'Shorter',
                      () => _send('Make it shorter.', 'Shorter'),
                    ),
                  ],
                  onSend: (String t) => _send(t),
                ),
              ],
            ),
            if (w.errorCode == 'NO_MATERIAL')
              PlexaNote(text: w.error ?? '', after: storyLink)
            else
              const _WorkError('about'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'Looks right',
              expand: true,
              onPressed: !hasText || drafting
                  ? null
                  : () => setState(() {
                      _stage = _AboutStage.paste;
                      _lines.clear();
                    }),
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'Draft a new one',
                onPressed: drafting ? null : _draft,
              ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _AboutStage.paste:
        final String text = _text.text.trim();
        return _StepStage(
          key: const ValueKey<String>('about-paste'),
          body: <Widget>[
            PlexaAsks(
              said: 'Looks right',
              title: 'Paste it into About on LinkedIn, then tell me.',
              sub:
                  'LinkedIn doesn’t let apps edit your profile, so this part '
                  'is yours.',
              children: <Widget>[
                CopyPanel(
                  caption: 'Your About',
                  text: text,
                  copyLabel: 'Copy About',
                  meta: countOf(charCount(text), aboutMax),
                  below: const <Widget>[PasteSteps(_aboutPaste)],
                ),
                if (_later)
                  const PlexaNote(
                    lead: 'Fine — your About is kept.',
                    text:
                        'Come back today and tap “I’ve pasted it” once it is '
                        'on LinkedIn.',
                  ),
              ],
            ),
            const _WorkError('about'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'I’ve pasted it',
              expand: true,
              busy: w.busy == 'save',
              onPressed: w.busy != null ? null : _save,
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'Change it',
                onPressed: () => setState(() => _stage = _AboutStage.check),
              ),
              if (!_later)
                UnderlinedAction(
                  label: 'I’ll do it later',
                  onPressed: () => setState(() => _later = true),
                ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _AboutStage.done:
        final String text = saved ?? _text.text.trim();
        return _StepStage(
          key: const ValueKey<String>('about-done'),
          body: <Widget>[
            PlexaAsks(
              title: w.justSaved
                  ? 'Done. Today’s level is finished.'
                  : 'This one’s done.',
              sub: w.justSaved
                  ? 'Your About is saved here. Check it reads right on LinkedIn.'
                  : 'Here’s what you saved — copy it again or change it.',
              children: <Widget>[
                if (w.justSaved) _SavedSaid(origin: widget.origin),
                if (text.isNotEmpty)
                  CopyPanel(
                    caption: 'Your About · saved in Plexaverse',
                    text: text,
                    copyLabel: 'Copy About',
                  ),
              ],
            ),
          ],
          footer: <Widget>[
            _DoneFooter(
              view: widget.view,
              step: 'about',
              origin: widget.origin,
              onChange: () {
                _actions.restart();
                _text.text = text;
                _go(_AboutStage.check);
              },
            ),
          ],
        );
    }
  }
}

class _AboutChecks extends StatelessWidget {
  const _AboutChecks(this.checks);

  final List<AboutCheck> checks;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Plexa’s checks',
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final AboutCheck c in checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      label: c.pass ? 'Passed' : 'Missing',
                      child: LandingIcon(
                        c.pass ? LandingIcons.check : LandingIcons.close,
                        size: 18,
                        color: c.pass
                            ? LandingColors.live
                            : LandingColors.ink55,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${aboutCheckName[c.key] ?? c.key}'
                        '${c.note.isEmpty ? '' : ' — ${c.note}'}',
                        style: LandingType.body(
                          14,
                          height: 1.45,
                          color: LandingColors.ink88,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Banner ────────────────────────────────────────────────────────────────

enum _BannerStage { line, upload, done }

const List<String> _bannerSteps = <String>[
  'Put the line on a banner, a few words a stranger reads in a second.',
  'Keep the left side clear. Your photo covers it.',
  'Upload it on LinkedIn: your profile, then the camera on the banner.',
];

class _BannerChat extends ConsumerStatefulWidget {
  const _BannerChat({
    required this.view,
    required this.origin,
    this.preview,
    super.key,
  });

  final ProfileLevelsView view;
  final ProfileStepOrigin origin;

  /// Told what is on screen: the header's bar and the LinkedIn preview.
  final ValueNotifier<ProfileStepPreview>? preview;

  @override
  ConsumerState<_BannerChat> createState() => _BannerChatState();
}

class _BannerChatState extends ConsumerState<_BannerChat> {
  late _BannerStage _stage;
  final TextEditingController _own = TextEditingController();
  final TextEditingController _ask = TextEditingController();
  final List<StepChatLine> _lines = <StepChatLine>[];

  /// The lines on offer: Plexa's, then any changed or written here.
  final List<BannerLine> _options = <BannerLine>[];
  String? _picked;
  bool _writingOwn = false;
  bool _later = false;

  bool get _done => widget.view.isDone('banner');
  ProfileStepActions get _actions =>
      ref.read(profileStepActionsProvider('banner').notifier);

  @override
  void initState() {
    super.initState();
    _stage = _done && widget.origin == ProfileStepOrigin.levels
        ? _BannerStage.done
        : _BannerStage.line;
    // Lines Plexa already wrote today (kept while the app runs) come back.
    final List<BannerLine> kept = ref
        .read(profileStepActionsProvider('banner'))
        .banner;
    if (kept.isNotEmpty) {
      _options.addAll(kept);
      _picked = kept.first.text;
    }
    if (!_done || widget.origin == ProfileStepOrigin.profile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _options.isEmpty) _draft(auto: true);
      });
    }
  }

  @override
  void dispose() {
    _own.dispose();
    _ask.dispose();
    super.dispose();
  }

  Future<void> _draft({bool auto = false}) async {
    final List<BannerLine>? lines = await _actions.draftBanner(auto: auto);
    if (!mounted || lines == null) return;
    setState(() {
      _options
        ..clear()
        ..addAll(lines);
      _picked = lines.isEmpty ? null : lines.first.text;
    });
  }

  void _replacePicked(String text, String? part, StepChatLine said) {
    setState(() {
      final int i = _options.indexWhere((BannerLine l) => l.text == _picked);
      final BannerLine next = BannerLine(text: text, part: part ?? 'what');
      if (i >= 0) {
        _options[i] = next;
      } else {
        _options.add(next);
      }
      _picked = text;
      _writingOwn = false;
      _lines.add(said);
    });
  }

  Future<void> _send(String instruction, [String? shown]) async {
    setState(() => _lines.add(StepChatLine.you(shown ?? instruction)));
    final String? current = _picked;
    if (current == null) {
      setState(
        () => _lines.add(
          const StepChatLine.plexa(
            'There is no line to change yet. Try again in a moment.',
          ),
        ),
      );
      return;
    }
    final RefinedText? r = await _actions.refine(current, instruction);
    if (!mounted || r == null) return;
    _replacePicked(
      r.text,
      r.part,
      const StepChatLine.plexa(
        'It took the place of the one you picked.',
        lead: 'Here is another.',
      ),
    );
  }

  Future<void> _save() async {
    final bool ok = await _actions.save();
    if (ok && mounted) setState(() => _stage = _BannerStage.done);
  }

  @override
  Widget build(BuildContext context) {
    final ProfileStepWork w = ref.watch(profileStepActionsProvider('banner'));
    final bool drafting = w.busy == 'draft';
    final String line = _picked ?? bannerFallbackLine(widget.view.headline);
    reportStepPreview(
      widget.preview,
      ProfileStepPreview(
        progress: switch (_stage) {
          _BannerStage.line => 0.34,
          _BannerStage.upload => 0.67,
          _BannerStage.done => 1,
        },
        bannerLine: line,
        bannerLoading: drafting && _options.isEmpty,
      ),
    );

    switch (_stage) {
      case _BannerStage.line:
        final bool noMaterial = w.errorCode == 'NO_MATERIAL';
        return _StepStage(
          key: const ValueKey<String>('banner-line'),
          body: <Widget>[
            if (noMaterial) ...<Widget>[
              PlexaNote(
                text: w.error ?? 'I need a story of yours first.',
                after: UnderlinedAction(
                  label: 'Add a story',
                  onPressed: () => context.push(ZaveRoutes.persona),
                ),
              ),
              const SizedBox(height: 16),
            ],
            PlexaAsks(
              title:
                  'Your banner sits right behind your photo. What should it say?',
              sub: _options.isNotEmpty
                  ? bannerLinesLine(
                      _options.length,
                      fromHeadline: widget.view.headline != null,
                    )
                  : 'Your promise, in words a stranger reads in a second.',
              children: <Widget>[
                BannerArt(line: line, loading: drafting && _options.isEmpty),
                if (drafting && _options.isEmpty)
                  StepLoading('Plexa is writing lines for your banner')
                else if (_writingOwn || _options.isEmpty)
                  LandingField(
                    label: 'Your line',
                    controller: _own,
                    maxLength: bannerLineMax,
                    onChanged: (_) => setState(() {}),
                  )
                else
                  _RadioCards(
                    label: 'Pick a line',
                    options: <({String text, String meta})>[
                      for (final BannerLine l in _options)
                        (
                          text: l.text,
                          meta: bannerMeta(l.part, charCount(l.text)),
                        ),
                    ],
                    value: _picked,
                    onChanged: (String t) => setState(() => _picked = t),
                  ),
                if (_writingOwn || _options.isEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GhostButton(
                      label: 'Use my line',
                      onPressed: _own.text.trim().isEmpty
                          ? null
                          : () => _replacePicked(
                              _own.text.trim(),
                              null,
                              const StepChatLine.plexa(
                                'Your line took the place of the one you picked.',
                                lead: 'Done.',
                              ),
                            ),
                    ),
                  ),
                StepChatLines(_lines),
                AskPlexaRow(
                  controller: _ask,
                  busy: w.busy == 'refine',
                  chips: <AskChip>[
                    if (_options.isNotEmpty)
                      AskChip(
                        'Another line',
                        () => _send(
                          'Write another line that says the same thing differently.',
                          'Another line',
                        ),
                      ),
                    AskChip(
                      'Write my own',
                      () => setState(() {
                        _own.text = _picked ?? '';
                        _writingOwn = true;
                      }),
                    ),
                  ],
                  onSend: (String t) => _send(t),
                ),
              ],
            ),
            if (!noMaterial) const _WorkError('banner'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'Use this line',
              expand: true,
              onPressed: _picked == null
                  ? null
                  : () => setState(() {
                      _stage = _BannerStage.upload;
                      _lines.clear();
                    }),
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              if (!drafting)
                UnderlinedAction(label: 'Write new lines', onPressed: _draft),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _BannerStage.upload:
        return _StepStage(
          key: const ValueKey<String>('banner-upload'),
          body: <Widget>[
            PlexaAsks(
              said: line,
              title: 'Now put it on your banner and upload it.',
              sub: 'Keep the left side clear — your photo covers it.',
              children: <Widget>[
                BannerArt(line: line, loading: drafting && _options.isEmpty),
                CopyPanel(
                  caption: 'Your banner line',
                  text: line,
                  copyLabel: 'Copy line',
                  below: const <Widget>[PasteSteps(_bannerSteps)],
                ),
                if (_later)
                  const PlexaNote(
                    lead: 'Fine — your line is kept.',
                    text:
                        'Come back today and tap “My banner is up” once it is '
                        'on LinkedIn.',
                  ),
              ],
            ),
            const _WorkError('banner'),
          ],
          footer: <Widget>[
            PrimaryButton(
              label: 'My banner is up',
              expand: true,
              busy: w.busy == 'save',
              onPressed: w.busy != null ? null : _save,
            ),
            const SizedBox(height: 12),
            QuietActions(<Widget>[
              UnderlinedAction(
                label: 'Change the line',
                onPressed: () => setState(() => _stage = _BannerStage.line),
              ),
              if (!_later)
                UnderlinedAction(
                  label: 'I’ll do it later',
                  onPressed: () => setState(() => _later = true),
                ),
            ]),
            _SkipIfLevel(origin: widget.origin, done: _done),
          ],
        );

      case _BannerStage.done:
        return _StepStage(
          key: const ValueKey<String>('banner-done'),
          body: <Widget>[
            PlexaAsks(
              title: w.justSaved
                  ? 'Done. Today’s level is finished.'
                  : 'This one’s done.',
              sub: w.justSaved
                  ? 'Your banner is up. Check the left side is clear behind your photo.'
                  : 'Your banner is up. Write new lines whenever you want to change it.',
              children: <Widget>[
                if (w.justSaved) _SavedSaid(origin: widget.origin),
                if (_picked != null)
                  CopyPanel(
                    caption: 'Your banner line',
                    text: _picked!,
                    copyLabel: 'Copy line',
                  ),
              ],
            ),
          ],
          footer: <Widget>[
            _DoneFooter(
              view: widget.view,
              step: 'banner',
              origin: widget.origin,
              changeLabel: 'Write new lines',
              onChange: () {
                _actions.restart();
                setState(() {
                  _stage = _BannerStage.line;
                  _lines.clear();
                });
                if (_options.isEmpty) _draft();
              },
            ),
          ],
        );
    }
  }
}

// ─── Free guide ────────────────────────────────────────────────────────────

/// "Feature your free guide": making the guide is what finishes the level
/// (the server records it once one exists); adding it to Featured on
/// LinkedIn is the learner's to do.
class _GuideChat extends ConsumerWidget {
  const _GuideChat({required this.view, required this.origin, this.preview});

  final ProfileLevelsView view;
  final ProfileStepOrigin origin;
  final ValueNotifier<ProfileStepPreview>? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GuideView? g = ref.watch(freeGuideProvider).value;
    final bool made = view.hasGuide || (g?.ready ?? false);
    final ProfileStepWork w = ref.watch(profileStepActionsProvider('guide'));
    final bool done = view.isDone('guide');
    final String? shownUrl = (g?.showOnPage ?? false) ? g?.publicUrl : null;
    final String? host = shownUrl == null
        ? null
        : Uri.tryParse(shownUrl)?.host.replaceFirst(RegExp(r'^www\.'), '');
    final String? previewTitle = (g?.title?.trim().isNotEmpty ?? false)
        ? g!.title!.trim()
        : (view.guideTitle?.trim().isNotEmpty ?? false)
        ? view.guideTitle!.trim()
        : null;
    reportStepPreview(
      preview,
      ProfileStepPreview(
        progress: made ? 1 : 0.5,
        guideTitle: previewTitle,
        guideHost: (host?.isEmpty ?? true) ? null : host,
        guideMade: made,
        guideKnown: g != null,
      ),
    );

    // A guide made, the level not yet recorded: record it (the web's
    // "made is done").
    Future<void> record() async {
      await ref.read(profileStepActionsProvider('guide').notifier).save();
    }

    if (!made) {
      return _StepStage(
        key: const ValueKey<String>('guide-make'),
        body: <Widget>[
          const PlexaAsks(
            title: 'Give visitors something to take away: a free guide.',
            sub:
                'I make it from your own material. Then it goes in Featured, '
                'the section right under your About.',
          ),
          const SizedBox(height: 12),
          Text(
            'Making the guide is what finishes this level.',
            style: LandingType.body(14, color: LandingColors.ink62),
          ),
        ],
        footer: <Widget>[
          PrimaryButton(
            label: 'Make my guide',
            expand: true,
            onPressed: () => context.push(ZaveRoutes.profileGuide),
          ),
          _SkipIfLevel(origin: origin, done: done),
        ],
      );
    }

    final String? title = g?.title ?? view.guideTitle;
    final String? url = g?.publicUrl;
    return _StepStage(
      key: const ValueKey<String>('guide-ready'),
      body: <Widget>[
        PlexaAsks(
          title: 'Your guide is ready. Add it to Featured.',
          sub:
              'Featured is the section right under your About. It takes a link.',
          children: <Widget>[
            LandingPanel(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (title != null) ...<Widget>[
                    const PanelCaption('Your free guide'),
                    const SizedBox(height: 8),
                    Text(title, style: LandingType.body(17, height: 1.4)),
                    const SizedBox(height: 14),
                  ],
                  PasteSteps(<String>[
                    'Copy your guide’s link.',
                    'On LinkedIn: your profile, Add section, Featured, Add a link.',
                    title != null
                        ? 'Paste the link and call it what a visitor gets: “$title”.'
                        : 'Paste the link and call it what a visitor gets.',
                  ]),
                  if (url != null && (g?.showOnPage ?? false))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GhostButton(
                        label: 'Copy link for LinkedIn Featured',
                        icon: LandingIcons.copy,
                        onPressed: () => copyStepText(
                          context,
                          url,
                          said:
                              'Copied. On LinkedIn: your profile → Add section → Featured → Add a link.',
                        ),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: UnderlinedAction(
                        label: 'Show it on my page first',
                        onPressed: () => context.push(ZaveRoutes.profileGuide),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              'Making the guide is what finishes this level. Adding it to '
              'Featured on LinkedIn is yours to do.',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
          ],
        ),
        if (!done && w.error != null) ...<Widget>[
          const SizedBox(height: 12),
          PlexaNote(text: w.error!),
        ],
      ],
      footer: <Widget>[
        if (!done && origin == ProfileStepOrigin.levels) ...<Widget>[
          PrimaryButton(
            label: 'Finish this level',
            expand: true,
            busy: w.busy == 'save',
            onPressed: w.busy != null ? null : record,
          ),
          const SizedBox(height: 12),
        ],
        _DoneFooter(
          view: view,
          step: 'guide',
          origin: origin,
          changeLabel: 'Open my guide',
          onChange: () => context.push(ZaveRoutes.profileGuide),
        ),
      ],
    );
  }
}
