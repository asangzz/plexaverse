import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/profile_steps_controllers.dart';
import '../../domain/profile_steps.dart';
import '../widgets/profile_kit.dart';

/// "Your LinkedIn profile" — the headline, the About and the banner, written
/// here with Plexa and pasted into LinkedIn (the web's first-week profile
/// steps, components/contest/tasks/profile). LinkedIn's API cannot edit a
/// profile, so a step is finished when the learner saves it here.
///
/// Plexa never adds a credential or a figure the learner did not give: the
/// rewrites and drafts come from their own material (the server's rule), and
/// every draft is theirs to change before they paste it.
class ProfileStepsPage extends ConsumerStatefulWidget {
  const ProfileStepsPage({super.key});

  @override
  ConsumerState<ProfileStepsPage> createState() => _ProfileStepsPageState();
}

class _ProfileStepsPageState extends ConsumerState<ProfileStepsPage> {
  final TextEditingController _headline = TextEditingController();
  final TextEditingController _about = TextEditingController();
  final TextEditingController _ask = TextEditingController();
  ProfileSteps? _seen;

  @override
  void dispose() {
    _headline.dispose();
    _about.dispose();
    _ask.dispose();
    super.dispose();
  }

  void _follow(ProfileSteps s) {
    if (_seen != null) return;
    _seen = s;
    _headline.text = s.headline ?? '';
    _about.text = s.about ?? '';
  }

  Future<void> _copy(String text, String said) async {
    await ClipboardPolicy.copyNonSensitive(text);
    if (mounted) showLandingToast(context, said);
  }

  ProfileStepsActions get _actions =>
      ref.read(profileStepsActionsProvider.notifier);

