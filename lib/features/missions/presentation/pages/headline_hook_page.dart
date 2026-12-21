import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/zave/zave_kit.dart';
import '../../application/missions_controllers.dart';
import '../../domain/missions_repository.dart';
import '../widgets/linkedin_handoff_card.dart';
import '../widgets/mission_chrome.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';

/// **The Headline Hook** — the web's `/roadmap/headline-hook`.
///
/// Day-3 profile mission, reached from the journey roadmap's step row. Write
/// or AI-optimise a LinkedIn headline, copy it across, tick a three-item manual
/// checklist, then complete the step.
///
/// ## Layout
///
/// The web is a 12-column grid: the editor on the left, "Final Polish" on the
/// right. Below `xl` it stacks, and that stacked order — editor, hand-off,
/// checklist, finish — is exactly what a phone gets here. No mobile-specific
/// arrangement was invented.
///
/// ## The one thing that changed shape
///
/// The web's "Update on LinkedIn" opens an embedded webview panel. The app
/// ships no browser plugin, so that becomes [LinkedInHandoffCard]: the same
/// copy action, the same URL, the same steps, stated rather than opened. See
/// that widget for the full reasoning.
class HeadlineHookPage extends ConsumerStatefulWidget {
  const HeadlineHookPage({super.key});

  /// `${levelId}-${stepId}` is the server's completion key. Level 1 step 3 —
  /// the same pair the web posts.
  static const int levelId = 1;
  static const int stepId = 3;

  /// LinkedIn's own headline editor.
  static const String editPath = 'edit/forms/intro/new/';

  /// LinkedIn caps a headline at 220 characters.
  static const int maxLength = 220;

  @override
  ConsumerState<HeadlineHookPage> createState() => _HeadlineHookPageState();
}

class _HeadlineHookPageState extends ConsumerState<HeadlineHookPage> {
  final TextEditingController _headline = TextEditingController();
  bool _seeded = false;

  // The three manual steps the user does on LinkedIn itself. The first two
  // gate completion, exactly as on the web; the third is advice.
  //
  // These stay here on purpose. Nothing is sent from them, nothing persists
  // them, and no second screen asks — three switches whose whole life is this
  // one card. What they ADD UP TO is a different question, and that one the
  // controller answers: `finish(checklistDone: …)`.
  //
  // Notifiers rather than fields behind `setState`, because that whole life is
  // the Final Polish card at the bottom of a long page. Toggling one switch
  // used to rebuild the header, the headline field, the three help cards and
  // the hand-off card above it, none of which can tell the difference.
  final ValueNotifier<bool> _urlCleanup = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _featuredAdded = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _keywordsAdded = ValueNotifier<bool>(false);

  /// One subscription for the three, because they feed one small area: the
  /// rows and the Finish button are interleaved with the controller's notice,
  /// so three separate builders would mean three nests around forty lines.
  ///
  /// Merged once and held rather than rebuilt inside `build`.
  late final Listenable _checklist = Listenable.merge(<Listenable>[
    _urlCleanup,
    _featuredAdded,
    _keywordsAdded,
  ]);

  @override
  void dispose() {
    _headline.dispose();
    _urlCleanup.dispose();
    _featuredAdded.dispose();
    _keywordsAdded.dispose();
    super.dispose();
  }

  /// Fills the field from the server's row, once. Re-seeding on every build
  /// would fight the user's typing.
  void _seed(MissionProfile profile) {
    if (_seeded) return;
    _seeded = true;
    _headline.text = profile.preferences.headline ?? '';
  }

  HeadlineHookController get _form =>
      ref.read(headlineHookControllerProvider.notifier);

  Future<void> _suggest() async {
    final String? suggested = await _form.suggest(_headline.text);
    // Guarded because the field is this widget's: writing to a disposed
    // TextEditingController throws, and the round-trip outlives the page.
    if (suggested != null && mounted) _headline.text = suggested;
  }

  Future<void> _saveDraft() => _form.saveDraft(_headline.text);

