import 'dart:convert';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/image_picking.dart';
import '../../../core/platform/image_sharing.dart';
import '../data/ai_tools_repositories.dart';
import '../domain/ai_tool_failure.dart';
import '../domain/template_layers.dart';

part 'template_customizer_controller.g.dart';

/// `GET /studio/templates/[id]` → the layers the customizer can fill.
@riverpod
Future<TemplateLayers> templateLayers(Ref ref, String templateId) =>
    ref.watch(aiToolsRepositoryProvider).fetchTemplateLayers(templateId);

/// What the customizer sheet is doing: the photo picked for the `image`
/// layer, the rendered poster, and the one message to show.
class TemplateCustomizerState {
  const TemplateCustomizerState({
    this.imageData,
    this.pickingImage = false,
    this.rendering = false,
    this.sharing = false,
    this.poster,
    this.error,
  });

  /// The picked photo as a `data:` URI — sent as `customizations.imageData`.
  final String? imageData;
  final bool pickingImage;
  final bool rendering;
  final bool sharing;

  /// The rendered PNG as a `data:` URI (`POST /studio/customize`).
  final String? poster;
  final String? error;

  bool get busy => pickingImage || rendering || sharing;

  /// The poster's bytes, decoded once for the preview and the share sheet.
  Uint8List? get posterBytes {
    final String? p = poster;
    if (p == null) return null;
    final int comma = p.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(p.substring(comma + 1));
    } on FormatException {
      return null;
    }
  }

  TemplateCustomizerState copyWith({
    String? imageData,
    bool clearImage = false,
    bool? pickingImage,
    bool? rendering,
    bool? sharing,
    String? poster,
    bool clearPoster = false,
    String? error,
  }) => TemplateCustomizerState(
    imageData: clearImage ? null : (imageData ?? this.imageData),
    pickingImage: pickingImage ?? this.pickingImage,
    rendering: rendering ?? this.rendering,
    sharing: sharing ?? this.sharing,
    poster: clearPoster ? null : (poster ?? this.poster),
    error: error,
  );
}

/// The web's `TemplateCustomizer`: fill a template's title, subtitle and
/// image, render it on the server, and hand the PNG to the share sheet (the
/// web's Download). Per template, so two sheets never share a picked photo.
@riverpod
class TemplateCustomizer extends _$TemplateCustomizer {
  @override
  TemplateCustomizerState build(String templateId) =>
      const TemplateCustomizerState();

  /// Opens the photo library for the `image` layer.
  Future<void> pickImage() async {
    if (state.busy) return;
    state = state.copyWith(pickingImage: true);
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!ref.mounted) return;
    state = switch (picked) {
      PickedImage(:final String dataUri) => state.copyWith(
        pickingImage: false,
        imageData: dataUri,
        clearPoster: true,
      ),
      ImagePickCancelled() => state.copyWith(pickingImage: false),
      ImagePickFailure(:final String? message) => state.copyWith(
        pickingImage: false,
        error: message ?? 'Could not open your photos.',
      ),
    };
  }

  void clearImage() =>
      state = state.copyWith(clearImage: true, clearPoster: true);

  /// Any edit makes the rendered poster stale.
  void edited() {
    if (state.poster != null || state.error != null) {
      state = state.copyWith(clearPoster: true);
    }
  }

  /// `POST /studio/customize` with what the user filled in.
  Future<void> render({String? title, String? subtitle}) async {
    if (state.busy) return;
    state = state.copyWith(rendering: true, clearPoster: true);
    try {
      final String poster = await ref
          .read(aiToolsRepositoryProvider)
          .customizeTemplate(
            templateId: templateId,
            title: title?.trim(),
            subtitle: subtitle?.trim(),
            imageData: state.imageData,
          );
      if (!ref.mounted) return;
      state = state.copyWith(rendering: false, poster: poster);
    } on AiToolFailure catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(rendering: false, error: e.message);
    }
  }

  /// The rendered PNG to the share sheet, where it is saved or sent.
  Future<void> share({required String fileName}) async {
    final Uint8List? bytes = state.posterBytes;
    if (bytes == null || state.busy) return;
    state = state.copyWith(sharing: true);
    final ShareResult shared = await ref
        .read(imageSharingProvider)
        .shareBytesFile(bytes: bytes, fileName: fileName);
    if (!ref.mounted) return;
    state = state.copyWith(
      sharing: false,
      error: shared is ShareFailed
          ? 'Could not hand over the poster. Try again.'
          : null,
    );
  }
}
