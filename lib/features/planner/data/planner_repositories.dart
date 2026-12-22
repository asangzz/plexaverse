import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/mock/fake_autopost_state.dart';
import '../../../core/week/week_shape.dart';
import '../../../core/network/dio_client.dart';
import '../domain/plan_slot.dart';
import '../domain/planner_repository.dart';
import '../domain/post_formats.dart';
import '../domain/video_script.dart';
import '../domain/weekly_article.dart';
import 'package:dio/dio.dart'
    show DioException, DioMediaType, FormData, MultipartFile, Response;
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';

/// Dio-backed [PlannerRepository].
///
/// [DioClient] already unwraps the `{data, error, meta}` envelope, so on
/// success `response.data` is the inner object.
class ApiPlannerRepository implements PlannerRepository {
  const ApiPlannerRepository(this._client);

  final DioClient _client;

  @override
  Future<PlannerState> fetchWeek({int? week, int? season}) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiPaths.planner,
      queryParameters: <String, dynamic>{'week': ?week, 'season': ?season},
    );
    final Map<String, dynamic>? data = response.data;
    if (data == null) return const PlannerState();
    return PlannerState.fromJson(data);
  }

  @override
  Future<ApproveResult> approveSlot({
    required String planId,
    required int slotIndex,
  }) async {
    final response = await _client.patch<Map<String, dynamic>>(
      ApiPaths.planner,
      data: <String, dynamic>{
        'planId': planId,
        'slotIndex': slotIndex,
        'updates': <String, dynamic>{'status': 'approved'},
      },
    );
    final Map<String, dynamic>? data = response.data;
    final Map<String, dynamic>? plan = data?['plan'] as Map<String, dynamic>?;
    if (plan == null) {
      throw StateError('planner approve returned no plan');
    }
    final String? when = data?['scheduledFor'] as String?;
    return ApproveResult(
      plan: WeekPlan.fromJson(plan),
      scheduledFor: when == null ? null : DateTime.tryParse(when)?.toLocal(),
      postUpdated: data?['postUpdated'] == true,
      held: data?['held'] == true,
    );
  }

  @override
  Future<GeneratedSlot> generateSlotPost({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.plannerGeneratePost,
        data: <String, dynamic>{
          'planId': planId,
          'slotIndex': slotIndex,
          'force': force,
        },
      );
      final Map<String, dynamic>? data = response.data;
      return GeneratedSlot(
        postId: data?['postId'] as String?,
        alreadyGenerated: data?['alreadyGenerated'] == true,
        // The route has always sent these two back; nothing read them until
        // the poster call needed a brief to draw from.
        content: data?['content'] as String?,
        posterTitle: data?['posterTitle'] as String?,
      );
    } on DioException catch (e) {
      throw _generateFailure(e);
    } on Object {
      throw const PlannerGenerateFailure(
        kind: PlannerGenerateFailureKind.failed,
      );
    }
  }

  /// The plan gate first: its 402 carries details (when a limit resets) that
  /// the generic [Failure] mapping drops, and the message the user reads
  /// should say when they can write again.
  static PlannerGenerateFailure _generateFailure(DioException e) {
    final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
    if (refusal != null) {
      return PlannerGenerateFailure(
        kind: refusal.isLimit
            ? PlannerGenerateFailureKind.limitReached
            : PlannerGenerateFailureKind.needsPlan,
        message: refusal.displayMessage(),
        refusal: refusal,
      );
    }
    final Object? failure = e.error;
    return PlannerGenerateFailure(
      kind: _generateKind(e),
      message: _serverMessage(e),
      code: failure is Failure ? failure.errorCode : null,
    );
  }

  /// Maps the server's code onto the genuinely different next actions.
  static PlannerGenerateFailureKind _generateKind(DioException e) {
    final Object? failure = e.error;
    final String? code = failure is Failure ? failure.errorCode : null;
    // A bare 402 with no recognisable code: wallet XP is gone, so a plan is
    // the only thing it can be asking for.
    if (e.response?.statusCode == 402) {
      return PlannerGenerateFailureKind.needsPlan;
    }
    if (code == 'NO_LINKEDIN_ACCOUNT') {
      return PlannerGenerateFailureKind.noLinkedinAccount;
    }
    // The week stopped being seven posts, so the generator now refuses five
    // days in seven. Without this branch those came back as `failed`, which
    // offers a retry that cannot ever succeed.
    if (code == 'NOT_A_POST_DAY') {
      return PlannerGenerateFailureKind.notAPostDay;
    }
    return PlannerGenerateFailureKind.failed;
  }

  static String? _serverMessage(DioException e) {
    final Object? failure = e.error;
    if (failure is Failure) {
      final String? m = failure.message;
      if (m != null && m.isNotEmpty) return m;
    }
    return null;
  }

  @override
  Future<GeneratedSlot> generateSlotCarousel({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.plannerGenerateCarousel,
        data: <String, dynamic>{
          'planId': planId,
          'slotIndex': slotIndex,
          'force': force,
        },
      );
      final Map<String, dynamic>? data = response.data;
      return GeneratedSlot(
        postId: data?['postId'] as String?,
        alreadyGenerated: data?['alreadyGenerated'] == true,
      );
    } on DioException catch (e) {
      throw _generateFailure(e);
    } on Object {
      throw const PlannerGenerateFailure(
        kind: PlannerGenerateFailureKind.failed,
      );
    }
  }

  /// Slot post type → the poster's visual category. A faithful copy of the
  /// web's `SLOT_TYPE_TO_POSTER_CATEGORY`, which both the planner's preview
  /// panel and its generating modal keep their own copy of. Living here rather
  /// than in the controller keeps a wire value out of the feature's logic —
  /// these are the route's `PosterCategory` strings, not ours.
  static const Map<String, String> _posterCategoryForSlotType =
      <String, String>{
        'niche': 'technical',
        'general': 'thought_leadership',
        'productive': 'thought_leadership',
        'light': 'social_media',
      };

  @override
  Future<String?> generateSlotPoster({
    required String topic,
    required String content,
    required String posterTitle,
    required String slotType,
    required String userName,
    String? profileImageUrl,
    String? posterTag,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'topic': topic,
      'content': content,
      'posterTitle': posterTitle,
      'userName': userName,
      'category': _posterCategoryForSlotType[slotType] ?? 'thought_leadership',
      // Routes the image to the provider this day's type is configured for —
      // without it the planner's own button draws the slot on a different
      // model from the one the Cloud Task would have picked for it.
      'postType': slotType,
      // Sent even when null, which is what the server reads to mean "no style
      // reference". Omitting the key and sending null are the same thing here,
      // but the explicit null matches what the web and the chain send.
      'posterTag': posterTag,
    };
    if (profileImageUrl != null && profileImageUrl.isNotEmpty) {
      body['profileImageUrl'] = profileImageUrl;
    }

    final Response<Map<String, dynamic>> response = await _client
        .post<Map<String, dynamic>>(ApiPaths.aiPoster, data: body);
    return response.data?['imageUrl'] as String?;
  }

  @override
  Future<void> attachPostImage({
    required String postId,
    required String imageUrl,
  }) async {
    await _client.patch<Map<String, dynamic>>(
      ApiPaths.post(postId),
      data: <String, dynamic>{'imageUrl': imageUrl},
    );
  }

  @override
  Future<WeekPlan> changeTopic({
    required String planId,
    required String topic,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerChangeTopic,
      data: <String, dynamic>{'planId': planId, 'topic': topic},
    );
    final Map<String, dynamic>? data = response.data;
    // The service answers with the re-planned week, either bare or under a
    // `plan` key depending on the shape it was given.
    final Map<String, dynamic>? plan =
        (data?['plan'] as Map<String, dynamic>?) ?? data;
    if (plan == null) throw StateError('change-topic returned no plan');
    return WeekPlan.fromJson(plan);
  }

  @override
  Future<String> regenerateTitle({
    required String planId,
    required int slotIndex,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerRegenerateTitle,
      data: <String, dynamic>{'planId': planId, 'slotIndex': slotIndex},
    );
    final String? title = response.data?['title'] as String?;
    if (title == null || title.isEmpty) {
      throw StateError('regenerate-title returned no title');
    }
    return title;
  }

  @override
  Future<WeekPlan> updateSlot({
    required String planId,
    required int slotIndex,
    String? title,
    bool? titleEditedByUser,
    SlotStatus? status,
    String? posterTag,
  }) async {
    // Only send what changed. The server merges `updates` onto the slot, so a
    // null we did not mean to send would wipe a field.
    final Map<String, dynamic> updates = <String, dynamic>{
      'title': ?title,
      'titleEditedByUser': ?titleEditedByUser,
      'status': ?status?.wire,
      'posterTag': ?posterTag,
    };

    final response = await _client.patch<Map<String, dynamic>>(
      ApiPaths.planner,
      data: <String, dynamic>{
        'planId': planId,
        'slotIndex': slotIndex,
        'updates': updates,
      },
    );
    final Map<String, dynamic>? plan =
        response.data?['plan'] as Map<String, dynamic>?;
    if (plan == null) {
      throw StateError('planner PATCH returned no plan');
    }
    return WeekPlan.fromJson(plan);
  }

  @override
  Future<List<VideoScript>> fetchWeekScripts({
    required int week,
    required int season,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiPaths.plannerVideoScript,
      queryParameters: <String, dynamic>{'week': week, 'season': season},
    );
    final Object? raw = response.data?['scripts'];
    if (raw is! List) return const <VideoScript>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(VideoScript.fromJson)
        .toList(growable: false);
  }

  @override
  Future<VideoScript?> markScriptPosted({
    required int weekNumber,
    required int season,
    required int dayIndex,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.plannerVideoScript,
        data: <String, dynamic>{
          'weekNumber': weekNumber,
          'season': season,
          'dayIndex': dayIndex,
          'action': 'posted',
        },
      );
      final Object? script = response.data?['script'];
      return script is Map<String, dynamic>
          ? VideoScript.fromJson(script)
          : null;
    } on DioException catch (e) {
      // 404 is "no script for that slot", which is a state rather than a
      // fault — the user tapped on a day Sunday never wrote. Null says so;
      // anything else is a real failure the screen should surface.
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<VideoScript> generateScript({
    required int weekNumber,
    required int season,
    required int dayIndex,
    bool force = false,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerVideoScript,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        'dayIndex': dayIndex,
        'action': 'generate',
        if (force) 'force': true,
      },
    );
    final Object? script = response.data?['script'];
    if (script is! Map<String, dynamic>) {
      throw StateError('The script could not be written.');
    }
    return VideoScript.fromJson(script);
  }

  @override
  Future<ArticleState> fetchArticle({int? week, int? season}) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiPaths.plannerArticle,
      queryParameters: <String, dynamic>{'week': ?week, 'season': ?season},
    );
    final Map<String, dynamic>? data = response.data;
    if (data == null) return const ArticleState();
    return ArticleState.fromJson(data);
  }

  @override
  Future<String> fetchArticleBody({int? week, int? season}) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiPaths.plannerArticleBody,
      queryParameters: <String, dynamic>{'week': ?week, 'season': ?season},
    );
    return response.data?['body'] as String? ?? '';
  }

  @override
  Future<String> setNewsletterName(String name) async {
    final String trimmed = name.trim();
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerNewsletter,
      data: <String, dynamic>{'name': trimmed},
    );
    // The server trims too and its answer is authoritative, but it is the same
    // string — so falling back to ours keeps the caller from having to handle
    // a null it can reason about perfectly well.
    return response.data?['newsletterName'] as String? ?? trimmed;
  }

  @override
  Future<WeeklyArticle?> setArticleSchedule({
    required int weekNumber,
    required int season,
    required DateTime? when,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.plannerArticle,
        data: <String, dynamic>{
          'weekNumber': weekNumber,
          'season': season,
          'action': 'schedule',
          // Explicitly null to CLEAR. Omitting the key would read as "leave it
          // alone", and there would be no way to cancel a reminder.
          'scheduledFor': when?.toUtc().toIso8601String(),
        },
      );
      final Object? article = response.data?['article'];
      return article is Map<String, dynamic>
          ? WeeklyArticle.fromJson(article)
          : null;
    } on DioException catch (e) {
      final int? status = e.response?.statusCode;
      if (status == 400 || status == 404) {
        throw PlannerScheduleRefused(
          _serverMessage(e) ?? 'That reminder could not be set.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<WeeklyArticle?> markArticlePublished({
    required int weekNumber,
    required int season,
    String? publishedUrl,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerArticle,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        // The server accepts exactly this one action.
        'action': 'published',
        'publishedUrl': ?publishedUrl,
      },
    );
    final Map<String, dynamic>? article =
        response.data?['article'] as Map<String, dynamic>?;
    return article == null ? null : WeeklyArticle.fromJson(article);
  }

  @override
  Future<WeeklyArticle?> editArticle({
    required int weekNumber,
    required int season,
    String? title,
    String? body,
  }) async {
    try {
      final response = await _client.patch<Map<String, dynamic>>(
        ApiPaths.plannerArticle,
        data: <String, dynamic>{
          'weekNumber': weekNumber,
          'season': season,
          'title': ?title,
          'body': ?body,
        },
      );
      final Object? article = response.data?['article'];
      return article is Map<String, dynamic>
          ? WeeklyArticle.fromJson(article)
          : null;
    } on DioException catch (e) {
      final int? status = e.response?.statusCode;
      if (status == 400 || status == 404 || status == 409) {
        throw ArticleEditRefused(
          _serverMessage(e) ?? 'Those changes could not be saved.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<WeeklyArticle?> skipArticle({
    required int weekNumber,
    required int season,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiPaths.plannerArticle,
        data: <String, dynamic>{
          'weekNumber': weekNumber,
          'season': season,
          'action': 'skip',
        },
      );
      final Object? article = response.data?['article'];
      return article is Map<String, dynamic>
          ? WeeklyArticle.fromJson(article)
          : null;
    } on DioException catch (e) {
      final int? status = e.response?.statusCode;
      if (status == 400 || status == 404 || status == 409) {
        throw ArticleEditRefused(
          _serverMessage(e) ?? 'That could not be saved.',
        );
      }
      rethrow;
    }
  }

  // ── The playbook week: review, image step, news ─────────────────────────

  /// Every playbook route answers with the same refusals: the plan gate's
  /// 402 (details kept for [PlanLimitSheet]) or a code + the server's own
  /// sentence.
  static PlannerActionFailure _actionFailure(DioException e) {
    final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
    if (refusal != null) {
      return PlannerActionFailure(
        code: refusal.isLimit ? 'LIMIT_REACHED' : 'NOT_ENTITLED',
        message: refusal.displayMessage(),
        refusal: refusal,
      );
    }
    final Object? failure = e.error;
    return PlannerActionFailure(
      code: failure is Failure ? failure.errorCode : null,
      message: _serverMessage(e),
    );
  }

  Future<T> _action<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw _actionFailure(e);
    } on PlannerActionFailure {
      rethrow;
    } on Object {
      throw const PlannerActionFailure(code: 'FAILED');
    }
  }

  @override
  Future<RefineResult> refinePost({
    required int weekNumber,
    required int season,
    required int dayIndex,
  }) => _action(() async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerRefinePost,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        'dayIndex': dayIndex,
      },
    );
    return RefineResult.fromJson(response.data ?? const <String, dynamic>{});
  });

  @override
  Future<SlotPhotoUpload> uploadSlotPhoto({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required Uint8List bytes,
    required String filename,
  }) => _action(() async {
    final FormData form = FormData.fromMap(<String, dynamic>{
      // The content type is set explicitly: Dio's octet-stream fallback is
      // refused as INVALID_IMAGE.
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: _photoTypeOf(filename),
      ),
      'weekNumber': '$weekNumber',
      'season': '$season',
      'dayIndex': '$dayIndex',
    });
    final response = await _client.sendMultipart<Map<String, dynamic>>(
      ApiPaths.plannerPhoto,
      form,
    );
    final Map<String, dynamic> data =
        response.data ?? const <String, dynamic>{};
    return SlotPhotoUpload(
      previewUrl: data['previewUrl'] as String?,
      photoGuide: data['photoGuide'] as String?,
    );
  });

  static DioMediaType _photoTypeOf(String filename) {
    final String n = filename.toLowerCase();
    if (n.endsWith('.png')) return DioMediaType('image', 'png');
    if (n.endsWith('.webp')) return DioMediaType('image', 'webp');
    return DioMediaType('image', 'jpeg');
  }

  @override
  Future<SlotImageMade> makeSlotImage({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required SlotImageMode mode,
    bool consent = false,
    int? variant,
    String? posterStyle,
  }) => _action(() async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.plannerImage,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        'dayIndex': dayIndex,
        'mode': mode.wire,
        if (consent) 'consent': true,
        if (variant != null && variant > 0) 'variant': variant,
        'posterStyle': ?posterStyle,
      },
    );
    final Map<String, dynamic> data =
        response.data ?? const <String, dynamic>{};
    final String? url = data['imageUrl'] as String?;
    if (url == null || url.isEmpty) {
      throw const PlannerActionFailure(code: 'FAILED');
    }
    return SlotImageMade(imageUrl: url, kindUsed: data['kindUsed'] as String?);
  });

  @override
  Future<bool> setSlotTextOnly({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required bool textOnly,
  }) => _action(() async {
    final response = await _client.put<Map<String, dynamic>>(
      ApiPaths.plannerImage,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        'dayIndex': dayIndex,
        'textOnly': textOnly,
      },
    );
    return response.data?['textOnly'] == true;
  });

  @override
  Future<void> setSlotPosterStyle({
    required String planId,
    required int slotIndex,
    required String? posterStyle,
  }) => _action(() async {
    // Sent even when null: null is "the page's default", not "unchanged".
    await _client.patch<Map<String, dynamic>>(
      ApiPaths.planner,
      data: <String, dynamic>{
        'planId': planId,
        'slotIndex': slotIndex,
        'updates': <String, dynamic>{'posterStyle': posterStyle},
      },
    );
  });

  @override
  Future<void> initWeekPlan() => _action(() async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.aiInitWeekPlan,
    );
    final Map<String, dynamic>? data = response.data;
    if (data != null && data['ok'] == false) {
      throw PlannerActionFailure(
        code: 'FAILED',
        message:
            data['error'] as String? ?? 'Failed to generate your content plan.',
      );
    }
  });

  @override
  Future<ArticleWritten> writeArticle({
    required int weekNumber,
    required int season,
    bool force = false,
    String? sourcePostId,
  }) => _action(() async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiPaths.writeArticle,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        if (force) 'force': true,
        'sourcePostId': ?sourcePostId,
      },
    );
    final Map<String, dynamic> data =
        response.data ?? const <String, dynamic>{};
    final Object? article = data['article'];
    if (article is! Map<String, dynamic>) {
      throw const PlannerActionFailure(code: 'FAILED');
    }
    return ArticleWritten(
      article: WeeklyArticle.fromJson(article),
      firstComment: data['firstComment'] as String?,
      written: data['written'] == true,
    );
  });

  @override
  Future<NewsStatus> fetchNewsStatus() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        ApiPaths.plannerNews,
      );
      final Map<String, dynamic>? data = response.data;
      return data == null ? NewsStatus.off : NewsStatus.fromJson(data);
    } on Object {
      return NewsStatus.off;
    }
  }

  @override
  Future<NewsResult> findNews({required int weekNumber, required int season}) =>
      _action(() async {
        final response = await _client.post<Map<String, dynamic>>(
          ApiPaths.plannerNews,
          data: <String, dynamic>{'weekNumber': weekNumber, 'season': season},
        );
        return NewsResult.fromJson(response.data ?? const <String, dynamic>{});
      });

  @override
  Future<NewsResult> pickNews({
    required int weekNumber,
    required int season,
    required int pickedIndex,
  }) => _action(() async {
    final response = await _client.put<Map<String, dynamic>>(
      ApiPaths.plannerNews,
      data: <String, dynamic>{
        'weekNumber': weekNumber,
        'season': season,
        'pickedIndex': pickedIndex,
      },
    );
    return NewsResult.fromJson(response.data ?? const <String, dynamic>{});
  });
}

