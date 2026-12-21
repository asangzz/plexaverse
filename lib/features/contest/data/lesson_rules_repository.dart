import 'package:dio/dio.dart' show Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../domain/lesson_rules.dart';
import 'contest_repositories.dart';

export '../domain/lesson_rules.dart';

/// The round's lesson rules — `GET /contest/lesson?rules=1`'s `lessonRules`
/// (additive, 21 Dec 2026), the same `lessonRulesOf` the web's lesson page
/// hands its player. Never in the way: no round, an older server or any
/// failure is null, and the screens then say nothing about XP.
abstract class LessonRulesRepository {
  Future<LessonRules?> fetchLessonRules();
}

class ApiLessonRulesRepository implements LessonRulesRepository {
  const ApiLessonRulesRepository(this._client);

  final DioClient _client;

  @override
  Future<LessonRules?> fetchLessonRules() async {
    try {
      final Response<Map<String, dynamic>> r = await _client
          .get<Map<String, dynamic>>(
            ApiPaths.contestLesson,
            queryParameters: <String, dynamic>{'rules': '1'},
          );
      return LessonRules.fromJson(r.data?['lessonRules']);
    } on Object {
      return null;
    }
  }
}

/// The mock flavor's round: the server's default rules, as the fake world
/// pays them (12 a right answer at B1, −4 / −2 a miss, 50 plus 10 a day in a
/// row up to 20 days, a 50 XP chest, India time).
/// The round is the fake world's own, read through [roundId], so the
/// screens' same-round check holds as it does against the server.
class FakeLessonRulesRepository implements LessonRulesRepository {
  const FakeLessonRulesRepository(this.roundId);

  final Future<String?> Function() roundId;

  @override
  Future<LessonRules?> fetchLessonRules() async {
    final String? id = await roundId();
    return id == null ? null : _rules(id);
  }

  static LessonRules _rules(String id) => LessonRules(
    contestId: id,
    byBand: const <String, int>{
      'A1': 10,
      'A2': 11,
      'B1': 12,
      'B2': 13,
      'C1': 14,
      'C2': 15,
    },
    wrongSet: -4,
    wrongOwn: -2,
    dayComplete: 50,
    streakBonusPerDay: 10,
    streakBonusCapDays: 20,
    dayReward: 50,
    timezone: 'Asia/Kolkata',
  );
}

final Provider<LessonRulesRepository> lessonRulesRepositoryProvider =
    Provider<LessonRulesRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      if (useFake && !kReleaseMode) {
        return FakeLessonRulesRepository(() async {
          try {
            return (await ref.read(contestRepositoryProvider).fetchTodayQuiz())
                .contestId;
          } on Object {
            return null;
          }
        });
      }
      return ApiLessonRulesRepository(ref.watch(dioClientProvider));
    });
