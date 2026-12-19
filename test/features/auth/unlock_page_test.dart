import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/security/biometric_auth_service.dart';
import 'package:plexaverse/features/auth/presentation/pages/unlock_page.dart';

/// The unlock gate in the kit: it prompts on open, and a failed prompt is
/// said in words with both ways on still there.
class _FailingBiometrics extends BiometricAuthService {
  _FailingBiometrics(this.outcome);
  final BiometricOutcome outcome;
  int prompts = 0;

  @override
  Future<BiometricOutcome> authenticate({required String reason}) async {
    prompts++;
    return outcome;
  }
}

void main() {
  Future<_FailingBiometrics> pump(
    WidgetTester tester,
    BiometricOutcome outcome,
  ) async {
    final _FailingBiometrics bio = _FailingBiometrics(outcome);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          biometricAuthServiceProvider.overrideWithValue(bio),
        ],
        child: const MaterialApp(home: UnlockPage()),
      ),
    );
    await tester.pump();
    await tester.pump();
    return bio;
  }

  testWidgets('a failed prompt says so, and Unlock asks again', (
    WidgetTester tester,
  ) async {
    final _FailingBiometrics bio = await pump(
      tester,
      BiometricOutcome.canceled,
    );

    expect(bio.prompts, 1); // prompted on open
    expect(find.text('Locked'), findsOneWidget);
    expect(
      find.text('Unlock failed. Try again or log out instead.'),
      findsOneWidget,
    );
    expect(find.text('Log out instead'), findsOneWidget);

    await tester.tap(find.text('Unlock'));
    await tester.pump();
    expect(bio.prompts, 2);
  });

  testWidgets('locked out points to the password', (WidgetTester tester) async {
    await pump(tester, BiometricOutcome.lockedOut);
    expect(
      find.text(
        'Too many attempts. Try again later or log out to sign in with '
        'your password.',
      ),
      findsOneWidget,
    );
  });
}
