import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/platform/image_picking.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/studio/data/studio_repositories.dart';
import 'package:plexaverse/features/studio/domain/studio_design.dart';
import 'package:plexaverse/features/studio/domain/studio_repository.dart';
import 'package:plexaverse/features/studio/presentation/pages/template_creator_page.dart';

final String _png =
    'data:image/png;base64,'
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

class _Repo extends FakeStudioRepository {
  final List<Map<String, Object?>> calls = <Map<String, Object?>>[];

  @override
  Future<CreatedTemplate> createTemplate({
    required String referenceImage,
    String? logoImage,
    required StudioCanvas canvas,
    required String style,
    required bool includeText,
    required String name,
    required String category,
  }) async {
    calls.add(<String, Object?>{
      'reference': referenceImage,
      'logo': logoImage,
      'width': canvas.width,
      'style': style,
      'includeText': includeText,
      'name': name,
    });
    return CreatedTemplate(id: 'tpl-9', name: name);
  }
}

class _Picker implements ImagePickingService {
  @override
  Future<ImagePickResult> pick(ImageSourceKind source) async => PickedImage(
    bytes: base64Decode(_png.substring(_png.indexOf(',') + 1)),
    name: 'ref.png',
  );

  @override
  Future<List<PickedImage>> pickMany({
    required int limit,
    double? maxEdge,
  }) async => const <PickedImage>[];
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('a picked reference, a style, Generate, then Studio', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final _Repo repo = _Repo();
    final GoRouter router = GoRouter(
      initialLocation: '/tc',
      routes: <RouteBase>[
        GoRoute(
          path: '/tc',
          builder: (BuildContext c, GoRouterState s) =>
              const TemplateCreatorPage(),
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
          studioRepositoryProvider.overrideWithValue(repo),
          imagePickingProvider.overrideWithValue(_Picker()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await _tap(tester, 'Choose a photo');
    expect(find.text('Choose another'), findsOneWidget);
    await _tap(tester, 'Next');

    await _tap(tester, 'Minimal');
    await _tap(tester, 'LinkedIn Post');
    await _tap(tester, 'Add a logo');
    expect(find.text('Remove logo'), findsOneWidget);
    await _tap(tester, 'Continue');

    expect(find.text('Minimal Template'), findsOneWidget);
    await _tap(tester, 'Generate template');
    expect(repo.calls.single['reference'], _png);
    expect(repo.calls.single['logo'], _png);
    expect(repo.calls.single['width'], 1200);
    expect(repo.calls.single['style'], 'minimal');
    expect(repo.calls.single['name'], 'Minimal Template');

    expect(find.text('Saved'), findsOneWidget);
    await _tap(tester, 'Open in Studio');
    await tester.pumpAndSettle();
    expect(find.text('Studio tpl-9'), findsOneWidget);
  });
}
