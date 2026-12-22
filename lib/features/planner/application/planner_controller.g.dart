// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planner_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which week the planner is showing.
///
/// Null means "whatever the server says is current" — the server owns the
/// current-week calculation (a calendar Sun–Sat anchor off roadmapStartedAt),
/// and the client must not recompute it or it will ask for a week the plan was
/// never saved under.

@ProviderFor(PlannerWeek)
final plannerWeekProvider = PlannerWeekProvider._();

/// Which week the planner is showing.
///
/// Null means "whatever the server says is current" — the server owns the
/// current-week calculation (a calendar Sun–Sat anchor off roadmapStartedAt),
/// and the client must not recompute it or it will ask for a week the plan was
/// never saved under.
final class PlannerWeekProvider
    extends $NotifierProvider<PlannerWeek, ({int? season, int? week})> {
  /// Which week the planner is showing.
  ///
  /// Null means "whatever the server says is current" — the server owns the
  /// current-week calculation (a calendar Sun–Sat anchor off roadmapStartedAt),
  /// and the client must not recompute it or it will ask for a week the plan was
  /// never saved under.
  PlannerWeekProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerWeekProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerWeekHash();

  @$internal
  @override
  PlannerWeek create() => PlannerWeek();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int? season, int? week}) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({int? season, int? week})>(value),
    );
  }
}

String _$plannerWeekHash() => r'9ac67e62786fb16af335254aee63cc168dcc2cf9';

/// Which week the planner is showing.
///
/// Null means "whatever the server says is current" — the server owns the
/// current-week calculation (a calendar Sun–Sat anchor off roadmapStartedAt),
/// and the client must not recompute it or it will ask for a week the plan was
/// never saved under.

abstract class _$PlannerWeek extends $Notifier<({int? season, int? week})> {
  ({int? season, int? week}) build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<({int? season, int? week}), ({int? season, int? week})>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int? season, int? week}),
                ({int? season, int? week})
              >,
              ({int? season, int? week}),
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// What the planner has in flight, per day.
///
/// ## Why this is not five `bool`s on the slot sheet
///
/// It was, until this change. The sheet is a modal bottom sheet, every one of
/// these operations is a model call that takes seconds, and four of the five
/// count against the plan — so the ordinary gesture of swiping the sheet away while one is
/// running destroyed the only record that it was running. Re-opening the day
/// then showed "Write this post", "New image" or "Write the script" fully
/// live, and a second tap bought a second one.
///
/// The slot's own `status` covers exactly one of the five: [SlotWork.writing]
/// is also guarded by `SlotStatus.generating`, which the server sets under a
/// row lock. The other four have no server-side marker at all —
/// `regeneratePoster` draws an image without touching the slot's status, and
/// `VideoScriptsController.generate` is deliberately not optimistic — so for
/// those the widget's flag was the ONLY thing standing between a dismissed
/// sheet and a duplicate charge.
///
/// ## Why keepAlive, and why per-slot
///
/// `keepAlive` because the point is to outlive the sheet: an autoDispose
/// provider whose only watcher is that sheet would be torn down by the same
/// swipe, which is the defect rather than the fix. Nothing accumulates — every
/// entry is cleared in a `finally` and a day with no work open is removed from
/// the map, so the steady state is empty.
///
/// Per-slot rather than one screen-wide flag for the reason the schedules list
/// learned the hard way: one boolean cannot say WHICH day is working, and the
/// week strip behind the sheet shows all seven.

@ProviderFor(PlannerBusy)
final plannerBusyProvider = PlannerBusyProvider._();

