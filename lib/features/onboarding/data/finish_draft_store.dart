import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../core/storage/storage_keys.dart';
import '../domain/onboarding_resume.dart';

/// Where "Finish later" keeps the answers: on this phone, never with us —
/// the web's localStorage `plx-onb-finish`, in the keychain / keystore here
/// because the draft can hold a parsed CV.
///
/// Every call swallows its own failure: a phone that cannot store the draft
/// is told only what is true there (the card then says the answers are here
/// while the screen stays open), and one that cannot read it simply starts
/// at the hello.
abstract class FinishDraftStore {
  /// Keeps [draft]. True when it was stored.
  Future<bool> save(FinishDraft draft);

  /// This account's kept answers, or null. A malformed or expired draft is
  /// removed here and never used; another account's stays where it is — it
  /// is theirs to resume — but is never read into this one.
  Future<FinishDraft?> read(String userId, {DateTime? now});

  Future<void> clear();
}

class SecureFinishDraftStore implements FinishDraftStore {
  const SecureFinishDraftStore(this._secure);

  final SecureStorageService _secure;

  static const String _key = StorageKeys.onboardingFinishDraft;

  @override
  Future<bool> save(FinishDraft draft) async {
    try {
      await _secure.write(_key, draft.encode());
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<FinishDraft?> read(String userId, {DateTime? now}) async {
    try {
      final String? raw = await _secure.read(_key);
      if (raw == null) return null;
      final FinishDraft? draft = FinishDraft.decode(raw);
      if (draft == null || draft.expired(now ?? DateTime.now())) {
        await clear();
        return null;
      }
      return draft.userId == userId ? draft : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _secure.delete(_key);
    } on Object {
      // Nothing kept, or nothing reachable: either way nothing to resume.
    }
  }
}

/// The mock flavor's (and the tests') store: the same rules, held in memory.
class MemoryFinishDraftStore implements FinishDraftStore {
  MemoryFinishDraftStore();

  String? _raw;

  @override
  Future<bool> save(FinishDraft draft) async {
    _raw = draft.encode();
    return true;
  }

  @override
  Future<FinishDraft?> read(String userId, {DateTime? now}) async {
    final String? raw = _raw;
    if (raw == null) return null;
    final FinishDraft? draft = FinishDraft.decode(raw);
    if (draft == null || draft.expired(now ?? DateTime.now())) {
      _raw = null;
      return null;
    }
    return draft.userId == userId ? draft : null;
  }

  @override
  Future<void> clear() async => _raw = null;
}

/// Mock ↔ real switch on `useFakeBackend`, as the repositories do.
final Provider<FinishDraftStore> finishDraftStoreProvider =
    Provider<FinishDraftStore>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return MemoryFinishDraftStore();
      return SecureFinishDraftStore(ref.watch(secureStorageProvider));
    });
