import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/platform/image_picking.dart';
import 'package:plexaverse/core/platform/image_sharing.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/aitools/data/ai_tools_repositories.dart';
import 'package:plexaverse/features/aitools/domain/studio_template.dart';
import 'package:plexaverse/features/aitools/domain/template_layers.dart';
import 'package:plexaverse/features/aitools/presentation/pages/reimagine_page.dart';

class _Repo extends FakeAiToolsRepository {
  final List<Map<String, String?>> customized = <Map<String, String?>>[];
  final List<String> copied = <String>[];

  @override
  Future<String> customizeTemplate({
    required String templateId,
    String? title,
    String? subtitle,
    String? imageData,
  }) async {
    customized.add(<String, String?>{
      'templateId': templateId,
      'title': title,
      'subtitle': subtitle,
      'imageData': imageData,
    });
    return super.customizeTemplate(templateId: templateId);
  }

  @override
  Future<StudioTemplate> copyStudioTemplate({
    required String sourceId,
    required String name,
  }) {
    copied.add(name);
    return super.copyStudioTemplate(sourceId: sourceId, name: name);
  }
}

class _Picker implements ImagePickingService {
  @override
  Future<ImagePickResult> pick(ImageSourceKind source) async => PickedImage(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    ),
    name: 'me.png',
  );

  @override
  Future<List<PickedImage>> pickMany({
    required int limit,
    double? maxEdge,
  }) async => const <PickedImage>[];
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

Future<_Sharing> _pump(WidgetTester tester, _Repo repo) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final _Sharing sharing = _Sharing();
  final GoRouter router = GoRouter(
    initialLocation: '/reimagine',
    routes: <RouteBase>[
      GoRoute(
        path: '/reimagine',
        builder: (BuildContext c, GoRouterState s) => const ReimaginePage(),
      ),
      GoRoute(
        path: ZaveRoutes.studio,
        builder: (BuildContext c, GoRouterState s) =>
            Text('Studio ${s.uri.queryParameters['project']}'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envProvider.overrideWithValue(Env.mock),
        aiToolsRepositoryProvider.overrideWithValue(repo),
        imagePickingProvider.overrideWithValue(_Picker()),
        imageSharingProvider.overrideWithValue(sharing),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
  return sharing;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

void main() {
  group('TemplateLayers', () {
    test('reads the named layers inside a poster group, any case', () {
      final TemplateLayers l = TemplateLayers.fromDesign(<String, dynamic>{
        'elements': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Title', 'type': 'text', 'text': 'Outside'},
          <String, dynamic>{
            'name': 'Poster',
            'type': 'group',
            'children': <Map<String, dynamic>>[
              <String, dynamic>{'name': 'TITLE', 'type': 'text', 'text': 'Hi'},
              <String, dynamic>{
                'name': 'box',
                'type': 'group',
                'children': <Map<String, dynamic>>[
                  <String, dynamic>{'name': 'image', 'type': 'image'},
                ],
              },
            ],
          },
        ],
      });
      expect(l.hasTitle, isTrue);
      expect(l.title, 'Hi');
      expect(l.hasSubtitle, isFalse);
      expect(l.hasImage, isTrue);
    });

    test('a layer of the wrong type is not editable; no design says so', () {
      final TemplateLayers wrong = TemplateLayers.fromDesign(<String, dynamic>{
        'elements': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'title', 'type': 'image'},
        ],
      });
      expect(wrong.isEditable, isFalse);
      expect(wrong.foundDesign, isTrue);
      expect(TemplateLayers.fromDesign(null).foundDesign, isFalse);
    });
  });

  testWidgets('Use template copies it and opens the copy in Studio', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    await _pump(tester, repo);
    await _tap(tester, 'Comparison poster');
    await _tap(tester, 'Use template');
    expect(repo.copied, <String>['Comparison poster (My Copy)']);
    expect(find.text('Studio mock-copy-mock-tpl-2'), findsOneWidget);
  });

  testWidgets('Customize fills the layers, makes the PNG, and shares it', (
    WidgetTester tester,
  ) async {
    final _Repo repo = _Repo();
    final _Sharing sharing = await _pump(tester, repo);
    await _tap(tester, 'Comparison poster');
    await _tap(tester, 'Customize');
    expect(find.text('Customize Comparison poster'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, 'Before and after');
    await _tap(tester, 'Choose a photo');
    expect(find.text('Remove image'), findsOneWidget);

    await _tap(tester, 'Make the PNG');
    expect(repo.customized.single['title'], 'Before and after');
    expect(repo.customized.single['subtitle'], 'A short thread');
    expect(
      repo.customized.single['imageData'],
      startsWith('data:image/png;base64,'),
    );

    await _tap(tester, 'Save or share PNG');
    expect(sharing.files, <String>['custom-poster-comparison-poster.png']);
  });
}
