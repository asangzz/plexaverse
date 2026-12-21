import 'package:dio/dio.dart' show DioException, FormData, Response;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/compose_draft.dart';
import '../domain/compose_models.dart';
import '../domain/compose_repository.dart';
import '../domain/linkedin_account.dart';

/// Dio-backed [ComposeRepository].
///
/// [DioClient] already unwraps the `{data, error, meta}` envelope and throws a
/// `DioException` carrying a `Failure` when the envelope reports one, so these
/// methods only ever see the inner payload and never branch on a status code.
///
/// `dio` is imported only here, and only for [FormData] (which `sendMultipart`
/// requires), [Response] and the [DioException] this class translates away.
/// Nothing above `data/` in this slice knows the transport exists.
class ApiComposeRepository implements ComposeRepository {
  const ApiComposeRepository(this._client);

  final DioClient _client;

  /// Translates every wire failure into a [ComposeFailure], once.
  ///
  /// This is the whole reason the application layer can `on ComposeFailure
  /// catch (e)` and show one amber card: without it, each controller method
  /// would have to know that a `DioException` carries a [Failure] on `.error`,
  /// and the plan-refusal branch would end up duplicated at five call sites.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      // The plan gate first: its 402 carries details (when a limit resets)
      // that the generic [Failure] mapping drops.
      final PlanRefusal? refusal = PlanRefusal.fromDioException(e);
      final Object? inner = e.error;
      if (refusal != null) {
        return Future<T>.error(
          ComposeFailure(
            refusal.displayMessage(),
            refusal: refusal,
            code: inner is Failure ? inner.errorCode : null,
          ),
        );
      }
      if (inner is Failure) {
        return Future<T>.error(
          ComposeFailure(
            inner.message ?? _defaultMessage(inner),
            code: inner.errorCode,
          ),
        );
      }
      return Future<T>.error(
        const ComposeFailure('Could not reach Plexaverse. Try again.'),
      );
    } on ComposeFailure {
      rethrow;
    } on Object {
      return Future<T>.error(
        const ComposeFailure('Something went wrong. Try again.'),
      );
    }
  }

  /// The copy shown when the server sent no message of its own.
  static String _defaultMessage(Failure failure) => switch (failure) {
    NetworkFailure() => 'No connection. Check your network and try again.',
    // Reached the server, which is still working on it. Never tell
    // someone to check a connection that demonstrably worked.
    TimeoutFailure() =>
      'That took longer than expected. It may still have gone through — '
          'check before trying again.',
    AuthFailure() => 'Your session expired. Sign in again.',
    NotFoundFailure() => 'That is no longer available.',
    ValidationFailure() => 'Some details were rejected. Check and try again.',
    ClientFailure() => 'That request was rejected.',
    ServerFailure() => 'Plexaverse had a problem. Try again shortly.',
    UnknownFailure() => 'Something went wrong. Try again.',
  };

  @override
  Future<List<LinkedinAccount>> fetchAccounts() => _guard(() async {
    final Response<Map<String, dynamic>> response = await _client
        .get<Map<String, dynamic>>(ApiPaths.linkedInAccounts);

    final List<dynamic> rows =
        (response.data?['accounts'] as List<dynamic>?) ?? const <dynamic>[];

    return rows
        .whereType<Map<String, dynamic>>()
        .map(LinkedinAccount.fromJson)
        .toList(growable: false);
  });

  @override
  Future<List<PosterTagOption>> fetchPosterTags() => _guard(() async {
    final Response<Map<String, dynamic>> response = await _client
        .get<Map<String, dynamic>>(ApiPaths.posterTags);

    final List<dynamic> rows =
        (response.data?['options'] as List<dynamic>?) ?? const <dynamic>[];

    return rows
        .whereType<Map<String, dynamic>>()
        .map(PosterTagOption.fromJson)
        .toList(growable: false);
  });

  @override
  Future<GeneratedPost> generatePost({
    required String topic,
    required ComposeTone tone,
    required ComposeLength length,
    String? reference,
  }) => _guard(() async {
    final String? borrowed = reference?.trim();
    final Response<Map<String, dynamic>> response = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.aiGenerate,
          data: <String, dynamic>{
            'topic': topic,
            'tone': tone.wire,
            'length': length.wire,
            // Omitted rather than sent empty. The route takes any string it is
            // handed, so '' would be a reference post made of nothing — and the
            // prompt would spend its instructions on it.
            if (borrowed != null && borrowed.isNotEmpty) 'reference': borrowed,
          },
        );
    final Map<String, dynamic>? data = response.data;
    if (data == null) {
      throw StateError('ai/generate returned no body');
    }
    return GeneratedPost.fromJson(data);
  });

  @override
  Future<GeneratedPoster> generatePoster(PosterPrompt prompt) => _guard(
    () async {
      final Map<String, dynamic> body = <String, dynamic>{
        'topic': prompt.topic,
        'content': prompt.content,
      };
      if (prompt.posterTitle != null) body['posterTitle'] = prompt.posterTitle;
      if (prompt.userName != null) body['userName'] = prompt.userName;
      if (prompt.profileImageUrl != null) {
        body['profileImageUrl'] = prompt.profileImageUrl;
      }
      if (prompt.category != null) body['category'] = prompt.category;
      if (prompt.posterTag != null) body['posterTag'] = prompt.posterTag;
      if (prompt.posterStyle != null) {
        body['posterStyle'] = prompt.posterStyle;
      }

      final Response<Map<String, dynamic>> response = await _client
          .post<Map<String, dynamic>>(ApiPaths.aiPoster, data: body);
      final Map<String, dynamic>? data = response.data;
      if (data == null) {
        throw StateError('ai/poster returned no body');
      }
      return GeneratedPoster.fromJson(data);
    },
  );

  @override
  Future<UploadedImage> uploadBase64Image(String dataUri) => _guard(() async {
    // The route accepts either a multipart `image` File or a `base64` string
    // field; an AI poster arrives as a data URI, so it takes the second path.
    // The server strips the `data:image/…;base64,` prefix itself.
    final Response<Map<String, dynamic>> response = await _client
        .sendMultipart<Map<String, dynamic>>(
          ApiPaths.uploadImage,
          FormData.fromMap(<String, dynamic>{'base64': dataUri}),
        );
    final Map<String, dynamic>? data = response.data;
    if (data == null) {
      throw StateError('upload/image returned no body');
    }
    return UploadedImage.fromJson(data);
  });

  @override
  Future<CreatedPost> createPost({
    required String content,
    required String status,
    String? title,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
    bool aiEdited = false,
  }) => _guard(() async {
    final Map<String, dynamic> body = <String, dynamic>{
      'content': content,
      'status': status,
    };
    if (title != null && title.isNotEmpty) body['title'] = title;
    if (imageUrl != null) body['imageUrl'] = imageUrl;
    if (imageThumbUrl != null) body['imageThumbUrl'] = imageThumbUrl;
    if (accountId != null) body['accountId'] = accountId;
    // "Written by Plexa" (the web's aiWrittenMarker); absent leaves it.
    if (aiWritten != null) body['aiWritten'] = aiWritten;
    if (aiEdited) body['aiEdited'] = true;
    if (scheduledFor != null) {
      // Local wall-clock → UTC ISO at the boundary. The user picked their own
      // 9am; the server stores an instant.
      body['scheduledFor'] = scheduledFor.toUtc().toIso8601String();
    }

    final Response<Map<String, dynamic>> response = await _client
        .post<Map<String, dynamic>>(ApiPaths.posts, data: body);
    final Map<String, dynamic>? data = response.data;
    if (data == null) {
      throw StateError('posts POST returned no body');
    }
    return CreatedPost.fromJson(data);
  });

  @override
  Future<ExistingPost> fetchPost(String id) => _guard(() async {
    final Response<Map<String, dynamic>> response = await _client
        .get<Map<String, dynamic>>(ApiPaths.post(id));
    final Map<String, dynamic>? data = response.data;
    if (data == null) throw StateError('posts/{id} GET returned no body');
    return ExistingPost.fromJson(data);
  });

  @override
  Future<CreatedPost> updatePost(
    String id, {
    required String content,
    required String status,
    String? title,
    bool imageChanged = false,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
  }) => _guard(() async {
    final Map<String, dynamic> body = <String, dynamic>{
      'content': content,
      'status': status,
      'aiWritten': ?aiWritten,
      'title': title == null || title.isEmpty ? null : title,
      'scheduledFor': scheduledFor?.toUtc().toIso8601String(),
      if (imageChanged) 'imageUrl': imageUrl,
      if (imageChanged) 'imageThumbUrl': imageThumbUrl,
      'accountId': ?accountId,
    };
    final Response<Map<String, dynamic>> response = await _client
        .patch<Map<String, dynamic>>(ApiPaths.post(id), data: body);
    final Map<String, dynamic>? data = response.data;
    if (data == null) throw StateError('posts/{id} PATCH returned no body');
    return CreatedPost.fromJson(data);
  });

  @override
  Future<List<StudioTemplateOption>> fetchTemplates() => _guard(() async {
    final Response<Map<String, dynamic>> response = await _client
        .get<Map<String, dynamic>>(ApiPaths.studioTemplates);
    final List<dynamic> rows =
        (response.data?['templates'] as List<dynamic>?) ?? const <dynamic>[];
    return rows
        .whereType<Map<String, dynamic>>()
        .map(StudioTemplateOption.fromJson)
        .where((StudioTemplateOption t) => t.id.isNotEmpty)
        .toList(growable: false);
  });

  @override
  Future<String> applyTemplate({
    required String templateId,
    required String title,
    required String body,
    required String name,
    required String headline,
    String? logoData,
  }) => _guard(() async {
    final Response<Map<String, dynamic>> response = await _client
        .post<Map<String, dynamic>>(
          ApiPaths.studioCustomize,
          data: <String, dynamic>{
            'templateId': templateId,
            'customizations': <String, dynamic>{
              'title': title,
              'body': body,
              'name': name,
              'headline': headline,
              'logoData': ?logoData,
            },
          },
        );
    final String? url = response.data?['imageUrl'] as String?;
    if (url == null || url.isEmpty) {
      throw StateError('studio/customize returned no image');
    }
    return url;
  });

  @override
  Future<CompanyPublishResult> publishCompanyPost({
    required String content,
    required String organizationId,
    String? imageUrl,
    String? postId,
  }) => _guard(() async {
    final Map<String, dynamic> body = <String, dynamic>{
      'content': content,
      'organizationId': organizationId,
    };
    if (imageUrl != null) body['imageUrl'] = imageUrl;
    if (postId != null) body['postId'] = postId;

    final Response<Map<String, dynamic>> response = await _client
        .post<Map<String, dynamic>>(ApiPaths.linkedInCompanyPost, data: body);
    final Map<String, dynamic>? data = response.data;
    if (data == null) {
      throw StateError('linkedin/company-post returned no body');
    }
    return CompanyPublishResult.fromJson(data);
  });
}

