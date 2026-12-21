// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post_library_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which tab is selected. UI state, so it lives in its own tiny notifier and
/// [PostLibrary] watches it — selecting a tab re-runs the server-side filter
/// rather than filtering a list the client already has.

@ProviderFor(PostFilter)
final postFilterProvider = PostFilterProvider._();

/// Which tab is selected. UI state, so it lives in its own tiny notifier and
/// [PostLibrary] watches it — selecting a tab re-runs the server-side filter
/// rather than filtering a list the client already has.
final class PostFilterProvider
    extends $NotifierProvider<PostFilter, PostLibraryFilter> {
  /// Which tab is selected. UI state, so it lives in its own tiny notifier and
  /// [PostLibrary] watches it — selecting a tab re-runs the server-side filter
  /// rather than filtering a list the client already has.
  PostFilterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'postFilterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$postFilterHash();

  @$internal
  @override
  PostFilter create() => PostFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PostLibraryFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PostLibraryFilter>(value),
    );
  }
}

String _$postFilterHash() => r'9163d5eb5658e0d403280e6292b7d3db1985ae47';

/// Which tab is selected. UI state, so it lives in its own tiny notifier and
/// [PostLibrary] watches it — selecting a tab re-runs the server-side filter
/// rather than filtering a list the client already has.

