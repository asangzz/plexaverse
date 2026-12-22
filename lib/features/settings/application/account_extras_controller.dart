import 'package:cached_network_image/cached_network_image.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/image_picking.dart';
import '../data/account_extras_repository.dart';
import '../data/settings_repositories.dart';
import '../domain/account_extras.dart';
import '../domain/settings_repository.dart';
import 'settings_controllers.dart';

part 'account_extras_controller.g.dart';

/// The keys [AccountExtrasWrite] raises while a write is open — so each
/// button greys out for its own write only.
abstract final class AccountExtrasKey {
  static const String name = 'name';
  static const String photo = 'photo';
  static const String token = 'token';
  static const String voice = 'voice';
  static const String gstin = 'gstin';
  static const String gstinRemove = 'gstin_remove';
}

/// The result of a write: the words to show, and whether it took.
class AccountWriteResult {
  const AccountWriteResult(
    this.message, {
    this.ok = false,
    this.fields = const <String, String>{},
    this.conflict = false,
  });

  /// Null when there is nothing to say (a closed photo picker).
  final String? message;
  final bool ok;
  final Map<String, String> fields;
  final bool conflict;
}

/// The Studio API token (Settings → Studio API token): null until the user
/// asks to see it (the web's "Show my token"), as the web does.
@riverpod
class StudioTokenController extends _$StudioTokenController {
  @override
  Future<String?> build() async => null;

  /// Fetches the token (made on the server's first read).
  Future<void> reveal() async {
    if (state.isLoading) return;
    state = const AsyncLoading<String?>();
    state = await AsyncValue.guard<String?>(
      () => ref.read(accountExtrasRepositoryProvider).studioToken(),
    );
  }

  void _set(String token) => state = AsyncData<String?>(token);
}

/// What the AI holds of the user's voice (Profile & voice → Your voice).
@riverpod
Future<VoiceSummary> voiceSummary(Ref ref) =>
    ref.watch(accountExtrasRepositoryProvider).voiceSummary();

/// The buyer's GSTIN on record (GST details), null with none.
@riverpod
Future<BuyerGstin?> buyerGstin(Ref ref) =>
    ref.watch(accountExtrasRepositoryProvider).gstin();

/// The plan facts the invoices' empty state reads.
@riverpod
Future<PlanFacts> planFacts(Ref ref) =>
    ref.watch(accountExtrasRepositoryProvider).planFacts();

/// The concerns the user raised, newest first, and the days we have to
/// respond (Your data & consent → Raise a concern).
@riverpod
Future<ConcernsRead> pastConcerns(Ref ref) =>
    ref.watch(accountExtrasRepositoryProvider).concerns();

/// Every write of the account extras, and which are open.
@riverpod
class AccountExtrasWrite extends _$AccountExtrasWrite {
  @override
  Set<String> build() => const <String>{};

  Future<AccountWriteResult> _run(
    String key,
    Future<AccountWriteResult> Function() work,
  ) async {
    if (state.contains(key)) return const AccountWriteResult(null);
    state = <String>{...state, key};
    try {
      return await work();
    } on AccountExtrasRefusal catch (e) {
      return AccountWriteResult(
        e.message,
        fields: e.fields,
        conflict: e.conflict,
      );
    } finally {
      state = <String>{...state}..remove(key);
    }
  }

  Future<AccountWriteResult> saveName(String name) =>
      _run(AccountExtrasKey.name, () async {
        await ref.read(accountExtrasRepositoryProvider).saveName(name.trim());
        ref.invalidate(accountSnapshotProvider);
        return const AccountWriteResult('Name saved.', ok: true);
      });

  /// Picks a photo from the gallery and uploads it. A closed picker is silent.
  Future<AccountWriteResult> pickAndSavePhoto() =>
      _run(AccountExtrasKey.photo, () async {
        final ImagePickResult picked = await ref
            .read(imagePickingProvider)
            .pick(ImageSourceKind.gallery);
        switch (picked) {
          case PickedImage(
            :final bytes,
            :final String name,
            :final String mimeType,
          ):
            final String url = await ref
                .read(accountExtrasRepositoryProvider)
                .savePhoto(bytes, name, mimeType);
            // The new photo is stored at the same address as the old one
            // (avatars/<id>.jpg), so the cached copy must go or the old face
            // stays on screen.
            try {
              await CachedNetworkImage.evictFromCache(url);
            } on Object {
              // A cache that cannot be cleared only costs a stale face.
            }
            ref.invalidate(accountSnapshotProvider);
            return const AccountWriteResult('Photo saved.', ok: true);
          case ImagePickCancelled():
            return const AccountWriteResult(null);
          case ImagePickFailure(:final String? message):
            return AccountWriteResult(message ?? 'Could not open your photos.');
        }
      });

  Future<AccountWriteResult> newStudioToken() =>
      _run(AccountExtrasKey.token, () async {
        final String token = await ref
            .read(accountExtrasRepositoryProvider)
            .newStudioToken();
        ref.read(studioTokenControllerProvider.notifier)._set(token);
        return const AccountWriteResult(
          'New token made. The old one no longer works.',
          ok: true,
        );
      });

  Future<AccountWriteResult> addVoiceSample(String text) =>
      _run(AccountExtrasKey.voice, () async {
        await ref.read(accountExtrasRepositoryProvider).addVoiceSample(text);
        ref.invalidate(voiceSummaryProvider);
        return const AccountWriteResult(
          'Saved. Plexa will write more like this.',
          ok: true,
        );
      });

  Future<AccountWriteResult> saveGstin({
    required String gstin,
    required String legalName,
    required String address,
    String source = 'settings',
  }) => _run(AccountExtrasKey.gstin, () async {
    await ref
        .read(accountExtrasRepositoryProvider)
        .saveGstin(
          gstin: gstin,
          legalName: legalName,
          address: address,
          source: source,
        );
    ref.invalidate(buyerGstinProvider);
    return const AccountWriteResult('GSTIN saved.', ok: true);
  });

  Future<AccountWriteResult> removeGstin() =>
      _run(AccountExtrasKey.gstinRemove, () async {
        await ref.read(accountExtrasRepositoryProvider).removeGstin();
        ref.invalidate(buyerGstinProvider);
        return const AccountWriteResult('GSTIN removed.', ok: true);
      });
}

/// The nominee on file, for the privacy screen outside India: the row stays
/// only when one is already named. Null for none and for a failed read.
@riverpod
Future<Nominee?> nomineeOnFile(Ref ref) async {
  try {
    return await ref.watch(settingsRepositoryProvider).fetchNomination();
  } on Object {
    return null;
  }
}
