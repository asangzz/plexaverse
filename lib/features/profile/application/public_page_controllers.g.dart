// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_page_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
/// (the web's `/<handle>`). More posts and articles are read 1 page at a
/// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
/// replaces the page's.

@ProviderFor(PublicPageController)
final publicPageControllerProvider = PublicPageControllerFamily._();

/// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
/// (the web's `/<handle>`). More posts and articles are read 1 page at a
/// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
/// replaces the page's.
final class PublicPageControllerProvider
    extends $AsyncNotifierProvider<PublicPageController, PublicPageState> {
  /// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
  /// (the web's `/<handle>`). More posts and articles are read 1 page at a
  /// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
  /// replaces the page's.
  PublicPageControllerProvider._({
    required PublicPageControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'publicPageControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicPageControllerHash();

  @override
  String toString() {
    return r'publicPageControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PublicPageController create() => PublicPageController();

  @override
  bool operator ==(Object other) {
    return other is PublicPageControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicPageControllerHash() =>
    r'91b074461a041ba2e931e2f291e801d8c06c44ca';

/// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
/// (the web's `/<handle>`). More posts and articles are read 1 page at a
/// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
/// replaces the page's.

final class PublicPageControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          PublicPageController,
          AsyncValue<PublicPageState>,
          PublicPageState,
          FutureOr<PublicPageState>,
          String
        > {
  PublicPageControllerFamily._()
    : super(
        retry: null,
        name: r'publicPageControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
  /// (the web's `/<handle>`). More posts and articles are read 1 page at a
  /// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
  /// replaces the page's.

  PublicPageControllerProvider call(String handle) =>
      PublicPageControllerProvider._(argument: handle, from: this);

  @override
  String toString() => r'publicPageControllerProvider';
}

/// `GET /profile/<handle>/full` — a public page, a visitor's or its owner's
/// (the web's `/<handle>`). More posts and articles are read 1 page at a
/// time; Follow is `POST/DELETE /profile/follow`, and the count it answers
/// replaces the page's.

abstract class _$PublicPageController extends $AsyncNotifier<PublicPageState> {
  late final _$args = ref.$arg as String;
  String get handle => _$args;

  FutureOr<PublicPageState> build(String handle);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PublicPageState>, PublicPageState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PublicPageState>, PublicPageState>,
              AsyncValue<PublicPageState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// `GET /profile/<handle>/articles/<id>` — one newsletter article.

@ProviderFor(publicArticle)
final publicArticleProvider = PublicArticleFamily._();

/// `GET /profile/<handle>/articles/<id>` — one newsletter article.

final class PublicArticleProvider
    extends
        $FunctionalProvider<
          AsyncValue<PublicArticle>,
          PublicArticle,
          FutureOr<PublicArticle>
        >
    with $FutureModifier<PublicArticle>, $FutureProvider<PublicArticle> {
  /// `GET /profile/<handle>/articles/<id>` — one newsletter article.
  PublicArticleProvider._({
    required PublicArticleFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'publicArticleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicArticleHash();

  @override
  String toString() {
    return r'publicArticleProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<PublicArticle> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PublicArticle> create(Ref ref) {
    final argument = this.argument as (String, String);
    return publicArticle(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is PublicArticleProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicArticleHash() => r'2a5d47df116ebceb16d11c8ce9e014c3c3324d5a';

/// `GET /profile/<handle>/articles/<id>` — one newsletter article.

final class PublicArticleFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PublicArticle>, (String, String)> {
  PublicArticleFamily._()
    : super(
        retry: null,
        name: r'publicArticleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /profile/<handle>/articles/<id>` — one newsletter article.

  PublicArticleProvider call(String handle, String id) =>
      PublicArticleProvider._(argument: (handle, id), from: this);

  @override
  String toString() => r'publicArticleProvider';
}

/// `GET /user/page-extras` — Edit my page's "Results and LinkedIn link".

@ProviderFor(pageExtras)
final pageExtrasProvider = PageExtrasProvider._();

/// `GET /user/page-extras` — Edit my page's "Results and LinkedIn link".

final class PageExtrasProvider
    extends
        $FunctionalProvider<
          AsyncValue<PageExtrasSettings>,
          PageExtrasSettings,
          FutureOr<PageExtrasSettings>
        >
    with
        $FutureModifier<PageExtrasSettings>,
        $FutureProvider<PageExtrasSettings> {
  /// `GET /user/page-extras` — Edit my page's "Results and LinkedIn link".
  PageExtrasProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pageExtrasProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pageExtrasHash();

  @$internal
  @override
  $FutureProviderElement<PageExtrasSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PageExtrasSettings> create(Ref ref) {
    return pageExtras(ref);
  }
}

String _$pageExtrasHash() => r'92dc804da6f1fa5388723be0b4a7ff5282ecbe3c';

/// `PUT /user/page-extras`: show them (a yes, written with what to show) or
/// take them off (erased). True once saved.

@ProviderFor(PageExtrasActions)
final pageExtrasActionsProvider = PageExtrasActionsProvider._();

/// `PUT /user/page-extras`: show them (a yes, written with what to show) or
/// take them off (erased). True once saved.
final class PageExtrasActionsProvider
    extends $NotifierProvider<PageExtrasActions, PageExtrasSave> {
  /// `PUT /user/page-extras`: show them (a yes, written with what to show) or
  /// take them off (erased). True once saved.
  PageExtrasActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pageExtrasActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pageExtrasActionsHash();

  @$internal
  @override
  PageExtrasActions create() => PageExtrasActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PageExtrasSave value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PageExtrasSave>(value),
    );
  }
}

String _$pageExtrasActionsHash() => r'7555c04dc64af943a1ef51309a747acd43fb12d2';

/// `PUT /user/page-extras`: show them (a yes, written with what to show) or
/// take them off (erased). True once saved.

abstract class _$PageExtrasActions extends $Notifier<PageExtrasSave> {
  PageExtrasSave build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<PageExtrasSave, PageExtrasSave>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PageExtrasSave, PageExtrasSave>,
              PageExtrasSave,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
