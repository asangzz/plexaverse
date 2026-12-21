import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/interceptors/auth_interceptor.dart';
import '../domain/signup_notice.dart';

/// No token: it is read before an account exists.
const String kSignupNoticePath = '/auth/signup-notice';

/// Reads what the sign-up must show for where the caller is.
abstract class SignupNoticeRepository {
  /// Never throws: a failed read is [SignupNotice.india] — the box, which
  /// the server accepts everywhere.
  Future<SignupNotice> read();
}

class ApiSignupNoticeRepository implements SignupNoticeRepository {
  const ApiSignupNoticeRepository(this._client);

  final DioClient _client;

  @override
  Future<SignupNotice> read() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        kSignupNoticePath,
        options: AuthInterceptor.skipAuth(),
      );
      final Map<String, dynamic>? data = response.data;
      return data == null ? SignupNotice.india : SignupNotice.fromJson(data);
    } on Object {
      return SignupNotice.india;
    }
  }
}

/// The mock flavor: India, the box (sample data).
class FakeSignupNoticeRepository implements SignupNoticeRepository {
  const FakeSignupNoticeRepository([this.notice = SignupNotice.india]);

  final SignupNotice notice;

  @override
  Future<SignupNotice> read() async => notice;
}

final Provider<SignupNoticeRepository> signupNoticeRepositoryProvider =
    Provider<SignupNoticeRepository>((Ref ref) {
      if (ref.watch(useFakeBackendProvider) && !kReleaseMode) {
        return const FakeSignupNoticeRepository();
      }
      return ApiSignupNoticeRepository(ref.watch(dioClientProvider));
    });
