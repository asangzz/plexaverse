import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/platform/notifications_service.dart';
import 'package:plexaverse/core/router/auth_gate.dart';
import 'package:plexaverse/core/storage/session_store.dart';
import 'package:plexaverse/features/auth/application/app_lock_controller.dart';
import 'package:plexaverse/features/auth/application/sign_out_controller.dart';
import 'package:plexaverse/features/auth/data/auth_repository_providers.dart';
import 'package:plexaverse/features/auth/domain/auth_repository.dart';
import 'package:plexaverse/features/notifications/data/notification_repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Log out" forgets this phone for push FIRST, while the access token the
/// DELETE needs still holds — then the server logout, then the local wipe.
void main() {
  test('sign-out unregisters the push token before the session goes', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<String> order = <String>[];
    final ProviderContainer c = ProviderContainer(
      overrides: [
        notificationsServiceProvider.overrideWithValue(
          NotificationsService.fake(),
        ),
        notificationRepositoryProvider.overrideWithValue(_Repo(order)),
        authRepositoryProvider.overrideWithValue(_Auth(order)),
        sessionStoreProvider.overrideWithValue(_Session(order)),
        authGateProvider.overrideWith(
          (Ref ref) async => const AuthGate(signedIn: false),
        ),
        appLockProvider.overrideWith(_Unlocked.new),
      ],
    );
    addTearDown(c.dispose);

    await c.read(signOutControllerProvider.notifier).signOut();

    expect(order, <String>[
      'push:unregister ${NotificationsService.fakeToken}',
      'auth:signOut',
      'session:clear',
    ]);
  });
}

class _Repo extends MockNotificationRepository {
  _Repo(this.order);
  final List<String> order;

  @override
  Future<void> unregisterDevice(String token) async =>
      order.add('push:unregister $token');
}

class _Auth implements AuthRepository {
  _Auth(this.order);
  final List<String> order;

  @override
  Future<void> signOut() async => order.add('auth:signOut');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used here');
}

class _Session implements SessionStore {
  _Session(this.order);
  final List<String> order;

  @override
  Future<void> clear() async => order.add('session:clear');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used here');
}

class _Unlocked extends AppLock {
  @override
  Future<bool> build() async => false;
}
