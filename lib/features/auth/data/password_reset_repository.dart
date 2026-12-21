import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../domain/password_reset.dart';

/// The mobile twin of the web's reset request.
const String kPasswordResetRequestPath = '/auth/password-reset/request';

class ApiPasswordResetRepository implements PasswordResetRepository {
  const ApiPasswordResetRepository(this._client);

  final DioClient _client;

  @override
  Future<void> requestLink(String email) async {
    try {
      await _client.post<Map<String, dynamic>>(
        kPasswordResetRequestPath,
        data: <String, dynamic>{'email': email.trim()},
      );
    } on DioException catch (e) {
      final Object? f = e.error;
      if (e.response?.statusCode == 429) throw PasswordResetRefusal.tooMany;
      if (f is ValidationFailure ||
          (f is ClientFailure && e.response?.statusCode == 400)) {
        throw const PasswordResetRefusal(
          'Check the email.',
          'Enter the email you sign in with.',
          field: true,
        );
      }
      if (f is NetworkFailure || f is TimeoutFailure) {
        throw PasswordResetRefusal.offline;
      }
      throw const PasswordResetRefusal(
        'That did not go through.',
        'Try again in a moment.',
      );
    }
  }
}

/// The mock flavor: always "sent".
class FakePasswordResetRepository implements PasswordResetRepository {
  const FakePasswordResetRepository();

  @override
  Future<void> requestLink(String email) async {}
}

final Provider<PasswordResetRepository> passwordResetRepositoryProvider =
    Provider<PasswordResetRepository>((Ref ref) {
      if (ref.watch(useFakeBackendProvider) && !kReleaseMode) {
        return const FakePasswordResetRepository();
      }
      return ApiPasswordResetRepository(ref.watch(dioClientProvider));
    });
