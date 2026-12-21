import 'package:dio/dio.dart' show DioException, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../domain/profile_steps.dart';

/// The LinkedIn profile steps' seam — `/api/mobile/v1/profile-steps/**`.
abstract class ProfileStepsRepository {
  Future<ProfileSteps> fetch();
  Future<ProfileSteps> saveHeadline(String headline);
  Future<ProfileSteps> saveAbout(String about);
  Future<ProfileSteps> markBannerUpdated();
  Future<HeadlineGrade> gradeHeadline(String? headline);
  Future<String> draftAbout();
  Future<List<BannerLine>> draftBannerLines();

  /// [step] is `headline` | `about` | `banner`.
  Future<String> refine(String step, String current, String instruction);
}

class ApiProfileStepsRepository implements ProfileStepsRepository {
  ApiProfileStepsRepository(this._client);

  final DioClient _client;

  Future<Map<String, dynamic>> _send(
    Future<Response<Map<String, dynamic>>> Function() run,
  ) async {
    try {
      final Map<String, dynamic>? data = (await run()).data;
      if (data == null) {
        throw const ProfileStepFailure('That did not come through. Try again.');
      }
      return data;
    } on ProfileStepFailure {
      rethrow;
    } on DioException catch (e) {
      final Object? err = e.error;
      final Failure? f = err is Failure ? err : null;
      final String said = f?.message?.trim() ?? '';
      final bool limit = const <String>{
        'LIMIT_REACHED',
        'INSUFFICIENT_XP',
        'NOT_ENTITLED',
      }.contains(f?.errorCode);
      throw ProfileStepFailure(switch (f) {
        NetworkFailure() => 'No connection. Check your network and try again.',
        AuthFailure() => 'Your session expired. Sign in again.',
        _ => said.isEmpty ? 'That did not come through. Try again.' : said,
      }, limit: limit);
    }
  }

  @override
  Future<ProfileSteps> fetch() async => ProfileSteps.fromJson(
    await _send(() => _client.get<Map<String, dynamic>>(ApiPaths.profileSteps)),
  );

  @override
  Future<ProfileSteps> saveHeadline(String headline) async =>
      ProfileSteps.fromJson(
        await _send(
          () => _client.put<Map<String, dynamic>>(
            '${ApiPaths.profileSteps}/headline',
            data: <String, dynamic>{'headline': headline},
          ),
        ),
      );

  @override
  Future<ProfileSteps> saveAbout(String about) async => ProfileSteps.fromJson(
    await _send(
      () => _client.put<Map<String, dynamic>>(
        '${ApiPaths.profileSteps}/about',
        data: <String, dynamic>{'about': about},
      ),
    ),
  );

  @override
  Future<ProfileSteps> markBannerUpdated() async => ProfileSteps.fromJson(
    await _send(
      () =>
          _client.post<Map<String, dynamic>>('${ApiPaths.profileSteps}/banner'),
    ),
  );

  @override
  Future<HeadlineGrade> gradeHeadline(String? headline) async =>
      HeadlineGrade.fromJson(
        await _send(
          () => _client.post<Map<String, dynamic>>(
            '${ApiPaths.profileSteps}/headline-grade',
            data: <String, dynamic>{
              if (headline != null && headline.trim().isNotEmpty)
                'headline': headline.trim(),
            },
          ),
        ),
      );

  @override
  Future<String> draftAbout() async {
    final Map<String, dynamic> d = await _send(
      () => _client.post<Map<String, dynamic>>(
        '${ApiPaths.profileSteps}/draft',
        data: <String, dynamic>{'step': 'about'},
      ),
    );
    return (d['text'] as String?)?.trim() ?? '';
  }

  @override
  Future<List<BannerLine>> draftBannerLines() async {
    final Map<String, dynamic> d = await _send(
      () => _client.post<Map<String, dynamic>>(
        '${ApiPaths.profileSteps}/draft',
        data: <String, dynamic>{'step': 'banner'},
      ),
    );
    return <BannerLine>[
      if (d['lines'] is List)
        for (final Object? l in d['lines'] as List)
          if (l is Map && l['text'] is String)
            BannerLine(
              text: (l['text'] as String).trim(),
              part: (l['part'] as String?) ?? 'what',
            ),
    ];
  }

