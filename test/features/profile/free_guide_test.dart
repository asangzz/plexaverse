import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/network/interceptors/error_interceptor.dart';
import 'package:plexaverse/core/plan/plan_refusal.dart';
import 'package:plexaverse/core/platform/file_picking.dart';
import 'package:plexaverse/core/platform/image_sharing.dart';
import 'package:plexaverse/features/profile/data/free_guide_repository.dart';
import 'package:plexaverse/features/profile/data/profile_steps_repository.dart';
import 'package:plexaverse/features/profile/domain/free_guide.dart';
import 'package:plexaverse/features/profile/presentation/pages/free_guide_page.dart';

/// The free guide (`/guide/**`): the rules the builder shares with the web,
/// the wire, and the builder page.
void main() {
  group('the rules', () {
    test('the box: a yes can always be withdrawn; a new yes needs a ready '
        'guide on a published page', () {
      expect(
        guideToggleState(const GuideView(ready: true)).grantDisabled,
        isTrue,
      );
      expect(
        guideToggleState(
          const GuideView(ready: true, profilePublished: true),
        ).grantDisabled,
        isFalse,
      );
      final ({bool checked, bool grantDisabled, String? heldLine}) held =
          guideToggleState(const GuideView(consented: true));
      expect(held.checked, isTrue);
      expect(held.heldLine, startsWith('On, but hidden while your page'));
    });

    test('the consent words carry the handle, word for word', () {
      expect(
        guideConsentWords('ana'),
        'Show my free guide on my public page at plexaverse.com/ana/guide '
        'for anyone on the internet: its title, its pages and my name. '
        'Nobody needs to sign up or give an email to read or download it.',
      );
      expect(
        handleFromGuideUrl('https://www.plexaverse.com/ana-rao/guide'),
        'ana-rao',
      );
    });

    test('a save sends a changed promise and the outline with its extras', () {
      final GuideOutline o = GuideOutline.fromJson(<String, dynamic>{
        'steps': <Map<String, String>>[
          <String, String>{'title': 'A', 'body': 'a'},
        ],
        'checklist': <String, dynamic>{'title': 'C', 'items': <String>[]},
      });
      final GuideView v = GuideView(title: 'T', promise: 'P', outline: o);
      final Map<String, dynamic> body = guideSavePayload(
        v,
        ' T2 ',
        'P',
        const <GuideStep>[GuideStep(title: ' A ', body: 'b')],
      );
      expect(body['title'], 'T2');
      expect(body.containsKey('promise'), isFalse);
      final Map<String, dynamic> outline =
          body['outline'] as Map<String, dynamic>;
      expect(outline['checklist'], isNotNull);
      expect(outline['steps'], <Map<String, String>>[
        <String, String>{'title': 'A', 'body': 'b'},
      ]);
      expect(o.extrasLine, 'Also in it: a checklist. See them in the PDF.');
    });

    test('a file is checked before it is sent', () {
      expect(guideUploadProblem('cv.docx', 10), 'Choose a PDF file.');
      expect(guideUploadProblem('g.PDF', 0), contains('empty'));
      expect(
        guideUploadProblem('g.pdf', GuideLimits.pdfBytes + 1),
        contains('over 10 MB'),
      );
      expect(guideUploadProblem('g.pdf', 1000), isNull);
      expect(
        guideUploadLine(const GuideUpload(bytes: 2516582, pages: 12)),
        'Your PDF · 12 pages · 2.4 MB',
      );
    });
  });

  group('the wire', () {
    test('an outline is asked with the idea and the instruction', () async {
      final _Canned c = _Canned(200, <String, dynamic>{
        'data': <String, dynamic>{'exists': true, 'title': 'T', 'ready': true},
        'error': null,
      });
      final GuideView v = await ApiFreeGuideRepository(
        _client(c),
      ).outline(title: 'T', promise: 'P', instruction: ' Shorter ');
      expect(c.seen.single.path, '/guide/outline');
      expect(c.seen.single.data, <String, dynamic>{
        'title': 'T',
        'promise': 'P',
        'instruction': 'Shorter',
      });
      expect(v.ready, isTrue);
    });

    test('a plan refusal is thrown as the PlanRefusal itself', () async {
      await expectLater(
        ApiFreeGuideRepository(
          _client(
            _Canned(402, <String, dynamic>{
              'data': null,
              'error': <String, dynamic>{
                'code': 'INSUFFICIENT_XP',
                'message': 'This needs a plan.',
                'details': <String, dynamic>{'reason': 'NOT_ENTITLED'},
              },
            }),
          ),
        ).ideas(),
        throwsA(isA<PlanRefusal>()),
      );
    });
  });

  group('the builder', () {
    Future<(FakeFreeGuideRepository, _Sharing)> pump(
      WidgetTester tester, {
      GuideView? view,
      List<FilePickResult> picks = const <FilePickResult>[],
    }) async {
      final FakeFreeGuideRepository repo = FakeFreeGuideRepository(
        latency: Duration.zero,
        view: view,
      );
      final _Sharing sharing = _Sharing();
      await tester.binding.setSurfaceSize(const Size(390, 6000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            freeGuideRepositoryProvider.overrideWithValue(repo),
            profileStepsRepositoryProvider.overrideWithValue(
              FakeProfileStepsRepository(latency: Duration.zero),
            ),
            imageSharingProvider.overrideWithValue(sharing),
            filePickingProvider.overrideWithValue(_Picker(picks)),
          ],
          child: const MaterialApp(home: FreeGuidePage()),
        ),
      );
      await tester.pumpAndSettle();
      return (repo, sharing);
    }

    testWidgets('ideas, an idea picked, the outline written, then shown', (
      WidgetTester tester,
    ) async {
      final (FakeFreeGuideRepository repo, _Sharing sharing) = await pump(
        tester,
      );
      expect(find.text('Your free guide'), findsOneWidget);
      await tester.tap(find.text('Get 3 ideas from Plexa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sample: the one-page sales report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Write the outline'));
      await tester.pumpAndSettle();
      expect(find.text('2 · Your guide'), findsOneWidget);
      expect(find.text('Step 1 title'), findsOneWidget);
      expect(
        find.text('Also in it: a checklist. See them in the PDF.'),
        findsOneWidget,
      );

      await tester.tap(find.text(kGuideToggleLabel));
      await tester.pumpAndSettle();
      expect(find.text('Copy link for LinkedIn Featured'), findsOneWidget);

      await tester.tap(find.text('Save or share the PDF').first);
      await tester.pumpAndSettle();
      expect(sharing.files, <String>['Sample-guide.pdf']);
      expect(repo.writes, <String>['ideas', 'outline', 'show:true', 'pdf']);
    });

    testWidgets('a step edited is saved; a file not a PDF is refused here', (
      WidgetTester tester,
    ) async {
      final (FakeFreeGuideRepository repo, _) = await pump(
        tester,
        picks: <FilePickResult>[
          PickedFile(bytes: Uint8List.fromList(<int>[1, 2]), name: 'cv.docx'),
        ],
        view: GuideView(
          exists: true,
          title: 'Sample guide',
          promise: 'Sample promise',
          ready: true,
          profilePublished: true,
          outline: GuideOutline.fromJson(<String, dynamic>{
            'steps': <Map<String, String>>[
              for (int i = 1; i <= 3; i++)
                <String, String>{'title': 'Step $i', 'body': 'Body $i'},
            ],
          }),
        ),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Body 2'),
        'Shorter body',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo.writes, <String>['save']);
      expect(find.text('Saved.'), findsOneWidget);

      await tester.tap(find.text('Upload a PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a PDF file.'), findsOneWidget);
      expect(repo.writes, <String>['save']);
    });
  });
}

class _Picker implements FilePickingService {
  _Picker(this.picks);

  final List<FilePickResult> picks;

  @override
  Future<FilePickResult> pick({required List<String> extensions}) async =>
      picks.isEmpty ? const FilePickCancelled() : picks.removeAt(0);
}

class _Sharing implements ImageSharingService {
  final List<String> files = <String>[];

  @override
  Future<ShareResult> shareBytesFile({
    required Uint8List bytes,
    required String fileName,
    String? text,
  }) async {
    files.add(fileName);
    return const ShareSucceeded();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Canned implements HttpClientAdapter {
  _Canned(this.status, this.body);

  final int status;
  final Object body;
  final List<RequestOptions> seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

DioClient _client(_Canned adapter) => DioClient(
  Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor()),
);
