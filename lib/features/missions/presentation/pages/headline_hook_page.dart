import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/landing/landing_kit.dart';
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

    return MissionPage(
      title: 'The Headline Hook',
      onBack: () => context.pop(),
      children: <Widget>[
        ...profile.when(
          loading: () => const <Widget>[
            LandingSkeletonGroup(
              label: 'Loading',
              child: Column(
                children: <Widget>[
                  MissionSkeleton(height: 140),
                  SizedBox(height: 20),
                  MissionSkeleton(height: 320),
                  SizedBox(height: 16),
                  MissionSkeleton(height: 220),
                ],
              ),
            ),
          ],
          error: (Object e, StackTrace _) => <Widget>[
            MissionErrorCard(
              title: 'Your profile did not load.',
              detail:
                  'The headline lives on your preferences row, and that read '
                  'did not come back.',
              onRetry: () => ref.invalidate(missionProfileControllerProvider),
            ),
          ],
          data: (MissionProfile p) {
            _seed(p);
            return _body(p, form);
          },
        ),
      ],
    );
  }

  List<Widget> _body(MissionProfile profile, HeadlineHookState form) {
    return <Widget>[
      const MissionHeader(
        subtitle:
            'Step 3: Craft a digital billboard that makes recruiters stop '
            'scrolling.',
        level: HeadlineHookPage.levelId,
        step: HeadlineHookPage.stepId,
        totalSteps: 7,
      ),

      const SizedBox(height: 24),

      // ── The editor ──
      MissionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LandingLabel('Your digital billboard', size: 13),
            const SizedBox(height: 6),
            Text('Persona: ${profile.personaLabel}', style: missionBodyStyle),
            const SizedBox(height: 16),

            LandingField(
              label: 'Your headline',
              hideLabel: true,
              controller: _headline,
              placeholder:
                  'Enter your current headline, or start with a simple '
                  'description…',
              multiline: true,
              minLines: 3,
              maxLines: 4,
              maxLength: HeadlineHookPage.maxLength,
            ),
            const SizedBox(height: 12),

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
                        // a headline is doing real work. Being near the
                        // limit is not a failure.
                        met: length > 200,
                      ),
                    );
                  },
            ),

            const SizedBox(height: 16),
            // `busy` already blocks the tap, so `onPressed` stays non-null.
            PrimaryButton(
              label: form.suggesting ? 'Optimising…' : 'AI Spark',
              icon: LandingIcons.sparkle,
              onPressed: _suggest,
              busy: form.suggesting,
              expand: true,
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: 'Save as draft',
              onPressed: _saveDraft,
              busy: form.saving,
              expand: true,
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // ── Help ──
      const _HelpCard(
        kicker: 'Recommended formula',
        body: '[Job Title] | [Expertise] | [Impact/Secret Sauce]',
      ),
      const SizedBox(height: 10),
      const _HelpCard(
        kicker: 'Pro tip',
        body:
            'Use keywords that your target recruiters or clients search '
            'for.',
      ),
      const SizedBox(height: 10),
      _HelpCard(
        kicker: 'AI context',
        body: profile.preferences.priority == 'personal_brand'
            ? 'Optimising for thought leadership.'
            : 'Optimising for recruiter visibility.',
      ),

      const SizedBox(height: 16),

      // Listening rather than reading once: the copy button must carry what
      // is in the field NOW, not what was there when the card was built.
      const Align(
        alignment: Alignment.centerLeft,
        child: WatchHow(guide: GuideId.headline, variant: WatchHowVariant.pill),
      ),
      const SizedBox(height: 12),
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

      const SizedBox(height: 16),

      // ── Final polish ──
      MissionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LandingLabel('Final polish', size: 13),
            const SizedBox(height: 6),
            Text(
              'Do these on LinkedIn itself to get the most out of the new '
              'headline.',
              style: missionBodyStyle,
            ),
            const SizedBox(height: 16),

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
                  const SizedBox(height: 10),
                  _ChecklistRow(
                    label: 'Feature content',
                    detail: 'Add one or two projects to your Featured section.',
                    value: _featuredAdded.value,
                    onChanged: (bool v) => _featuredAdded.value = v,
                  ),
                  const SizedBox(height: 10),
                  _ChecklistRow(
                    label: 'SEO boost',
                    detail: 'Make sure your top skills appear in your intro.',
                    value: _keywordsAdded.value,
                    onChanged: (bool v) => _keywordsAdded.value = v,
                  ),

                  if (form.notice case final MissionNotice notice) ...<Widget>[
                    const SizedBox(height: 16),
                    MissionMessage(text: notice.text, tone: notice.tone),
                  ],

                  const SizedBox(height: 16),
                  PrimaryButton(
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
    ];
  }
}

/// One of the three small guidance cards under the editor.
class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.kicker, required this.body});

  final String kicker;
  final String body;

  @override
  Widget build(BuildContext context) => MissionCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingLabel(kicker, size: 12),
        const SizedBox(height: 6),
        Text(body, style: missionLabelStyle),
      ],
    ),
  );
}

/// A manual step the user performs on LinkedIn and confirms here: the kit's
/// check row.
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
  Widget build(BuildContext context) => LandingCheckRow(
    label: label,
    description: detail,
    value: value,
    onChanged: onChanged,
  );
}
