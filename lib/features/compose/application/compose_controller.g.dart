// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'compose_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who the user is publishing as — preferences plus connected accounts.
///
/// Separate from the draft on purpose. This half is server state that can be
/// refetched and can fail; the draft is the user's work and must survive both.
/// Folding them into one provider would mean a failed accounts fetch threw away
/// a post someone had just written.

@ProviderFor(ComposeContextController)
final composeContextControllerProvider = ComposeContextControllerProvider._();

/// Who the user is publishing as — preferences plus connected accounts.
///
/// Separate from the draft on purpose. This half is server state that can be
/// refetched and can fail; the draft is the user's work and must survive both.
/// Folding them into one provider would mean a failed accounts fetch threw away
/// a post someone had just written.
final class ComposeContextControllerProvider
    extends
        $AsyncNotifierProvider<ComposeContextController, ComposeContextState> {
  /// Who the user is publishing as — preferences plus connected accounts.
  ///
  /// Separate from the draft on purpose. This half is server state that can be
  /// refetched and can fail; the draft is the user's work and must survive both.
  /// Folding them into one provider would mean a failed accounts fetch threw away
  /// a post someone had just written.
  ComposeContextControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeContextControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeContextControllerHash();

  @$internal
  @override
  ComposeContextController create() => ComposeContextController();
}

String _$composeContextControllerHash() =>
    r'7def994c2cee31de99cc7b9c9a485d563de2a925';

/// Who the user is publishing as — preferences plus connected accounts.
///
/// Separate from the draft on purpose. This half is server state that can be
/// refetched and can fail; the draft is the user's work and must survive both.
/// Folding them into one provider would mean a failed accounts fetch threw away
/// a post someone had just written.

