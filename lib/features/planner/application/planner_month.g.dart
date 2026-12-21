// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planner_month.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(plannerMonth)
final plannerMonthProvider = PlannerMonthFamily._();

final class PlannerMonthProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlannerMonthRead>,
          PlannerMonthRead,
          FutureOr<PlannerMonthRead>
        >
    with $FutureModifier<PlannerMonthRead>, $FutureProvider<PlannerMonthRead> {
  PlannerMonthProvider._({
    required PlannerMonthFamily super.from,
    required PlannerMonth super.argument,
  }) : super(
         retry: null,
         name: r'plannerMonthProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$plannerMonthHash();

  @override
  String toString() {
    return r'plannerMonthProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PlannerMonthRead> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PlannerMonthRead> create(Ref ref) {
    final argument = this.argument as PlannerMonth;
    return plannerMonth(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlannerMonthProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$plannerMonthHash() => r'922ce20b7957e62a76caf8ef4bf277d71679beec';

final class PlannerMonthFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PlannerMonthRead>, PlannerMonth> {
  PlannerMonthFamily._()
    : super(
        retry: null,
        name: r'plannerMonthProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PlannerMonthProvider call(PlannerMonth month) =>
      PlannerMonthProvider._(argument: month, from: this);

  @override
  String toString() => r'plannerMonthProvider';
}

/// A week's article body: the mobile article read carries none, and the
/// newsletter card counts its words and copies it.

@ProviderFor(plannerArticleBody)
final plannerArticleBodyProvider = PlannerArticleBodyFamily._();

/// A week's article body: the mobile article read carries none, and the
/// newsletter card counts its words and copies it.

final class PlannerArticleBodyProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// A week's article body: the mobile article read carries none, and the
  /// newsletter card counts its words and copies it.
  PlannerArticleBodyProvider._({
    required PlannerArticleBodyFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: null,
         name: r'plannerArticleBodyProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$plannerArticleBodyHash();

  @override
  String toString() {
    return r'plannerArticleBodyProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    final argument = this.argument as (int, int);
    return plannerArticleBody(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PlannerArticleBodyProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$plannerArticleBodyHash() =>
    r'c5d0610c3d89cd52a98ea011b2189284a5275127';

/// A week's article body: the mobile article read carries none, and the
/// newsletter card counts its words and copies it.

final class PlannerArticleBodyFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String>, (int, int)> {
  PlannerArticleBodyFamily._()
    : super(
        retry: null,
        name: r'plannerArticleBodyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// A week's article body: the mobile article read carries none, and the
  /// newsletter card counts its words and copies it.

  PlannerArticleBodyProvider call(int week, int season) =>
      PlannerArticleBodyProvider._(argument: (week, season), from: this);

  @override
  String toString() => r'plannerArticleBodyProvider';
}

@ProviderFor(plannerMonthActions)
final plannerMonthActionsProvider = PlannerMonthActionsProvider._();

final class PlannerMonthActionsProvider
    extends
        $FunctionalProvider<
          PlannerMonthActions,
          PlannerMonthActions,
          PlannerMonthActions
        >
    with $Provider<PlannerMonthActions> {
  PlannerMonthActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerMonthActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerMonthActionsHash();

  @$internal
  @override
  $ProviderElement<PlannerMonthActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlannerMonthActions create(Ref ref) {
    return plannerMonthActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlannerMonthActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlannerMonthActions>(value),
    );
  }
}

String _$plannerMonthActionsHash() =>
    r'f32883268204b51deb99e64fd4118b8c9b9ed889';
