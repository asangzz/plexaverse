import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';
import '../domain/page_tours.dart';

/// GET `{ seenGuides }`, POST `{ key }`, DELETE `?all=1` | `?key=` — the
/// mobile twin of the web's `/api/user/guides` (added 21 Dec 2026).
const String kUserGuidesPath = '/user/guides';

Set<String> _read(Object? body) {
  final Object? list = body is Map<String, dynamic> ? body['seenGuides'] : null;
  return list is List<dynamic> ? list.whereType<String>().toSet() : <String>{};
}

class ApiSeenGuidesRepository implements SeenGuidesRepository {
  const ApiSeenGuidesRepository(this._client);

  final DioClient _client;

  @override
  Future<Set<String>> fetch() async =>
      _read((await _client.get<dynamic>(kUserGuidesPath)).data);

  @override
  Future<Set<String>> markSeen(String key) async => _read(
    (await _client.post<dynamic>(
      kUserGuidesPath,
      data: <String, dynamic>{'key': key},
    )).data,
  );

  @override
  Future<Set<String>> reset({String? key}) async => _read(
    (await _client.delete<dynamic>(
      kUserGuidesPath,
      queryParameters: key == null
          ? <String, dynamic>{'all': '1'}
          : <String, dynamic>{'key': key},
    )).data,
  );
}

/// The mock flavor's record: in memory, empty at launch, so every tour plays
/// once per run.
class FakeSeenGuidesRepository implements SeenGuidesRepository {
  FakeSeenGuidesRepository([Set<String>? seen]) : _seen = seen ?? <String>{};

  final Set<String> _seen;

  @override
  Future<Set<String>> fetch() async => Set<String>.of(_seen);

  @override
  Future<Set<String>> markSeen(String key) async {
    _seen.add(key);
    return Set<String>.of(_seen);
  }

  @override
  Future<Set<String>> reset({String? key}) async {
    key == null ? _seen.clear() : _seen.remove(key);
    return Set<String>.of(_seen);
  }
}

/// Mock ↔ real on `useFakeBackend`; release builds never get the fake.
final seenGuidesRepositoryProvider = Provider<SeenGuidesRepository>((ref) {
  final bool useFake = ref.watch(useFakeBackendProvider);
  if (useFake && !kReleaseMode) return FakeSeenGuidesRepository();
  return ApiSeenGuidesRepository(ref.watch(dioClientProvider));
});