  @override
  Future<String> refine(String step, String current, String instruction) async {
    final Map<String, dynamic> d = await _send(
      () => _client.post<Map<String, dynamic>>(
        '${ApiPaths.profileSteps}/refine',
        data: <String, dynamic>{
          'step': step,
          'current': current,
          'instruction': instruction,
        },
      ),
    );
    return (d['text'] as String?)?.trim() ?? '';
  }
}

/// In-memory steps for the mock flavor and the tests. Plays the server's
/// rules: a save is the text, trimmed; nothing invented.
class FakeProfileStepsRepository implements ProfileStepsRepository {
  FakeProfileStepsRepository({
    this.latency = const Duration(milliseconds: 300),
    this.steps = const ProfileSteps(headline: 'Data analyst'),
    this.refuse,
  });

  final Duration latency;
  ProfileSteps steps;

  /// When set, every AI step answers this.
  ProfileStepFailure? refuse;

  final List<String> writes = <String>[];

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<ProfileSteps> fetch() async {
    await _wait();
    return steps;
  }

  @override
  Future<ProfileSteps> saveHeadline(String headline) async {
    await _wait();
    writes.add('headline:${headline.trim()}');
    steps = ProfileSteps(
      headline: headline.trim(),
      about: steps.about,
      headlineSavedAt: DateTime.now(),
      aboutSavedAt: steps.aboutSavedAt,
      bannerUpdatedAt: steps.bannerUpdatedAt,
      guideMade: steps.guideMade,
    );
    return steps;
  }

  @override
  Future<ProfileSteps> saveAbout(String about) async {
    await _wait();
    writes.add('about');
    steps = ProfileSteps(
      headline: steps.headline,
      about: about.trim(),
      headlineSavedAt: steps.headlineSavedAt,
      aboutSavedAt: DateTime.now(),
      bannerUpdatedAt: steps.bannerUpdatedAt,
      guideMade: steps.guideMade,
    );
    return steps;
  }

  @override
  Future<ProfileSteps> markBannerUpdated() async {
    await _wait();
    writes.add('banner');
    steps = ProfileSteps(
      headline: steps.headline,
      about: steps.about,
      headlineSavedAt: steps.headlineSavedAt,
      aboutSavedAt: steps.aboutSavedAt,
      bannerUpdatedAt: DateTime.now(),
      guideMade: steps.guideMade,
    );
    return steps;
  }

  @override
  Future<HeadlineGrade> gradeHeadline(String? headline) async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('grade');
    return HeadlineGrade(
      headline: headline ?? steps.headline ?? '',
      checks: const <String, HeadlineCheck>{
        'what': HeadlineCheck(pass: true, note: 'Says what you do.'),
        'proof': HeadlineCheck(pass: false, note: 'No proof yet.'),
        'number': HeadlineCheck(pass: false, note: 'No number yet.'),
        'length': HeadlineCheck(pass: true, note: '12 of 220.'),
      },
      rewrites: const <HeadlineRewrite>[
        HeadlineRewrite(
          text: 'Data analyst for retail teams | Reports a manager acts on',
          parts: <String>['what', 'proof'],
          length: 57,
        ),
        HeadlineRewrite(
          text: 'I turn sales data into one-page decisions | 5 years in retail',
          parts: <String>['what', 'number'],
          length: 61,
        ),
      ],
    );
  }

  @override
  Future<String> draftAbout() async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('draft:about');
    return 'Most sales reports are read once and forgotten.\n\n'
        'I rebuild them so a manager can act on one page.';
  }

  @override
  Future<List<BannerLine>> draftBannerLines() async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('draft:banner');
    return const <BannerLine>[
      BannerLine(text: 'Reports a manager acts on', part: 'what'),
      BannerLine(text: 'One page, one decision', part: 'proof'),
    ];
  }

  @override
  Future<String> refine(String step, String current, String instruction) async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('refine:$step');
    return '$current (shorter)';
  }
}

/// Mock ↔ real switch on `useFakeBackend`.
final Provider<ProfileStepsRepository> profileStepsRepositoryProvider =
    Provider<ProfileStepsRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeProfileStepsRepository();
      return ApiProfileStepsRepository(ref.watch(dioClientProvider));
    });
