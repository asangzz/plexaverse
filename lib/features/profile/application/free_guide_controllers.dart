import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/plan/plan_refusal.dart';
import '../../../core/platform/file_picking.dart';
import '../../../core/platform/image_sharing.dart';
import '../data/free_guide_repository.dart';
import '../domain/free_guide.dart';
import 'profile_level_controllers.dart';

part 'free_guide_controllers.g.dart';

/// `GET /guide` — the owner's guide. Every write answers the whole view,
/// which replaces this one ([replace]).
@riverpod
class FreeGuide extends _$FreeGuide {
  @override
  Future<GuideView> build() => ref.watch(freeGuideRepositoryProvider).fetch();

  void replace(GuideView view) => state = AsyncData<GuideView>(view);
}

/// What the builder's calls hold: which one is working (`ideas`, `outline`,
/// `rewrite`, `save`, `show`, `upload`, `remove`, `use`, `pdf`), the last
/// failure in the server's words, a plan refusal for the plan sheet, and
/// the last thing that went through (`saved`, `copied`).
class GuideWork {
  const GuideWork({
    this.busy,
    this.error,
    this.refusal,
    this.done,
    this.uploadProblem,
  });

  final String? busy;
  final String? error;
  final PlanRefusal? refusal;
  final String? done;

  /// Why the chosen file cannot be sent (checked here, before any upload).
  final String? uploadProblem;
}

@riverpod
class GuideActions extends _$GuideActions {
  @override
  GuideWork build() => const GuideWork();

  FreeGuideRepository get _repo => ref.read(freeGuideRepositoryProvider);

  Future<bool> _run(
    String key,
    Future<GuideView> Function(FreeGuideRepository repo) work,
  ) async {
    if (state.busy != null) return false;
    state = GuideWork(busy: key);
    try {
      final GuideView view = await work(_repo);
      if (!ref.mounted) return false;
      ref.read(freeGuideProvider.notifier).replace(view);
      // Making or removing the guide is the Featured level's fact.
      ref.invalidate(profileLevelsProvider);
      state = GuideWork(done: key);
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = e is PlanRefusal
          ? GuideWork(refusal: e)
          : GuideWork(
              error: e is GuideFailure
                  ? e.message
                  : 'Something went wrong. Try once more.',
            );
      return false;
    }
  }

  /// "Get 3 ideas from Plexa" / "Three other ideas".
  Future<bool> ideas() => _run('ideas', (FreeGuideRepository r) => r.ideas());

  /// "Write the outline" from the picked idea.
  Future<bool> outline(String title, String promise) => _run(
    'outline',
    (FreeGuideRepository r) => r.outline(title: title, promise: promise),
  );

  /// "Rewrite the outline" as asked.
  Future<bool> rewrite(String title, String promise, String instruction) =>
      _run(
        'rewrite',
        (FreeGuideRepository r) =>
            r.outline(title: title, promise: promise, instruction: instruction),
      );

  /// "Save changes".
  Future<bool> save(Map<String, dynamic> body) =>
      _run('save', (FreeGuideRepository r) => r.save(body));

  /// "Use my PDF" / "Use the outline".
  Future<bool> use(String which) => _run(
    'use',
    (FreeGuideRepository r) => r.save(<String, dynamic>{'use': which}),
  );

  /// The box: a yes grants `public_guide`, a no withdraws it.
  Future<bool> show(bool show) =>
      _run('show', (FreeGuideRepository r) => r.show(show));

  /// "Upload a PDF": the document picker, checked here, then sent.
  Future<bool> upload({String? titleIfNone}) async {
    if (state.busy != null) return false;
    final FilePickResult picked = await ref
        .read(filePickingProvider)
        .pick(extensions: const <String>['pdf']);
    if (!ref.mounted) return false;
    switch (picked) {
      case FilePickCancelled():
        return false;
      case FilePickFailure(:final String? message):
        state = GuideWork(
          uploadProblem: message ?? 'Could not open that file. Try another.',
        );
        return false;
      case PickedFile(:final Uint8List bytes, :final String name):
        final String? problem = guideUploadProblem(name, bytes.length);
        if (problem != null) {
          state = GuideWork(uploadProblem: problem);
          return false;
        }
        final String title = name.replaceFirst(
          RegExp(r'\.pdf$', caseSensitive: false),
          '',
        );
        return _run(
          'upload',
          (FreeGuideRepository r) =>
              r.upload(bytes, name, title: titleIfNone == null ? null : title),
        );
    }
  }

  /// "Remove my PDF".
  Future<bool> removeUpload() =>
      _run('remove', (FreeGuideRepository r) => r.removeUpload());

  /// "Save or share the PDF": made on request, handed to the share sheet,
  /// never kept by the app.
  Future<void> sharePdf() async {
    if (state.busy != null) return;
    state = const GuideWork(busy: 'pdf');
    try {
      final GuidePdf pdf = await _repo.pdf();
      if (!ref.mounted) return;
      final ShareResult shared = await ref
          .read(imageSharingProvider)
          .shareBytesFile(
            bytes: Uint8List.fromList(pdf.bytes),
            fileName: pdf.fileName,
          );
      if (!ref.mounted) return;
      state = shared is ShareFailed
          ? const GuideWork(error: 'Could not hand over your PDF. Try again.')
          : const GuideWork();
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = GuideWork(
        error: e is GuideFailure
            ? e.message
            : 'Could not make your PDF. Try again.',
      );
    }
  }

  /// The plan sheet took the refusal; the error line was dismissed.
  void clear() => state = const GuideWork();
}
