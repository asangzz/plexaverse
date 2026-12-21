import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../home/application/home_controllers.dart';
import '../../application/title_controller.dart';
import '../../application/title_creator_state.dart';
import '../../domain/title_creator.dart';

/// **Profile Title Creator** — the web's `/title-creator`.
///
/// Roadmap level 1, step 4. Three steps and nothing else: type the headline
/// you have, say who the new one is for, read what you get. It is the most
/// mobile-native surface in this whole area — the web version is already a
/// single narrow column of two text fields and two big taps — so this is a
/// faithful port rather than a reinterpretation.
///
/// ## The one deliberate correction
///
/// The web sends `get_hired` as the priority. The mobile route accepts only
/// `personal_brand` | `recruiter` and coerces anything else away, at which
/// point the server silently falls back to the stored preference — so a client
/// that copied the web's string would produce a headline for the wrong
/// audience and look like it had worked. [TitlePriority] carries the corrected
/// wire value and the web's labels.
class TitleCreatorPage extends ConsumerWidget {
  const TitleCreatorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TitleCreatorState state = ref.watch(titleCreatorControllerProvider);

    // A plan refusal opens the plan sheet once, as it lands: the inline line
    // has no button, and the sheet is the only way to pricing.
    ref.listen<PlanRefusal?>(
      titleCreatorControllerProvider.select((TitleCreatorState s) => s.refusal),
      (PlanRefusal? previous, PlanRefusal? next) {
        if (next != null && !identical(previous, next)) {
          PlanLimitSheet.show(context, next);
        }
      },
    );

    return LandingScaffold(
      header: LandingBackHeader(onBack: () => context.pop()),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: <Widget>[
          const LandingPageTitle('Title creator', eyebrow: 'ROADMAP · LEVEL 1'),
          const SizedBox(height: 12),
          Text(
            'A standout LinkedIn headline, written for whoever you want '
            'reading it.',
            style: LandingType.body(
              16,
              height: 1.55,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 20),
          _StepRail(step: state.step),
          const SizedBox(height: 20),

          if (state.error != null) ...<Widget>[
            _ErrorLine(message: state.error!),
            const SizedBox(height: 16),
          ],

          switch (state.step) {
            TitleStep.headline => _HeadlineStep(state: state),
            TitleStep.priority => _PriorityStep(state: state),
            TitleStep.result => _ResultStep(state: state),
          },
        ],
      ),
    );
  }
}

/// Three segments; the ones you have reached are white.
class _StepRail extends StatelessWidget {
  const _StepRail({required this.step});

  final TitleStep step;

  @override
  Widget build(BuildContext context) {
    final int reached = TitleStep.values.indexOf(step);
    return Semantics(
      label: 'Step ${reached + 1} of ${TitleStep.values.length}',
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < TitleStep.values.length; i++) ...<Widget>[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= reached
                      ? LandingColors.white
                      : LandingColors.tickOff,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (i < TitleStep.values.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: LandingType.body(14, height: 1.5, color: LandingColors.error),
    ),
  );
}

/// Step 1 — the headline you have now.
class _HeadlineStep extends ConsumerStatefulWidget {
  const _HeadlineStep({required this.state});

  final TitleCreatorState state;

  @override
  ConsumerState<_HeadlineStep> createState() => _HeadlineStepState();
}

class _HeadlineStepState extends ConsumerState<_HeadlineStep> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.state.headline,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingField(
          controller: _controller,
          label: 'Current headline / profession',
          placeholder: 'e.g. Product Manager at Tech Co…',
          textInputAction: TextInputAction.done,
          onChanged: (String value) => ref
              .read(titleCreatorControllerProvider.notifier)
              .setHeadline(value),
          onSubmitted: (_) => _next(),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Next step',
          expand: true,
          busy: widget.state.busy,
          onPressed: widget.state.busy ? null : _next,
        ),
      ],
    );
  }

  void _next() => ref.read(titleCreatorControllerProvider.notifier).analyze();
}

/// Step 2 — who the headline is for. Choosing generates immediately, exactly
/// as on the web: there is no separate "generate" tap.
class _PriorityStep extends ConsumerWidget {
  const _PriorityStep({required this.state});