/// What the planner has in flight, per day.
///
/// ## Why this is not five `bool`s on the slot sheet
///
/// It was, until this change. The sheet is a modal bottom sheet, every one of
/// these operations is a model call that takes seconds, and four of the five
/// count against the plan — so the ordinary gesture of swiping the sheet away while one is
/// running destroyed the only record that it was running. Re-opening the day
/// then showed "Write this post", "New image" or "Write the script" fully
/// live, and a second tap bought a second one.
///
/// The slot's own `status` covers exactly one of the five: [SlotWork.writing]
/// is also guarded by `SlotStatus.generating`, which the server sets under a
/// row lock. The other four have no server-side marker at all —
/// `regeneratePoster` draws an image without touching the slot's status, and
/// `VideoScriptsController.generate` is deliberately not optimistic — so for
/// those the widget's flag was the ONLY thing standing between a dismissed
/// sheet and a duplicate charge.
///
/// ## Why keepAlive, and why per-slot
///
/// `keepAlive` because the point is to outlive the sheet: an autoDispose
/// provider whose only watcher is that sheet would be torn down by the same
/// swipe, which is the defect rather than the fix. Nothing accumulates — every
/// entry is cleared in a `finally` and a day with no work open is removed from
/// the map, so the steady state is empty.
///
/// Per-slot rather than one screen-wide flag for the reason the schedules list
/// learned the hard way: one boolean cannot say WHICH day is working, and the
/// week strip behind the sheet shows all seven.
final class PlannerBusyProvider
    extends $NotifierProvider<PlannerBusy, Map<int, Set<SlotWork>>> {
  /// What the planner has in flight, per day.
  ///
  /// ## Why this is not five `bool`s on the slot sheet
  ///
  /// It was, until this change. The sheet is a modal bottom sheet, every one of
  /// these operations is a model call that takes seconds, and four of the five
  /// count against the plan — so the ordinary gesture of swiping the sheet away while one is
  /// running destroyed the only record that it was running. Re-opening the day
  /// then showed "Write this post", "New image" or "Write the script" fully
  /// live, and a second tap bought a second one.
  ///
  /// The slot's own `status` covers exactly one of the five: [SlotWork.writing]
  /// is also guarded by `SlotStatus.generating`, which the server sets under a
  /// row lock. The other four have no server-side marker at all —
  /// `regeneratePoster` draws an image without touching the slot's status, and
  /// `VideoScriptsController.generate` is deliberately not optimistic — so for
  /// those the widget's flag was the ONLY thing standing between a dismissed
  /// sheet and a duplicate charge.
  ///
  /// ## Why keepAlive, and why per-slot
  ///
  /// `keepAlive` because the point is to outlive the sheet: an autoDispose
  /// provider whose only watcher is that sheet would be torn down by the same
  /// swipe, which is the defect rather than the fix. Nothing accumulates — every
  /// entry is cleared in a `finally` and a day with no work open is removed from
  /// the map, so the steady state is empty.
  ///
  /// Per-slot rather than one screen-wide flag for the reason the schedules list
  /// learned the hard way: one boolean cannot say WHICH day is working, and the
  /// week strip behind the sheet shows all seven.
  PlannerBusyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerBusyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerBusyHash();

  @$internal
  @override
  PlannerBusy create() => PlannerBusy();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, Set<SlotWork>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, Set<SlotWork>>>(value),
    );
  }
}

String _$plannerBusyHash() => r'2495daf62a21de9703ac5aad5fd4c2bb949020d7';

/// What the planner has in flight, per day.
///
/// ## Why this is not five `bool`s on the slot sheet
///
/// It was, until this change. The sheet is a modal bottom sheet, every one of
/// these operations is a model call that takes seconds, and four of the five
/// count against the plan — so the ordinary gesture of swiping the sheet away while one is
/// running destroyed the only record that it was running. Re-opening the day
/// then showed "Write this post", "New image" or "Write the script" fully
/// live, and a second tap bought a second one.
///
/// The slot's own `status` covers exactly one of the five: [SlotWork.writing]
/// is also guarded by `SlotStatus.generating`, which the server sets under a
/// row lock. The other four have no server-side marker at all —
/// `regeneratePoster` draws an image without touching the slot's status, and
/// `VideoScriptsController.generate` is deliberately not optimistic — so for
/// those the widget's flag was the ONLY thing standing between a dismissed
/// sheet and a duplicate charge.
///
/// ## Why keepAlive, and why per-slot
///
/// `keepAlive` because the point is to outlive the sheet: an autoDispose
/// provider whose only watcher is that sheet would be torn down by the same
/// swipe, which is the defect rather than the fix. Nothing accumulates — every
/// entry is cleared in a `finally` and a day with no work open is removed from
/// the map, so the steady state is empty.
///
/// Per-slot rather than one screen-wide flag for the reason the schedules list
/// learned the hard way: one boolean cannot say WHICH day is working, and the
/// week strip behind the sheet shows all seven.

