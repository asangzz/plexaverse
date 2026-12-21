// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discover_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /discover/membership` — shown or not, 18+, settings, hidden members.

@ProviderFor(DiscoverMembershipController)
final discoverMembershipControllerProvider =
    DiscoverMembershipControllerProvider._();

/// `GET /discover/membership` — shown or not, 18+, settings, hidden members.
final class DiscoverMembershipControllerProvider
    extends
        $AsyncNotifierProvider<
          DiscoverMembershipController,
          DiscoverMembership
        > {
  /// `GET /discover/membership` — shown or not, 18+, settings, hidden members.
  DiscoverMembershipControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverMembershipControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverMembershipControllerHash();

  @$internal
  @override
  DiscoverMembershipController create() => DiscoverMembershipController();
}

String _$discoverMembershipControllerHash() =>
    r'5eb3c328b99a70416cfceddaf15f0b58a5068824';

/// `GET /discover/membership` — shown or not, 18+, settings, hidden members.

abstract class _$DiscoverMembershipController
    extends $AsyncNotifier<DiscoverMembership> {
  FutureOr<DiscoverMembership> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DiscoverMembership>, DiscoverMembership>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DiscoverMembership>, DiscoverMembership>,
              AsyncValue<DiscoverMembership>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// `GET /discover/feed` page by page ("Show older posts").

@ProviderFor(DiscoverFeedController)
final discoverFeedControllerProvider = DiscoverFeedControllerProvider._();

/// `GET /discover/feed` page by page ("Show older posts").
final class DiscoverFeedControllerProvider
    extends $AsyncNotifierProvider<DiscoverFeedController, DiscoverFeedState> {
  /// `GET /discover/feed` page by page ("Show older posts").
  DiscoverFeedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverFeedControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverFeedControllerHash();

  @$internal
  @override
  DiscoverFeedController create() => DiscoverFeedController();
}

String _$discoverFeedControllerHash() =>
    r'ade5f0d33eda9bf27fda8d168971d964a1f8030f';

/// `GET /discover/feed` page by page ("Show older posts").

abstract class _$DiscoverFeedController
    extends $AsyncNotifier<DiscoverFeedState> {
  FutureOr<DiscoverFeedState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DiscoverFeedState>, DiscoverFeedState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DiscoverFeedState>, DiscoverFeedState>,
              AsyncValue<DiscoverFeedState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// `GET /discover/people`.

@ProviderFor(discoverPeople)
final discoverPeopleProvider = DiscoverPeopleProvider._();

/// `GET /discover/people`.

final class DiscoverPeopleProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DiscoverPerson>>,
          List<DiscoverPerson>,
          FutureOr<List<DiscoverPerson>>
        >
    with
        $FutureModifier<List<DiscoverPerson>>,
        $FutureProvider<List<DiscoverPerson>> {
  /// `GET /discover/people`.
  DiscoverPeopleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverPeopleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverPeopleHash();

  @$internal
  @override
  $FutureProviderElement<List<DiscoverPerson>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DiscoverPerson>> create(Ref ref) {
    return discoverPeople(ref);
  }
}

String _$discoverPeopleHash() => r'7b83223427d7d7f18879007223325575949f58af';

/// `GET /discover/member/<key>`.

@ProviderFor(discoverMember)
final discoverMemberProvider = DiscoverMemberFamily._();

/// `GET /discover/member/<key>`.

final class DiscoverMemberProvider
    extends
        $FunctionalProvider<
          AsyncValue<DiscoverMemberPage>,
          DiscoverMemberPage,
          FutureOr<DiscoverMemberPage>
        >
    with
        $FutureModifier<DiscoverMemberPage>,
        $FutureProvider<DiscoverMemberPage> {
  /// `GET /discover/member/<key>`.
  DiscoverMemberProvider._({
    required DiscoverMemberFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'discoverMemberProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$discoverMemberHash();

  @override
  String toString() {
    return r'discoverMemberProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<DiscoverMemberPage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DiscoverMemberPage> create(Ref ref) {
    final argument = this.argument as String;
    return discoverMember(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DiscoverMemberProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$discoverMemberHash() => r'0c7a29f436a7d7b74c98975d6d8a53e29dd9cae9';

/// `GET /discover/member/<key>`.

final class DiscoverMemberFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DiscoverMemberPage>, String> {
  DiscoverMemberFamily._()
    : super(
        retry: null,
        name: r'discoverMemberProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /discover/member/<key>`.

  DiscoverMemberProvider call(String key) =>
      DiscoverMemberProvider._(argument: key, from: this);

  @override
  String toString() => r'discoverMemberProvider';
}

/// `GET /discover/activity`.

@ProviderFor(discoverActivity)
final discoverActivityProvider = DiscoverActivityProvider._();

/// `GET /discover/activity`.

final class DiscoverActivityProvider
    extends
        $FunctionalProvider<
          AsyncValue<DiscoverActivity>,
          DiscoverActivity,
          FutureOr<DiscoverActivity>
        >
    with $FutureModifier<DiscoverActivity>, $FutureProvider<DiscoverActivity> {
  /// `GET /discover/activity`.
  DiscoverActivityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverActivityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverActivityHash();

  @$internal
  @override
  $FutureProviderElement<DiscoverActivity> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DiscoverActivity> create(Ref ref) {
    return discoverActivity(ref);
  }
}

String _$discoverActivityHash() => r'17cafbad7115d056e27539adb9ecfcff84020dc6';

/// Opening Activity reads its notices: each unread one is marked read on the
/// server (the notifications route, as the drawer does), then Activity is
/// read again so the tab's count clears. Idempotent; a failure leaves the
/// count for the next visit and never surfaces. Kept alive: it is only ever
/// `read`, and an auto-disposed notifier would be gone (`ref.mounted` false)
/// by the time its marks land, so the count would never clear. The bell's
/// cache is re-synced too, so its badge drops with the tab's.

@ProviderFor(DiscoverActivitySeen)
final discoverActivitySeenProvider = DiscoverActivitySeenProvider._();

/// Opening Activity reads its notices: each unread one is marked read on the
/// server (the notifications route, as the drawer does), then Activity is
/// read again so the tab's count clears. Idempotent; a failure leaves the
/// count for the next visit and never surfaces. Kept alive: it is only ever
/// `read`, and an auto-disposed notifier would be gone (`ref.mounted` false)
/// by the time its marks land, so the count would never clear. The bell's
/// cache is re-synced too, so its badge drops with the tab's.
final class DiscoverActivitySeenProvider
    extends $NotifierProvider<DiscoverActivitySeen, void> {
  /// Opening Activity reads its notices: each unread one is marked read on the
  /// server (the notifications route, as the drawer does), then Activity is
  /// read again so the tab's count clears. Idempotent; a failure leaves the
  /// count for the next visit and never surfaces. Kept alive: it is only ever
  /// `read`, and an auto-disposed notifier would be gone (`ref.mounted` false)
  /// by the time its marks land, so the count would never clear. The bell's
  /// cache is re-synced too, so its badge drops with the tab's.
  DiscoverActivitySeenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverActivitySeenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverActivitySeenHash();

  @$internal
  @override
  DiscoverActivitySeen create() => DiscoverActivitySeen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$discoverActivitySeenHash() =>
    r'4b3ebcfb83615304fdee810074cd5ae5869ced04';

/// Opening Activity reads its notices: each unread one is marked read on the
/// server (the notifications route, as the drawer does), then Activity is
/// read again so the tab's count clears. Idempotent; a failure leaves the
/// count for the next visit and never surfaces. Kept alive: it is only ever
/// `read`, and an auto-disposed notifier would be gone (`ref.mounted` false)
/// by the time its marks land, so the count would never clear. The bell's
/// cache is re-synced too, so its badge drops with the tab's.

abstract class _$DiscoverActivitySeen extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Join, comment-only (18+), settings and leave. Each success settles the
/// membership from the server's answer and re-reads what it moves.

@ProviderFor(DiscoverMembershipActions)
final discoverMembershipActionsProvider = DiscoverMembershipActionsProvider._();

/// Join, comment-only (18+), settings and leave. Each success settles the
/// membership from the server's answer and re-reads what it moves.
final class DiscoverMembershipActionsProvider
    extends $NotifierProvider<DiscoverMembershipActions, DiscoverSave> {
  /// Join, comment-only (18+), settings and leave. Each success settles the
  /// membership from the server's answer and re-reads what it moves.
  DiscoverMembershipActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverMembershipActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverMembershipActionsHash();

  @$internal
  @override
  DiscoverMembershipActions create() => DiscoverMembershipActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiscoverSave value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiscoverSave>(value),
    );
  }
}

String _$discoverMembershipActionsHash() =>
    r'19551bf98f82c6dbb3c530659cc22c96da4d445f';

/// Join, comment-only (18+), settings and leave. Each success settles the
/// membership from the server's answer and re-reads what it moves.

abstract class _$DiscoverMembershipActions extends $Notifier<DiscoverSave> {
  DiscoverSave build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<DiscoverSave, DiscoverSave>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DiscoverSave, DiscoverSave>,
              DiscoverSave,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(DiscoverSocialActions)
final discoverSocialActionsProvider = DiscoverSocialActionsProvider._();

final class DiscoverSocialActionsProvider
    extends $NotifierProvider<DiscoverSocialActions, DiscoverPending> {
  DiscoverSocialActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverSocialActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverSocialActionsHash();

  @$internal
  @override
  DiscoverSocialActions create() => DiscoverSocialActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiscoverPending value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiscoverPending>(value),
    );
  }
}

String _$discoverSocialActionsHash() =>
    r'c5548cab46594bf2425ea180cd0d0c49d1df72de';

abstract class _$DiscoverSocialActions extends $Notifier<DiscoverPending> {
  DiscoverPending build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<DiscoverPending, DiscoverPending>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DiscoverPending, DiscoverPending>,
              DiscoverPending,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One post's comment sheet: draft → copy & open → "I've posted it".
/// We post nothing: the member posts on LinkedIn themselves.

@ProviderFor(DiscoverCommentController)
final discoverCommentControllerProvider = DiscoverCommentControllerFamily._();

/// One post's comment sheet: draft → copy & open → "I've posted it".
/// We post nothing: the member posts on LinkedIn themselves.
final class DiscoverCommentControllerProvider
    extends $NotifierProvider<DiscoverCommentController, DiscoverCommentState> {
  /// One post's comment sheet: draft → copy & open → "I've posted it".
  /// We post nothing: the member posts on LinkedIn themselves.
  DiscoverCommentControllerProvider._({
    required DiscoverCommentControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'discoverCommentControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$discoverCommentControllerHash();

  @override
  String toString() {
    return r'discoverCommentControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DiscoverCommentController create() => DiscoverCommentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiscoverCommentState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiscoverCommentState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DiscoverCommentControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$discoverCommentControllerHash() =>
    r'5f8a1ceb4bdc534fc4b77b4330f069842d010dc7';

/// One post's comment sheet: draft → copy & open → "I've posted it".
/// We post nothing: the member posts on LinkedIn themselves.

final class DiscoverCommentControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          DiscoverCommentController,
          DiscoverCommentState,
          DiscoverCommentState,
          DiscoverCommentState,
          String
        > {
  DiscoverCommentControllerFamily._()
    : super(
        retry: null,
        name: r'discoverCommentControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One post's comment sheet: draft → copy & open → "I've posted it".
  /// We post nothing: the member posts on LinkedIn themselves.

  DiscoverCommentControllerProvider call(String postId) =>
      DiscoverCommentControllerProvider._(argument: postId, from: this);

  @override
  String toString() => r'discoverCommentControllerProvider';
}

/// One post's comment sheet: draft → copy & open → "I've posted it".
/// We post nothing: the member posts on LinkedIn themselves.

abstract class _$DiscoverCommentController
    extends $Notifier<DiscoverCommentState> {
  late final _$args = ref.$arg as String;
  String get postId => _$args;

  DiscoverCommentState build(String postId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<DiscoverCommentState, DiscoverCommentState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DiscoverCommentState, DiscoverCommentState>,
              DiscoverCommentState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
