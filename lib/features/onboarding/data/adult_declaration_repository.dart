import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';

/// The "I am 18 or older" declaration (the web's lib/adult.ts) through
/// `GET/POST /mobile/v1/user/adult`. Only ever `true`; the first yes wins.
abstract interface class AdultDeclarationRepository {
  /// Whether one is on record. Throws when it cannot be read.
  Future<bool> declared();

  /// Records the declaration. Throws when it did not save.
  Future<void> declare();
}

const String kAdultDeclarationPath = '/user/adult';

class ApiAdultDeclarationRepository implements AdultDeclarationRepository {
  const ApiAdultDeclarationRepository(this._client);

  final DioClient _client;

  @override
  Future<bool> declared() async {
    final r = await _client.get<Map<String, dynamic>>(kAdultDeclarationPath);
    return r.data?['declared'] == true;
  }

  @override
  Future<void> declare() async {
    final r = await _client.post<Map<String, dynamic>>(
      kAdultDeclarationPath,
      data: const <String, dynamic>{'confirm': true},
    );
    if (r.data?['declared'] != true) throw StateError('not saved');
  }
}

/// The mock flavor: on record already (the demo account), unless built with
/// [declared] false to walk the step; every yes saves.
class FakeAdultDeclarationRepository implements AdultDeclarationRepository {
  FakeAdultDeclarationRepository({bool declared = true}) : _declared = declared;

  bool _declared;

  @override
  Future<bool> declared() async => _declared;

  @override
  Future<void> declare() async => _declared = true;
}

final Provider<AdultDeclarationRepository> adultDeclarationRepositoryProvider =
    Provider<AdultDeclarationRepository>((Ref ref) {
      if (ref.watch(useFakeBackendProvider) && !kReleaseMode) {
        return FakeAdultDeclarationRepository();
      }
      return ApiAdultDeclarationRepository(ref.watch(dioClientProvider));
    });