  Future<void> _finish() async {
    final bool done = await _form.finish(
      levelId: HeadlineHookPage.levelId,
      stepId: HeadlineHookPage.stepId,
      checklistDone: _urlCleanup.value && _featuredAdded.value,
    );
    // Back to the roadmap, which re-reads its own progress on the way in.
    // The failure path has already been recorded on the controller, so
    // leaving mid-call no longer loses it.
    if (done && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MissionProfile> profile = ref.watch(
      missionProfileControllerProvider,
    );
    final HeadlineHookState form = ref.watch(headlineHookControllerProvider);

    return ZaveScaffold(
      largeTitle: 'The Headline Hook',
      leading: ZaveIconButton(
        icon: const Icon(AppIcons.back),
        tooltip: 'Back to roadmap',
        onPressed: () => context.pop(),
      ),
      body: profile.when(
        loading: () => ZaveScrollView(
          children: <Widget>[
            const MissionSkeleton(height: 140),
            SizedBox(height: ZaveSpace.xl),
            const MissionSkeleton(height: 320),
            SizedBox(height: ZaveSpace.lg),
            const MissionSkeleton(height: 220),
          ],
        ),
        error: (Object e, StackTrace _) => ZaveScrollView(
          children: <Widget>[
            MissionErrorCard(
              title: 'Your profile did not load.',
              detail:
                  'The headline lives on your preferences row, and that read '
                  'did not come back.',
              onRetry: () => ref.invalidate(missionProfileControllerProvider),
            ),
          ],
        ),
        data: (MissionProfile p) {
          _seed(p);
          return _body(p, form);
        },
      ),
    );
  }

  Widget _body(MissionProfile profile, HeadlineHookState form) {
    return ZaveScrollView(
      children: <Widget>[
        const MissionHeader(
          subtitle:
              'Step 3: Craft a digital billboard that makes recruiters stop '
              'scrolling.',
          level: HeadlineHookPage.levelId,
          step: HeadlineHookPage.stepId,
          totalSteps: 7,
        ),

        SizedBox(height: ZaveSpace.xl),

        // ── The editor ──
        ZaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('YOUR DIGITAL BILLBOARD', style: ZaveType.kicker),
              SizedBox(height: ZaveSpace.sm),
              Text(
                'Persona: ${profile.personaLabel}',
                style: ZaveType.bodyMuted,
              ),
              SizedBox(height: ZaveSpace.lg),

              ZaveField(
                controller: _headline,
                hint:
                    'Enter your current headline, or start with a simple '
                    'description…',
                maxLines: 4,
                minLines: 3,
                maxLength: HeadlineHookPage.maxLength,
              ),
              SizedBox(height: ZaveSpace.md),

              // The live counter. A ValueListenableBuilder rather than a
              // setState on every keystroke: only this badge depends on the
              // length, and rebuilding the whole page per character is how a
              // text field starts dropping input on a slow phone.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _headline,
                builder:
                    (BuildContext context, TextEditingValue value, Widget? _) {
                      final int length = value.text.length;
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: MissionBadge(
                          label: '$length / ${HeadlineHookPage.maxLength}',
                          // Green once it is close to the cap, which is where
                          // a headline is doing real work. The web turns this
                          // red past 200; Zave has no red, and being near the
                          // limit is not a failure anyway.
                          met: length > 200,
                        ),
                      );
                    },
              ),

              SizedBox(height: ZaveSpace.lg),
              // `busy` already blocks the tap (the kit treats a busy button
              // as disabled), so `onPressed` stays non-null — passing null
              // would also dim it to 50% and hide its own spinner.
              ZaveButton(
                label: form.suggesting ? 'Optimising…' : 'AI Spark',
                icon: const Icon(AppIcons.sparkle),
                onPressed: _suggest,
                busy: form.suggesting,
                expand: true,
              ),
              SizedBox(height: ZaveSpace.md),
              ZaveButton(
                label: 'Save as draft',
                onPressed: _saveDraft,
                busy: form.saving,
                expand: true,
              ),
            ],
          ),
        ),

        SizedBox(height: ZaveSpace.lg),

        // ── Help ──
        const _HelpCard(
          kicker: 'Recommended formula',
          body: '[Job Title] | [Expertise] | [Impact/Secret Sauce]',
        ),
        SizedBox(height: ZaveSpace.md),
        const _HelpCard(
          kicker: 'Pro tip',
          body:
              'Use keywords that your target recruiters or clients search '
              'for.',
        ),
        SizedBox(height: ZaveSpace.md),
        _HelpCard(
          kicker: 'AI context',
          body: profile.preferences.priority == 'personal_brand'
              ? 'Optimising for thought leadership.'
              : 'Optimising for recruiter visibility.',
        ),

        SizedBox(height: ZaveSpace.lg),

        // Listening rather than reading once: the copy button must carry what
        // is in the field NOW, not what was there when the card was built.
        const Align(
          alignment: Alignment.centerLeft,
          child: WatchHow(
            guide: GuideId.headline,
            variant: WatchHowVariant.pill,
          ),
        ),
        SizedBox(height: ZaveSpace.md),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _headline,
          builder: (BuildContext context, TextEditingValue value, Widget? _) =>
              LinkedInHandoffCard(
                title: 'Update it on LinkedIn',
                payload: value.text,
                copyLabel: 'Copy headline',
                slug: profile.linkedinSlug,
                editPath: HeadlineHookPage.editPath,
                steps: const <String>[
                  'Open the link above — your profile intro editor loads',
                  'Find the "Headline" box',
                  'Paste the copied headline',
                  'Tap Save',
                ],
              ),
        ),

        SizedBox(height: ZaveSpace.lg),

        // ── Final polish ──
        ZaveCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('FINAL POLISH', style: ZaveType.kicker),
              SizedBox(height: ZaveSpace.sm),
              Text(
                'Do these on LinkedIn itself to get the most out of the new '
                'headline.',
                style: ZaveType.bodyMuted,
              ),
              SizedBox(height: ZaveSpace.lg),

              // The rows and the button they gate, as one rebuild scope. The
              // notice sits between them and does not depend on the switches;
              // it is inside only because splitting the span around it would
              // cost two builders to save one `MissionMessage`.
              ListenableBuilder(
                listenable: _checklist,
                builder: (BuildContext context, Widget? _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ChecklistRow(
                      label: 'Clean URL',
                      detail: 'Remove the random numbers from your /in/ link.',
                      value: _urlCleanup.value,
                      onChanged: (bool v) => _urlCleanup.value = v,
                    ),
                    SizedBox(height: ZaveSpace.md),
                    _ChecklistRow(
                      label: 'Feature content',
                      detail:
                          'Add one or two projects to your Featured section.',
                      value: _featuredAdded.value,
                      onChanged: (bool v) => _featuredAdded.value = v,
                    ),
                    SizedBox(height: ZaveSpace.md),
                    _ChecklistRow(
                      label: 'SEO boost',
                      detail: 'Make sure your top skills appear in your intro.',
                      value: _keywordsAdded.value,
                      onChanged: (bool v) => _keywordsAdded.value = v,
                    ),

                    if (form.notice
                        case final MissionNotice notice) ...<Widget>[
                      SizedBox(height: ZaveSpace.lg),
                      MissionMessage(text: notice.text, tone: notice.tone),
                    ],

                    SizedBox(height: ZaveSpace.lg),
                    ZaveButton.primary(
                      label: 'Finish step',
                      // The first two are the gate the web enforces; SEO boost
                      // is advice, so it does not block.
                      onPressed: (_urlCleanup.value && _featuredAdded.value)
                          ? _finish
                          : null,
                      busy: form.finishing,
                      expand: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One of the three small guidance cards under the editor.
class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.kicker, required this.body});

  final String kicker;
  final String body;

  @override
  Widget build(BuildContext context) => ZaveCard(
    size: ZaveCardSize.small,
    padding: ZaveSpace.rowPad,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(kicker.toUpperCase(), style: ZaveType.kicker),
        SizedBox(height: ZaveSpace.sm),
        Text(body, style: ZaveType.label),
      ],
    ),
  );
}

/// A manual step the user performs on LinkedIn and confirms here.
///
/// Zave has no checkbox — the system's one two-state control is [ZaveSwitch],
/// which inverts to solid white when on, the same selection language as a chip.
class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: ZaveSurface.row,
      padding: ZaveSpace.rowPad,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: ZaveType.label.copyWith(
                    // Green means done, which is exactly what a ticked item is.
                    color: value ? ZaveColors.green : ZaveColors.white,
                  ),
                ),
                SizedBox(height: ZaveSpace.xs),
                Text(detail, style: ZaveType.caption),
              ],
            ),
          ),
          SizedBox(width: ZaveSpace.md),
          ZaveSwitch(value: value, onChanged: onChanged, semanticLabel: label),
        ],
      ),
    );
  }
}
