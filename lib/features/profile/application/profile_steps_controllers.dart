import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_steps_repository.dart';
import '../domain/profile_steps.dart';

part 'profile_steps_controllers.g.dart';

/// `GET /profile-steps` — the headline, About and banner on record.
@riverpod
Future<ProfileSteps> profileSteps(Ref ref) =>
    ref.watch(profileStepsRepositoryProvider).fetch();

/// What the steps' helpers hold: which one is working, its last refusal,
/// and what Plexa wrote (the grade, the About draft, the banner lines, a
/// refined text). One busy key at a time: `grade`, `about`, `banner`,
/// `refine:<step>`, `save:<step>`.
class ProfileStepsWork {
  const ProfileStepsWork({
    this.busy,
    this.error,
    this.errorFor,
    this.grade,
    this.banner = const <BannerLine>[],
    this.saved,
  });

  final String? busy;
  final String? error;

  /// Which step [error] belongs to (`headline` | `about` | `banner`).
  final String? errorFor;
  final HeadlineGrade? grade;
  final List<BannerLine> banner;

  /// The step saved last (`headline` | `about` | `banner`).
  final String? saved;

  ProfileStepsWork copyWith({
    String? Function()? busy,
    String? Function()? error,
    String? Function()? errorFor,
    HeadlineGrade? Function()? grade,
    List<BannerLine>? banner,
    String? Function()? saved,
  }) => ProfileStepsWork(
    busy: busy == null ? this.busy : busy(),
    error: error == null ? this.error : error(),
    errorFor: errorFor == null ? this.errorFor : errorFor(),
    grade: grade == null ? this.grade : grade(),
    banner: banner ?? this.banner,
    saved: saved == null ? this.saved : saved(),
  );
}

@riverpod
class ProfileStepsActions extends _$ProfileStepsActions {
  @override
  ProfileStepsWork build() => const ProfileStepsWork();

  Future<T?> _run<T>(
    String key,
    String step,
    Future<T> Function(ProfileStepsRepository repo) work,
  ) async {
    if (state.busy != null) return null;
    state = state.copyWith(
      busy: () => key,
      error: () => null,
      errorFor: () => null,
      saved: () => null,
    );
    try {
      final T out = await work(ref.read(profileStepsRepositoryProvider));
      if (!ref.mounted) return null;
      state = state.copyWith(busy: () => null);
      return out;
    } on Object catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        busy: () => null,
        errorFor: () => step,
        error: () => e is ProfileStepFailure
            ? e.message
            : 'Plexa could not write it just now. Try again.',
      );
      return null;
    }
  }

  /// "Write me better ones": the checks and up to three rewrites.
  Future<void> grade(String? headline) async {
    final HeadlineGrade? g = await _run(
      'grade',
      'headline',
      (ProfileStepsRepository r) => r.gradeHeadline(headline),
    );
    if (g != null && ref.mounted) state = state.copyWith(grade: () => g);
  }

  /// "Draft my About" → the draft, or null.
  Future<String?> draftAbout() =>
      _run('about', 'about', (ProfileStepsRepository r) => r.draftAbout());

  /// "Write lines for me".
  Future<void> draftBanner() async {
    final List<BannerLine>? lines = await _run(
      'banner',
      'banner',
      (ProfileStepsRepository r) => r.draftBannerLines(),
    );
    if (lines != null && ref.mounted) state = state.copyWith(banner: lines);
  }

  /// Plexa changes [current] as asked → the new text, or null.
  Future<String?> refine(String step, String current, String instruction) =>
      _run(
        'refine:$step',
        step,
        (ProfileStepsRepository r) => r.refine(step, current, instruction),
      );

  /// "I’ve pasted it" / "I’ve updated my banner": saved here, which is what
  /// finishes the step (LinkedIn's API cannot edit a profile).
  Future<bool> save(String step, [String text = '']) async {
    final ProfileSteps? s = await _run(
      'save:$step',
      step,
      (ProfileStepsRepository r) => switch (step) {
        'headline' => r.saveHeadline(text),
        'about' => r.saveAbout(text),
        _ => r.markBannerUpdated(),
      },
    );
    if (s == null || !ref.mounted) return false;
    state = state.copyWith(saved: () => step);
    ref.invalidate(profileStepsProvider);
    return true;
  }
}
