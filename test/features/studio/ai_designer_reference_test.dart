import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/platform/image_picking.dart';
import 'package:plexaverse/features/studio/application/studio_editor_controller.dart';
import 'package:plexaverse/features/studio/data/studio_repositories.dart';
import 'package:plexaverse/features/studio/domain/ai_designer.dart';
import 'package:plexaverse/features/studio/domain/studio_design.dart';

class _Picker implements ImagePickingService {
  int asked = 0;
  double? edge;

  @override
  Future<ImagePickResult> pick(ImageSourceKind source) async =>
      const ImagePickCancelled();

  @override
  Future<List<PickedImage>> pickMany({
    required int limit,
    double? maxEdge,
  }) async {
    asked = limit;
    edge = maxEdge;
    return List<PickedImage>.generate(
      limit < 3 ? limit : 3,
      (int i) =>
          PickedImage(bytes: Uint8List.fromList(<int>[i]), name: 'r$i.jpg'),
    );
  }
}

class _Repo extends FakeStudioRepository {
  List<AiDesignerTurn>? sent;

  @override
  Future<AiDesignerReply> askDesigner({
    required List<AiDesignerTurn> history,
    required StudioCanvas canvas,
    StudioDesignData? currentDesign,
  }) async {
    sent = history;
    return const AiDesignerReply(message: 'ok');
  }
}

/// Reference images go with an AI Designer turn as the web's do: up to four,
/// as data URLs on the user's message.
void main() {
  const String design = 'd1';

  test('attach up to four, send them, and the tray empties', () async {
    final _Picker picker = _Picker();
    final _Repo repo = _Repo();
    final ProviderContainer c = ProviderContainer(
      overrides: <Override>[
        studioRepositoryProvider.overrideWithValue(repo),
        imagePickingProvider.overrideWithValue(picker),
      ],
    );
    addTearDown(c.dispose);
    c.listen(aiDesignerAttachmentsProvider(design), (_, _) {});
    c.listen(aiDesignerProvider(design), (_, _) {});

    final AiDesignerAttachments tray = c.read(
      aiDesignerAttachmentsProvider(design).notifier,
    );
    await tray.pick();
    expect(picker.asked, 4);
    // The web compresses references to 1024px; so does the app.
    expect(picker.edge, 1024);
    await tray.pick();
    expect(picker.asked, 1);
    expect(c.read(aiDesignerAttachmentsProvider(design)), hasLength(4));
    expect(tray.isFull, isTrue);

    tray.remove(0);
    expect(c.read(aiDesignerAttachmentsProvider(design)), hasLength(3));

    await c
        .read(aiDesignerProvider(design).notifier)
        .send('', canvas: const StudioCanvas(), images: tray.take());

    final AiDesignerTurn user = repo.sent!.single;
    expect(user.content, '(see attached reference)');
    expect(user.images, hasLength(3));
    expect(user.images.first, startsWith('data:image/jpeg;base64,'));
    expect(c.read(aiDesignerAttachmentsProvider(design)), isEmpty);
  });

  test('nothing typed and nothing attached sends nothing', () async {
    final _Repo repo = _Repo();
    final ProviderContainer c = ProviderContainer(
      overrides: <Override>[studioRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.listen(aiDesignerProvider(design), (_, _) {});
    await c
        .read(aiDesignerProvider(design).notifier)
        .send('  ', canvas: const StudioCanvas());
    expect(repo.sent, isNull);
  });
}
