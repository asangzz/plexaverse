import 'package:flutter/foundation.dart';

import '../domain/studio_repository.dart';
import '../presentation/widgets/canvas_presets.dart';

/// The four steps the web's Template Creator walks through.
enum TemplateStep { upload, configure, generate, result }

/// Everything the Template Creator wizard is holding.
@immutable
class TemplateCreatorState {
  const TemplateCreatorState({
    this.step = TemplateStep.upload,
    this.referenceImage,
    this.logoImage,
    this.preset = CanvasPreset.instagramPost,
    this.styleId = 'copy_original',
    this.includeText = true,
    this.name = '',
    this.category = 'social_media',
    this.picking = false,
    this.generating = false,
    this.created,
    this.error,
  });

  final TemplateStep step;

  /// The design being reimagined, from the photo library, as a `data:` URI —
  /// what the web's dropzone base64s.
  final String? referenceImage;

  /// An optional logo, the same way.
  final String? logoImage;
  final CanvasPreset preset;
  final String styleId;

  /// The web's "Include AI Content" — heading, subheading and CTA.
  final bool includeText;

  final String name;
  final String category;

  /// A photo picker is open.
  final bool picking;

  /// `POST /ai/template-creator` is in flight.
  final bool generating;

  /// What the generate step saved.
  final CreatedTemplate? created;
  final String? error;

  bool get hasReference => (referenceImage ?? '').isNotEmpty;
  bool get busy => picking || generating;

  /// What the web sends as `templateName` when the field is left blank.
  String get effectiveName {
    final String typed = name.trim();
    if (typed.isNotEmpty) return typed;
    final String style = styleId.replaceAll('_', ' ');
    return '${style[0].toUpperCase()}${style.substring(1)} Template';
  }

  TemplateCreatorState copyWith({
    TemplateStep? step,
    String? referenceImage,
    String? logoImage,
    CanvasPreset? preset,
    String? styleId,
    bool? includeText,
    String? name,
    String? category,
    bool? picking,
    bool? generating,
    CreatedTemplate? created,
    String? error,
    bool clearError = false,
    bool clearLogo = false,
  }) => TemplateCreatorState(
    step: step ?? this.step,
    referenceImage: referenceImage ?? this.referenceImage,
    logoImage: clearLogo ? null : (logoImage ?? this.logoImage),
    preset: preset ?? this.preset,
    styleId: styleId ?? this.styleId,
    includeText: includeText ?? this.includeText,
    name: name ?? this.name,
    category: category ?? this.category,
    picking: picking ?? this.picking,
    generating: generating ?? this.generating,
    created: created ?? this.created,
    error: clearError ? null : (error ?? this.error),
  );
}