/// In-memory [PlannerRepository] for the `mock` flavor.
///
/// Shaped like a real mid-week state so the screen's statuses are all
/// exercisable: two published, one awaiting approval, the rest planned.
class FakePlannerRepository implements PlannerRepository {
  FakePlannerRepository();

  static const List<String> _days = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  WeekPlan _plan = WeekPlan(
    id: 'mock-plan-1',
    weekNumber: 3,
    season: 1,
    phase: 'Credibility',
    topic: 'Why most onboarding fails in week one',
    generatedAt: '2026-09-14T04:00:00.000Z',
    posts: <PlanSlot>[
      // Carries the REAL week shape. It used to omit `kind` entirely, so every
      // one of the seven days resolved to DayKind.post — which meant the mock
      // flavor, the thing this app is manually tested on, showed a week the
      // product stopped producing: seven publishable posts, a Generate button
      // on all of them, and no video or newsletter day at all. A fixture that
      // disagrees with the server about the shape of the week hides exactly
      // the bugs it exists to surface.
      for (int i = 0; i < 7; i++)
        PlanSlot(
          day: _days[i],
          // Read off the shared table, not written out again. These used to
          // be two literals here: formats of 'image'/'poll' — values the
          // server's PostFormat does not contain, rendered straight onto the
          // pill the user reads — and a Friday poll, which is a day the week
          // stopped having when Friday became a video script.
          format: dayFormatAt(i),
          type: dayTypeAt(i),
          rawKind: dayKindAt(i).wire,
          restDay: dayKindAt(i) == DayKind.rest,
          title: <String>[
            'Five steps to a first week that sticks',
            '',
            'The onboarding I got wrong, and what it cost',
            'The handover problem, and how to fix it',
            'What the new hiring report gets wrong',
            '',
            '',
          ][i],
          // The playbook fields a week planned from 25 Nov 2026 carries on
          // each post day. Monday teaches with an AI poster, Wednesday is a
          // story that wants the user's photo, and Friday — week 3 is odd —
          // is the week's news post, still open so the picker can be used.
          rawRole: roleForDay(i)?.wire,
          formatId: switch (i) {
            0 => 'numbered_steps',
            2 => 'mistake_lesson',
            4 => 'industry_take',
            _ => null,
          },
          rawImageKind: switch (i) {
            0 || 4 => 'ai_poster',
            2 => 'photo',
            _ => null,
          },
          rawReview: switch (i) {
            0 => <String, dynamic>{
              'ok': true,
              'errors': <String>[],
              'warnings': <String>[],
              'checkedAt': '2026-11-23T04:00:00.000Z',
              'refined': true,
            },
            2 => <String, dynamic>{
              'ok': false,
              'errors': <String>[
                'End with a real question for the reader (six words or more).',
              ],
              'warnings': <String>[
                'Shorten the first line to under 60 characters.',
              ],
              'checkedAt': '2026-11-24T04:00:00.000Z',
              'refined': false,
            },
            _ => null,
          },
          rawNews: i == 4 ? _fakeNews(0) : null,
          // Only a post day has a publish ladder to climb. Thursday stays
          // `planned` for ever on the server too — its real state lives in
          // the article row.
          status: switch (i) {
            0 => SlotStatus.published,
            2 => SlotStatus.generated,
            _ => SlotStatus.planned,
          },
          postId: switch (i) {
            0 => 'mock-post-1',
            2 => 'mock-post-2',
            _ => null,
          },
        ),
    ],
  );