abstract class _$PlannerBusy extends $Notifier<Map<int, Set<SlotWork>>> {
  Map<int, Set<SlotWork>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<Map<int, Set<SlotWork>>, Map<int, Set<SlotWork>>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<int, Set<SlotWork>>, Map<int, Set<SlotWork>>>,
              Map<int, Set<SlotWork>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The week plan.

@ProviderFor(PlannerController)
final plannerControllerProvider = PlannerControllerProvider._();

/// The week plan.
final class PlannerControllerProvider
    extends $AsyncNotifierProvider<PlannerController, PlannerState> {
  /// The week plan.
  PlannerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerControllerHash();

  @$internal
  @override
  PlannerController create() => PlannerController();
}

String _$plannerControllerHash() => r'00e5aebf7e80d6eee6947f7d554e5f666f51eb22';

/// The week plan.

abstract class _$PlannerController extends $AsyncNotifier<PlannerState> {
  FutureOr<PlannerState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PlannerState>, PlannerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PlannerState>, PlannerState>,
              AsyncValue<PlannerState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The week's video scripts, keyed to the week on screen.
///
/// Its own controller for the same reason the article has one: a script is not
/// one of the week's posts. It is prepared and handed over, it never reaches
/// the publish ladder, and a failed read of it must not cost the user their
/// plan — the planner renders fine with no scripts, it just cannot say which
/// hand-off days are done.
///
/// Watches the PLAN rather than [plannerWeekProvider]. That provider holds
/// `(null, null)` for "whatever the server thinks is current", and the scripts
/// route has no such default — it requires real numbers. Taking them off the
/// loaded plan also guarantees the scripts belong to the week being drawn
/// rather than to today, which matters the moment the user pages backwards.

@ProviderFor(VideoScriptsController)
final videoScriptsControllerProvider = VideoScriptsControllerProvider._();

/// The week's video scripts, keyed to the week on screen.
///
/// Its own controller for the same reason the article has one: a script is not
/// one of the week's posts. It is prepared and handed over, it never reaches
/// the publish ladder, and a failed read of it must not cost the user their
/// plan — the planner renders fine with no scripts, it just cannot say which
/// hand-off days are done.
///
/// Watches the PLAN rather than [plannerWeekProvider]. That provider holds
/// `(null, null)` for "whatever the server thinks is current", and the scripts
/// route has no such default — it requires real numbers. Taking them off the
/// loaded plan also guarantees the scripts belong to the week being drawn
/// rather than to today, which matters the moment the user pages backwards.
final class VideoScriptsControllerProvider
    extends $AsyncNotifierProvider<VideoScriptsController, List<VideoScript>> {
  /// The week's video scripts, keyed to the week on screen.
  ///
  /// Its own controller for the same reason the article has one: a script is not
  /// one of the week's posts. It is prepared and handed over, it never reaches
  /// the publish ladder, and a failed read of it must not cost the user their
  /// plan — the planner renders fine with no scripts, it just cannot say which
  /// hand-off days are done.
  ///
  /// Watches the PLAN rather than [plannerWeekProvider]. That provider holds
  /// `(null, null)` for "whatever the server thinks is current", and the scripts
  /// route has no such default — it requires real numbers. Taking them off the
  /// loaded plan also guarantees the scripts belong to the week being drawn
  /// rather than to today, which matters the moment the user pages backwards.
  VideoScriptsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoScriptsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoScriptsControllerHash();

  @$internal
  @override
  VideoScriptsController create() => VideoScriptsController();
}

String _$videoScriptsControllerHash() =>
    r'def2fe6025a537107ec43f0ce30b6f714dd57b60';

/// The week's video scripts, keyed to the week on screen.
///
/// Its own controller for the same reason the article has one: a script is not
/// one of the week's posts. It is prepared and handed over, it never reaches
/// the publish ladder, and a failed read of it must not cost the user their
/// plan — the planner renders fine with no scripts, it just cannot say which
/// hand-off days are done.
///
/// Watches the PLAN rather than [plannerWeekProvider]. That provider holds
/// `(null, null)` for "whatever the server thinks is current", and the scripts
/// route has no such default — it requires real numbers. Taking them off the
/// loaded plan also guarantees the scripts belong to the week being drawn
/// rather than to today, which matters the moment the user pages backwards.

abstract class _$VideoScriptsController
    extends $AsyncNotifier<List<VideoScript>> {
  FutureOr<List<VideoScript>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<VideoScript>>, List<VideoScript>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<VideoScript>>, List<VideoScript>>,
              AsyncValue<List<VideoScript>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// "Read and edit"'s Save: whether it is in flight and what the last one
/// refused — owned here, not by the sheet (ARCHITECTURE.md: no widget holds
/// an async outcome). Disposed with the sheet; a save still running when it
/// closes finishes on the server and writes nothing here.

@ProviderFor(ArticleEditSave)
final articleEditSaveProvider = ArticleEditSaveProvider._();

/// "Read and edit"'s Save: whether it is in flight and what the last one
/// refused — owned here, not by the sheet (ARCHITECTURE.md: no widget holds
/// an async outcome). Disposed with the sheet; a save still running when it
/// closes finishes on the server and writes nothing here.
final class ArticleEditSaveProvider
    extends $NotifierProvider<ArticleEditSave, ({String? error, bool saving})> {
  /// "Read and edit"'s Save: whether it is in flight and what the last one
  /// refused — owned here, not by the sheet (ARCHITECTURE.md: no widget holds
  /// an async outcome). Disposed with the sheet; a save still running when it
  /// closes finishes on the server and writes nothing here.
  ArticleEditSaveProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'articleEditSaveProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$articleEditSaveHash();

  @$internal
  @override
  ArticleEditSave create() => ArticleEditSave();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({String? error, bool saving}) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({String? error, bool saving})>(
        value,
      ),
    );
  }
}

String _$articleEditSaveHash() => r'd7777e455b34b276089f974983f6a6357c6ad87f';

/// "Read and edit"'s Save: whether it is in flight and what the last one
/// refused — owned here, not by the sheet (ARCHITECTURE.md: no widget holds
/// an async outcome). Disposed with the sheet; a save still running when it
/// closes finishes on the server and writes nothing here.

abstract class _$ArticleEditSave
    extends $Notifier<({String? error, bool saving})> {
  ({String? error, bool saving}) build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({String? error, bool saving}),
              ({String? error, bool saving})
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({String? error, bool saving}),
                ({String? error, bool saving})
              >,
              ({String? error, bool saving}),
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// "Not this week" in flight — owned here, not by the sheet.

@ProviderFor(ArticleSkip)
final articleSkipProvider = ArticleSkipProvider._();

/// "Not this week" in flight — owned here, not by the sheet.
final class ArticleSkipProvider extends $NotifierProvider<ArticleSkip, bool> {
  /// "Not this week" in flight — owned here, not by the sheet.
  ArticleSkipProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'articleSkipProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$articleSkipHash();

  @$internal
  @override
  ArticleSkip create() => ArticleSkip();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$articleSkipHash() => r'812e3a859443f4157d2df1c533d7274eb764ba17';

/// "Not this week" in flight — owned here, not by the sheet.

abstract class _$ArticleSkip extends $Notifier<bool> {
  bool build();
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
    element.handleCreate(ref, build);
  }
}

/// The week's long-form article — Thursday's newsletter.
///
/// Separate from [PlannerController] because the article is not one of the
/// week's posts — it is the week's spine, it generates even in maintenance
/// mode, and a failed article must never cost the user their plan.

@ProviderFor(ArticleController)
final articleControllerProvider = ArticleControllerProvider._();

/// The week's long-form article — Thursday's newsletter.
///
/// Separate from [PlannerController] because the article is not one of the
/// week's posts — it is the week's spine, it generates even in maintenance
/// mode, and a failed article must never cost the user their plan.
final class ArticleControllerProvider
    extends $AsyncNotifierProvider<ArticleController, ArticleState> {
  /// The week's long-form article — Thursday's newsletter.
  ///
  /// Separate from [PlannerController] because the article is not one of the
  /// week's posts — it is the week's spine, it generates even in maintenance
  /// mode, and a failed article must never cost the user their plan.
  ArticleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'articleControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$articleControllerHash();

  @$internal
  @override
  ArticleController create() => ArticleController();
}

String _$articleControllerHash() => r'842bf02c6e28fcfcd784b6ea984e029337f1f42d';

/// The week's long-form article — Thursday's newsletter.
///
/// Separate from [PlannerController] because the article is not one of the
/// week's posts — it is the week's spine, it generates even in maintenance
/// mode, and a failed article must never cost the user their plan.

abstract class _$ArticleController extends $AsyncNotifier<ArticleState> {
  FutureOr<ArticleState> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ArticleState>, ArticleState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ArticleState>, ArticleState>,
              AsyncValue<ArticleState>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Whether the week's news search is switched on, and whether the system
/// searches for this user. Off on any failure — the picker then hides itself
/// on a day with no headlines (the web's `useNewsStatus`).

@ProviderFor(plannerNewsStatus)
final plannerNewsStatusProvider = PlannerNewsStatusProvider._();

/// Whether the week's news search is switched on, and whether the system
/// searches for this user. Off on any failure — the picker then hides itself
/// on a day with no headlines (the web's `useNewsStatus`).

final class PlannerNewsStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<NewsStatus>,
          NewsStatus,
          FutureOr<NewsStatus>
        >
    with $FutureModifier<NewsStatus>, $FutureProvider<NewsStatus> {
  /// Whether the week's news search is switched on, and whether the system
  /// searches for this user. Off on any failure — the picker then hides itself
  /// on a day with no headlines (the web's `useNewsStatus`).
  PlannerNewsStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerNewsStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerNewsStatusHash();

  @$internal
  @override
  $FutureProviderElement<NewsStatus> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<NewsStatus> create(Ref ref) {
    return plannerNewsStatus(ref);
  }
}

String _$plannerNewsStatusHash() => r'f74bc5ae9f03eee79de7a9800b09cbbd56ead4cd';

/// The latest note per day and action (refine, photo, image, news). Owned
/// here rather than by the sheet's widgets, so a note survives the sheet
/// being swiped away mid-call. Reset when the planner shows another week —
/// the notes are keyed by day index.

@ProviderFor(PlannerNotes)
final plannerNotesProvider = PlannerNotesProvider._();

/// The latest note per day and action (refine, photo, image, news). Owned
/// here rather than by the sheet's widgets, so a note survives the sheet
/// being swiped away mid-call. Reset when the planner shows another week —
/// the notes are keyed by day index.
final class PlannerNotesProvider
    extends $NotifierProvider<PlannerNotes, Map<String, PlannerNote>> {
  /// The latest note per day and action (refine, photo, image, news). Owned
  /// here rather than by the sheet's widgets, so a note survives the sheet
  /// being swiped away mid-call. Reset when the planner shows another week —
  /// the notes are keyed by day index.
  PlannerNotesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerNotesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerNotesHash();

  @$internal
  @override
  PlannerNotes create() => PlannerNotes();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, PlannerNote> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, PlannerNote>>(value),
    );
  }
}

String _$plannerNotesHash() => r'cb3e3e9f409dc14184349cef0e0168f0c8161d0a';

/// The latest note per day and action (refine, photo, image, news). Owned
/// here rather than by the sheet's widgets, so a note survives the sheet
/// being swiped away mid-call. Reset when the planner shows another week —
/// the notes are keyed by day index.

abstract class _$PlannerNotes extends $Notifier<Map<String, PlannerNote>> {
  Map<String, PlannerNote> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<Map<String, PlannerNote>, Map<String, PlannerNote>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, PlannerNote>, Map<String, PlannerNote>>,
              Map<String, PlannerNote>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Plexa's one question per day, when "Write it for me" found no real story
/// for a SLAY day (409/400 `NO_IDEA`) — "Set up your week" then answers it in
/// the chat Write. Cleared with the week.

@ProviderFor(PlannerSetupQuestions)
final plannerSetupQuestionsProvider = PlannerSetupQuestionsProvider._();

/// Plexa's one question per day, when "Write it for me" found no real story
/// for a SLAY day (409/400 `NO_IDEA`) — "Set up your week" then answers it in
/// the chat Write. Cleared with the week.
final class PlannerSetupQuestionsProvider
    extends $NotifierProvider<PlannerSetupQuestions, Map<int, String>> {
  /// Plexa's one question per day, when "Write it for me" found no real story
  /// for a SLAY day (409/400 `NO_IDEA`) — "Set up your week" then answers it in
  /// the chat Write. Cleared with the week.
  PlannerSetupQuestionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerSetupQuestionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerSetupQuestionsHash();

  @$internal
  @override
  PlannerSetupQuestions create() => PlannerSetupQuestions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, String>>(value),
    );
  }
}

