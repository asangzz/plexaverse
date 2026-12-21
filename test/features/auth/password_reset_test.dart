import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plexaverse/features/auth/application/password_reset_controller.dart';
import 'package:plexaverse/features/auth/data/password_reset_repository.dart';
import 'package:plexaverse/features/auth/domain/password_reset.dart';
import 'package:plexaverse/features/auth/presentation/pages/reset_password_page.dart';

class _Repo implements PasswordResetRepository {
  final List<String> sent = <String>[];
  PasswordResetRefusal? refuse;

  @override
  Future<void> requestLink(String email) async {
    final PasswordResetRefusal? r = refuse;
    if (r != null) throw r;
    sent.add(email);
  }
}

void main() {
  late _Repo repo;
  setUp(() => repo = _Repo());

  Future<void> pump(WidgetTester tester, {String email = ''}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [passwordResetRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(home: ResetPasswordPage(initialEmail: email)),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('looksLikeEmail', () {
    expect(looksLikeEmail('riya@example.com'), isTrue);
    expect(looksLikeEmail('riya@example'), isFalse);
    expect(looksLikeEmail(''), isFalse);
  });

  testWidgets('sends the link and says so, without saying if the account '
      'exists', (WidgetTester tester) async {
    await pump(tester, email: 'riya@example.com ');
    expect(find.text('Reset your password'), findsOneWidget);
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(repo.sent, <String>['riya@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
    expect(
      find.text(
        'If an account uses riya@example.com, we have sent it a link to set '
        'a new password. The link works for 30 minutes.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Did not get it? Send it again'));
    await tester.pumpAndSettle();
    expect(repo.sent, hasLength(2));
  });

  testWidgets('a bad email is caught before sending', (
    WidgetTester tester,
  ) async {
    await pump(tester, email: 'riya');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(repo.sent, isEmpty);
    expect(find.text('Enter the email you sign in with.'), findsOneWidget);
  });

  testWidgets('too many requests says to wait', (WidgetTester tester) async {
    repo.refuse = PasswordResetRefusal.tooMany;
    await pump(tester, email: 'riya@example.com');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();
    expect(find.text('Too many requests.'), findsOneWidget);
    expect(find.text('Reset your password'), findsOneWidget);
  });

  test('the controller ignores a resend while one is going', () async {
    final ProviderContainer c = ProviderContainer(
      overrides: [passwordResetRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final ProviderSubscription<PasswordResetState> hold = c.listen(
      passwordResetControllerProvider,
      (_, _) {},
    );
    addTearDown(hold.close);
    await c.read(passwordResetControllerProvider.notifier).send('a@b.co');
    expect(c.read(passwordResetControllerProvider), isA<PasswordResetSent>());
  });
}