  final TitleCreatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? read = state.analysis?.profession.trim();
    final String profession = (read == null || read.isEmpty)
        ? 'Professional'
        : read;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const LandingLabel('YOUR PROFILE FOCUS', size: 13),
        const SizedBox(height: 6),
        Text(profession, style: LandingType.body(18, weight: FontWeight.w700)),
        const SizedBox(height: 20),
        for (final TitlePriority option in TitlePriority.values) ...<Widget>[
          LandingPressable(
            onTap: () => ref
                .read(titleCreatorControllerProvider.notifier)
                .choose(option),
            semanticLabel: '${option.label}. ${option.description}',
            builder: (BuildContext context, bool pressed) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: pressed ? LandingColors.ghostHover : LandingColors.glass,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: LandingColors.glassLine),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          option.label,
                          style: LandingType.body(17, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          option.description,
                          style: LandingType.body(
                            14,
                            height: 1.5,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const LandingIcon(
                    LandingIcons.chevronRight,
                    size: 18,
                    color: LandingColors.ink62,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// The measured height of the generated-headline card, so the loading state
/// reserves the space the result will take.
const double _resultSkeletonHeight = 160;

/// Step 3 — the headline, why it works, and what to do with it.
class _ResultStep extends ConsumerWidget {
  const _ResultStep({required this.state});

  final TitleCreatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.busy) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingChip(
            label: 'Analysing persona',
            dot: LandingColors.periwinkle,
          ),
          SizedBox(height: 16),
          LandingSkeletonGroup(
            label: 'Writing your headline',
            child: LandingSkeleton(height: _resultSkeletonHeight, radius: 28),
          ),
        ],
      );
    }

    final TitleSuggestion? result = state.result;
    if (result == null || result.isEmpty) {
      return LandingPanel(
        tone: PanelTone.glass,
        radius: 28,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'No headline came back.',
              style: LandingType.body(17, weight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick an audience again and it will have another go.',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
            const SizedBox(height: 16),
            GhostButton(
              label: 'Start over',
              onPressed: () =>
                  ref.read(titleCreatorControllerProvider.notifier).restart(),
            ),
          ],
        ),
      );
    }

    final TitlePriority priority =
        state.priority ?? TitlePriority.personalBrand;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              LandingLabel(priority.resultKicker.toUpperCase(), size: 13),
              const SizedBox(height: 12),
              SelectableText(
                result.suggestedTitle,
                style: LandingType.display(22, em: -0.02, height: 1.3),
              ),
              const SizedBox(height: 18),
              GhostButton(
                label: 'Copy headline',
                icon: LandingIcons.copy,
                expand: true,
                onPressed: () async {
                  await ClipboardPolicy.copyNonSensitive(result.suggestedTitle);
                  if (!context.mounted) return;
                  showLandingToast(context, 'Copied.');
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (result.reasoning.isNotEmpty) ...<Widget>[
          _InsightCard(
            kicker: 'Strategic logic',
            dot: LandingColors.periwinkle,
            body: result.reasoning,
          ),
          const SizedBox(height: 10),
        ],
        if (result.tips.isNotEmpty) ...<Widget>[
          _InsightCard(
            kicker: 'Authority tip',
            dot: LandingColors.live,
            body: result.tips,
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 16),
        GhostButton(
          label: 'Try again',
          expand: true,
          onPressed: () =>
              ref.read(titleCreatorControllerProvider.notifier).restart(),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'Complete quest',
          expand: true,
          onPressed: () => _complete(context, ref),
        ),
      ],
    );
  }

  /// Closes the roadmap step and goes to the roadmap, which is what the web
  /// does (`router.refresh()` then `router.push('/roadmap')`).
  ///
  /// The roadmap lives in the home slice, so its provider is invalidated by
  /// hand here — without that the step would still read as outstanding to
  /// the engagement screens until the next refresh.
  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(titleCreatorControllerProvider.notifier).completeQuest();
    } on Object {
      // The write is idempotent and the headline is already copied; failing to
      // tick a checkbox must not strand the user on this screen.
    }
    if (!context.mounted) return;
    ref.invalidate(roadmapProgressControllerProvider);
    context.go(ZaveRoutes.roadmap);
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.kicker,
    required this.dot,
    required this.body,
  });

  final String kicker;
  final Color dot;
  final String body;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 24,
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingChip(label: kicker, dot: dot),
        const SizedBox(height: 12),
        Text(
          body,
          style: LandingType.body(15, height: 1.55, color: LandingColors.ink88),
        ),
      ],
    ),
  );
}
