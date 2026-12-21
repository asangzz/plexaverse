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

/// **The About Odyssey** — the web's `/roadmap/about-odyssey`.
///
/// Day-4 profile mission, reached from the journey roadmap's step row.
/// AI-draft or write a three-paragraph LinkedIn About section, curate up to ten
/// skills, copy it across, then complete the step.
///
/// ## What the structure checklist is actually measuring
///
/// Paragraph count, and nothing cleverer. The web splits on a blank line
/// (`/\n\s*\n/`) and lights "Problem Hook", "Expertise Bridge" and
/// "Impact & CTA" as the count passes one, two and three. It is a shape check,
/// not a quality check, and the copy is honest about that — so the same split
/// is ported exactly rather than replaced with something that would disagree
/// with the web on the same text.
class AboutOdysseyPage extends ConsumerStatefulWidget {
  const AboutOdysseyPage({super.key});

  /// Level 1 step 4 — the same completion key the web posts.
  static const int levelId = 1;
  static const int stepId = 4;

  /// LinkedIn's own About editor.
  static const String editPath = 'edit/forms/summary/new/';

  @override
  ConsumerState<AboutOdysseyPage> createState() => _AboutOdysseyPageState();
}

class _AboutOdysseyPageState extends ConsumerState<AboutOdysseyPage> {
  final TextEditingController _summary = TextEditingController();
  final TextEditingController _newSkill = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _summary.dispose();
    _newSkill.dispose();
    super.dispose();
  }

  void _seed(MissionProfile profile) {
    if (_seeded) return;
    _seeded = true;
    _summary.text = profile.preferences.summary ?? '';
    // The skill list is NOT seeded here. It is what gets posted, so it lives
    // on the controller, which reads straight through to the preferences row
    // until the user edits it — see [AboutOdysseyState.skills].
  }

  AboutOdysseyController get _form =>
      ref.read(aboutOdysseyControllerProvider.notifier);

  /// The web's paragraph rule, ported verbatim: split on a blank line, drop
  /// whatever is only whitespace.
  static int paragraphsIn(String text) => text
      .split(RegExp(r'\n\s*\n'))
      .where((String p) => p.trim().isNotEmpty)
      .length;

  Future<void> _generate() async {
    final String? about = await _form.generate();
    // Guarded: the field is this widget's, and writing to a disposed
    // TextEditingController throws.
    if (about != null && mounted) _summary.text = about;
  }

  void _addSkill() {
    // Clearing the field is the only part of this the widget owns — the
    // duplicate and ten-skill rules are decisions about the payload.
    if (_form.addSkill(_newSkill.text)) _newSkill.clear();
  }

  Future<void> _finish() async {
    final bool done = await _form.finish(
      levelId: AboutOdysseyPage.levelId,
      stepId: AboutOdysseyPage.stepId,
      summaryText: _summary.text,
    );
    if (done && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MissionProfile> profile = ref.watch(
      missionProfileControllerProvider,
    );
    final AboutOdysseyState form = ref.watch(aboutOdysseyControllerProvider);

    return MissionPage(
      title: 'The About Odyssey',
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
                  MissionSkeleton(height: 360),
                  SizedBox(height: 16),
                  MissionSkeleton(height: 240),
                ],
              ),
            ),
          ],
          error: (Object e, StackTrace _) => <Widget>[
            MissionErrorCard(
              title: 'Your profile did not load.',
              detail:
                  'The About section and your skills live on your preferences '
                  'row, and that read did not come back.',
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

  List<Widget> _body(MissionProfile profile, AboutOdysseyState form) {
    // The edited list, or the server's own until the user touches it.
    final List<String> skills = form.skills ?? profile.preferences.skills;
    final bool full = skills.length >= AboutOdysseyController.maxSkills;

    return <Widget>[
      const MissionHeader(
        subtitle:
            'Step 4: Craft a storytelling summary and showcase your skill '
            'stack.',
        level: AboutOdysseyPage.levelId,
        step: AboutOdysseyPage.stepId,
        totalSteps: 7,
      ),

      const SizedBox(height: 24),

      // ── Your story ──
      MissionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LandingLabel('Your story', size: 13),
            const SizedBox(height: 14),

            LandingField(
              label: 'Your summary',
              hideLabel: true,
              controller: _summary,
              placeholder:
                  'Write your LinkedIn summary here… or use AI Spark to get '
                  'a professional draft.',
              multiline: true,
              minLines: 8,
              maxLines: 14,
            ),
            const SizedBox(height: 12),

            // One listener drives both badges and the structure checklist,
            // so typing rebuilds this subtree rather than the whole page.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _summary,
              builder:
                  (BuildContext context, TextEditingValue value, Widget? _) {
                    final int paragraphs = paragraphsIn(value.text);
                    final int characters = value.text.length;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            MissionBadge(
                              label: '$paragraphs/3 paragraphs',
                              met: paragraphs >= 3,
                            ),
                            MissionBadge(
                              label: '$characters characters',
                              met: characters > 300,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _StructureRow(
                          label: 'Problem hook',
                          met: paragraphs >= 1,
                        ),
                        const SizedBox(height: 8),
                        _StructureRow(
                          label: 'Expertise bridge',
                          met: paragraphs >= 2,
                        ),
                        const SizedBox(height: 8),
                        _StructureRow(
                          label: 'Impact & CTA',
                          met: paragraphs >= 3,
                        ),
                      ],
                    );
                  },
            ),

            const SizedBox(height: 16),
            // `busy` blocks the tap on its own.
            PrimaryButton(
              label: form.generating ? 'Drafting…' : 'AI Spark',
              icon: LandingIcons.sparkle,
              onPressed: _generate,
              busy: form.generating,
              expand: true,
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      const Align(
        alignment: Alignment.centerLeft,
        child: WatchHow(guide: GuideId.about, variant: WatchHowVariant.pill),
      ),
      const SizedBox(height: 12),
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _summary,
        builder: (BuildContext context, TextEditingValue value, Widget? _) =>
            LinkedInHandoffCard(
              title: 'Update it on LinkedIn',
              payload: value.text,
              copyLabel: 'Copy summary',
              slug: profile.linkedinSlug,
              editPath: AboutOdysseyPage.editPath,
              steps: const <String>[
                'Open the link above — your profile summary editor loads',
                'Find the "About" box',
                'Paste the copied summary',
                'Tap Save',
              ],
            ),
      ),

      const SizedBox(height: 16),

      // ── Skill stack ──
      MissionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LandingLabel('Skill stack', size: 13),
            const SizedBox(height: 6),
            Text(
              'Add up to ${AboutOdysseyController.maxSkills} professional '
              'skills to your profile.',
              style: missionBodyStyle,
            ),
            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: LandingField(
                    label: 'Add a skill',
                    hideLabel: true,
                    controller: _newSkill,
                    placeholder: 'Add a skill…',
                    maxLength: 30,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (String _) => _addSkill(),
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: LandingIconButton(
                    glyph: LandingIcons.plus,
                    label: 'Add skill',
                    onPressed: full ? null : _addSkill,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (skills.isEmpty)
              LandingPanel(
                tone: PanelTone.glass,
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: Text(
                    'Your skill stack is empty.',
                    style: missionCaptionStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String skill in skills)
                    // A chip whose tap REMOVES it, with the × the web draws.
                    _SkillChip(
                      label: skill,
                      onRemove: () => _form.removeSkill(skill),
                    ),
                ],
              ),

            if (form.notice case final MissionNotice notice) ...<Widget>[
              const SizedBox(height: 16),
              MissionMessage(text: notice.text, tone: notice.tone),
            ],

            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Finish step',
              onPressed: _finish,
              busy: form.finishing,
              expand: true,
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // The web shows this only below `md`, because only a phone hits the
      // problem it describes. Every screen here is a phone.
      MissionCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: MissionDot(LandingColors.xp),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "If the LinkedIn app doesn't open the About editor directly, "
                'paste the copied text into the About section by hand.',
                style: missionCaptionStyle,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

/// A skill on the stack; a tap removes it.
class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onRemove,
    semanticLabel: 'Remove $label',
    builder: (BuildContext _, bool down) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      padding: const EdgeInsets.only(left: 16, right: 12),
      decoration: BoxDecoration(
        color: down ? LandingColors.ghostHover : LandingColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: LandingColors.ghostLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: LandingType.body(
              14,
              weight: FontWeight.w600,
              color: LandingColors.ink88,
            ),
          ),
          const SizedBox(width: 6),
          const LandingIcon(
            LandingIcons.close,
            size: 14,
            color: LandingColors.ink62,
          ),
        ],
      ),
    ),
  );
}

/// One line of the three-part structure check — green when met.
class _StructureRow extends StatelessWidget {
  const _StructureRow({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        MissionDot(met ? LandingColors.live : LandingColors.ink45),
        const SizedBox(width: 10),
        Text(
          label,
          style: LandingType.body(
            14,
            weight: FontWeight.w600,
            color: met ? LandingColors.live : LandingColors.ink50,
          ),
        ),
      ],
    );
  }
}
