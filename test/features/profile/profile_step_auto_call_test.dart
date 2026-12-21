import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/router/auth_gate.dart';
import 'package:plexaverse/features/profile/application/profile_level_controllers.dart';
import 'package:plexaverse/features/profile/data/profile_steps_repository.dart';

/// The step's automatic call (the headline's grade, the banner's lines) is
/// made once an India day, as the web's step memo keeps it — leaving the
/// step and coming back never spends another of the day's free calls.
void main() {
  Future<ProviderContainer> make(FakeProfileStepsRepository repo) async {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        profileStepsRepositoryProvider.overrideWithValue(repo),
        authGateProvider.overrideWith(
          (Ref ref) async => const AuthGate(signedIn: true),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(authGateProvider.future);
    return c;
  }

  test('the automatic grade runs once a day; a tap still grades', () async {
    final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
      latency: Duration.zero,
    );
    final ProviderContainer c = await make(repo);
    final ProfileStepActions a = c.read(
      profileStepActionsProvider('headline').notifier,
    );
    expect(await a.grade(null, true), isNotNull);
    expect(await a.grade(null, true), isNull);
    expect(repo.writes.where((String w) => w == 'grade'), hasLength(1));
    expect(c.read(profileStepActionsProvider('headline')).grade, isNotNull);
    expect(await a.grade(null), isNotNull);
    expect(repo.writes.where((String w) => w == 'grade'), hasLength(2));
  });

  test('the banner lines are kept and not drafted again', () async {
    final FakeProfileStepsRepository repo = FakeProfileStepsRepository(
      latency: Duration.zero,
    );
    final ProviderContainer c = await make(repo);
    final ProfileStepActions a = c.read(
      profileStepActionsProvider('banner').notifier,
    );
    expect(await a.draftBanner(auto: true), isNotNull);
    expect(await a.draftBanner(auto: true), isNull);
    expect(repo.writes.where((String w) => w == 'draft:banner'), hasLength(1));
    expect(c.read(profileStepActionsProvider('banner')).banner, isNotEmpty);
  });

  test('indiaDayKey turns at midnight India time', () {
    expect(indiaDayKey(DateTime.utc(2026, 12, 21, 18, 29)), '2026-12-21');
    expect(indiaDayKey(DateTime.utc(2026, 12, 21, 18, 30)), '2026-12-22');
  });
}
