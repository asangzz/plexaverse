import 'package:dio/dio.dart' show DioException;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../../../core/platform/image_picking.dart';
import '../data/studio_repositories.dart';
import '../domain/studio_repository.dart';
import '../presentation/widgets/canvas_presets.dart';
import 'template_creator_state.dart';

part 'template_controller.g.dart';

/// The Template Creator wizard — the web's `/template-creator`.
///
/// A reference photo (and an optional logo) from the photo library, a page
/// size, a style and a name; then `POST /ai/template-creator` reads the
/// reference, draws a background and saves a new template design, which
/// Studio opens.
@riverpod
class TemplateCreatorController extends _$TemplateCreatorController {
  @override
  TemplateCreatorState build() => const TemplateCreatorState();

  /// The reference design, from the photo library.
  Future<void> pickReference() async {
    final String? uri = await _pick();
    if (uri != null && ref.mounted) {
      state = state.copyWith(referenceImage: uri, clearError: true);
    }
  }

  /// The optional logo, from the photo library.
  Future<void> pickLogo() async {
    final String? uri = await _pick();
    if (uri != null && ref.mounted) {
      state = state.copyWith(logoImage: uri, clearError: true);
    }
  }

  void clearLogo() => state = state.copyWith(clearLogo: true);

  Future<String?> _pick() async {
    if (state.busy) return null;
    state = state.copyWith(picking: true, clearError: true);
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!ref.mounted) return null;
    state = state.copyWith(picking: false);
    return switch (picked) {
      PickedImage(:final String dataUri) => dataUri,
      ImagePickCancelled() => null,
      ImagePickFailure(:final String? message) => () {
        state = state.copyWith(error: message ?? 'Could not open your photos.');
        return null;
      }(),
    };
  }

  void setPreset(CanvasPreset preset) =>
      state = state.copyWith(preset: preset, clearError: true);

  void setStyle(String styleId) =>
      state = state.copyWith(styleId: styleId, clearError: true);

  void setIncludeText(bool value) => state = state.copyWith(includeText: value);

  void setName(String name) => state = state.copyWith(name: name);

  void setCategory(String category) =>
      state = state.copyWith(category: category);

  /// Forward. The web gates the same transition on a reference image.
  void next() {
    switch (state.step) {
      case TemplateStep.upload:
        if (!state.hasReference) {
          state = state.copyWith(error: 'Add a reference image to carry on.');
          return;
        }
        state = state.copyWith(step: TemplateStep.configure, clearError: true);
      case TemplateStep.configure:
        state = state.copyWith(step: TemplateStep.generate, clearError: true);
      case TemplateStep.generate:
      case TemplateStep.result:
        break;
    }
  }

  void back() {
    if (state.busy) return;
    switch (state.step) {
      case TemplateStep.upload:
        break;
      case TemplateStep.configure:
        state = state.copyWith(step: TemplateStep.upload, clearError: true);
      case TemplateStep.generate:
      case TemplateStep.result:
        state = state.copyWith(step: TemplateStep.configure, clearError: true);
    }
  }

  /// `POST /ai/template-creator`.
  Future<void> generate() async {
    final String? reference = state.referenceImage;
    if (reference == null || state.busy) return;
    state = state.copyWith(generating: true, clearError: true);
    try {
      final CreatedTemplate created = await ref
          .read(studioRepositoryProvider)
          .createTemplate(
            referenceImage: reference,
            logoImage: state.logoImage,
            canvas: state.preset.canvas,
            style: state.styleId,
            includeText: state.includeText,
            name: state.effectiveName,
            category: state.category,
          );
      if (!ref.mounted) return;
      state = state.copyWith(
        generating: false,
        created: created,
        step: TemplateStep.result,
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(generating: false, error: _messageOf(e));
    }
  }

  /// Start again from the first step.
  void reset() => state = const TemplateCreatorState();

  static String _messageOf(Object e) {
    final PlanRefusal? refusal = PlanRefusal.fromError(e);
    if (refusal != null) return refusal.displayMessage();
    final Object? inner = e is DioException ? e.error : e;
    if (inner is Failure && (inner.message ?? '').isNotEmpty) {
      return inner.message!;
    }
    return 'The template did not come back. Try another image.';
  }
}
