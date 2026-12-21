// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'studio_export_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The design, drawn at its own width, handed to the share sheet as a PNG —
/// where it is saved to Photos or sent. The web's Export → PNG.

@ProviderFor(StudioPngExportController)
final studioPngExportControllerProvider = StudioPngExportControllerFamily._();

/// The design, drawn at its own width, handed to the share sheet as a PNG —
/// where it is saved to Photos or sent. The web's Export → PNG.
final class StudioPngExportControllerProvider
    extends $NotifierProvider<StudioPngExportController, StudioPngExport> {
  /// The design, drawn at its own width, handed to the share sheet as a PNG —
  /// where it is saved to Photos or sent. The web's Export → PNG.
  StudioPngExportControllerProvider._({
    required StudioPngExportControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'studioPngExportControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$studioPngExportControllerHash();

  @override
  String toString() {
    return r'studioPngExportControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  StudioPngExportController create() => StudioPngExportController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StudioPngExport value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StudioPngExport>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StudioPngExportControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$studioPngExportControllerHash() =>
    r'3c092ee411d3513c9a90d3783404e65cd0764f40';

/// The design, drawn at its own width, handed to the share sheet as a PNG —
/// where it is saved to Photos or sent. The web's Export → PNG.

final class StudioPngExportControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          StudioPngExportController,
          StudioPngExport,
          StudioPngExport,
          StudioPngExport,
          String
        > {
  StudioPngExportControllerFamily._()
    : super(
        retry: null,
        name: r'studioPngExportControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The design, drawn at its own width, handed to the share sheet as a PNG —
  /// where it is saved to Photos or sent. The web's Export → PNG.

  StudioPngExportControllerProvider call(String designId) =>
      StudioPngExportControllerProvider._(argument: designId, from: this);

  @override
  String toString() => r'studioPngExportControllerProvider';
}

/// The design, drawn at its own width, handed to the share sheet as a PNG —
/// where it is saved to Photos or sent. The web's Export → PNG.

abstract class _$StudioPngExportController extends $Notifier<StudioPngExport> {
  late final _$args = ref.$arg as String;
  String get designId => _$args;

  StudioPngExport build(String designId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<StudioPngExport, StudioPngExport>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StudioPngExport, StudioPngExport>,
              StudioPngExport,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
