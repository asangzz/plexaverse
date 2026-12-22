import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Riverpod 3 pauses a provider nobody listens to, and `ref.read` is not a
/// listen: the foreground-push ingestor sat paused and a push that arrived
/// with the app open was dropped (found on a phone, 22 Dec 2026). The app
/// root must hold a listener on it for the app's whole life.
void main() {
  test('the app root keeps the foreground-push ingestor listened', () {
    final String root = File(
      'lib/bootstrap/plexaverse_app.dart',
    ).readAsStringSync();
    expect(
      RegExp(
        r'listenManual<void>\(\s*notificationIngestorProvider',
      ).hasMatch(root),
      isTrue,
    );
  });
}
