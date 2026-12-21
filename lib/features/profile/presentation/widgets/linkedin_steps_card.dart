import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/profile_level_controllers.dart';
import '../../domain/profile_steps.dart';

/// One row of the card: its title, its button (and the button once done,
/// where it differs) and the line shown while nothing is saved.
typedef _StepRow = ({
  String title,
  String button,
  String? doneButton,
  String blurb,
});

const Map<String, _StepRow> _rows = <String, _StepRow>{
  'headline': (
    title: 'Headline',
    button: 'Edit headline',
    doneButton: null,
    blurb: 'The first line people read.',
  ),
  'about': (
    title: 'About',
    button: 'Edit About',
    doneButton: null,
    blurb: 'Your landing page, in your own words.',
  ),
  'banner': (
    title: 'Banner',
    button: 'Edit banner',
    doneButton: null,
    blurb: 'The promise behind your photo.',
  ),
  'guide': (
    title: 'Free guide',
    button: 'Make my free guide',
    doneButton: 'Feature my guide',
    blurb: 'Something a visitor takes away.',
  ),
};

/// "Your LinkedIn profile" (the web's LinkedInStepsCard, 15 Dec 2026): the
/// four first-week profile steps — headline, About, banner, free guide — one
/// tap away from the Profile page, any day. Each button opens the same Plexa
/// chat as the level (`/profile/linkedin?step=…`), and saving there finishes
/// the same level. Read from the levels' own view ([profileLevelsProvider]).
class LinkedInStepsCard extends ConsumerWidget {
  const LinkedInStepsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ProfileLevelsView> read = ref.watch(profileLevelsProvider);
    final ProfileLevelsView? view = read.value;
    final bool loading = view == null && !read.hasError;

    return LandingPanel(
      tone: PanelTone.night,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Your LinkedIn profile',
              style: LandingType.mono(
                20,
                weight: FontWeight.w500,
                em: -0.01,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Plexa helps you write each part, one question at a time. You '
            'paste it on LinkedIn — no app can edit your profile.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          if (read.hasError && view == null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'We could not load what you have done just now.',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
          ],
          const SizedBox(height: 16),
          for (final String step in profileStepOrder) ...<Widget>[
            if (step != profileStepOrder.first) const SizedBox(height: 10),
            _Row(step: step, view: view, loading: loading),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.step, required this.view, required this.loading});

  final String step;
  final ProfileLevelsView? view;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final _StepRow row = _rows[step]!;
    final bool done = view?.isDone(step) ?? false;
    final String? saved = switch (step) {
      'headline' => view?.headline,
      'about' => view?.about,
      'guide' => view?.guideTitle,
      _ => null,
    };
    final String line = (saved?.trim().isNotEmpty ?? false)
        ? saved!.trim()
        : row.blurb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 10,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      row.title,
                      style: LandingType.body(16, weight: FontWeight.w700),
                    ),
                    if (done) ...<Widget>[
                      const SizedBox(width: 8),
                      Text(
                        'Done',
                        style: LandingType.body(
                          13,
                          weight: FontWeight.w600,
                          color: LandingColors.live,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                if (loading)
                  const LandingSkeleton(width: 192, height: 16)
                else
                  Text(
                    line,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LandingType.body(
                      14,
                      height: 1.5,
                      color: LandingColors.ink62,
                    ),
                  ),
              ],
            ),
          ),
          GhostButton(
            label: done && row.doneButton != null
                ? row.doneButton!
                : row.button,
            onPressed: () =>
                context.push('${ZaveRoutes.profileLinkedIn}?step=$step'),
          ),
        ],
      ),
    );
  }
}
