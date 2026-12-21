// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planner_extras_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FirstPlanController)
final firstPlanControllerProvider = FirstPlanControllerProvider._();

final class FirstPlanControllerProvider
    extends $NotifierProvider<FirstPlanController, FirstPlanState> {
  FirstPlanControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'firstPlanControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$firstPlanControllerHash();

  @$internal
  @override
  FirstPlanController create() => FirstPlanController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FirstPlanState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FirstPlanState>(value),
    );
  }
}

String _$firstPlanControllerHash() =>
    r'706bf84eb717cfcccb310e0d7e828bb02c4f6658';

abstract class _$FirstPlanController extends $Notifier<FirstPlanState> {
  FirstPlanState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<FirstPlanState, FirstPlanState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FirstPlanState, FirstPlanState>,
              FirstPlanState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// "Write it now" / "Pick another post" on one week's newsletter card.
/// The state is the write in flight (loading) or its last failure (error,
/// a [PlannerActionFailure] — the plan refusal set for a 402).

@ProviderFor(ArticleWrite)
final articleWriteProvider = ArticleWriteFamily._();

/// "Write it now" / "Pick another post" on one week's newsletter card.
/// The state is the write in flight (loading) or its last failure (error,
/// a [PlannerActionFailure] — the plan refusal set for a 402).
final class ArticleWriteProvider
    extends $NotifierProvider<ArticleWrite, AsyncValue<ArticleWritten?>> {
  /// "Write it now" / "Pick another post" on one week's newsletter card.
  /// The state is the write in flight (loading) or its last failure (error,
  /// a [PlannerActionFailure] — the plan refusal set for a 402).
  ArticleWriteProvider._({
    required ArticleWriteFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: null,
         name: r'articleWriteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$articleWriteHash();

  @override
  String toString() {
    return r'articleWriteProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  ArticleWrite create() => ArticleWrite();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ArticleWritten?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ArticleWritten?>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ArticleWriteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$articleWriteHash() => r'5150737307d92897378d0bf242de062ee9d83d73';

/// "Write it now" / "Pick another post" on one week's newsletter card.
/// The state is the write in flight (loading) or its last failure (error,
/// a [PlannerActionFailure] — the plan refusal set for a 402).

final class ArticleWriteFamily extends $Family
    with
        $ClassFamilyOverride<
          ArticleWrite,
          AsyncValue<ArticleWritten?>,
          AsyncValue<ArticleWritten?>,
          AsyncValue<ArticleWritten?>,
          (int, int)
        > {
  ArticleWriteFamily._()
    : super(
        retry: null,
        name: r'articleWriteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// "Write it now" / "Pick another post" on one week's newsletter card.
  /// The state is the write in flight (loading) or its last failure (error,
  /// a [PlannerActionFailure] — the plan refusal set for a 402).

  ArticleWriteProvider call(int week, int season) =>
      ArticleWriteProvider._(argument: (week, season), from: this);

  @override
  String toString() => r'articleWriteProvider';
}

/// "Write it now" / "Pick another post" on one week's newsletter card.
/// The state is the write in flight (loading) or its last failure (error,
/// a [PlannerActionFailure] — the plan refusal set for a 402).

abstract class _$ArticleWrite extends $Notifier<AsyncValue<ArticleWritten?>> {
  late final _$args = ref.$arg as (int, int);
  int get week => _$args.$1;
  int get season => _$args.$2;

  AsyncValue<ArticleWritten?> build(int week, int season);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<ArticleWritten?>, AsyncValue<ArticleWritten?>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<ArticleWritten?>,
                AsyncValue<ArticleWritten?>
              >,
              AsyncValue<ArticleWritten?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// One post's or the article's first comment, with its draft and edit.

@ProviderFor(FirstComment)
final firstCommentProvider = FirstCommentFamily._();

/// One post's or the article's first comment, with its draft and edit.
final class FirstCommentProvider
    extends $AsyncNotifierProvider<FirstComment, FirstCommentView> {
  /// One post's or the article's first comment, with its draft and edit.
  FirstCommentProvider._({
    required FirstCommentFamily super.from,
    required (FirstCommentTarget, String) super.argument,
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
        '$argument';
  }

  @$internal
  @override
  FirstComment create() => FirstComment();

  @override
  bool operator ==(Object other) {
    return other is FirstCommentProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$firstCommentHash() => r'43be5fc52a48f94d171198e70319fafdb5c4768f';

/// One post's or the article's first comment, with its draft and edit.

final class FirstCommentFamily extends $Family
    with
        $ClassFamilyOverride<
          FirstComment,
          AsyncValue<FirstCommentView>,
          FirstCommentView,
          FutureOr<FirstCommentView>,
          (FirstCommentTarget, String)
        > {
  FirstCommentFamily._()
    : super(
        retry: null,
        name: r'firstCommentProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One post's or the article's first comment, with its draft and edit.

  FirstCommentProvider call(FirstCommentTarget kind, String id) =>
      FirstCommentProvider._(argument: (kind, id), from: this);

  @override
  String toString() => r'firstCommentProvider';
}

/// One post's or the article's first comment, with its draft and edit.

abstract class _$FirstComment extends $AsyncNotifier<FirstCommentView> {
  late final _$args = ref.$arg as (FirstCommentTarget, String);
  FirstCommentTarget get kind => _$args.$1;
  String get id => _$args.$2;

  FutureOr<FirstCommentView> build(FirstCommentTarget kind, String id);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<FirstCommentView>, FirstCommentView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FirstCommentView>, FirstCommentView>,
              AsyncValue<FirstCommentView>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// A first comment's draft or save in flight — beside the comment's own
/// state, so the stored text stays on screen while it runs.

@ProviderFor(FirstCommentBusy)
final firstCommentBusyProvider = FirstCommentBusyFamily._();

/// A first comment's draft or save in flight — beside the comment's own
/// state, so the stored text stays on screen while it runs.
final class FirstCommentBusyProvider
    extends $NotifierProvider<FirstCommentBusy, bool> {
  /// A first comment's draft or save in flight — beside the comment's own
  /// state, so the stored text stays on screen while it runs.
  FirstCommentBusyProvider._({
    required FirstCommentBusyFamily super.from,
    required (FirstCommentTarget, String) super.argument,
  }) : super(
         retry: null,
         name: r'firstCommentBusyProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$firstCommentBusyHash();

  @override
  String toString() {
    return r'firstCommentBusyProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FirstCommentBusy create() => FirstCommentBusy();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FirstCommentBusyProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$firstCommentBusyHash() => r'772e838191e09aec27d5e9c7918a49042d9aba9d';

/// A first comment's draft or save in flight — beside the comment's own
/// state, so the stored text stays on screen while it runs.

final class FirstCommentBusyFamily extends $Family
    with
        $ClassFamilyOverride<
          FirstCommentBusy,
          bool,
          bool,
          bool,
          (FirstCommentTarget, String)
        > {
  FirstCommentBusyFamily._()
    : super(
        retry: null,
        name: r'firstCommentBusyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// A first comment's draft or save in flight — beside the comment's own
  /// state, so the stored text stays on screen while it runs.

  FirstCommentBusyProvider call(FirstCommentTarget kind, String id) =>
      FirstCommentBusyProvider._(argument: (kind, id), from: this);

  @override
  String toString() => r'firstCommentBusyProvider';
}

/// A first comment's draft or save in flight — beside the comment's own
/// state, so the stored text stays on screen while it runs.

abstract class _$FirstCommentBusy extends $Notifier<bool> {
  late final _$args = ref.$arg as (FirstCommentTarget, String);
  FirstCommentTarget get kind => _$args.$1;
  String get id => _$args.$2;

  bool build(FirstCommentTarget kind, String id);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// "Try five opening lines" for one written post. Null until asked.

@ProviderFor(HookPicker)
final hookPickerProvider = HookPickerFamily._();

/// "Try five opening lines" for one written post. Null until asked.
final class HookPickerProvider
    extends $NotifierProvider<HookPicker, AsyncValue<List<HookOption>?>> {
  /// "Try five opening lines" for one written post. Null until asked.
  HookPickerProvider._({
    required HookPickerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'hookPickerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$hookPickerHash();

  @override
  String toString() {
    return r'hookPickerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HookPicker create() => HookPicker();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<HookOption>?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<HookOption>?>>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is HookPickerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$hookPickerHash() => r'd4c8bdedd72e7ee716f42b97e3c6075b6a6805a9';

/// "Try five opening lines" for one written post. Null until asked.

final class HookPickerFamily extends $Family
    with
        $ClassFamilyOverride<
          HookPicker,
          AsyncValue<List<HookOption>?>,
          AsyncValue<List<HookOption>?>,
          AsyncValue<List<HookOption>?>,
          String
        > {
  HookPickerFamily._()
    : super(
        retry: null,
        name: r'hookPickerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// "Try five opening lines" for one written post. Null until asked.

  HookPickerProvider call(String postId) =>
      HookPickerProvider._(argument: postId, from: this);

  @override
  String toString() => r'hookPickerProvider';
}

/// "Try five opening lines" for one written post. Null until asked.

abstract class _$HookPicker extends $Notifier<AsyncValue<List<HookOption>?>> {
  late final _$args = ref.$arg as String;
  String get postId => _$args;

  AsyncValue<List<HookOption>?> build(String postId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<HookOption>?>,
              AsyncValue<List<HookOption>?>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<HookOption>?>,
                AsyncValue<List<HookOption>?>
              >,
              AsyncValue<List<HookOption>?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// The ChatGPT connector (the planner's "Fill this week with ChatGPT").

@ProviderFor(McpConnectionController)
final mcpConnectionControllerProvider = McpConnectionControllerProvider._();

/// The ChatGPT connector (the planner's "Fill this week with ChatGPT").
final class McpConnectionControllerProvider
    extends $AsyncNotifierProvider<McpConnectionController, McpConnection> {
  /// The ChatGPT connector (the planner's "Fill this week with ChatGPT").
  McpConnectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mcpConnectionControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mcpConnectionControllerHash();

  @$internal
  @override
  McpConnectionController create() => McpConnectionController();
}

String _$mcpConnectionControllerHash() =>
    r'79f7de37cc8e0b1f04be220e0f39691c7a39cf4a';

/// The ChatGPT connector (the planner's "Fill this week with ChatGPT").

abstract class _$McpConnectionController extends $AsyncNotifier<McpConnection> {
  FutureOr<McpConnection> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<McpConnection>, McpConnection>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<McpConnection>, McpConnection>,
              AsyncValue<McpConnection>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
