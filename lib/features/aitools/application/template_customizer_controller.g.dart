// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_customizer_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /studio/templates/[id]` → the layers the customizer can fill.

@ProviderFor(templateLayers)
final templateLayersProvider = TemplateLayersFamily._();

/// `GET /studio/templates/[id]` → the layers the customizer can fill.

final class TemplateLayersProvider
    extends
        $FunctionalProvider<
          AsyncValue<TemplateLayers>,
          TemplateLayers,
          FutureOr<TemplateLayers>
        >
    with $FutureModifier<TemplateLayers>, $FutureProvider<TemplateLayers> {
  /// `GET /studio/templates/[id]` → the layers the customizer can fill.
  TemplateLayersProvider._({
    required TemplateLayersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'templateLayersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$templateLayersHash();

  @override
  String toString() {
    return r'templateLayersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<TemplateLayers> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TemplateLayers> create(Ref ref) {
    final argument = this.argument as String;
    return templateLayers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TemplateLayersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$templateLayersHash() => r'90d005636dd7aafb8052172e350cec94270e545b';

/// `GET /studio/templates/[id]` → the layers the customizer can fill.

final class TemplateLayersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<TemplateLayers>, String> {
  TemplateLayersFamily._()
    : super(
        retry: null,
        name: r'templateLayersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /studio/templates/[id]` → the layers the customizer can fill.

  TemplateLayersProvider call(String templateId) =>
      TemplateLayersProvider._(argument: templateId, from: this);

  @override
  String toString() => r'templateLayersProvider';
}

/// The web's `TemplateCustomizer`: fill a template's title, subtitle and
/// image, render it on the server, and hand the PNG to the share sheet (the
/// web's Download). Per template, so two sheets never share a picked photo.

@ProviderFor(TemplateCustomizer)
final templateCustomizerProvider = TemplateCustomizerFamily._();

/// The web's `TemplateCustomizer`: fill a template's title, subtitle and
/// image, render it on the server, and hand the PNG to the share sheet (the
/// web's Download). Per template, so two sheets never share a picked photo.
final class TemplateCustomizerProvider
    extends $NotifierProvider<TemplateCustomizer, TemplateCustomizerState> {
  /// The web's `TemplateCustomizer`: fill a template's title, subtitle and
  /// image, render it on the server, and hand the PNG to the share sheet (the
  /// web's Download). Per template, so two sheets never share a picked photo.
  TemplateCustomizerProvider._({
    required TemplateCustomizerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'templateCustomizerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$templateCustomizerHash();

  @override
  String toString() {
    return r'templateCustomizerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TemplateCustomizer create() => TemplateCustomizer();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TemplateCustomizerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TemplateCustomizerState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TemplateCustomizerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$templateCustomizerHash() =>
    r'60894f8527282461cafac3983c60ab211ff6b298';

/// The web's `TemplateCustomizer`: fill a template's title, subtitle and
/// image, render it on the server, and hand the PNG to the share sheet (the
/// web's Download). Per template, so two sheets never share a picked photo.

final class TemplateCustomizerFamily extends $Family
    with
        $ClassFamilyOverride<
          TemplateCustomizer,
          TemplateCustomizerState,
          TemplateCustomizerState,
          TemplateCustomizerState,
          String
        > {
  TemplateCustomizerFamily._()
    : super(
        retry: null,
        name: r'templateCustomizerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The web's `TemplateCustomizer`: fill a template's title, subtitle and
  /// image, render it on the server, and hand the PNG to the share sheet (the
  /// web's Download). Per template, so two sheets never share a picked photo.

  TemplateCustomizerProvider call(String templateId) =>
      TemplateCustomizerProvider._(argument: templateId, from: this);

  @override
  String toString() => r'templateCustomizerProvider';
}

/// The web's `TemplateCustomizer`: fill a template's title, subtitle and
/// image, render it on the server, and hand the PNG to the share sheet (the
/// web's Download). Per template, so two sheets never share a picked photo.

abstract class _$TemplateCustomizer extends $Notifier<TemplateCustomizerState> {
  late final _$args = ref.$arg as String;
  String get templateId => _$args;

  TemplateCustomizerState build(String templateId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<TemplateCustomizerState, TemplateCustomizerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TemplateCustomizerState, TemplateCustomizerState>,
              TemplateCustomizerState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