/// In-memory [ComposeRepository] for the `mock` flavor.
///
/// Shaped like a connected personal brand with one account, so the happy path
/// is exercisable without a backend. The generated body is deliberately a real
/// multi-paragraph post rather than lorem: the character counter, the near-limit
/// amber and the preview's line breaks are all things you can only see is
/// wrong with plausible text in them.
class FakeComposeRepository implements ComposeRepository {
  /// Drafts created this session, so each gets its own id.
  int _composed = 0;

  FakeComposeRepository();

  /// A 1×1 transparent PNG. Enough for the attached-image panel and the
  /// preview to lay out correctly without shipping a fixture image.
  static const String _pixel =
      'data:image/png;base64,'
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

  @override
  Future<List<LinkedinAccount>> fetchAccounts() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return const <LinkedinAccount>[
      LinkedinAccount(
        id: 'mock-account-1',
        profileId: 'urn:li:person:mock',
        profileName: 'Asang Borkar',
        profileHeadline: 'Building Plexaverse',
      ),
    ];
  }

  @override
  Future<List<PosterTagOption>> fetchPosterTags() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    // Deliberately mixed. One tag with no live references is the only way the
    // picker's "hide what cannot work" branch is reachable on the mock build,
    // and that branch is the whole reason the counts are on the wire.
    return const <PosterTagOption>[
      PosterTagOption(tag: 'comparison', live: 4),
      PosterTagOption(tag: 'data-story', live: 2),
      PosterTagOption(tag: 'how-to', live: 1),
      PosterTagOption(tag: 'festival', live: 0),
    ];
  }

  @override
  Future<GeneratedPost> generatePost({
    required String topic,
    required ComposeTone tone,
    required ComposeLength length,
    String? reference,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return GeneratedPost(
      content:
          'Most teams treat $topic as a documentation exercise.\n\n'
          'Write enough down, the thinking goes, and the problem solves '
          'itself.\n\n'
          'It does not work, and the reason is not effort.\n\n'
          'What actually moves the needle is the first week.',
      category: 'reflective',
      posterTitle: 'THE FIRST WEEK DECIDES',
      model: 'mock-model',
      provider: 'gemini',
    );
  }

  @override
  Future<GeneratedPoster> generatePoster(PosterPrompt prompt) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return GeneratedPoster(
      imageUrl: _pixel,
      posterTitle: prompt.posterTitle ?? 'MOCK POSTER',
      model: 'mock-image-model',
      provider: 'gemini-poster',
    );
  }

  @override
  Future<UploadedImage> uploadBase64Image(String dataUri) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    // A URL that RESOLVES. `.invalid` is reserved and can never load, so every
    // "successful" upload rendered the image-error state — inverting the one
    // branch this fixture exists to exercise, on the build the app is manually
    // tested on.
    return const UploadedImage(
      url: 'https://picsum.photos/seed/plexa-upload/1200/1200',
      thumbUrl: 'https://picsum.photos/seed/plexa-upload/240/240',
    );
  }

  @override
  Future<CreatedPost> createPost({
    required String content,
    required String status,
    String? title,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
    bool aiEdited = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    // A fresh id per draft. This used to be the constant 'mock-post-1', which
    // is also the id of a PUBLISHED post in the library fixture — with 4,821
    // impressions and a LinkedIn URL on it. Composing a draft and opening it
    // showed someone else's published post, and two drafts were the same row.
    _composed += 1;
    return CreatedPost(
      id: 'mock-composed-$_composed',
      status: status,
      scheduledFor: scheduledFor?.toUtc().toIso8601String(),
      imageUrl: imageUrl,
    );
  }

  /// Sample posts opened from Posts in the mock flavor — the library's
  /// fixture ids open with plausible, plainly sample text.
  @override
  Future<ExistingPost> fetchPost(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return ExistingPost(
      id: id,
      title: 'Sample post',
      content:
          'Sample post opened from Posts.\n\n'
          'Edit the words, change the image and save it again.',
      imageUrl: 'https://picsum.photos/seed/plexa-sample/1080/1350',
      status: 'draft',
      aiWritten: true,
    );
  }

  @override
  Future<CreatedPost> updatePost(
    String id, {
    required String content,
    required String status,
    String? title,
    bool imageChanged = false,
    String? imageUrl,
    String? imageThumbUrl,
    String? accountId,
    DateTime? scheduledFor,
    bool? aiWritten,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return CreatedPost(
      id: id,
      status: status,
      scheduledFor: scheduledFor?.toUtc().toIso8601String(),
      imageUrl: imageUrl,
    );
  }

  @override
  Future<List<StudioTemplateOption>> fetchTemplates() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const <StudioTemplateOption>[
      StudioTemplateOption(id: 'mock-template-1', name: 'Sample template'),
      StudioTemplateOption(id: 'mock-template-2', name: 'Sample quote'),
    ];
  }

  @override
  Future<String> applyTemplate({
    required String templateId,
    required String title,
    required String body,
    required String name,
    required String headline,
    String? logoData,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return _pixel;
  }

  @override
  Future<CompanyPublishResult> publishCompanyPost({
    required String content,
    required String organizationId,
    String? imageUrl,
    String? postId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return const CompanyPublishResult(
      success: true,
      postUrn: 'urn:li:share:mock',
      postUrl: 'https://www.linkedin.com/feed/update/urn:li:share:mock',
    );
  }
}

/// Mock ↔ real switch on `useFakeBackend`. A release build can never resolve
/// the fake — the assert mirrors the other slices.
final Provider<ComposeRepository> composeRepositoryProvider =
    Provider<ComposeRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeComposeRepository();
      return ApiComposeRepository(ref.watch(dioClientProvider));
    });
