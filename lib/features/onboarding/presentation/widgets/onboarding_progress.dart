import '../../domain/onboarding_repository.dart';

/// How many parts the header's bar has — the boards' seven.
const int kOnboardingParts = 7;

/// Where the header says the learner is: the part of seven, its percent,
/// and the step's name.
class OnboardingProgressPart {
  const OnboardingProgressPart(this.part, this.label)
    : percent = (part * 100 + kOnboardingParts ~/ 2) ~/ kOnboardingParts;

  /// 1 to [kOnboardingParts].
  final int part;

  /// `round(part / 7 × 100)`: 14, 29, 43, 57, 71, 86, 100.
  final int percent;

  /// The step's name, as the header prints it ("Your State").
  final String label;
}

/// The web's `onboardingProgress` (components/onboarding/OnboardingChat.tsx,
/// the boards' header, 30 Nov 2026): every step belongs to one of seven
/// parts, so a step a path does not have is passed and the bar only ever
/// moves forward. The app's own two steps are placed in the part they
/// belong to: the voice choice is "Writing voice", the levels intro
/// "Finishing up".
OnboardingProgressPart onboardingProgress(
  OnboardingStep step,
) => switch (step) {
  OnboardingStep.welcome => const OnboardingProgressPart(1, 'Welcome'),
  OnboardingStep.adult => const OnboardingProgressPart(1, 'Your age'),
  OnboardingStep.brand => const OnboardingProgressPart(1, 'Brand type'),
  OnboardingStep.connect => const OnboardingProgressPart(2, 'LinkedIn'),
  OnboardingStep.billingState => const OnboardingProgressPart(3, 'Your State'),
  OnboardingStep.plan => const OnboardingProgressPart(4, 'Your plan'),
  OnboardingStep.cvUpload => const OnboardingProgressPart(5, 'Profile import'),
  OnboardingStep.currentRole => const OnboardingProgressPart(5, 'Current role'),
  OnboardingStep.companyPage => const OnboardingProgressPart(5, 'Company page'),
  OnboardingStep.companyLogo => const OnboardingProgressPart(5, 'Brand logo'),
  OnboardingStep.posterStyle => const OnboardingProgressPart(5, 'Poster style'),
  OnboardingStep.companyDoc || OnboardingStep.companyDetails =>
    const OnboardingProgressPart(5, 'Company details'),
  OnboardingStep.styleChoice ||
  OnboardingStep.styleScreenshots ||
  OnboardingStep.styleWrite => const OnboardingProgressPart(6, 'Writing voice'),
  OnboardingStep.discover => const OnboardingProgressPart(6, 'Discover'),
  OnboardingStep.finish ||
  OnboardingStep.levelsIntro => const OnboardingProgressPart(7, 'Finishing up'),
};