String _$plannerSetupQuestionsHash() =>
    r'85c3c220ae20da4e5cc96fcd7412d36faf5365f9';

/// Plexa's one question per day, when "Write it for me" found no real story
/// for a SLAY day (409/400 `NO_IDEA`) — "Set up your week" then answers it in
/// the chat Write. Cleared with the week.

abstract class _$PlannerSetupQuestions extends $Notifier<Map<int, String>> {
  Map<int, String> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Map<int, String>, Map<int, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<int, String>, Map<int, String>>,
              Map<int, String>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The image mode asked for on each day while its image is being made, so the
/// button that asked shows "Creating…" (the web's `pendingMode`). Set and
/// cleared by [PlannerController.makeImage].

@ProviderFor(PlannerImageAsked)
final plannerImageAskedProvider = PlannerImageAskedProvider._();

/// The image mode asked for on each day while its image is being made, so the
/// button that asked shows "Creating…" (the web's `pendingMode`). Set and
/// cleared by [PlannerController.makeImage].
final class PlannerImageAskedProvider
    extends $NotifierProvider<PlannerImageAsked, Map<int, SlotImageMode>> {
  /// The image mode asked for on each day while its image is being made, so the
  /// button that asked shows "Creating…" (the web's `pendingMode`). Set and
  /// cleared by [PlannerController.makeImage].
  PlannerImageAskedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerImageAskedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerImageAskedHash();

  @$internal
  @override
  PlannerImageAsked create() => PlannerImageAsked();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, SlotImageMode> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, SlotImageMode>>(value),
    );
  }
}

