import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/auth/domain/signup_notice.dart';

/// GET /api/mobile/v1/auth/signup-notice, read as the server sends it.
void main() {
  test('India: the box, the India line', () {
    final SignupNotice n = SignupNotice.fromJson(<String, dynamic>{
      'privacyRegion': 'IN',
      'noticeRequired': true,
      'noticeVersion': '2026-10-31',
      'aiProvidersLine': kAiProvidersLineIndia,
    });
    expect(n.noticeRequired, isTrue);
    expect(n.privacyRegion, 'IN');
    expect(n.aiProvidersLine, kAiProvidersLineIndia);
    expect(n.noticeVersion, '2026-10-31');
  });

  test('outside India: no box, the server\'s line', () {
    final SignupNotice n = SignupNotice.fromJson(<String, dynamic>{
      'privacyRegion': 'INTL',
      'noticeRequired': false,
      'aiProvidersLine':
          'This includes sending your content to our AI providers.',
    });
    expect(n.noticeRequired, isFalse);
    expect(n.privacyRegion, 'INTL');
    expect(n.aiProvidersLine, kAiProvidersLineIntl);
  });

  test('anything unreadable reads as the box (the safe default)', () {
    final SignupNotice n = SignupNotice.fromJson(<String, dynamic>{});
    expect(n.noticeRequired, isTrue);
    expect(n.aiProvidersLine, kAiProvidersLineIndia);
  });
}
