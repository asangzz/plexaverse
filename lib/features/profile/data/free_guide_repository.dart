import 'dart:convert' show utf8;

import 'package:dio/dio.dart'
    show
        DioException,
        DioMediaType,
        FormData,
        MultipartFile,
        Options,
        Response,
        ResponseType;
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_paths.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/failure.dart';
import '../../../core/plan/plan_refusal.dart';
import '../domain/free_guide.dart';

/// The free guide's seam — `/api/mobile/v1/guide/**`, the twins of the
/// web's `/api/guide/**`. Every write answers the whole [GuideView].
///
/// A plan refusal (ideas, outline: `ai_guide_draft`) is thrown as the
/// [PlanRefusal] itself, so the screen opens the plan sheet; anything else
/// as a [GuideFailure] in the server's words.
abstract class FreeGuideRepository {
  Future<GuideView> fetch();
  Future<GuideView> ideas();
  Future<GuideView> outline({
    required String title,
    required String promise,
    String? instruction,
  });
  Future<GuideView> save(Map<String, dynamic> body);
  Future<GuideView> show(bool show);
  Future<GuideView> upload(List<int> bytes, String fileName, {String? title});
  Future<GuideView> removeUpload();
  Future<GuidePdf> pdf();
}

class ApiFreeGuideRepository implements FreeGuideRepository {
  ApiFreeGuideRepository(this._client);

  final DioClient _client;

  Future<GuideView> _view(
    Future<Response<Map<String, dynamic>>> Function() run,
  ) async {
    try {
      final Map<String, dynamic>? data = (await run()).data;
      if (data == null) {
        throw const GuideFailure('That did not come through. Try again.');
      }
      return GuideView.fromJson(data);
    } on GuideFailure {
      rethrow;
    } on DioException catch (e) {
      throw _mapped(e);
    }
  }

  Object _mapped(DioException e) {
    final PlanRefusal? no = PlanRefusal.fromDioException(e);
    if (no != null) return no;
    final Object? err = e.error;
    final Failure? f = err is Failure ? err : null;
    final String said = f?.message?.trim() ?? '';
    return GuideFailure(switch (f) {
      NetworkFailure() => 'No connection. Check your network and try again.',
      AuthFailure() => 'Your session expired. Sign in again.',
      _ => said.isEmpty ? 'Something went wrong. Try once more.' : said,
    }, code: f?.errorCode);
  }

  @override
  Future<GuideView> fetch() =>
      _view(() => _client.get<Map<String, dynamic>>(ApiPaths.guide));

  @override
  Future<GuideView> ideas() =>
      _view(() => _client.post<Map<String, dynamic>>(ApiPaths.guideIdeas));

  @override
  Future<GuideView> outline({
    required String title,
    required String promise,
    String? instruction,
  }) => _view(
    () => _client.post<Map<String, dynamic>>(
      ApiPaths.guideOutline,
      data: <String, dynamic>{
        'title': title,
        'promise': promise,
        if (instruction != null && instruction.trim().isNotEmpty)
          'instruction': instruction.trim(),
      },
    ),
  );

  @override
  Future<GuideView> save(Map<String, dynamic> body) => _view(
    () => _client.put<Map<String, dynamic>>(ApiPaths.guide, data: body),
  );

  @override
  Future<GuideView> show(bool show) => _view(
    () => _client.put<Map<String, dynamic>>(
      ApiPaths.guideShow,
      data: <String, dynamic>{'show': show},
    ),
  );

  @override
  Future<GuideView> upload(List<int> bytes, String fileName, {String? title}) =>
      _view(
        () => _client.sendMultipart<Map<String, dynamic>>(
          ApiPaths.guideUpload,
          FormData.fromMap(<String, dynamic>{
            'file': MultipartFile.fromBytes(
              bytes,
              filename: fileName,
              contentType: DioMediaType('application', 'pdf'),
            ),
            if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
          }),
        ),
      );

  @override
  Future<GuideView> removeUpload() =>
      _view(() => _client.delete<Map<String, dynamic>>(ApiPaths.guideUpload));

  @override
  Future<GuidePdf> pdf() async {
    try {
      final Response<List<int>> r = await _client.get<List<int>>(
        ApiPaths.guidePdf,
        queryParameters: <String, dynamic>{'download': '1'},
        options: Options(responseType: ResponseType.bytes),
      );
      final List<int>? bytes = r.data;
      // A body that is not a PDF is not the guide, whatever its status.
      if (bytes == null ||
          bytes.length < 5 ||
          utf8.decode(bytes.sublist(0, 5), allowMalformed: true) != '%PDF-') {
        throw const GuideFailure('Could not make your PDF. Try again.');
      }
      return GuidePdf(
        bytes: bytes,
        fileName: _fileName(r.headers.value('content-disposition')),
      );
    } on GuideFailure {
      rethrow;
    } on DioException catch (e) {
      final Object m = _mapped(e);
      throw m is GuideFailure
          ? m
          : const GuideFailure('Could not make your PDF. Try again.');
    }
  }

  static String _fileName(String? disposition) {
    final RegExpMatch? m = RegExp(
      r'filename="?([^";]+)"?',
    ).firstMatch(disposition ?? '');
    final String? name = m?.group(1)?.trim();
    return name == null || name.isEmpty ? 'Free-guide.pdf' : name;
  }
}

