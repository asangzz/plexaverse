// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_extras_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Studio API token (Settings → Studio API token): null until the user
/// asks to see it (the web's "Show my token"), as the web does.

@ProviderFor(StudioTokenController)
final studioTokenControllerProvider = StudioTokenControllerProvider._();

/// The Studio API token (Settings → Studio API token): null until the user
/// asks to see it (the web's "Show my token"), as the web does.
final class StudioTokenControllerProvider
    extends $AsyncNotifierProvider<StudioTokenController, String?> {
  /// The Studio API token (Settings → Studio API token): null until the user
  /// asks to see it (the web's "Show my token"), as the web does.
  StudioTokenControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'studioTokenControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$studioTokenControllerHash();

  @$internal
  @override
  StudioTokenController create() => StudioTokenController();
}

String _$studioTokenControllerHash() =>
    r'be9e190a2983a8d062e3f6134a4c9637be9df96c';

/// The Studio API token (Settings → Studio API token): null until the user
/// asks to see it (the web's "Show my token"), as the web does.

abstract class _$StudioTokenController extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// What the AI holds of the user's voice (Profile & voice → Your voice).

@ProviderFor(voiceSummary)
final voiceSummaryProvider = VoiceSummaryProvider._();

/// What the AI holds of the user's voice (Profile & voice → Your voice).

final class VoiceSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<VoiceSummary>,
          VoiceSummary,
          FutureOr<VoiceSummary>
        >
    with $FutureModifier<VoiceSummary>, $FutureProvider<VoiceSummary> {
  /// What the AI holds of the user's voice (Profile & voice → Your voice).
  VoiceSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceSummaryHash();

  @$internal
  @override
  $FutureProviderElement<VoiceSummary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VoiceSummary> create(Ref ref) {
    return voiceSummary(ref);
  }
}

String _$voiceSummaryHash() => r'937489c4e4608b79b029281c43b1cd2d0f10005e';

/// The buyer's GSTIN on record (GST details), null with none.

@ProviderFor(buyerGstin)
final buyerGstinProvider = BuyerGstinProvider._();

/// The buyer's GSTIN on record (GST details), null with none.

final class BuyerGstinProvider
    extends
        $FunctionalProvider<
          AsyncValue<BuyerGstin?>,
          BuyerGstin?,
          FutureOr<BuyerGstin?>
        >
    with $FutureModifier<BuyerGstin?>, $FutureProvider<BuyerGstin?> {
  /// The buyer's GSTIN on record (GST details), null with none.
  BuyerGstinProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'buyerGstinProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$buyerGstinHash();

  @$internal
  @override
  $FutureProviderElement<BuyerGstin?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BuyerGstin?> create(Ref ref) {
    return buyerGstin(ref);
  }
}

String _$buyerGstinHash() => r'1fb3ea3c87a1e84af2475b39e88e03b0411dc413';

/// The plan facts the invoices' empty state reads.

@ProviderFor(planFacts)
final planFactsProvider = PlanFactsProvider._();

/// The plan facts the invoices' empty state reads.

final class PlanFactsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlanFacts>,
          PlanFacts,
          FutureOr<PlanFacts>
        >
    with $FutureModifier<PlanFacts>, $FutureProvider<PlanFacts> {
  /// The plan facts the invoices' empty state reads.
  PlanFactsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planFactsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planFactsHash();

  @$internal
  @override
  $FutureProviderElement<PlanFacts> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<PlanFacts> create(Ref ref) {
    return planFacts(ref);
  }
}

String _$planFactsHash() => r'766d3849815e1b56c9cb20677ca05f165ad01852';

/// The concerns the user raised, newest first, and the days we have to
/// respond (Your data & consent → Raise a concern).

@ProviderFor(pastConcerns)
final pastConcernsProvider = PastConcernsProvider._();

/// The concerns the user raised, newest first, and the days we have to
/// respond (Your data & consent → Raise a concern).

final class PastConcernsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ConcernsRead>,
          ConcernsRead,
          FutureOr<ConcernsRead>
        >
    with $FutureModifier<ConcernsRead>, $FutureProvider<ConcernsRead> {
  /// The concerns the user raised, newest first, and the days we have to
  /// respond (Your data & consent → Raise a concern).
  PastConcernsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pastConcernsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pastConcernsHash();

  @$internal
  @override
  $FutureProviderElement<ConcernsRead> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ConcernsRead> create(Ref ref) {
    return pastConcerns(ref);
  }
}

String _$pastConcernsHash() => r'146544f5b7f7d807e3cc791c6dead2c4e9623c8c';

/// Every write of the account extras, and which are open.

@ProviderFor(AccountExtrasWrite)
final accountExtrasWriteProvider = AccountExtrasWriteProvider._();

/// Every write of the account extras, and which are open.
final class AccountExtrasWriteProvider
    extends $NotifierProvider<AccountExtrasWrite, Set<String>> {
  /// Every write of the account extras, and which are open.
  AccountExtrasWriteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountExtrasWriteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountExtrasWriteHash();

  @$internal
  @override
  AccountExtrasWrite create() => AccountExtrasWrite();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$accountExtrasWriteHash() =>
    r'ded65b29183504a46319c0e6ce1a31b838f00694';

/// Every write of the account extras, and which are open.

abstract class _$AccountExtrasWrite extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The nominee on file, for the privacy screen outside India: the row stays
/// only when one is already named. Null for none and for a failed read.

@ProviderFor(nomineeOnFile)
final nomineeOnFileProvider = NomineeOnFileProvider._();

/// The nominee on file, for the privacy screen outside India: the row stays
/// only when one is already named. Null for none and for a failed read.

final class NomineeOnFileProvider
    extends
        $FunctionalProvider<AsyncValue<Nominee?>, Nominee?, FutureOr<Nominee?>>
    with $FutureModifier<Nominee?>, $FutureProvider<Nominee?> {
  /// The nominee on file, for the privacy screen outside India: the row stays
  /// only when one is already named. Null for none and for a failed read.
  NomineeOnFileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nomineeOnFileProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nomineeOnFileHash();

  @$internal
  @override
  $FutureProviderElement<Nominee?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Nominee?> create(Ref ref) {
    return nomineeOnFile(ref);
  }
}

String _$nomineeOnFileHash() => r'84c559f87f7a43b1f342b9480e3a86e28795a96c';
