// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_level_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /contest/tasks/<kind>` — where a paid habit level stands.

@ProviderFor(habitLevel)
final habitLevelProvider = HabitLevelFamily._();

/// `GET /contest/tasks/<kind>` — where a paid habit level stands.

final class HabitLevelProvider
    extends
        $FunctionalProvider<
          AsyncValue<HabitLevelView>,
          HabitLevelView,
          FutureOr<HabitLevelView>
        >
    with $FutureModifier<HabitLevelView>, $FutureProvider<HabitLevelView> {
  /// `GET /contest/tasks/<kind>` — where a paid habit level stands.
  HabitLevelProvider._({
    required HabitLevelFamily super.from,
    required HabitKind super.argument,
  }) : super(
         retry: null,
         name: r'habitLevelProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$habitLevelHash();

  @override
  String toString() {
    return r'habitLevelProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<HabitLevelView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HabitLevelView> create(Ref ref) {
    final argument = this.argument as HabitKind;
    return habitLevel(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HabitLevelProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$habitLevelHash() => r'c8921a0156f972191d7e6ee3cf66d62f3c327a44';

/// `GET /contest/tasks/<kind>` — where a paid habit level stands.

final class HabitLevelFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<HabitLevelView>, HabitKind> {
  HabitLevelFamily._()
    : super(
        retry: null,
        name: r'habitLevelProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /contest/tasks/<kind>` — where a paid habit level stands.

  HabitLevelProvider call(HabitKind kind) =>
      HabitLevelProvider._(argument: kind, from: this);

  @override
  String toString() => r'habitLevelProvider';
}

/// Plexa's Sunday check-in: four questions, each answer filed in the
/// Substance Bank (`POST /substance`, source `weekly_chat`); once the week
/// has the stories it asks for, the level is settled.

@ProviderFor(StoriesCheckin)
final storiesCheckinProvider = StoriesCheckinProvider._();

/// Plexa's Sunday check-in: four questions, each answer filed in the
/// Substance Bank (`POST /substance`, source `weekly_chat`); once the week
/// has the stories it asks for, the level is settled.
final class StoriesCheckinProvider
    extends $NotifierProvider<StoriesCheckin, StoriesCheckinState> {
  /// Plexa's Sunday check-in: four questions, each answer filed in the
  /// Substance Bank (`POST /substance`, source `weekly_chat`); once the week
  /// has the stories it asks for, the level is settled.
  StoriesCheckinProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storiesCheckinProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storiesCheckinHash();

  @$internal
  @override
  StoriesCheckin create() => StoriesCheckin();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoriesCheckinState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoriesCheckinState>(value),
    );
  }
}

String _$storiesCheckinHash() => r'a7739d20b13e8bfae0c24dba5ee48c218295ecdd';

/// Plexa's Sunday check-in: four questions, each answer filed in the
/// Substance Bank (`POST /substance`, source `weekly_chat`); once the week
/// has the stories it asks for, the level is settled.

abstract class _$StoriesCheckin extends $Notifier<StoriesCheckinState> {
  StoriesCheckinState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<StoriesCheckinState, StoriesCheckinState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StoriesCheckinState, StoriesCheckinState>,
              StoriesCheckinState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(StealActions)
final stealActionsProvider = StealActionsProvider._();

final class StealActionsProvider
    extends $NotifierProvider<StealActions, StealState> {
  StealActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stealActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stealActionsHash();

  @$internal
  @override
  StealActions create() => StealActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StealState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StealState>(value),
    );
  }
}

String _$stealActionsHash() => r'eecedac7114f5828bfaa3a16881029ccba9f8d33';

abstract class _$StealActions extends $Notifier<StealState> {
  StealState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<StealState, StealState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StealState, StealState>,
              StealState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// `GET /reach/import` — the last import and the best recent post.

@ProviderFor(reachImportStatus)
final reachImportStatusProvider = ReachImportStatusProvider._();

/// `GET /reach/import` — the last import and the best recent post.

final class ReachImportStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReachImportStatus>,
          ReachImportStatus,
          FutureOr<ReachImportStatus>
        >
    with
        $FutureModifier<ReachImportStatus>,
        $FutureProvider<ReachImportStatus> {
  /// `GET /reach/import` — the last import and the best recent post.
  ReachImportStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reachImportStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reachImportStatusHash();

  @$internal
  @override
  $FutureProviderElement<ReachImportStatus> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ReachImportStatus> create(Ref ref) {
    return reachImportStatus(ref);
  }
}

String _$reachImportStatusHash() => r'f1b711b01e3d6363b96e406b171745e3648351c1';

/// The learner's published posts, for "Which post is it?" under a
/// screenshot — the first page, up to 30.

@ProviderFor(importablePosts)
final importablePostsProvider = ImportablePostsProvider._();

/// The learner's published posts, for "Which post is it?" under a
/// screenshot — the first page, up to 30.

final class ImportablePostsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LibraryPost>>,
          List<LibraryPost>,
          FutureOr<List<LibraryPost>>
        >
    with
        $FutureModifier<List<LibraryPost>>,
        $FutureProvider<List<LibraryPost>> {
  /// The learner's published posts, for "Which post is it?" under a
  /// screenshot — the first page, up to 30.
  ImportablePostsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'importablePostsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$importablePostsHash();

  @$internal
  @override
  $FutureProviderElement<List<LibraryPost>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LibraryPost>> create(Ref ref) {
    return importablePosts(ref);
  }
}

String _$importablePostsHash() => r'bce884b0eb498718104611798eea28f4acbf7091';

@ProviderFor(NumbersImportActions)
final numbersImportActionsProvider = NumbersImportActionsProvider._();

final class NumbersImportActionsProvider
    extends $NotifierProvider<NumbersImportActions, NumbersImportState> {
  NumbersImportActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'numbersImportActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$numbersImportActionsHash();

  @$internal
  @override
  NumbersImportActions create() => NumbersImportActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NumbersImportState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NumbersImportState>(value),
    );
  }
}

String _$numbersImportActionsHash() =>
    r'31b07591b0d12d45b8f9dfd7252a7ddde96beaa1';

abstract class _$NumbersImportActions extends $Notifier<NumbersImportState> {
  NumbersImportState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<NumbersImportState, NumbersImportState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<NumbersImportState, NumbersImportState>,
              NumbersImportState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(firstComment)
final firstCommentProvider = FirstCommentFamily._();

final class FirstCommentProvider
    extends
        $FunctionalProvider<
          AsyncValue<FirstCommentView>,
          FirstCommentView,
          FutureOr<FirstCommentView>
        >
    with $FutureModifier<FirstCommentView>, $FutureProvider<FirstCommentView> {
  FirstCommentProvider._({
    required FirstCommentFamily super.from,
    required FirstCommentTarget super.argument,
  }) : super(
         retry: null,
         name: r'firstCommentProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$firstCommentHash();

  @override
  String toString() {
    return r'firstCommentProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FirstCommentView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FirstCommentView> create(Ref ref) {
    final argument = this.argument as FirstCommentTarget;
    return firstComment(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FirstCommentProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$firstCommentHash() => r'829f793841053f82a55b2d4d40fb0af329b9b89e';

final class FirstCommentFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<FirstCommentView>,
          FirstCommentTarget
        > {
  FirstCommentFamily._()
    : super(
        retry: null,
        name: r'firstCommentProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FirstCommentProvider call(FirstCommentTarget target) =>
      FirstCommentProvider._(argument: target, from: this);

  @override
  String toString() => r'firstCommentProvider';
}

@ProviderFor(FirstCommentActions)
final firstCommentActionsProvider = FirstCommentActionsFamily._();

final class FirstCommentActionsProvider
    extends $NotifierProvider<FirstCommentActions, FirstCommentActionsState> {
  FirstCommentActionsProvider._({
    required FirstCommentActionsFamily super.from,
    required FirstCommentTarget super.argument,
  }) : super(
         retry: null,
         name: r'firstCommentActionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$firstCommentActionsHash();

  @override
  String toString() {
    return r'firstCommentActionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  FirstCommentActions create() => FirstCommentActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FirstCommentActionsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FirstCommentActionsState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FirstCommentActionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$firstCommentActionsHash() =>
    r'6a503f03e2a773f72c4d50b6e43755e337bac055';

final class FirstCommentActionsFamily extends $Family
    with
        $ClassFamilyOverride<
          FirstCommentActions,
          FirstCommentActionsState,
          FirstCommentActionsState,
          FirstCommentActionsState,
          FirstCommentTarget
        > {
  FirstCommentActionsFamily._()
    : super(
        retry: null,
        name: r'firstCommentActionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FirstCommentActionsProvider call(FirstCommentTarget target) =>
      FirstCommentActionsProvider._(argument: target, from: this);

  @override
  String toString() => r'firstCommentActionsProvider';
}

abstract class _$FirstCommentActions
    extends $Notifier<FirstCommentActionsState> {
  late final _$args = ref.$arg as FirstCommentTarget;
  FirstCommentTarget get target => _$args;

  FirstCommentActionsState build(FirstCommentTarget target);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<FirstCommentActionsState, FirstCommentActionsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FirstCommentActionsState, FirstCommentActionsState>,
              FirstCommentActionsState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// `GET /contest/appeals` — the learner's removed claims.

@ProviderFor(contestAppeals)
final contestAppealsProvider = ContestAppealsProvider._();

/// `GET /contest/appeals` — the learner's removed claims.

final class ContestAppealsProvider
    extends
        $FunctionalProvider<
          AsyncValue<MyRevokedClaims>,
          MyRevokedClaims,
          FutureOr<MyRevokedClaims>
        >
    with $FutureModifier<MyRevokedClaims>, $FutureProvider<MyRevokedClaims> {
  /// `GET /contest/appeals` — the learner's removed claims.
  ContestAppealsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contestAppealsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contestAppealsHash();

  @$internal
  @override
  $FutureProviderElement<MyRevokedClaims> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MyRevokedClaims> create(Ref ref) {
    return contestAppeals(ref);
  }
}

String _$contestAppealsHash() => r'87f65c80f309287fb1c9f9ab5a417bd643383eda';

@ProviderFor(AppealActions)
final appealActionsProvider = AppealActionsProvider._();

final class AppealActionsProvider
    extends $NotifierProvider<AppealActions, AppealSend> {
  AppealActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appealActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appealActionsHash();

  @$internal
  @override
  AppealActions create() => AppealActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppealSend value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppealSend>(value),
    );
  }
}

String _$appealActionsHash() => r'6650ccddb22a8a4090ad20316b0463dac651bf5b';

abstract class _$AppealActions extends $Notifier<AppealSend> {
  AppealSend build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AppealSend, AppealSend>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppealSend, AppealSend>,
              AppealSend,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