String _$plannerImageAskedHash() => r'1e7fcbaebfbaf04585102cf937ce3e361b8cc825';

/// The image mode asked for on each day while its image is being made, so the
/// button that asked shows "Creating…" (the web's `pendingMode`). Set and
/// cleared by [PlannerController.makeImage].

abstract class _$PlannerImageAsked extends $Notifier<Map<int, SlotImageMode>> {
  Map<int, SlotImageMode> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<Map<int, SlotImageMode>, Map<int, SlotImageMode>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<int, SlotImageMode>, Map<int, SlotImageMode>>,
              Map<int, SlotImageMode>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The 10-minute signed preview of a photo uploaded this session, per day.
/// Shown, never stored on the server or reused after the week changes.

@ProviderFor(PlannerPhotoPreviews)
final plannerPhotoPreviewsProvider = PlannerPhotoPreviewsProvider._();

/// The 10-minute signed preview of a photo uploaded this session, per day.
/// Shown, never stored on the server or reused after the week changes.
final class PlannerPhotoPreviewsProvider
    extends $NotifierProvider<PlannerPhotoPreviews, Map<int, String>> {
  /// The 10-minute signed preview of a photo uploaded this session, per day.
  /// Shown, never stored on the server or reused after the week changes.
  PlannerPhotoPreviewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plannerPhotoPreviewsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plannerPhotoPreviewsHash();

  @$internal
  @override
  PlannerPhotoPreviews create() => PlannerPhotoPreviews();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, String>>(value),
    );
  }
}

String _$plannerPhotoPreviewsHash() =>
    r'2bdbfd0f4bd82b21f7132ff82dd26b4845ae33f1';

/// The 10-minute signed preview of a photo uploaded this session, per day.
/// Shown, never stored on the server or reused after the week changes.

abstract class _$PlannerPhotoPreviews extends $Notifier<Map<int, String>> {
  Map<int, String> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Map<int, String>, Map<int, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<int, String>, Map<int, String>>,
              Map<int, String>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
