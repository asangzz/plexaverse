import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/platform/image_picking.dart';
import 'package:plexaverse/features/studio/application/studio_editor_controller.dart';
import 'package:plexaverse/features/studio/application/studio_editor_state.dart';
import 'package:plexaverse/features/studio/data/studio_repositories.dart';
import 'package:plexaverse/features/studio/domain/studio_design.dart';

class _Picker implements ImagePickingService {
  _Picker(this.result);

  final ImagePickResult result;

  @override
  Future<ImagePickResult> pick(ImageSourceKind source) async => result;

  @override
  Future<List<PickedImage>> pickMany({
    required int limit,
    double? maxEdge,
  }) async => const <PickedImage>[];
}

/// A photo from this phone goes on the layer as a data URL, as the web's
/// Studio puts an uploaded file on (`readAsDataURL`).
void main() {
  const String design = 'mock-design-1';
  const String hero = 'hero';

  Future<ProviderContainer> open(ImagePickResult result) async {
    final ProviderContainer c = ProviderContainer(
      overrides: <Override>[
        studioRepositoryProvider.overrideWithValue(FakeStudioRepository()),
        imagePickingProvider.overrideWithValue(_Picker(result)),
      ],
    );
    addTearDown(c.dispose);
    c.listen(studioEditorProvider(design), (_, _) {});
    await c.read(studioEditorProvider(design).future);
    return c;
  }

  StudioEditorState state(ProviderContainer c) =>
      c.read(studioEditorProvider(design)).requireValue;

  String? heroUrl(ProviderContainer c) => state(
    c,
  ).data.elements.firstWhere((StudioElement e) => e.id == hero).imageUrl;

  test('a chosen photo is put on the layer as a data URL', () async {
    final ProviderContainer c = await open(
      PickedImage(bytes: Uint8List.fromList(<int>[1, 2, 3]), name: 'a.png'),
    );
    final bool ok = await c
        .read(studioEditorProvider(design).notifier)
        .swapImageFromPhone(hero);

    expect(ok, isTrue);
    expect(heroUrl(c), 'data:image/png;base64,AQID');
    expect(state(c).dirty, isTrue);
  });

  test('a dismissed picker changes nothing and says nothing', () async {
    final ProviderContainer c = await open(const ImagePickCancelled());
    final String? before = heroUrl(c);
    final bool ok = await c
        .read(studioEditorProvider(design).notifier)
        .swapImageFromPhone(hero);

    expect(ok, isFalse);
    expect(heroUrl(c), before);
    expect(state(c).swapError, isNull);
  });

  test('a picker that fails says so', () async {
    final ProviderContainer c = await open(const ImagePickFailure());
    final bool ok = await c
        .read(studioEditorProvider(design).notifier)
        .swapImageFromPhone(hero);

    expect(ok, isFalse);
    expect(state(c).swapError, 'Could not open your photos.');
  });
}
