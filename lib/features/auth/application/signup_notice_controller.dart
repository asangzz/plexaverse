import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/signup_notice_repository.dart';
import '../domain/signup_notice.dart';

part 'signup_notice_controller.g.dart';

/// What the sign-up screens show for where the caller is (CLAUDE.md §12a).
/// Read once per visit to the signed-out screen; never an error — a failed
/// read is India's box.
@riverpod
Future<SignupNotice> signupNotice(Ref ref) =>
    ref.watch(signupNoticeRepositoryProvider).read();
