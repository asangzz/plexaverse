import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../domain/account_extras.dart';

/// The mobile routes this slice calls (web parity, Dec 2026).
abstract final class AccountExtrasPaths {
  static const String profile = '/user/profile';
  static const String avatar = '/user/avatar';
  static const String studioToken = '/studio/token';
  static const String styleMemory = '/ai/style-memory';
  static const String billingState = '/user/billing-state';
  static const String billingGstin = '/user/billing-gstin';
  static const String planFacts = '/billing/plan-facts';
  static const String grievance = '/user/grievance';
}

/// Dio-backed [AccountExtrasRepository]. [DioClient] unwraps the envelope.
class ApiAccountExtrasRepository implements AccountExtrasRepository {
  const ApiAccountExtrasRepository(this._client);

  final DioClient _client;

  Future<T> _call<T>(Future<T> Function() run, String fallback) async {
    try {
      return await run();
    } on DioException catch (e) {
      final Object? f = e.error;
      final int? status = e.response?.statusCode;
      if (f is ValidationFailure) {
        throw AccountExtrasRefusal(
          f.message ?? fallback,
          fields: f.fieldErrors,
        );
      }
      if (f is Failure) {
        throw AccountExtrasRefusal(
          f is NetworkFailure
              ? 'Cannot reach Plexaverse. Check your connection and try again.'
              : (f.message ?? fallback),
          conflict: status == 409,
        );
      }
      throw AccountExtrasRefusal(fallback, conflict: status == 409);
    } on AccountExtrasRefusal {
      rethrow;
    } on Object {
      throw AccountExtrasRefusal(fallback);
    }
  }

  Map<String, dynamic> _map(Object? data) =>
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

  @override
  Future<String> saveName(String name) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .patch<Map<String, dynamic>>(
          AccountExtrasPaths.profile,
          data: <String, dynamic>{'name': name},
        );
    return (_map(r.data)['name'] as String?) ?? name;
  }, 'Could not save your name. Try again.');

  @override
  Future<String> savePhoto(List<int> bytes, String filename, String mimeType) =>
      _call(() async {
        final List<String> type = mimeType.split('/');
        final FormData form = FormData.fromMap(<String, dynamic>{
          'file': MultipartFile.fromBytes(
            bytes,
            filename: filename,
            contentType: DioMediaType(type.first, type.last),
          ),
        });
        final Response<Map<String, dynamic>> r = await _client
            .sendMultipart<Map<String, dynamic>>(
              AccountExtrasPaths.avatar,
              form,
            );
        final Object? url = _map(r.data)['imageUrl'];
        if (url is! String) throw const AccountExtrasRefusal('Upload failed');
        return url;
      }, "That photo didn't upload. Try again.");

  Future<String> _token(Future<Response<Map<String, dynamic>>> call) async {
    final Object? t = _map((await call).data)['token'];
    if (t is! String) throw const AccountExtrasRefusal('No token came back.');
    return t;
  }

  @override
  Future<String> studioToken() => _call(
    () => _token(
      _client.get<Map<String, dynamic>>(AccountExtrasPaths.studioToken),
    ),
    'Could not load your token. Try again.',
  );

  @override
  Future<String> newStudioToken() => _call(
    () => _token(
      _client.post<Map<String, dynamic>>(AccountExtrasPaths.studioToken),
    ),
    'Could not make a new token. Try again.',
  );

  @override
  Future<VoiceSummary> voiceSummary() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(AccountExtrasPaths.styleMemory);
    return VoiceSummary.fromJson(_map(r.data));
  }, 'Could not load your voice.');

  @override
  Future<void> addVoiceSample(String text) => _call(() async {
    await _client.post<Map<String, dynamic>>(
      AccountExtrasPaths.styleMemory,
      data: <String, dynamic>{'text': text},
    );
  }, "That sample didn't save. Try again.");

  @override
  Future<BuyerGstin?> gstin() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(AccountExtrasPaths.billingState);
    return BuyerGstin.fromJson(_map(r.data)['gstin']);
  }, 'Could not load your GST details.');

  @override
  Future<BuyerGstin> saveGstin({
    required String gstin,
    required String legalName,
    required String address,
    required String source,
  }) => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .put<Map<String, dynamic>>(
          AccountExtrasPaths.billingGstin,
          data: <String, dynamic>{
            'gstin': gstin,
            'legalName': legalName,
            'address': address,
            'source': source,
          },
        );
    return BuyerGstin.fromJson(r.data) ??
        BuyerGstin(gstin: gstin, legalName: legalName, address: address);
  }, 'Could not save your GSTIN. Try again.');

  @override
  Future<void> removeGstin() => _call(() async {
    await _client.delete<Map<String, dynamic>>(AccountExtrasPaths.billingGstin);
  }, 'Could not remove your GSTIN. Try again.');

  @override
  Future<PlanFacts> planFacts() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(AccountExtrasPaths.planFacts);
    return PlanFacts.fromJson(_map(r.data));
  }, 'Could not load your plan.');

  @override
  Future<ConcernsRead> concerns() => _call(() async {
    final Response<Map<String, dynamic>> r = await _client
        .get<Map<String, dynamic>>(AccountExtrasPaths.grievance);
    final Map<String, dynamic> body = _map(r.data);
    final Object? rows = body['grievances'];
    final Object? days = body['responseDays'];
    return ConcernsRead(
      concerns: <PastConcern>[
        if (rows is List)
          for (final Object? row in rows) ?PastConcern.fromJson(row),
      ],
      responseDays: days is num && days > 0 ? days.toInt() : null,
    );
  }, 'Could not load your concerns.');
}

