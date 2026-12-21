import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/platform/image_sharing.dart';
import 'package:plexaverse/features/studio/application/studio_export_controller.dart';

class _Sharing implements ImageSharingService {
  _Sharing(this.result);

  final ShareResult result;
  final List<({String file, double width})> calls =
      <({String file, double width})>[];

  @override
  Future<ShareResult> shareWidgetPng({
    required GlobalKey boundaryKey,
    required String fileName,
    required double targetWidth,
    String? text,
  }) async {
    calls.add((file: fileName, width: targetWidth));
    return result;
  }

  @override
  Future<ShareResult> shareBytesFile({
    required Uint8List bytes,
    required String fileName,
    String? text,
  }) => throw UnimplementedError();

  @override
  Future<ShareResult> shareImageUrl({
    required String url,
    required String fileName,
    String? text,
  }) => throw UnimplementedError();

  @override
  Future<ShareResult> shareTextFile({
    required String contents,
    required String fileName,
    String? text,
  }) => throw UnimplementedError();
}

void main() {
  test('the design goes to the share sheet at its own width', () async {
    final _Sharing sharing = _Sharing(const ShareSucceeded());
    final ProviderContainer c = ProviderContainer(
      overrides: [imageSharingProvider.overrideWithValue(sharing)],
    );
    addTearDown(c.dispose);
    final StudioPngExportControllerProvider p =
        studioPngExportControllerProvider('d1');
    c.listen(p, (_, _) {});
    await c
        .read(p.notifier)
        .share(
          canvasKey: GlobalKey(),
          designName: 'Q3 Launch — Poster!',
          width: 1080,
        );
    expect(sharing.calls.single, (file: 'q3-launch-poster.png', width: 1080));
    expect(c.read(p).sharing, isFalse);
    expect(c.read(p).error, isNull);
  });

  test('a failed hand-over says so', () async {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        imageSharingProvider.overrideWithValue(
          _Sharing(const ShareFailed(message: 'Nothing to save yet.')),
        ),
      ],
    );
    addTearDown(c.dispose);
    final StudioPngExportControllerProvider p =
        studioPngExportControllerProvider('d1');
    c.listen(p, (_, _) {});
    await c
        .read(p.notifier)
        .share(canvasKey: GlobalKey(), designName: '', width: 100);
    expect(c.read(p).error, 'Nothing to save yet.');
  });
}
