import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/auth/domain/auth_repository.dart';
import 'package:plexaverse/features/auth/presentation/widgets/consent_block.dart';

void main() {
  test('the Google sheet words its optional rows as the web sign-up does', () {
    // The server's PURPOSE_LABELS are the Settings words; the sign-up (web
    // LoginClient and ConsentStepClient) says them in the first person.
    expect(
      signUpPurposeLabel(
        const ConsentPurposeOption(
          purpose: 'style_learning',
          label:
              'Read your existing LinkedIn posts to learn your writing voice',
          required_: false,
        ),
      ),
      'Read my existing LinkedIn posts so drafts sound like me.',
    );
    expect(
      signUpPurposeLabel(
        const ConsentPurposeOption(
          purpose: 'marketing',
          label: 'Send product updates and tips',
          required_: false,
        ),
      ),
      'Send me product updates and tips.',
    );
    // A purpose the sign-up does not word keeps the server's label.
    expect(
      signUpPurposeLabel(
        const ConsentPurposeOption(
          purpose: 'auto_publish',
          label: 'Publish to LinkedIn on your behalf on a schedule',
          required_: false,
        ),
      ),
      'Publish to LinkedIn on your behalf on a schedule',
    );
  });
}
