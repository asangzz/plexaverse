// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Template Creator wizard — the web's `/template-creator`.
///
/// A reference photo (and an optional logo) from the photo library, a page
/// size, a style and a name; then `POST /ai/template-creator` reads the
/// reference, draws a background and saves a new template design, which
/// Studio opens.

@ProviderFor(TemplateCreatorController)
final templateCreatorControllerProvider = TemplateCreatorControllerProvider._();

/// The Template Creator wizard — the web's `/template-creator`.
///
/// A reference photo (and an optional logo) from the photo library, a page
/// size, a style and a name; then `POST /ai/template-creator` reads the
/// reference, draws a background and saves a new template design, which
/// Studio opens.
final class TemplateCreatorControllerProvider
    extends $NotifierProvider<TemplateCreatorController, TemplateCreatorState> {
  /// The Template Creator wizard — the web's `/template-creator`.
  ///
  /// A reference photo (and an optional logo) from the photo library, a page
  /// size, a style and a name; then `POST /ai/template-creator` reads the
  /// reference, draws a background and saves a new template design, which
  /// Studio opens.
  TemplateCreatorControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'templateCreatorControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$templateCreatorControllerHash();

  @$internal
  @override
  TemplateCreatorController create() => TemplateCreatorController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TemplateCreatorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TemplateCreatorState>(value),
    );
  }
}

String _$templateCreatorControllerHash() =>
    r'0c19659df3f02afa36f110b3cad2b34b56897394';

/// The Template Creator wizard — the web's `/template-creator`.
///
/// A reference photo (and an optional logo) from the photo library, a page
/// size, a style and a name; then `POST /ai/template-creator` reads the
/// reference, draws a background and saves a new template design, which
/// Studio opens.

abstract class _$TemplateCreatorController
    extends $Notifier<TemplateCreatorState> {
  TemplateCreatorState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<TemplateCreatorState, TemplateCreatorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TemplateCreatorState, TemplateCreatorState>,
              TemplateCreatorState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
