import 'package:dio/dio.dart' show DioException, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/profile_steps.dart';

/// The LinkedIn profile steps' seam — the first-week profile levels
/// (`/api/mobile/v1/contest/tasks/profile`, whose save finishes the level)
/// and Plexa's helpers (`/api/mobile/v1/profile-steps/**`).
///
/// A plan refusal (no plan, or the period's limit used) is thrown as the
/// [PlanRefusal] itself, so the screen opens the plan sheet; anything else
/// as a [ProfileStepFailure] in the server's words, with its code.
abstract class ProfileStepsRepository {
  Future<ProfileSteps> fetch();
  Future<ProfileLevelsView> fetchLevels();

  /// Saves a step (`headline` / `about` with their text; `banner`, `guide`
  /// with none) and records the level done.
  Future<ProfileLevelsView> saveLevel(String step, [String? value]);
  Future<HeadlineGrade> gradeHeadline(String? headline);
  Future<AboutDraft> draftAbout();
  Future<List<BannerLine>> draftBannerLines();

  /// [step] is `headline` | `about` | `banner`.
  Future<RefinedText> refine(String step, String current, String instruction);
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
      final PlanRefusal? no = PlanRefusal.fromDioException(e);
      if (no != null) throw no;
      final Object? err = e.error;
      final Failure? f = err is Failure ? err : null;
      final String said = f?.message?.trim() ?? '';
      throw ProfileStepFailure(switch (f) {
        NetworkFailure() => 'No connection. Check your network and try again.',
        AuthFailure() => 'Your session expired. Sign in again.',
        _ => said.isEmpty ? 'That did not come through. Try again.' : said,
      }, code: f?.errorCode);
    }
  }

  static ProfileLevelsView _view(Map<String, dynamic> d) {
    final Object? v =
        d['view'] ?? (d['result'] is Map ? d['result']['view'] : null);
    if (v is! Map) {
      throw const ProfileStepFailure('That did not come through. Try again.');
    }
    return ProfileLevelsView.fromJson(v.cast<String, dynamic>());
  }

  @override
  Future<ProfileSteps> fetch() async => ProfileSteps.fromJson(
    await _send(() => _client.get<Map<String, dynamic>>(ApiPaths.profileSteps)),
  );

  @override
  Future<ProfileLevelsView> fetchLevels() async => _view(
    await _send(
      () => _client.get<Map<String, dynamic>>(ApiPaths.contestTaskProfile),
    ),
  );

  @override
  Future<ProfileLevelsView> saveLevel(String step, [String? value]) async =>
      _view(
        await _send(
          () => _client.post<Map<String, dynamic>>(
            ApiPaths.contestTaskProfile,
            data: <String, dynamic>{'step': step, 'value': ?value},
          ),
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
  Future<AboutDraft> draftAbout() async {
    final Map<String, dynamic> d = await _send(
      () => _client.post<Map<String, dynamic>>(
        '${ApiPaths.profileSteps}/draft',
        data: <String, dynamic>{'step': 'about'},
      ),
    );
    return AboutDraft(
      text: (d['text'] as String?)?.trim() ?? '',
      checks: <AboutCheck>[
        if (d['checks'] is List)
          for (final Object? c in d['checks'] as List)
            if (c is Map && c['key'] is String)
              AboutCheck(
                key: c['key'] as String,
                pass: c['pass'] == true,
                note: (c['note'] as String?) ?? '',
              ),
      ],
    );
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
  Future<RefinedText> refine(
    String step,
    String current,
    String instruction,
  ) async {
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
    return RefinedText(
      text: (d['text'] as String?)?.trim() ?? '',
      part: d['part'] as String?,
    );
  }
}

/// In-memory steps for the mock flavor and the tests. Plays the server's
/// rules: a save is the text, trimmed, and finishes the level; the guide is
/// done only once one is made; nothing invented. Sample words say so.
class FakeProfileStepsRepository implements ProfileStepsRepository {
  FakeProfileStepsRepository({
    this.latency = const Duration(milliseconds: 300),
    this.levels = const ProfileLevelsView(headline: 'Sample: data analyst'),
    this.refuse,
  });

  final Duration latency;
  ProfileLevelsView levels;

  /// When set, every AI call throws it (a PlanRefusal or a
  /// [ProfileStepFailure]).
  Object? refuse;

  final List<String> writes = <String>[];

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<ProfileSteps> fetch() async {
    await _wait();
    return ProfileSteps(
      headline: levels.headline,
      about: levels.about,
      guideMade: levels.hasGuide,
    );
  }

  @override
  Future<ProfileLevelsView> fetchLevels() async {
    await _wait();
    return levels;
  }

  @override
  Future<ProfileLevelsView> saveLevel(String step, [String? value]) async {
    await _wait();
    if (step == 'guide' && !levels.hasGuide) {
      throw const ProfileStepFailure(
        'Make your free guide first.',
        code: 'NOT_READY',
      );
    }
    writes.add(value == null ? 'save:$step' : 'save:$step:${value.trim()}');
    final List<ProfileLevelStep> steps = levels.steps.isEmpty
        ? levels.steps
        : <ProfileLevelStep>[
            for (final ProfileLevelStep s in levels.steps)
              s.step == step
                  ? ProfileLevelStep(
                      step: s.step,
                      done: true,
                      dayKey: s.dayKey,
                      day: s.day,
                      when: s.when,
                    )
                  : s,
          ];
    return levels = ProfileLevelsView(
      steps: steps,
      headline: step == 'headline' ? value?.trim() : levels.headline,
      about: step == 'about' ? value?.trim() : levels.about,
      hasGuide: levels.hasGuide,
      guideTitle: levels.guideTitle,
    );
  }

  @override
  Future<HeadlineGrade> gradeHeadline(String? headline) async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('grade');
    return HeadlineGrade(
      headline: headline ?? levels.headline ?? '',
      checks: const <String, HeadlineCheck>{
        'what': HeadlineCheck(pass: true, note: 'Says what you do.'),
        'proof': HeadlineCheck(pass: false, note: 'No proof yet.'),
        'number': HeadlineCheck(pass: false, note: 'No number yet.'),
        'length': HeadlineCheck(pass: true, note: '20 of 220.'),
      },
      rewrites: const <HeadlineRewrite>[
        HeadlineRewrite(
          text:
              'Sample: data analyst for retail teams | Reports a manager acts on',
          parts: <String>['what', 'proof'],
          length: 65,
        ),
        HeadlineRewrite(
          text:
              'Sample: I turn sales data into one-page decisions | 5 years in retail',
          parts: <String>['what', 'number'],
          length: 69,
        ),
      ],
    );
  }

  @override
  Future<AboutDraft> draftAbout() async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('draft:about');
    return const AboutDraft(
      text:
          'Sample: most sales reports are read once and forgotten.\n\n'
          'I rebuild them so a manager can act on one page.\n\n'
          'Message me if your report needs a second look.',
      checks: <AboutCheck>[
        AboutCheck(key: 'problem', pass: true, note: 'Opens with the reader.'),
        AboutCheck(
          key: 'result',
          pass: false,
          note: 'No result with a number in it.',
        ),
        AboutCheck(key: 'next', pass: true, note: 'Says how to reach you.'),
      ],
    );
  }

  @override
  Future<List<BannerLine>> draftBannerLines() async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('draft:banner');
    return const <BannerLine>[
      BannerLine(text: 'Sample: reports a manager acts on', part: 'what'),
      BannerLine(text: 'Sample: one page, one decision', part: 'proof'),
    ];
  }

  @override
  Future<RefinedText> refine(
    String step,
    String current,
    String instruction,
  ) async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('refine:$step');
    return RefinedText(text: '$current (sample change)');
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
