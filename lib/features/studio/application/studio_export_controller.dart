import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/image_sharing.dart';

part 'studio_export_controller.g.dart';

/// What saving a design as a PNG is doing.
class StudioPngExport {
  const StudioPngExport({this.sharing = false, this.error});

  final bool sharing;
  final String? error;
}

/// The design, drawn at its own width, handed to the share sheet as a PNG —
/// where it is saved to Photos or sent. The web's Export → PNG.
@riverpod
class StudioPngExportController extends _$StudioPngExportController {
  @override
  StudioPngExport build(String designId) => const StudioPngExport();

  Future<void> share({
    required GlobalKey canvasKey,
    required String designName,
    required double width,
  }) async {
    if (state.sharing) return;
    state = const StudioPngExport(sharing: true);
    final String slug = designName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final ShareResult shared = await ref
        .read(imageSharingProvider)
        .shareWidgetPng(
          boundaryKey: canvasKey,
          fileName: '${slug.isEmpty ? 'design' : slug}.png',
          targetWidth: width,
        );
    if (!ref.mounted) return;
    state = StudioPngExport(
      error: shared is ShareFailed
          ? (shared.message ?? 'Could not make the PNG. Try again.')
          : null,
    );
  }
}
