import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/failure.dart';
import 'package:plexaverse/features/planner/application/planner_month.dart';
import 'package:plexaverse/features/planner/domain/plan_slot.dart';
import 'package:plexaverse/features/planner/domain/planner_repository.dart';
import 'package:plexaverse/features/planner/presentation/pages/planner_page.dart';
import 'package:plexaverse/features/posts/domain/post_library_repository.dart';

const WeekPlan _plan = WeekPlan(id: 'plan-1', weekNumber: 3, season: 1);

DioException _refused(Failure failure) => DioException(
  requestOptions: RequestOptions(path: '/posts/p1/publish'),
  type: DioExceptionType.badResponse,
  error: failure,
);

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
  Object? publishError;
  bool failAfterFirst = false;
  final List<({PostLibraryStatus? status, DateTime? at, bool clear})> updates =
      <({PostLibraryStatus? status, DateTime? at, bool clear})>[];

  @override
  Future<String?> publish(String id) async {
    if (publishError case final Object e) throw e;
    return null;
  }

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
  group('publishOutcomeOf', () {
    test('a review hold keeps the server reason as it is', () {
      const String reason =
          '$kReviewHoldMessagePrefix: The hook is too long. Edit it, then '
          'publish.';
      final PublishOutcome o = publishOutcomeOf(
        _refused(
          const ValidationFailure(
            message: reason,
            errorCode: 'VALIDATION_FAILED',
          ),
        ),
      );
      expect(o, isA<PublishHeld>());
      expect((o as PublishHeld).reason, reason);
      expect(publishToastFor(o), reason);
    });

    test('a hold that mentions "expired" is still a hold', () {
      final PublishOutcome o = publishOutcomeOf(
        _refused(
          const ValidationFailure(
            message: '$kReviewHoldMessagePrefix: the claim has expired.',
          ),
        ),
      );
      expect(o, isA<PublishHeld>());
    });

    test('an expired LinkedIn token asks for a reconnect', () {
      final PublishOutcome o = publishOutcomeOf(
        _refused(
          const ValidationFailure(
            message: 'LinkedIn access was revoked.',
            errorCode: 'LINKEDIN_TOKEN_EXPIRED',
          ),
        ),
      );
      expect(o, isA<PublishReconnect>());
      expect(publishToastFor(o), contains('Reconnect it'));
    });

    test('any other refusal shows the server reason, not "network"', () {
      final PublishOutcome o = publishOutcomeOf(
        _refused(
          const ServerFailure(
            message: 'LinkedIn rejected the post.',
            statusCode: 502,
          ),
        ),
      );
      expect(o, isA<PublishFailed>());
      final String text = publishToastFor(o);
      expect(text, 'Publish failed — LinkedIn rejected the post.');
      expect(text, isNot(contains('network')));
    });

    test('no answer at all is a network error', () {
      final PublishOutcome o = publishOutcomeOf(
        _refused(const NetworkFailure()),
      );
      expect(o, isA<PublishNetworkError>());
      expect(publishToastFor(o), contains('network error'));
    });

    test('a timeout is not called a network error', () {
      final PublishOutcome o = publishOutcomeOf(
        _refused(const TimeoutFailure()),
      );
      expect(o, isA<PublishTimedOut>());
      expect(publishToastFor(o), isNot(contains('network')));
    });

    test('a non-Failure error gives a plain retry', () {
      final PublishOutcome o = publishOutcomeOf(StateError('x'));
      expect(o, isA<PublishFailed>());
      expect(publishToastFor(o), 'Publish failed. Please try again.');
    });
  });

  group('PlannerMonthActions.publish', () {
    test('marks the day published on success', () async {
      final _Planner planner = _Planner();
      expect(
        await PlannerMonthActions(planner, _Posts()).publish(_plan, 0, 'p1'),
        isA<PublishDone>(),
      );
      expect(planner.slotWrites, <SlotStatus?>[SlotStatus.published]);
    });

    test('a refusal is an outcome, and the slot is left alone', () async {
      final _Planner planner = _Planner();
      final _Posts posts = _Posts()
        ..publishError = _refused(
          const ValidationFailure(message: '$kReviewHoldMessagePrefix: x'),
        );
      expect(
        await PlannerMonthActions(planner, posts).publish(_plan, 0, 'p1'),
        isA<PublishHeld>(),
      );
      expect(planner.slotWrites, isEmpty);
    });
  });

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