abstract class _$PostFilter extends $Notifier<PostLibraryFilter> {
  PostLibraryFilter build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<PostLibraryFilter, PostLibraryFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PostLibraryFilter, PostLibraryFilter>,
              PostLibraryFilter,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The post library — the web's `/posts`.
///
/// Reads are paginated futures off the mobile API, NOT the Drift stream the
/// rest of this feature uses. The library is the server's list: it has to show
/// posts this device never created (the auto-post chain writes most of them),
/// and a local mirror would show a user an empty library on a fresh install.

@ProviderFor(PostLibrary)
final postLibraryProvider = PostLibraryProvider._();

/// The post library — the web's `/posts`.
///
/// Reads are paginated futures off the mobile API, NOT the Drift stream the
/// rest of this feature uses. The library is the server's list: it has to show
/// posts this device never created (the auto-post chain writes most of them),
/// and a local mirror would show a user an empty library on a fresh install.
final class PostLibraryProvider
    extends $AsyncNotifierProvider<PostLibrary, PostLibraryState> {
  /// The post library — the web's `/posts`.
  ///
  /// Reads are paginated futures off the mobile API, NOT the Drift stream the
  /// rest of this feature uses. The library is the server's list: it has to show
  /// posts this device never created (the auto-post chain writes most of them),
  /// and a local mirror would show a user an empty library on a fresh install.
  PostLibraryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'postLibraryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$postLibraryHash();

  @$internal
  @override
  PostLibrary create() => PostLibrary();
}

String _$postLibraryHash() => r'2f4c6d6ee44ad1511f5c545b71991825a20bc68d';

/// The post library — the web's `/posts`.
///
/// Reads are paginated futures off the mobile API, NOT the Drift stream the
/// rest of this feature uses. The library is the server's list: it has to show
/// posts this device never created (the auto-post chain writes most of them),
/// and a local mirror would show a user an empty library on a fresh install.

abstract class _$PostLibrary extends $AsyncNotifier<PostLibraryState> {
  FutureOr<PostLibraryState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PostLibraryState>, PostLibraryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PostLibraryState>, PostLibraryState>,
              AsyncValue<PostLibraryState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One post — the web's `/posts/[id]`.
///
/// Keyed by the SERVER id. There is no variant that takes the local Drift row
/// id, deliberately: the detail screen's publish button is exactly where the
/// wrong id used to produce a silent 404.

@ProviderFor(PostDetail)
final postDetailProvider = PostDetailFamily._();

/// One post — the web's `/posts/[id]`.
///
/// Keyed by the SERVER id. There is no variant that takes the local Drift row
/// id, deliberately: the detail screen's publish button is exactly where the
/// wrong id used to produce a silent 404.
final class PostDetailProvider
    extends $AsyncNotifierProvider<PostDetail, LibraryPost> {
  /// One post — the web's `/posts/[id]`.
  ///
  /// Keyed by the SERVER id. There is no variant that takes the local Drift row
  /// id, deliberately: the detail screen's publish button is exactly where the
  /// wrong id used to produce a silent 404.
  PostDetailProvider._({
    required PostDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'postDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$postDetailHash();

  @override
  String toString() {
    return r'postDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PostDetail create() => PostDetail();

  @override
  bool operator ==(Object other) {
    return other is PostDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$postDetailHash() => r'8b606e78334d4b86c468d4e6360a84395ad7b898';

/// One post — the web's `/posts/[id]`.
///
/// Keyed by the SERVER id. There is no variant that takes the local Drift row
/// id, deliberately: the detail screen's publish button is exactly where the
/// wrong id used to produce a silent 404.

final class PostDetailFamily extends $Family
    with
        $ClassFamilyOverride<
          PostDetail,
          AsyncValue<LibraryPost>,
          LibraryPost,
          FutureOr<LibraryPost>,
          String
        > {
  PostDetailFamily._()
    : super(
        retry: null,
        name: r'postDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One post — the web's `/posts/[id]`.
  ///
  /// Keyed by the SERVER id. There is no variant that takes the local Drift row
  /// id, deliberately: the detail screen's publish button is exactly where the
  /// wrong id used to produce a silent 404.

  PostDetailProvider call(String postId) =>
      PostDetailProvider._(argument: postId, from: this);

  @override
  String toString() => r'postDetailProvider';
}

/// One post — the web's `/posts/[id]`.
///
/// Keyed by the SERVER id. There is no variant that takes the local Drift row
/// id, deliberately: the detail screen's publish button is exactly where the
/// wrong id used to produce a silent 404.

abstract class _$PostDetail extends $AsyncNotifier<LibraryPost> {
  late final _$args = ref.$arg as String;
  String get postId => _$args;

  FutureOr<LibraryPost> build(String postId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LibraryPost>, LibraryPost>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LibraryPost>, LibraryPost>,
              AsyncValue<LibraryPost>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// Which action a post currently has running — null when none does.
///
/// ## Why this is not `_busy` on the page
///
/// It was, and the state said nothing true once the page went away. Every
/// action here is a write the server performs whether or not anyone is still
/// looking: publish reaches LinkedIn, delete removes the row, schedule
/// re-queues a Cloud Task. A user who taps Publish, backs out and comes
/// straight back in found a page rebuilt with `_busy = false` — a live Publish
/// button over a publish that had not come back yet, which is one post sent to
/// LinkedIn twice.
///
/// Keyed by the same server id as [PostDetail], so the answer to "is this post
/// busy?" is one answer and not one per widget that asks.

@ProviderFor(PostDetailAction)
final postDetailActionProvider = PostDetailActionFamily._();

/// Which action a post currently has running — null when none does.
///
/// ## Why this is not `_busy` on the page
///
/// It was, and the state said nothing true once the page went away. Every
/// action here is a write the server performs whether or not anyone is still
/// looking: publish reaches LinkedIn, delete removes the row, schedule
/// re-queues a Cloud Task. A user who taps Publish, backs out and comes
/// straight back in found a page rebuilt with `_busy = false` — a live Publish
/// button over a publish that had not come back yet, which is one post sent to
/// LinkedIn twice.
///
/// Keyed by the same server id as [PostDetail], so the answer to "is this post
/// busy?" is one answer and not one per widget that asks.
final class PostDetailActionProvider
    extends $NotifierProvider<PostDetailAction, PostDetailOp?> {
  /// Which action a post currently has running — null when none does.
  ///
  /// ## Why this is not `_busy` on the page
  ///
  /// It was, and the state said nothing true once the page went away. Every
  /// action here is a write the server performs whether or not anyone is still
  /// looking: publish reaches LinkedIn, delete removes the row, schedule
  /// re-queues a Cloud Task. A user who taps Publish, backs out and comes
  /// straight back in found a page rebuilt with `_busy = false` — a live Publish
  /// button over a publish that had not come back yet, which is one post sent to
  /// LinkedIn twice.
  ///
  /// Keyed by the same server id as [PostDetail], so the answer to "is this post
  /// busy?" is one answer and not one per widget that asks.
  PostDetailActionProvider._({
    required PostDetailActionFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'postDetailActionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$postDetailActionHash();

  @override
  String toString() {
    return r'postDetailActionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PostDetailAction create() => PostDetailAction();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PostDetailOp? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PostDetailOp?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PostDetailActionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$postDetailActionHash() => r'6305b29a75c910a979570c53fa22a01f4fbb9332';

/// Which action a post currently has running — null when none does.
///
/// ## Why this is not `_busy` on the page
///
/// It was, and the state said nothing true once the page went away. Every
/// action here is a write the server performs whether or not anyone is still
/// looking: publish reaches LinkedIn, delete removes the row, schedule
/// re-queues a Cloud Task. A user who taps Publish, backs out and comes
/// straight back in found a page rebuilt with `_busy = false` — a live Publish
/// button over a publish that had not come back yet, which is one post sent to
/// LinkedIn twice.
///
/// Keyed by the same server id as [PostDetail], so the answer to "is this post
/// busy?" is one answer and not one per widget that asks.

final class PostDetailActionFamily extends $Family
    with
        $ClassFamilyOverride<
          PostDetailAction,
          PostDetailOp?,
          PostDetailOp?,
          PostDetailOp?,
          String
        > {
  PostDetailActionFamily._()
    : super(
        retry: null,
        name: r'postDetailActionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Which action a post currently has running — null when none does.
  ///
  /// ## Why this is not `_busy` on the page
  ///
  /// It was, and the state said nothing true once the page went away. Every
  /// action here is a write the server performs whether or not anyone is still
  /// looking: publish reaches LinkedIn, delete removes the row, schedule
  /// re-queues a Cloud Task. A user who taps Publish, backs out and comes
  /// straight back in found a page rebuilt with `_busy = false` — a live Publish
  /// button over a publish that had not come back yet, which is one post sent to
  /// LinkedIn twice.
  ///
  /// Keyed by the same server id as [PostDetail], so the answer to "is this post
  /// busy?" is one answer and not one per widget that asks.

  PostDetailActionProvider call(String postId) =>
      PostDetailActionProvider._(argument: postId, from: this);

  @override
  String toString() => r'postDetailActionProvider';
}

/// Which action a post currently has running — null when none does.
///
/// ## Why this is not `_busy` on the page
///
/// It was, and the state said nothing true once the page went away. Every
/// action here is a write the server performs whether or not anyone is still
/// looking: publish reaches LinkedIn, delete removes the row, schedule
/// re-queues a Cloud Task. A user who taps Publish, backs out and comes
/// straight back in found a page rebuilt with `_busy = false` — a live Publish
/// button over a publish that had not come back yet, which is one post sent to
/// LinkedIn twice.
///
/// Keyed by the same server id as [PostDetail], so the answer to "is this post
/// busy?" is one answer and not one per widget that asks.

abstract class _$PostDetailAction extends $Notifier<PostDetailOp?> {
  late final _$args = ref.$arg as String;
  String get postId => _$args;

  PostDetailOp? build(String postId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<PostDetailOp?, PostDetailOp?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PostDetailOp?, PostDetailOp?>,
              PostDetailOp?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// The library's figures (`GET /posts/counts`): the kicker's
/// "N published · N scheduled" and each tab's pill ("Needs you · 2"), exact
/// — never "10+". A failed read is unknown, never 0: the screen then shows
/// no figure.

@ProviderFor(postCounts)
final postCountsProvider = PostCountsProvider._();

/// The library's figures (`GET /posts/counts`): the kicker's
/// "N published · N scheduled" and each tab's pill ("Needs you · 2"), exact
/// — never "10+". A failed read is unknown, never 0: the screen then shows
/// no figure.

final class PostCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PostCounts>,
          PostCounts,
          FutureOr<PostCounts>
        >
    with $FutureModifier<PostCounts>, $FutureProvider<PostCounts> {
  /// The library's figures (`GET /posts/counts`): the kicker's
  /// "N published · N scheduled" and each tab's pill ("Needs you · 2"), exact
  /// — never "10+". A failed read is unknown, never 0: the screen then shows
  /// no figure.
  PostCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'postCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$postCountsHash();

  @$internal
  @override
  $FutureProviderElement<PostCounts> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<PostCounts> create(Ref ref) {
    return postCounts(ref);
  }
}

String _$postCountsHash() => r'a732966598268a5ce120a2613e45d7c3ee66be28';
