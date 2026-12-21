import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/engagement/application/engagement_controllers.dart';
import 'package:plexaverse/features/engagement/data/engagement_repositories.dart';
import 'package:plexaverse/features/engagement/domain/engagement_repository.dart';

class _Refusing extends FakeEngagementRepository {
  @override
  Future<CommentBatch> generateComments({
    String? topic,
    bool force = false,
  }) async => throw const EngagementFailure(EngagementBlock.needsPlan);
}

class _Repo extends FakeEngagementRepository {
  final List<bool> commentForces = <bool>[];
  final List<bool> connectionForces = <bool>[];
  bool refuse = false;

  @override
  Future<CommentBatch> generateComments({
    String? topic,
    bool force = false,
  }) async {
    commentForces.add(force);
    if (force && refuse) {
      throw const EngagementFailure(
        EngagementBlock.limitReached,
        message: 'You have used today’s comment sets.',
      );
    }
    return super.generateComments(topic: topic, force: force);
  }

  @override
  Future<ConnectionBatch> findConnections({bool force = false}) async {
    connectionForces.add(force);
    return super.findConnections(force: force);
  }
}

/// The web's "New set" asks for a different batch with `force`; a plain open
/// replays the day's batch.
void main() {
  ProviderContainer make(_Repo repo) {
    final ProviderContainer c = ProviderContainer(
      overrides: [engagementRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('comments: New set sends force and replaces the set', () async {
    final _Repo repo = _Repo();
    final ProviderContainer c = make(repo);
    c.listen(commentsControllerProvider(null), (_, _) {});
    await c.read(commentsControllerProvider(null).future);

    final String? failure = await c
        .read(commentsControllerProvider(null).notifier)
        .newSet();

    expect(failure, isNull);
    expect(repo.commentForces, <bool>[false, true]);
    expect(c.read(commentsControllerProvider(null)).value?.cached, isFalse);
  });

  test(
    'comments: a refused New set keeps the current set and says why',
    () async {
      final _Repo repo = _Repo()..refuse = true;
      final ProviderContainer c = make(repo);
      c.listen(commentsControllerProvider(null), (_, _) {});
      final CommentBatch before = await c.read(
        commentsControllerProvider(null).future,
      );

      final String? failure = await c
          .read(commentsControllerProvider(null).notifier)
          .newSet();

      expect(failure, 'You have used today’s comment sets.');
      expect(c.read(commentsControllerProvider(null)).value, before);
    },
  );

  test('connections: New set sends force', () async {
    final _Repo repo = _Repo();
    final ProviderContainer c = make(repo);
    c.listen(connectionsControllerProvider, (_, _) {});
    await c.read(connectionsControllerProvider.future);

    await c.read(connectionsControllerProvider.notifier).newSet();

    expect(repo.connectionForces, <bool>[false, true]);
  });

  test('a refusal on open reaches the page as itself, not wrapped', () async {
    final ProviderContainer c = ProviderContainer(
      overrides: [engagementRepositoryProvider.overrideWithValue(_Refusing())],
      // As the app's root container (bootstrap.dart): Riverpod's own retry is
      // off, so a refusal settles the future instead of retrying forever.
      retry: (int _, Object _) => null,
    );
    addTearDown(c.dispose);
    c.listen(commentsControllerProvider(null), (_, _) {});
    await expectLater(
      c.read(commentsControllerProvider(null).future),
      throwsA(
        isA<EngagementFailure>().having(
          (EngagementFailure f) => f.kind,
          'kind',
          EngagementBlock.needsPlan,
        ),
      ),
    );
  });
}
