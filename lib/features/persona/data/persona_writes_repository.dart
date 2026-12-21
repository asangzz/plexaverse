import 'package:dio/dio.dart' show DioMediaType, FormData, MultipartFile;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/platform/image_picking.dart' show PickedImage;
import '../domain/persona_entities.dart';
import '../domain/reach_reading.dart';
import 'persona_repositories.dart';

/// The writes the web's persona page makes beyond [PersonaRepository]'s:
/// the Substance Bank's add and remove, the reach screenshot read and the
/// confirmed reading (also "The reach you saw" on a published post).
///
/// Its own seam so the fakes other screens' tests write of
/// `PersonaRepository` keep compiling.
abstract class PersonaWritesRepository {
  /// `POST /substance` — one piece of real material. [kind] is one of the
  /// web's kinds; [happenedAt] a date, optional.
  Future<SubstanceItem> addMaterial({
    required String text,
    required String kind,
    DateTime? happenedAt,
  });

  /// `DELETE /substance/<id>`.
  Future<void> removeMaterial(String id);

  /// `POST /persona/reach/parse` — a proposal, never saved.
  Future<ParsedReach> parseReachScreenshots(List<PickedImage> images);

  /// `POST /persona/reach/reading`.
  Future<void> recordReading(ReachReadingInput input);
}

class ApiPersonaWritesRepository implements PersonaWritesRepository {
  const ApiPersonaWritesRepository(this._client);

  final DioClient _client;

  @override
  Future<SubstanceItem> addMaterial({
    required String text,
    required String kind,
    DateTime? happenedAt,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.substance,
      data: <String, dynamic>{
        'text': text,
        'kind': kind,
        'source': 'manual',
        if (happenedAt != null)
          'happenedAt':
              '${happenedAt.year.toString().padLeft(4, '0')}-'
              '${happenedAt.month.toString().padLeft(2, '0')}-'
              '${happenedAt.day.toString().padLeft(2, '0')}',
      },
    );
    final Map<String, dynamic>? data = response.data;
    if (data == null) throw StateError('substance POST returned no body');
    return SubstanceItem.fromJson(data);
  }

  @override
  Future<void> removeMaterial(String id) =>
      _client.delete<Map<String, dynamic>>(ApiPaths.substanceItem(id));

  @override
  Future<ParsedReach> parseReachScreenshots(List<PickedImage> images) async {
    final FormData form = FormData();
    for (final PickedImage image in images) {
      form.files.add(
        MapEntry<String, MultipartFile>(
          'files',
          MultipartFile.fromBytes(
            image.bytes,
            filename: image.name,
            contentType: DioMediaType.parse(image.mimeType),
          ),
        ),
      );
    }
    final response = await _client.sendMultipart<Map<String, dynamic>>(
      ApiPaths.personaReachParse,
      form,
    );
    return ParsedReach.fromJson(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<void> recordReading(ReachReadingInput input) =>
      _client.post<Map<String, dynamic>>(
        ApiPaths.personaReachReading,
        data: input.toJson(),
      );
}

/// The mock flavor's writes: obviously-sample answers, nothing kept beyond
/// the material list itself.
class FakePersonaWritesRepository implements PersonaWritesRepository {
  FakePersonaWritesRepository([this._bank]);

  /// The mock persona the page reads, so an add or a remove shows in its
  /// list. Null in tests that only look at what was sent.
  final FakePersonaRepository? _bank;

  final List<SubstanceItem> added = <SubstanceItem>[];
  final List<ReachReadingInput> readings = <ReachReadingInput>[];

  @override
  Future<SubstanceItem> addMaterial({
    required String text,
    required String kind,
    DateTime? happenedAt,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final SubstanceItem item = SubstanceItem(
      id: 'mock-material-${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      text: text,
      source: 'manual',
      happenedAt: happenedAt,
      hasNumber: RegExp(r'\d').hasMatch(text),
    );
    added.add(item);
    _bank?.addMaterial(item);
    return item;
  }

  @override
  Future<void> removeMaterial(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    added.removeWhere((SubstanceItem i) => i.id == id);
    _bank?.removeMaterial(id);
  }

  @override
  Future<ParsedReach> parseReachScreenshots(List<PickedImage> images) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return const ParsedReach(impressions: 1234, reactions: 56, comments: 7);
  }

  @override
  Future<void> recordReading(ReachReadingInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    readings.add(input);
  }
}

final Provider<PersonaWritesRepository> personaWritesRepositoryProvider =
    Provider<PersonaWritesRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      if (useFake && !kReleaseMode) {
        final Object persona = ref.watch(personaRepositoryProvider);
        return FakePersonaWritesRepository(
          persona is FakePersonaRepository ? persona : null,
        );
      }
      return ApiPersonaWritesRepository(ref.watch(dioClientProvider));
    });