/// In-memory guide for the mock flavor and the tests: plays the server's
/// rules, with obviously sample words.
class FakeFreeGuideRepository implements FreeGuideRepository {
  FakeFreeGuideRepository({
    this.latency = const Duration(milliseconds: 300),
    GuideView? view,
    this.refuse,
  }) : view = view ?? const GuideView(profilePublished: true);

  final Duration latency;
  GuideView view;

  /// When set, the AI calls throw it (a [PlanRefusal] or a [GuideFailure]).
  Object? refuse;

  final List<String> writes = <String>[];

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  GuideView _with({
    bool? exists,
    List<GuideIdea>? ideas,
    String? title,
    String? promise,
    GuideOutline? outline,
    bool clearOutline = false,
    bool? uploaded,
    GuideUpload? upload,
    bool clearUpload = false,
    bool? consented,
  }) {
    final GuideOutline? o = clearOutline ? null : (outline ?? view.outline);
    final GuideUpload? u = clearUpload ? null : (upload ?? view.upload);
    final bool ready = o != null || u != null;
    final bool c = consented ?? view.consented;
    final bool shown = c && ready && view.profilePublished;
    return view = GuideView(
      exists: exists ?? true,
      ideas: ideas ?? view.ideas,
      title: title ?? view.title,
      promise: promise ?? view.promise,
      outline: o,
      uploaded: u != null && (uploaded ?? view.uploaded),
      upload: u,
      ready: ready,
      contents: o == null ? null : 'Sample · ${o.steps.length} steps',
      showOnPage: shown,
      consented: c,
      profilePublished: view.profilePublished,
      publicUrl: view.profilePublished
          ? 'https://www.plexaverse.com/sample-handle/guide'
          : null,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<GuideView> fetch() async {
    await _wait();
    return view;
  }

  @override
  Future<GuideView> ideas() async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add('ideas');
    return _with(
      ideas: const <GuideIdea>[
        GuideIdea(
          title: 'Sample: the one-page sales report',
          promise: 'Turn a 12-tab report into one page a manager acts on.',
          source: 'From your story: sample',
        ),
        GuideIdea(
          title: 'Sample: five checks before a dashboard ships',
          promise: 'Catch the errors a manager would notice first.',
          source: 'From your career: sample',
        ),
        GuideIdea(
          title: 'Sample: write a data summary in ten minutes',
          promise: 'A template for the note that goes with every report.',
          source: 'From your best post: sample',
        ),
      ],
    );
  }

  @override
  Future<GuideView> outline({
    required String title,
    required String promise,
    String? instruction,
  }) async {
    await _wait();
    if (refuse != null) throw refuse!;
    writes.add(instruction == null ? 'outline' : 'outline:revise');
    return _with(
      title: title,
      promise: promise,
      outline: GuideOutline.fromJson(<String, dynamic>{
        'steps': <Map<String, String>>[
          for (int i = 1; i <= 3; i++)
            <String, String>{
              'title': 'Sample step $i',
              'body': 'Sample text for step $i, written from your material.',
            },
        ],
        'checklist': <String, dynamic>{
          'title': 'Sample checklist',
          'items': <String>['One', 'Two'],
        },
        'beforeAfter': null,
        'template': null,
      }),
    );
  }

  @override
  Future<GuideView> save(Map<String, dynamic> body) async {
    await _wait();
    writes.add('save');
    final Object? use = body['use'];
    final Object? o = body['outline'];
    return _with(
      title: body['title'] as String?,
      promise: body['promise'] as String?,
      outline: o is Map
          ? GuideOutline.fromJson(o.cast<String, dynamic>())
          : null,
      uploaded: use == null ? null : use == 'upload',
    );
  }

  @override
  Future<GuideView> show(bool show) async {
    await _wait();
    writes.add('show:$show');
    if (show && !(view.ready && view.profilePublished)) {
      throw const GuideFailure(
        'Make your guide and publish your page first.',
        code: 'GUIDE_NOT_READY',
      );
    }
    return _with(consented: show);
  }

  @override
  Future<GuideView> upload(
    List<int> bytes,
    String fileName, {
    String? title,
  }) async {
    await _wait();
    writes.add('upload');
    return _with(
      title: view.title ?? title,
      uploaded: true,
      upload: GuideUpload(bytes: bytes.length, pages: 4),
    );
  }

  @override
  Future<GuideView> removeUpload() async {
    await _wait();
    writes.add('remove');
    return _with(clearUpload: true, uploaded: false);
  }

  @override
  Future<GuidePdf> pdf() async {
    await _wait();
    writes.add('pdf');
    if (!view.ready) {
      throw const GuideFailure('Make your guide first.', code: 'NO_GUIDE');
    }
    return GuidePdf(
      bytes: utf8.encode('%PDF-1.4\n% sample guide\n'),
      fileName: 'Sample-guide.pdf',
    );
  }
}

/// Mock ↔ real switch on `useFakeBackend`.
final Provider<FreeGuideRepository> freeGuideRepositoryProvider =
    Provider<FreeGuideRepository>((Ref ref) {
      final bool useFake = ref.watch(useFakeBackendProvider);
      assert(
        !(kReleaseMode && useFake),
        'useFakeBackend must be false in release builds.',
      );
      if (useFake && !kReleaseMode) return FakeFreeGuideRepository();
      return ApiFreeGuideRepository(ref.watch(dioClientProvider));
    });
