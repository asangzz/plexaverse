import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/plan/plan_refusal.dart';
import '../../contest/application/contest_controllers.dart';
import '../data/profile_steps_repository.dart';
import '../domain/profile_steps.dart';

part 'profile_level_controllers.g.dart';

/// `GET /contest/tasks/profile` — the four profile steps, their days on the
/// round and the learner's saved words.
@riverpod
class ProfileLevels extends _$ProfileLevels {
  @override
  Future<ProfileLevelsView> build() =>
      ref.watch(profileStepsRepositoryProvider).fetchLevels();

  void replace(ProfileLevelsView view) =>
      state = AsyncData<ProfileLevelsView>(view);
}

/// What one step's chat holds that outlives a widget: which call is working
/// (`grade`, `draft`, `refine`, `save`), the last failure in the server's
/// words with its code, a plan refusal for the plan sheet, and what Plexa
/// wrote. Keyed by step (`headline` | `about` | `banner` | `guide`).
class ProfileStepWork {
  const ProfileStepWork({
    this.busy,
    this.error,
    this.errorCode,
    this.refusal,
    this.grade,
    this.gradeFailed = false,
    this.about,
    this.banner = const <BannerLine>[],
    this.refined,
    this.justSaved = false,
  });

  final String? busy;
  final String? error;
  final String? errorCode;
  final PlanRefusal? refusal;
  final HeadlineGrade? grade;

  /// The grade was asked and did not come (the learner writes their own).
  final bool gradeFailed;
  final AboutDraft? about;
  final List<BannerLine> banner;

  /// The last change Plexa made as asked.
  final RefinedText? refined;

  /// Saved in this visit: the done screen says "Done. Today’s level is
  /// finished." rather than "This one’s done."
  final bool justSaved;

  ProfileStepWork copyWith({
    String? Function()? busy,
    String? Function()? error,
    String? Function()? errorCode,
    PlanRefusal? Function()? refusal,
    HeadlineGrade? Function()? grade,
    bool? gradeFailed,
    AboutDraft? Function()? about,
    List<BannerLine>? banner,
    RefinedText? Function()? refined,
    bool? justSaved,
  }) => ProfileStepWork(
    busy: busy == null ? this.busy : busy(),
    error: error == null ? this.error : error(),
    errorCode: errorCode == null ? this.errorCode : errorCode(),
    refusal: refusal == null ? this.refusal : refusal(),
    grade: grade == null ? this.grade : grade(),
    gradeFailed: gradeFailed ?? this.gradeFailed,
    about: about == null ? this.about : about(),
    banner: banner ?? this.banner,
    refined: refined == null ? this.refined : refined(),
    justSaved: justSaved ?? this.justSaved,
  );
}

@riverpod
class ProfileStepActions extends _$ProfileStepActions {
  @override
  ProfileStepWork build(String step) => const ProfileStepWork();

  Future<T?> _run<T>(
    String key,
    Future<T> Function(ProfileStepsRepository repo) work, {
    String fallback = 'Plexa could not write it just now. Try again.',
  }) async {
    if (state.busy != null) return null;
    state = state.copyWith(
      busy: () => key,
      error: () => null,
      errorCode: () => null,
      refusal: () => null,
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
        refusal: () => e is PlanRefusal ? e : null,
        error: () => e is PlanRefusal
            ? null
            : e is ProfileStepFailure
            ? e.message
            : fallback,
        errorCode: () => e is ProfileStepFailure ? e.code : null,
      );
      return null;
    }
  }

  /// "Write my new headline" / "Write me better ones": the checks and up
  /// to three rewrites, of the saved headline or [pasted].
  Future<HeadlineGrade?> grade([String? pasted]) async {
    final HeadlineGrade? g = await _run(
      'grade',
      (ProfileStepsRepository r) => r.gradeHeadline(pasted),
      fallback: 'Plexa could not grade it just now. Try again.',
    );
    if (!ref.mounted) return g;
    state = g == null
        ? state.copyWith(gradeFailed: state.refusal == null)
        : state.copyWith(grade: () => g, gradeFailed: false);
    return g;
  }

  /// "Draft it" — the About from the learner's own material.
  Future<AboutDraft?> draftAbout() async {
    final AboutDraft? d = await _run(
      'draft',
      (ProfileStepsRepository r) => r.draftAbout(),
    );
    if (d != null && ref.mounted) state = state.copyWith(about: () => d);
    return d;
  }

  /// "Write lines for me".
  Future<List<BannerLine>?> draftBanner() async {
    final List<BannerLine>? lines = await _run(
      'draft',
      (ProfileStepsRepository r) => r.draftBannerLines(),
      fallback: 'Plexa could not write them just now. Try again.',
    );
    if (lines != null && ref.mounted) state = state.copyWith(banner: lines);
    return lines;
  }

  /// Plexa changes [current] as asked → the new text, or null.
  Future<RefinedText?> refine(String current, String instruction) async {
    final RefinedText? out = await _run(
      'refine',
      (ProfileStepsRepository r) => r.refine(step, current, instruction),
      fallback: 'Plexa could not change it just now. Try again.',
    );
    if (out != null && ref.mounted) state = state.copyWith(refined: () => out);
    return out;
  }

  /// "I’ve pasted it" / "My banner is up" / the guide made: saved, which is
  /// what finishes the level (LinkedIn's API cannot edit a profile).
  Future<bool> save([String? value]) async {
    final ProfileLevelsView? v = await _run(
      'save',
      (ProfileStepsRepository r) => r.saveLevel(step, value),
      fallback: 'Could not save it. Try again.',
    );
    if (v == null || !ref.mounted) return false;
    ref.read(profileLevelsProvider.notifier).replace(v);
    state = state.copyWith(justSaved: true);
    // The level is done: the path draws it so.
    ref.invalidate(contestPathProvider);
    return true;
  }

  /// The plan sheet took the refusal; the error line was read.
  void clear() => state = state.copyWith(
    error: () => null,
    errorCode: () => null,
    refusal: () => null,
  );

  /// "Change it" on the done screen: a fresh start of the step.
  void restart() => state = state.copyWith(justSaved: false);
}