abstract class _$ComposeContextController
    extends $AsyncNotifier<ComposeContextState> {
  FutureOr<ComposeContextState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ComposeContextState>, ComposeContextState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ComposeContextState>, ComposeContextState>,
              AsyncValue<ComposeContextState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The poster styles the "Write with AI" picker offers, from `GET /poster-tags`.
///
/// Its own provider rather than another field on [ComposeContextState]. The AI
/// sheet is the only thing that reads it, and folding it into the context would
/// make a failed tag fetch take the connection panel — the part that decides
/// whether the user can publish at all — down with a cosmetic choice.

@ProviderFor(posterTagOptions)
final posterTagOptionsProvider = PosterTagOptionsProvider._();

/// The poster styles the "Write with AI" picker offers, from `GET /poster-tags`.
///
/// Its own provider rather than another field on [ComposeContextState]. The AI
/// sheet is the only thing that reads it, and folding it into the context would
/// make a failed tag fetch take the connection panel — the part that decides
/// whether the user can publish at all — down with a cosmetic choice.

final class PosterTagOptionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PosterTagOption>>,
          List<PosterTagOption>,
          FutureOr<List<PosterTagOption>>
        >
    with
        $FutureModifier<List<PosterTagOption>>,
        $FutureProvider<List<PosterTagOption>> {
  /// The poster styles the "Write with AI" picker offers, from `GET /poster-tags`.
  ///
  /// Its own provider rather than another field on [ComposeContextState]. The AI
  /// sheet is the only thing that reads it, and folding it into the context would
  /// make a failed tag fetch take the connection panel — the part that decides
  /// whether the user can publish at all — down with a cosmetic choice.
  PosterTagOptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'posterTagOptionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$posterTagOptionsHash();

  @$internal
  @override
  $FutureProviderElement<List<PosterTagOption>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PosterTagOption>> create(Ref ref) {
    return posterTagOptions(ref);
  }
}

String _$posterTagOptionsHash() => r'54c25a7fa6154112b962f4da85914e460f8f4501';

/// A post opened in the composer from Posts (`/create?postId=`).

@ProviderFor(composeExistingPost)
final composeExistingPostProvider = ComposeExistingPostFamily._();

/// A post opened in the composer from Posts (`/create?postId=`).

final class ComposeExistingPostProvider
    extends
        $FunctionalProvider<
          AsyncValue<ExistingPost>,
          ExistingPost,
          FutureOr<ExistingPost>
        >
    with $FutureModifier<ExistingPost>, $FutureProvider<ExistingPost> {
  /// A post opened in the composer from Posts (`/create?postId=`).
  ComposeExistingPostProvider._({
    required ComposeExistingPostFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'composeExistingPostProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$composeExistingPostHash();

  @override
  String toString() {
    return r'composeExistingPostProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ExistingPost> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ExistingPost> create(Ref ref) {
    final argument = this.argument as String;
    return composeExistingPost(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ComposeExistingPostProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$composeExistingPostHash() =>
    r'2c11fe787f9b1eb602793bff929070b4ac78b6cf';

/// A post opened in the composer from Posts (`/create?postId=`).

final class ComposeExistingPostFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ExistingPost>, String> {
  ComposeExistingPostFamily._()
    : super(
        retry: null,
        name: r'composeExistingPostProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A post opened in the composer from Posts (`/create?postId=`).

  ComposeExistingPostProvider call(String postId) =>
      ComposeExistingPostProvider._(argument: postId, from: this);

  @override
  String toString() => r'composeExistingPostProvider';
}

/// The Studio templates a post's image can be made from ("A template").

@ProviderFor(composeTemplates)
final composeTemplatesProvider = ComposeTemplatesProvider._();

/// The Studio templates a post's image can be made from ("A template").

final class ComposeTemplatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StudioTemplateOption>>,
          List<StudioTemplateOption>,
          FutureOr<List<StudioTemplateOption>>
        >
    with
        $FutureModifier<List<StudioTemplateOption>>,
        $FutureProvider<List<StudioTemplateOption>> {
  /// The Studio templates a post's image can be made from ("A template").
  ComposeTemplatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeTemplatesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeTemplatesHash();

  @$internal
  @override
  $FutureProviderElement<List<StudioTemplateOption>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<StudioTemplateOption>> create(Ref ref) {
    return composeTemplates(ref);
  }
}

String _$composeTemplatesHash() => r'5024d0e2f662bbc249d5439381516d2255dcc5c4';

@ProviderFor(ComposeHandoff)
final composeHandoffProvider = ComposeHandoffProvider._();

final class ComposeHandoffProvider
    extends $NotifierProvider<ComposeHandoff, ComposeHandoffImage?> {
  ComposeHandoffProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeHandoffHash();

  @$internal
  @override
  ComposeHandoff create() => ComposeHandoff();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ComposeHandoffImage? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ComposeHandoffImage?>(value),
    );
  }
}

String _$composeHandoffHash() => r'859ae336223738620f9f7b31ea097d115d8b6af0';

abstract class _$ComposeHandoff extends $Notifier<ComposeHandoffImage?> {
  ComposeHandoffImage? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ComposeHandoffImage?, ComposeHandoffImage?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ComposeHandoffImage?, ComposeHandoffImage?>,
              ComposeHandoffImage?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The post being written.
///
/// A plain synchronous notifier — nothing here touches the network. Keeping it
/// that way is what lets the AI generation, the schedule panel and the preview
/// all read one source of truth without any of them awaiting.

@ProviderFor(ComposeDraftController)
final composeDraftControllerProvider = ComposeDraftControllerProvider._();

/// The post being written.
///
/// A plain synchronous notifier — nothing here touches the network. Keeping it
/// that way is what lets the AI generation, the schedule panel and the preview
/// all read one source of truth without any of them awaiting.
final class ComposeDraftControllerProvider
    extends $NotifierProvider<ComposeDraftController, ComposeDraft> {
  /// The post being written.
  ///
  /// A plain synchronous notifier — nothing here touches the network. Keeping it
  /// that way is what lets the AI generation, the schedule panel and the preview
  /// all read one source of truth without any of them awaiting.
  ComposeDraftControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeDraftControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeDraftControllerHash();

  @$internal
  @override
  ComposeDraftController create() => ComposeDraftController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ComposeDraft value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ComposeDraft>(value),
    );
  }
}

String _$composeDraftControllerHash() =>
    r'844e1cd077ffd0130d3f34cddfa0454ba4b35983';

/// The post being written.
///
/// A plain synchronous notifier — nothing here touches the network. Keeping it
/// that way is what lets the AI generation, the schedule panel and the preview
/// all read one source of truth without any of them awaiting.

abstract class _$ComposeDraftController extends $Notifier<ComposeDraft> {
  ComposeDraft build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ComposeDraft, ComposeDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ComposeDraft, ComposeDraft>,
              ComposeDraft,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Everything the composer does that can fail or take time.
///
/// The state it exposes is [ComposeStatus] — what is in flight, what failed,
/// and what just landed. The draft it operates on lives in
/// [ComposeDraftController]; this notifier reads and writes it through that
/// notifier's own methods rather than owning a second copy, because two copies
/// of a post body is exactly how a user loses one.

@ProviderFor(ComposeActions)
final composeActionsProvider = ComposeActionsProvider._();

/// Everything the composer does that can fail or take time.
///
/// The state it exposes is [ComposeStatus] — what is in flight, what failed,
/// and what just landed. The draft it operates on lives in
/// [ComposeDraftController]; this notifier reads and writes it through that
/// notifier's own methods rather than owning a second copy, because two copies
/// of a post body is exactly how a user loses one.
final class ComposeActionsProvider
    extends $NotifierProvider<ComposeActions, ComposeStatus> {
  /// Everything the composer does that can fail or take time.
  ///
  /// The state it exposes is [ComposeStatus] — what is in flight, what failed,
  /// and what just landed. The draft it operates on lives in
  /// [ComposeDraftController]; this notifier reads and writes it through that
  /// notifier's own methods rather than owning a second copy, because two copies
  /// of a post body is exactly how a user loses one.
  ComposeActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeActionsHash();

  @$internal
  @override
  ComposeActions create() => ComposeActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ComposeStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ComposeStatus>(value),
    );
  }
}

String _$composeActionsHash() => r'9269bffc1178f1f6c17c2eb7bd26e3fc9dbbb41b';

/// Everything the composer does that can fail or take time.
///
/// The state it exposes is [ComposeStatus] — what is in flight, what failed,
/// and what just landed. The draft it operates on lives in
/// [ComposeDraftController]; this notifier reads and writes it through that
/// notifier's own methods rather than owning a second copy, because two copies
/// of a post body is exactly how a user loses one.

abstract class _$ComposeActions extends $Notifier<ComposeStatus> {
  ComposeStatus build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ComposeStatus, ComposeStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ComposeStatus, ComposeStatus>,
              ComposeStatus,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