  /// Three headlines from the last week, as the server's search stores them.
  static Map<String, dynamic> _fakeNews(int picked) {
    final DateTime now = DateTime.now().toUtc();
    String day(int back) =>
        now.subtract(Duration(days: back)).toIso8601String().substring(0, 10);
    return <String, dynamic>{
      'candidates': <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Companies cut onboarding budgets as hiring slows',
          'source': 'The Economic Times',
          'url': 'https://economictimes.indiatimes.com/jobs/onboarding-budgets',
          'publishedAt': day(2),
          'summary':
              'A survey of 400 firms finds onboarding spend down this year. '
              'Most moved it into manager time instead.',
        },
        <String, dynamic>{
          'title': 'New report: first-90-day attrition at a five-year high',
          'source': 'Mint',
          'url': 'https://www.livemint.com/news/first-90-days-attrition',
          'publishedAt': day(4),
          'summary': 'Early attrition rose for the third year running.',
        },
        <String, dynamic>{
          'title': 'Remote hires report weaker first-week support',
          'source': 'Business Standard',
          'url': 'https://www.business-standard.com/remote-first-week',
          'publishedAt': null,
          'summary':
              'Remote joiners rated their first week lower than office ones.',
        },
      ],
      'pickedIndex': picked,
      'fetchedAt': now.subtract(const Duration(days: 1)).toIso8601String(),
      'query': 'HR onboarding India',
      'formatId': 'industry_take',
      'fallback': <String, dynamic>{
        'formatId': 'myth_flip',
        'imageKind': 'text_card',
        'posterTag': null,
        'formatFellBack': false,
      },
    };
  }

  /// The week the fake pretends it is. Weeks after this have no plan yet.
  static const int _currentWeek = 3;

  @override
  Future<PlannerState> fetchWeek({int? week, int? season}) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final int asked = week ?? _currentWeek;

    // A week that has not been generated yet.
    //
    // This used to ignore its arguments entirely and hand back week 3's plan
    // whatever was asked for, so `plan == null` — the whole locked-preview
    // branch at the top of PlannerPage.build, and the `_UpcomingWeek` card it
    // renders — was unreachable on the build this app is manually tested on.
    // The server answers exactly this for any week the Saturday run has not
    // reached: no plan, plus the season roadmap's own topic so the week can
    // still be previewed.
    if (asked > _currentWeek) {
      final int ahead = asked - _currentWeek;
      return PlannerState(
        plan: null,
        currentWeekNumber: _currentWeek,
        currentSeason: 1,
        upcomingTopic: _upcoming[(ahead - 1) % _upcoming.length].$1,
        upcomingPhase: _upcoming[(ahead - 1) % _upcoming.length].$2,
        upcomingTitle: _upcoming[(ahead - 1) % _upcoming.length].$3,
      );
    }

    // A week already behind us is finished: every post day published, and
    // nothing left to approve. Returning the CURRENT week's plan verbatim for
    // week 2 put a half-done week under a "Week 2" heading and left the
    // finished-week state — the one a user browsing back actually sees —
    // without a fixture. The titles are reused; the state is not.
    if (asked < _currentWeek) {
      return PlannerState(
        plan: _plan.copyWith(
          weekNumber: asked,
          posts: <PlanSlot>[
            for (final PlanSlot slot in _plan.posts)
              slot.isPublishable
                  ? slot.copyWith(
                      status: SlotStatus.published,
                      postId: 'mock-post-w$asked-${slot.day}',
                    )
                  : slot,
          ],
        ),
        currentWeekNumber: _currentWeek,
        currentSeason: 1,
      );
    }

    return PlannerState(
      plan: _plan,
      currentWeekNumber: _currentWeek,
      currentSeason: 1,
    );
  }

  /// What the season roadmap already holds for weeks nobody has generated.
  /// `title` is the Thursday newsletter's, as the season plan writes it.
  static const List<(String, String, String)> _upcoming =
      <(String, String, String)>[
        (
          'What the first ninety days should actually cost',
          'Credibility',
          'Onboarding is a budget line, not a kindness',
        ),
        (
          'The handover nobody writes down',
          'Credibility',
          'Every departure takes a manual with it',
        ),
        (
          'Hiring for the job you will have in a year',
          'Authority',
          'Most job specs describe the last person who left',
        ),
      ];

  @override
  Future<ApproveResult> approveSlot({
    required String planId,
    required int slotIndex,
  }) async {
    final WeekPlan plan = await updateSlot(
      planId: planId,
      slotIndex: slotIndex,
      status: SlotStatus.approved,
    );
    final PlanSlot slot = plan.posts[slotIndex];

    // The roadmap's "awaiting approval" card becomes "scheduled" — the same
    // move the server makes, on the same event. Both surfaces read one row.
    FakeAutoPostState.approved();

    return ApproveResult(
      plan: plan,
      // The fake has no calendar, so it reports the honest "approved but not
      // scheduled" branch rather than inventing a publish time.
      scheduledFor: null,
      postUpdated: slot.postId != null,
    );
  }

  @override
  Future<GeneratedSlot> generateSlotPost({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final PlanSlot slot = _plan.posts[slotIndex];

    // Five days in seven have nothing for the post generator to make, and the
    // server refuses them with NOT_A_POST_DAY before generating anything. The fake
    // used to generate a post for any index, so the one failure kind a user
    // can actually reach by tapping — and the branch that tells them a retry
    // will never work — could not be walked in mock at all.
    if (!slot.isPublishable) {
      throw const PlannerGenerateFailure(
        kind: PlannerGenerateFailureKind.notAPostDay,
        message: 'That day is not a post day.',
      );
    }

    if (!force && slot.postId != null) {
      return GeneratedSlot(postId: slot.postId, alreadyGenerated: true);
    }
    // A SLAY day with no story: the server writes nothing and asks its one
    // question (NO_IDEA), answered in the chat Write.
    if (slot.isSlay && slot.ideaSource == null) {
      throw const PlannerGenerateFailure(
        kind: PlannerGenerateFailureKind.failed,
        code: 'NO_IDEA',
        message: 'Sample: what happened at work this week that surprised you?',
      );
    }
    final String id = 'mock-post-$slotIndex';
    _plan = _plan.copyWith(
      posts: <PlanSlot>[
        for (int i = 0; i < _plan.posts.length; i++)
          if (i == slotIndex)
            _plan.posts[i].copyWith(status: SlotStatus.generated, postId: id)
          else
            _plan.posts[i],
      ],
    );
    return GeneratedSlot(postId: id);
  }

  @override
  Future<GeneratedSlot> generateSlotCarousel({
    required String planId,
    required int slotIndex,
    bool force = false,
  }) => generateSlotPost(planId: planId, slotIndex: slotIndex, force: force);

  /// A 1×1 transparent PNG — the same stand-in the fake compose repository
  /// uses. It lays the image panel out correctly without shipping a fixture,
  /// and it keeps the mock flavor walking the poster branch: returning null
  /// here would mean mock quietly reproduces the very bug this pair of calls
  /// exists to fix.
  static const String _pixel =
      'data:image/png;base64,'
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

  @override
  Future<String?> generateSlotPoster({
    required String topic,
    required String content,
    required String posterTitle,
    required String slotType,
    required String userName,
    String? profileImageUrl,
    String? posterTag,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return _pixel;
  }

  @override
  Future<void> attachPostImage({
    required String postId,
    required String imageUrl,
  }) async {
    // The fake's plan holds no bodies, so there is nothing to hang this on.
    // Still an await, because the controller's timing — the row sits in
    // `generating` until both calls return — is the thing mock is for.
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<WeekPlan> changeTopic({
    required String planId,
    required String topic,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    _plan = _plan.copyWith(topic: topic);
    return _plan;
  }

  @override
  Future<String> regenerateTitle({
    required String planId,
    required int slotIndex,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final String title = 'A sharper line for ${_plan.posts[slotIndex].day}';
    _plan = _plan.copyWith(
      posts: <PlanSlot>[
        for (int i = 0; i < _plan.posts.length; i++)
          if (i == slotIndex)
            _plan.posts[i].copyWith(title: title, titleEditedByUser: false)
          else
            _plan.posts[i],
      ],
    );
    return title;
  }

  @override
  Future<WeekPlan> updateSlot({
    required String planId,
    required int slotIndex,
    String? title,
    bool? titleEditedByUser,
    SlotStatus? status,
    String? posterTag,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final List<PlanSlot> posts = List<PlanSlot>.of(_plan.posts);
    posts[slotIndex] = posts[slotIndex].copyWith(
      title: title ?? posts[slotIndex].title,
      titleEditedByUser:
          titleEditedByUser ?? posts[slotIndex].titleEditedByUser,
      status: status ?? posts[slotIndex].status,
      posterTag: posterTag ?? posts[slotIndex].posterTag,
    );
    _plan = _plan.copyWith(posts: posts);
    return _plan;
  }

  /// Seeded so both video states are walkable without a server: Wednesday is
  /// written and waiting, Friday has nothing — which is the state the
  /// Generate button exists for and the one Sunday's batch failing leaves
  /// behind.
  List<VideoScript> _scripts = <VideoScript>[
    const VideoScript(
      id: 'mock-script-wed',
      weekNumber: 3,
      season: 1,
      dayIndex: 2,
      title: 'The onboarding deck nobody reads',
      hook: 'Your onboarding deck is written for the person who wrote it.',
      caption:
          'We rebuilt ours around the first question a new joiner actually '
          'asks. Week-one attrition halved.\n\nThe deck was never the '
          'problem. The order was.',
      beats: <VideoBeat>[
        VideoBeat(
          seconds: 0,
          say: 'Your onboarding deck is written for the person who wrote it.',
          show: 'Talking to camera, no titles yet.',
        ),
        VideoBeat(
          seconds: 4,
          say:
              'Ours opened with the org chart. Nobody asked for the org '
              'chart.',
          show: 'Cut to a slide of an org chart, then cut away fast.',
        ),
        VideoBeat(
          seconds: 11,
          say:
              'The first question is always the same — what am I supposed to '
              'do today.',
          show: 'Text on screen: "what do I do today?"',
        ),
        VideoBeat(
          seconds: 18,
          say:
              'So we put that on slide one, and moved everything else behind '
              'it.',
          show: 'New deck, slide one, held for a beat.',
        ),
        VideoBeat(
          seconds: 26,
          say: 'Week-one attrition halved. Same content. Different order.',
          show: 'Back to camera.',
        ),
      ],
    ),
  ];

  @override
  Future<List<VideoScript>> fetchWeekScripts({
    required int week,
    required int season,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _scripts;
  }

  @override
  Future<VideoScript?> markScriptPosted({
    required int weekNumber,
    required int season,
    required int dayIndex,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final int i = _scripts.indexWhere(
      (VideoScript v) => v.dayIndex == dayIndex,
    );
    if (i == -1) return null;
    final VideoScript posted = _scripts[i].copyWith(
      status: 'published',
      publishedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _scripts = List<VideoScript>.of(_scripts)..[i] = posted;
    return posted;
  }

  @override
  Future<VideoScript> generateScript({
    required int weekNumber,
    required int season,
    required int dayIndex,
    bool force = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final VideoScript written = VideoScript(
      id: 'mock-script-$dayIndex',
      weekNumber: weekNumber,
      season: season,
      dayIndex: dayIndex,
      title: 'Written on demand',
      hook: 'Nobody gets promoted for the work nobody can see.',
      caption:
          'Write the summary. Send it upward. It is not bragging, it is '
          'reporting.',
      beats: const <VideoBeat>[
        VideoBeat(
          seconds: 0,
          say: 'Nobody gets promoted for the work nobody can see.',
          show: 'Camera, close.',
        ),
        VideoBeat(
          seconds: 6,
          say: 'Not because it did not happen — because nobody was told.',
          show: 'Text on screen: "nobody was told".',
        ),
        VideoBeat(
          seconds: 14,
          say: 'Five lines on a Friday. What shipped, what it changed.',
          show: 'A short written list, held.',
        ),
      ],
    );
    final int i = _scripts.indexWhere(
      (VideoScript v) => v.dayIndex == dayIndex,
    );
    _scripts = List<VideoScript>.of(_scripts);
    if (i == -1) {
      _scripts.add(written);
    } else {
      _scripts[i] = written;
    }
    return written;
  }

  @override
  Future<ArticleState> fetchArticle({int? week, int? season}) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return ArticleState(
      weekNumber: 3,
      season: 1,
      // Held, not hardcoded. It used to be a literal, which meant
      // `isFirstArticle` was false for ever under the fake and the whole
      // name-your-newsletter flow — the one this fixture exists to let someone
      // walk — was unreachable on the build the app is manually tested on.
      newsletterName: _newsletterName,
      // Exactly how the server computes it.
      isFirstArticle: _newsletterName == null,
      article: _articleFixture.copyWith(
        // Read back from what setArticleSchedule and markArticlePublished
        // stored, so both flows are walkable end to end against the fake.
        scheduledFor: _articleScheduledFor,
        publishedAt: _articlePublishedAt,
        title: _articleTitle ?? _articleFixture.title,
        body: _articleBody ?? _articleFixture.body,
        status: _articleStatus,
        sourcePostId: _articleSourcePostId,
      ),
      source: _sampleSources
          .where((ArticleSourceOption o) => o.postId == _articleSourcePostId)
          .firstOrNull,
      sourceOptions: _sampleSources,
    );
  }

  /// Sample posts the mock article can expand ("Pick another post").
  static const List<ArticleSourceOption> _sampleSources = <ArticleSourceOption>[
    ArticleSourceOption(
      postId: 'mock-post-wed',
      weekNumber: 3,
      dayIndex: 2,
      day: 'Wed',
      title: 'Sample: the handoff nobody documents',
      impressions: 412,
      status: 'published',
    ),
    ArticleSourceOption(
      postId: 'mock-post-mon',
      weekNumber: 3,
      day: 'Mon',
      title: 'Sample: three steps to a cleaner brief',
      status: 'published',
    ),
  ];

  @override
  Future<String> fetchArticleBody({int? week, int? season}) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    // The fixture carries its body inline; the real one fetches it. The split
    // is a wire concern, so the fake answers the same question either way.
    return (await fetchArticle(week: week, season: season)).article?.body ?? '';
  }

  /// Null to begin with, so the first-article flow is the state the mock
  /// opens in. Set by [setNewsletterName] and read back by [fetchArticle],
  /// which is what makes the whole loop walkable without a server.
  String? _newsletterName;

  @override
  Future<String> setNewsletterName(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _newsletterName = name.trim();
  }

  /// Held so fetchArticle can read them back. Both start null, which is the
  /// state the reminder prompt and the "I published it" button exist for — a
  /// fixture that returned either would hide the flow it stands in for.
  String? _articleScheduledFor;
  String? _articlePublishedAt;

  @override
  Future<WeeklyArticle?> setArticleSchedule({
    required int weekNumber,
    required int season,
    required DateTime? when,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    // Refuses for the same two reasons the server does, so both failure
    // messages are walkable without a backend.
    if (_articlePublishedAt != null) {
      throw const PlannerScheduleRefused(
        'You have already published this one — there is nothing left to '
        'remind you about.',
      );
    }
    if (when != null && !when.isAfter(DateTime.now())) {
      throw const PlannerScheduleRefused(
        'Pick a time that has not already passed.',
      );
    }
    _articleScheduledFor = when?.toUtc().toIso8601String();
    // The updated article, as the route answers. Returning null meant any
    // caller that reconciles from the response — rather than re-fetching —
    // took the empty branch in mock and the real one against a server, which
    // is a difference the fake exists to NOT have.
    return _articleNow();
  }

  @override
  Future<WeeklyArticle?> markArticlePublished({
    required int weekNumber,
    required int season,
    String? publishedUrl,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _articlePublishedAt = DateTime.now().toUtc().toIso8601String();
    _articleStatus = 'published';
    return _articleNow();
  }

  /// The user's edits and "Not this week", held so fetchArticle reads them
  /// back — the same refusals as the server's.
  String? _articleTitle;
  String? _articleBody;
  String _articleStatus = 'ready';

  @override
  Future<WeeklyArticle?> editArticle({
    required int weekNumber,
    required int season,
    String? title,
    String? body,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (_articlePublishedAt != null) {
      throw const ArticleEditRefused(
        'This article is published, so it can no longer be changed here.',
      );
    }
    if (title != null && title.trim().isEmpty) {
      throw const ArticleEditRefused('The title cannot be empty.');
    }
    if (body != null && body.trim().isEmpty) {
      throw const ArticleEditRefused('The article cannot be empty.');
    }
    if (title != null) _articleTitle = title.trim();
    if (body != null) _articleBody = body.trim();
    return _articleNow();
  }

  @override
  Future<WeeklyArticle?> skipArticle({
    required int weekNumber,
    required int season,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (_articlePublishedAt != null) {
      throw const ArticleEditRefused(
        'You already marked this one as published.',
      );
    }
    _articleStatus = 'skipped';
    _articleScheduledFor = null;
    return _articleNow();
  }

  // ── The playbook week ────────────────────────────────────────────────────

  PlanSlot _slotAt(int dayIndex) => _plan.posts[dayIndex];

  void _replaceSlot(int dayIndex, PlanSlot Function(PlanSlot) edit) {
    _plan = _plan.copyWith(
      posts: <PlanSlot>[
        for (int i = 0; i < _plan.posts.length; i++)
          i == dayIndex ? edit(_plan.posts[i]) : _plan.posts[i],
      ],
    );
  }

  @override
  Future<RefineResult> refinePost({
    required int weekNumber,
    required int season,
    required int dayIndex,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!_slotAt(dayIndex).hasPost) {
      throw const PlannerActionFailure(
        code: 'NO_POST',
        message: 'Write the post first.',
      );
    }
    const Map<String, dynamic> clean = <String, dynamic>{
      'ok': true,
      'errors': <String>[],
      'warnings': <String>[],
      'checkedAt': '2026-11-25T04:00:00.000Z',
      'refined': true,
    };
    _replaceSlot(dayIndex, (PlanSlot s) => s.copyWith(rawReview: clean));
    return RefineResult(
      ok: true,
      changed: true,
      review: SlotReview.tryParse(clean)!,
    );
  }

  @override
  Future<SlotPhotoUpload> uploadSlotPhoto({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required Uint8List bytes,
    required String filename,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _replaceSlot(
      dayIndex,
      (PlanSlot s) => s.copyWith(
        rawReferencePhoto: <String, dynamic>{
          'path': 'mock-user/$filename',
          'uploadedAt': DateTime.now().toUtc().toIso8601String(),
        },
      ),
    );
    return SlotPhotoUpload(
      photoGuide: _slotAt(dayIndex).formatSpec?.photoGuide,
    );
  }

  /// The fake keeps the consent the way the server does: once given in the
  /// image step, the next reference generation needs no box.
  bool _photoConsent = false;

  @override
  Future<SlotImageMade> makeSlotImage({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required SlotImageMode mode,
    bool consent = false,
    int? variant,
    String? posterStyle,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final PlanSlot slot = _slotAt(dayIndex);
    if (!slot.hasPost) {
      throw const PlannerActionFailure(
        code: 'NO_POST',
        message: 'Write the post first.',
      );
    }
    if (mode == SlotImageMode.reference || mode == SlotImageMode.asIs) {
      if (!slot.hasReferencePhoto) {
        throw const PlannerActionFailure(
          code: 'NO_PHOTO',
          message: 'Add a photo first.',
        );
      }
    }
    if (consent) _photoConsent = true;
    if (mode == SlotImageMode.reference && !_photoConsent) {
      throw const PlannerActionFailure(
        code: 'CONSENT_REQUIRED',
        message: 'Tick the box to send your photo to OpenAI first.',
      );
    }
    final String url =
        'https://picsum.photos/seed/plexaverse-slot-${variant ?? 0}/1080/1350';
    _replaceSlot(
      dayIndex,
      (PlanSlot s) => s.copyWith(
        previewImageUrl: url,
        fullImageUrl: url,
        textOnly: false,
        posterStyle: posterStyle ?? s.posterStyle,
      ),
    );
    return SlotImageMade(
      imageUrl: url,
      kindUsed: mode == SlotImageMode.card ? 'template' : 'ai_poster',
    );
  }

  @override
  Future<bool> setSlotTextOnly({
    required int weekNumber,
    required int season,
    required int dayIndex,
    required bool textOnly,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _replaceSlot(
      dayIndex,
      (PlanSlot s) => textOnly
          ? s.copyWith(
              textOnly: true,
              previewImageUrl: null,
              fullImageUrl: null,
            )
          : s.copyWith(textOnly: false),
    );
    return textOnly;
  }

  @override
  Future<void> setSlotPosterStyle({
    required String planId,
    required int slotIndex,
    required String? posterStyle,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _replaceSlot(
      slotIndex,
      (PlanSlot s) => s.copyWith(posterStyle: posterStyle),
    );
  }

  /// The mock's first plan exists from the start; asking again is a no-op,
  /// as on the server.
  @override
  Future<void> initWeekPlan() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
  }

  @override
  Future<ArticleWritten> writeArticle({
    required int weekNumber,
    required int season,
    bool force = false,
    String? sourcePostId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    _articleSourcePostId = sourcePostId ?? _articleSourcePostId;
    return ArticleWritten(
      article: _articleNow().copyWith(sourcePostId: _articleSourcePostId),
      written: true,
    );
  }

  /// The post the sample article expands, once one is picked.
  String? _articleSourcePostId;

  @override
  Future<NewsStatus> fetchNewsStatus() async =>
      const NewsStatus(enabled: true, entitled: true);

  @override
  Future<NewsResult> findNews({
    required int weekNumber,
    required int season,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final int dayIndex = newsDayFor(weekNumber).dayIndex;
    final PlanSlot slot = _slotAt(dayIndex);
    if (!slot.isOpen) {
      throw const PlannerActionFailure(
        code: 'ALREADY_WRITTEN',
        message: 'This post is already written.',
      );
    }
    _replaceSlot(dayIndex, (PlanSlot s) => s.copyWith(rawNews: _fakeNews(0)));
    return NewsResult(dayIndex: dayIndex, news: _slotAt(dayIndex).news);
  }

  @override
  Future<NewsResult> pickNews({
    required int weekNumber,
    required int season,
    required int pickedIndex,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final int dayIndex = newsDayFor(weekNumber).dayIndex;
    _replaceSlot(
      dayIndex,
      (PlanSlot s) => s.copyWith(rawNews: _fakeNews(pickedIndex)),
    );
    return NewsResult(dayIndex: dayIndex, news: _slotAt(dayIndex).news);
  }

  /// The one article every path in this fake reads from.
  static final WeeklyArticle _articleFixture = const WeeklyArticle(
    id: 'mock-article-1',
    weekNumber: 3,
    season: 1,
    newsletterNameSuggestions: <String>[
      'The Onboarding Letter',
      'First Week',
      'Day One',
      'The Joining Note',
      'Week One Review',
    ],
    // The SERVER counts this, from a body this fixture only stubs.
    // Left unset it rendered "0 min read" on the one build the app is
    // manually tested on — a number that is never zero in production,
    // for an article the spec puts at 1200–1800 words.
    readingMinutes: 7,
    title: 'Onboarding is a design problem, not a documentation problem',
    thesis:
        'Teams keep fixing onboarding by writing more documentation, when '
        'the failure is almost always a design failure in the first week.',
    subtitle: 'Why more documentation never fixes the first week.',
    body:
        'Most teams treat onboarding as a documentation exercise. Write '
        'enough down, the thinking goes, and a new joiner will find their '
        'way.\n\nIt does not work, and the reason is not effort.\n\n'
        '## The first week decides the year\n\n'
        '(…full article body…)',
    sections: <String>[
      'The first week decides the year',
      'Three metrics nobody tracks',
      'The handover problem',
      'A checklist you can steal',
    ],
  );

  /// The article as it stands, body stripped — the shape the route returns
  /// from both POST actions. Built from the same two fields `fetchArticle`
  /// reads back, so the three can never drift apart.
  WeeklyArticle _articleNow() => _articleFixture.copyWith(
    body: '',
    title: _articleTitle ?? _articleFixture.title,
    status: _articleStatus,
    scheduledFor: _articleScheduledFor,
    publishedAt: _articlePublishedAt,
  );
}

/// Mock ↔ real switch on `useFakeBackend`. A release build can never resolve
/// the fake — the assert mirrors the other slices.
final Provider<PlannerRepository> plannerRepositoryProvider =
    Provider<PlannerRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakePlannerRepository();
      return ApiPlannerRepository(ref.watch(dioClientProvider));
    });