/// The mock flavor's stand-in: obviously-sample data, held in memory.
class FakeAccountExtrasRepository implements AccountExtrasRepository {
  FakeAccountExtrasRepository();

  static const Duration _latency = Duration(milliseconds: 300);
  String _token = 'sample0000token0000for0000the0000mock0000flavor000000000000';
  int _samples = 3;
  BuyerGstin? _gstin;

  @override
  Future<String> saveName(String name) async {
    await Future<void>.delayed(_latency);
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AccountExtrasRefusal(
        'Name cannot be empty',
        fields: <String, String>{'name': 'Name cannot be empty'},
      );
    }
    return trimmed;
  }

  @override
  Future<String> savePhoto(
    List<int> bytes,
    String filename,
    String mimeType,
  ) async {
    await Future<void>.delayed(_latency);
    return 'https://example.com/sample-avatar.jpg';
  }

  @override
  Future<String> studioToken() async {
    await Future<void>.delayed(_latency);
    return _token;
  }

  @override
  Future<String> newStudioToken() async {
    await Future<void>.delayed(_latency);
    final Random r = Random();
    _token = List<String>.generate(
      64,
      (_) => r.nextInt(16).toRadixString(16),
    ).join();
    return _token;
  }

  @override
  Future<VoiceSummary> voiceSummary() async {
    await Future<void>.delayed(_latency);
    return VoiceSummary(
      count: _samples,
      screenshots: 1,
      written: _samples - 1,
      lastUpdatedAt: DateTime(2026, 12, 2),
    );
  }

  @override
  Future<void> addVoiceSample(String text) async {
    await Future<void>.delayed(_latency);
    _samples++;
  }

  @override
  Future<BuyerGstin?> gstin() async {
    await Future<void>.delayed(_latency);
    return _gstin;
  }

  @override
  Future<BuyerGstin> saveGstin({
    required String gstin,
    required String legalName,
    required String address,
    required String source,
  }) async {
    await Future<void>.delayed(_latency);
    return _gstin = BuyerGstin(
      gstin: gstin.toUpperCase(),
      legalName: legalName,
      address: address,
    );
  }

  @override
  Future<void> removeGstin() async {
    await Future<void>.delayed(_latency);
    _gstin = null;
  }

  @override
  Future<PlanFacts> planFacts() async {
    await Future<void>.delayed(_latency);
    return const PlanFacts(testAccount: false);
  }

  @override
  Future<ConcernsRead> concerns() async {
    await Future<void>.delayed(_latency);
    return const ConcernsRead(
      responseDays: 30,
      concerns: <PastConcern>[
        PastConcern(
          id: 'sample-concern',
          category: 'data_access',
          status: 'resolved',
          message: 'Sample concern: please send me a copy of my data.',
          response:
              'Sample reply: your export is ready under Download my data.',
        ),
      ],
    );
  }
}

/// Mock ↔ real switch on `useFakeBackend`; never the fake in release.
final Provider<AccountExtrasRepository> accountExtrasRepositoryProvider =
    Provider<AccountExtrasRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeAccountExtrasRepository();
      return ApiAccountExtrasRepository(ref.watch(dioClientProvider));
    });