  Future<void> _refine(String step, TextEditingController field) async {
    final String ask = _ask.text.trim();
    if (ask.isEmpty || field.text.trim().isEmpty) return;
    final String? out = await _actions.refine(step, field.text, ask);
    if (out != null && out.isNotEmpty && mounted) {
      setState(() {
        field.text = out;
        _ask.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ProfileSteps> read = ref.watch(profileStepsProvider);
    final ProfileStepsWork work = ref.watch(profileStepsActionsProvider);
    final ProfileSteps? steps = read.value;
    if (steps != null) _follow(steps);

    return LandingScaffold(
      header: const LandingBackHeader(backLabel: 'Back to Profile'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 56),
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Your LinkedIn profile',
              style: LandingType.display(34, em: -0.045, height: 1.04),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Write it here with Plexa, then paste it into LinkedIn. Nothing '
            'is saved until you tap “I’ve pasted it”.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 20),
          if (steps == null)
            read.hasError
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Couldn’t load your profile steps.',
                        style: LandingType.body(15, color: LandingColors.ink88),
                      ),
                      const SizedBox(height: 12),
                      GhostButton(
                        label: 'Try again',
                        onPressed: () => ref.invalidate(profileStepsProvider),
                      ),
                    ],
                  )
                : const LandingSkeletonGroup(
                    label: 'Loading your profile steps',
                    child: Column(
                      children: <Widget>[
                        LandingSkeleton(height: 220, radius: 26),
                        SizedBox(height: 12),
                        LandingSkeleton(height: 220, radius: 26),
                      ],
                    ),
                  )
          else ...<Widget>[
            _headlineCard(steps, work),
            const SizedBox(height: 16),
            _aboutCard(steps, work),
            const SizedBox(height: 16),
            _bannerCard(steps, work),
          ],
        ],
      ),
    );
  }

  Widget _status(ProfileStepsWork work, String step) {
    final String? error = work.errorFor == step ? work.error : null;
    final bool saved = work.saved == step;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (error != null) ...<Widget>[
            const SizedBox(height: 12),
            ProfileAlert(title: 'That did not work', detail: error),
          ],
          if (saved) ...<Widget>[
            const SizedBox(height: 12),
            const SavedLine('Saved. This one’s done.'),
          ],
        ],
      ),
    );
  }

  Widget _askRow(
    String step,
    TextEditingController field,
    ProfileStepsWork w,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const SizedBox(height: 12),
      LandingField(
        label: 'Ask Plexa to change it',
        placeholder: 'Make it shorter.',
        controller: _ask,
        maxLength: 300,
        enabled: w.busy == null,
      ),
      const SizedBox(height: 8),
      GhostButton(
        label: w.busy == 'refine:$step' ? 'Changing it…' : 'Change it',
        busy: w.busy == 'refine:$step',
        onPressed: w.busy == null ? () => _refine(step, field) : null,
      ),
    ],
  );

  Widget _card({
    required String title,
    required String tail,
    required List<Widget> children,
  }) => LandingPanel(
    tone: PanelTone.night,
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: LandingType.display(24, em: -0.035, height: 1.1),
          ),
        ),
        const SizedBox(height: 4),
        Text(tail, style: LandingType.body(14, color: LandingColors.ink62)),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );

  Widget _headlineCard(ProfileSteps steps, ProfileStepsWork w) {
    final HeadlineGrade? grade = w.grade;
    return _card(
      title: 'Headline',
      tail: 'What I do, proof, a number.',
      children: <Widget>[
        LandingField(
          label: 'Your headline',
          controller: _headline,
          maxLength: headlineMax,
          multiline: true,
          minLines: 2,
          enabled: w.busy == null,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: w.busy == 'grade' ? 'Grading it…' : 'Write me better ones',
          busy: w.busy == 'grade',
          expand: true,
          onPressed: w.busy == null
              ? () => _actions.grade(_headline.text)
              : null,
        ),
        if (grade != null) ...<Widget>[
          const SizedBox(height: 14),
          for (final String k in headlineCheckOrder)
            if (grade.checks[k] case final HeadlineCheck c)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      LandingIcon(
                        c.pass ? LandingIcons.check : LandingIcons.close,
                        size: 16,
                        color: c.pass
                            ? LandingColors.live
                            : LandingColors.ink55,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${headlineCheckName[k]}: '
                          '${c.pass ? 'yes' : 'not yet'}. ${c.note}',
                          style: LandingType.body(
                            14,
                            height: 1.5,
                            color: LandingColors.ink88,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (grade.rewrites.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              grade.rewrites.length == 1
                  ? 'One rewrite, built only from what you told me. I never '
                        'add a credential or a figure you did not give me.'
                  : '${grade.rewrites.length} rewrites, built only from what '
                        'you told me. I never add a credential or a figure you '
                        'did not give me.',
              style: LandingType.body(
                14,
                height: 1.55,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 8),
            for (final HeadlineRewrite r in grade.rewrites)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LandingPressable(
                  semanticLabel: 'Use this one: ${r.text}',
                  selected: _headline.text.trim() == r.text,
                  onTap: () => setState(() => _headline.text = r.text),
                  builder: (BuildContext context, bool pressed) => Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _headline.text.trim() == r.text
                          ? LandingColors.white.withValues(alpha: 0.12)
                          : LandingColors.glass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _headline.text.trim() == r.text
                            ? LandingColors.white
                            : LandingColors.glassLine,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(r.text, style: LandingType.body(15, height: 1.5)),
                        const SizedBox(height: 4),
                        Text(
                          rewriteMeta(r.parts, r.length),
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
          ],
        ],
        if (_headline.text.trim().isNotEmpty) _askRow('headline', _headline, w),
        const SizedBox(height: 14),
        Text(
          'Open your profile and tap the pencil by your name. Paste it into '
          'Headline and save.',
          style: LandingType.body(14, height: 1.55, color: LandingColors.ink62),
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Copy your new headline',
          expand: true,
          onPressed: _headline.text.trim().isEmpty
              ? null
              : () => _copy(_headline.text.trim(), 'Headline copied'),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'I’ve pasted it',
          expand: true,
          busy: w.busy == 'save:headline',
          onPressed: _headline.text.trim().isEmpty || w.busy != null
              ? null
              : () => _actions.save('headline', _headline.text),
        ),
        _status(w, 'headline'),
      ],
    );
  }

  Widget _aboutCard(ProfileSteps steps, ProfileStepsWork w) => _card(
    title: 'About',
    tail: 'Open with the reader’s problem.',
    children: <Widget>[
      LandingField(
        label: 'Your About',
        controller: _about,
        maxLength: aboutMax,
        multiline: true,
        minLines: 5,
        enabled: w.busy == null,
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      GhostButton(
        label: w.busy == 'about'
            ? 'Drafting your About…'
            : _about.text.trim().isEmpty
            ? 'Draft my About'
            : 'Draft a new one',
        busy: w.busy == 'about',
        expand: true,
        onPressed: w.busy == null
            ? () async {
                final String? text = await _actions.draftAbout();
                if (text != null && text.isNotEmpty && mounted) {
                  setState(() => _about.text = text);
                }
              }
            : null,
      ),
      if (_about.text.trim().isNotEmpty) _askRow('about', _about, w),
      const SizedBox(height: 14),
      Text(
        'Change anything that isn’t true before you paste it. Open your '
        'profile and tap the pencil on About.',
        style: LandingType.body(14, height: 1.55, color: LandingColors.ink62),
      ),
      const SizedBox(height: 10),
      GhostButton(
        label: 'Copy your About',
        expand: true,
        onPressed: _about.text.trim().isEmpty
            ? null
            : () => _copy(_about.text.trim(), 'About copied'),
      ),
      const SizedBox(height: 8),
      PrimaryButton(
        label: 'I’ve pasted it',
        expand: true,
        busy: w.busy == 'save:about',
        onPressed: _about.text.trim().isEmpty || w.busy != null
            ? null
            : () => _actions.save('about', _about.text),
      ),
      _status(w, 'about'),
    ],
  );

  Widget _bannerCard(ProfileSteps steps, ProfileStepsWork w) => _card(
    title: 'Banner',
    tail: 'Your promise, behind your photo.',
    children: <Widget>[
      Text(
        'Put the line on a banner, a few words a stranger reads in a second. '
        'Keep the left side clear. Your photo covers it.',
        style: LandingType.body(14, height: 1.55, color: LandingColors.ink88),
      ),
      const SizedBox(height: 12),
      GhostButton(
        label: w.busy == 'banner'
            ? 'Writing lines…'
            : w.banner.isEmpty
            ? 'Write lines for me'
            : 'Write new lines',
        busy: w.busy == 'banner',
        expand: true,
        onPressed: w.busy == null ? _actions.draftBanner : null,
      ),
      for (final BannerLine l in w.banner) ...<Widget>[
        const SizedBox(height: 8),
        LandingPressable(
          semanticLabel: 'Copy this line: ${l.text}',
          onTap: () => _copy(l.text, 'Line copied'),
          builder: (BuildContext context, bool pressed) => Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l.text,
                    style: LandingType.body(16, weight: FontWeight.w600),
                  ),
                ),
                const LandingIcon(
                  LandingIcons.copy,
                  size: 16,
                  color: LandingColors.ink62,
                ),
              ],
            ),
          ),
        ),
      ],
      const SizedBox(height: 14),
      Text(
        'Upload it on LinkedIn: your profile, then the camera on the banner.',
        style: LandingType.body(14, height: 1.55, color: LandingColors.ink62),
      ),
      const SizedBox(height: 10),
      PrimaryButton(
        label: steps.bannerUpdatedAt != null
            ? 'I’ve updated it again'
            : 'I’ve updated my banner',
        expand: true,
        busy: w.busy == 'save:banner',
        onPressed: w.busy != null ? null : () => _actions.save('banner'),
      ),
      _status(w, 'banner'),
    ],
  );
}
