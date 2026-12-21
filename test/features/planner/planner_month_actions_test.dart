import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/application/planner_month.dart';
import 'package:plexaverse/features/planner/domain/plan_slot.dart';
import 'package:plexaverse/features/planner/domain/planner_repository.dart';
import 'package:plexaverse/features/posts/domain/post_library_repository.dart';

const WeekPlan _plan = WeekPlan(id: 'plan-1', weekNumber: 3, season: 1);

class _Planner implements PlannerRepository {
  bool failSlot = false;
  final List<SlotStatus?> slotWrites = <SlotStatus?>[];

  @override
  Future<WeekPlan> updateSlot({
    required String planId,
    required int slotIndex,
    String? title,
    bool? titleEditedByUser,
    SlotStatus? status,
    String? posterTag,
  }) async {
    slotWrites.add(status);
    if (failSlot) throw StateError('slot write failed');
    return _plan;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Posts implements PostLibraryRepository {
  bool failAfterFirst = false;
  final List<({PostLibraryStatus? status, DateTime? at, bool clear})> updates =
      <({PostLibraryStatus? status, DateTime? at, bool clear})>[];

  @override
  Future<LibraryPost> update(
    String id, {
    String? title,
    String? content,
    PostLibraryStatus? status,
    DateTime? scheduledFor,
    bool clearSchedule = false,
  }) async {
    updates.add((status: status, at: scheduledFor, clear: clearSchedule));
    if (failAfterFirst && updates.length > 1) throw StateError('rollback');
    return LibraryPost(id: id, createdAt: DateTime(2026, 12, 20));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('PlannerMonthActions.backToDraft', () {
    test('a failed slot write puts the post back to approved at its time, '
        'then rethrows', () async {
      final _Planner planner = _Planner()..failSlot = true;
      final DateTime at = DateTime(2026, 12, 23, 9);
      final _Posts posts = _Posts();
      final PlannerMonthActions actions = PlannerMonthActions(planner, posts);
      await expectLater(
        actions.backToDraft(_plan, 2, 'p1', scheduledFor: at),
        throwsA(isA<StateError>()),
      );
      expect(posts.updates.map((u) => u.status), <PostLibraryStatus?>[
        PostLibraryStatus.draft,
        PostLibraryStatus.approved,
      ]);
      expect(posts.updates.first.clear, isTrue);
      expect(posts.updates.last.at, at);
    });

    test('a failed rollback still rethrows the slot error', () async {
      final _Planner planner = _Planner()..failSlot = true;
      final _Posts posts = _Posts()..failAfterFirst = true;
      await expectLater(
        PlannerMonthActions(planner, posts).backToDraft(_plan, 0, 'p1'),
        throwsA(isA<StateError>()),
      );
      expect(posts.updates, hasLength(2));
    });

    test('no rollback when the slot write lands', () async {
      final _Posts posts = _Posts();
      await PlannerMonthActions(_Planner(), posts).backToDraft(_plan, 0, 'p1');
      expect(posts.updates.map((u) => u.status), <PostLibraryStatus?>[
        PostLibraryStatus.draft,
      ]);
    });
  });
}
