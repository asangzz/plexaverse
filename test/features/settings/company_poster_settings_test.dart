import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/preferences/application/preferences_controller.dart';
import 'package:plexaverse/features/preferences/data/preferences_repositories.dart';
import 'package:plexaverse/features/preferences/domain/preferences_repository.dart';
import 'package:plexaverse/features/settings/data/settings_repositories.dart';
import 'package:plexaverse/features/settings/presentation/widgets/company_brand_section.dart';
import 'package:plexaverse/features/studio/application/studio_controller.dart';
import 'package:plexaverse/features/studio/domain/studio_design.dart';

/// Settings → company brand: the default AI poster style (company pages
/// only), and the Studio design posters are filled into.
class _Prefs implements PreferencesRepository {
  _Prefs(this.row);

  UserPreferences row;
  final List<Map<String, dynamic>> patches = <Map<String, dynamic>>[];

  @override
  Future<UserPreferences> fetch() async => row;

  @override
  Future<UserPreferences> patch(Map<String, dynamic> patch) async {
    patches.add(patch);
    row = UserPreferences.fromJson(<String, dynamic>{
      ...row.toJson(),
      ...patch,
      'exists': true,
    });
    return row;
  }
}

class _PrefsController extends PreferencesController {
  @override
  Future<UserPreferences> build() =>
      ref.watch(preferencesRepositoryProvider).fetch();
}

class _Designs extends StudioDesignsController {
  @override
  Future<List<StudioDesign>> build() async => const <StudioDesign>[
    StudioDesign(id: 'd1', name: 'Launch frame'),
  ];
}

class _Settings extends FakeSettingsRepository {
  int generated = 0;

  @override
  Future<String?> generateBrandTemplate() async {
    generated++;
    return 'd1';
  }
}

const UserPreferences _companyPage = UserPreferences(
  exists: true,
  onboardingCompleted: true,
  brandType: 'company',
  companyPageId: '123',
  companyPageName: 'Nimbus Labs',
);

void main() {
  late _Prefs prefs;
  late _Settings settings;

  List<Override> overrides() => <Override>[
    envProvider.overrideWithValue(Env.mock),
    preferencesRepositoryProvider.overrideWithValue(prefs),
    preferencesControllerProvider.overrideWith(_PrefsController.new),
    studioDesignsControllerProvider.overrideWith(_Designs.new),
    settingsRepositoryProvider.overrideWithValue(settings),
  ];

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (BuildContext context, WidgetRef ref, _) {
                  final UserPreferences? p = ref
                      .watch(preferencesControllerProvider)
                      .value;
                  return p == null
                      ? const SizedBox()
                      : CompanyBrandSection(preferences: p);
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    prefs = _Prefs(_companyPage);
    settings = _Settings();
  });

  testWidgets('a company page picks and saves its default poster style', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    expect(find.text('Default poster style'), findsOneWidget);
    expect(find.text('Real people at work, like a photo shoot.'), findsOne);
    expect(find.text('Pixel art'), findsOneWidget);

    await tester.tap(find.text('Bold'));
    await tester.pump();
    await tester.tap(find.text('Save default style'));
    await tester.pumpAndSettle();
    expect(prefs.patches.last, <String, dynamic>{'posterStyle': 'bold'});
    expect(find.text('Saved. New AI posters use this style.'), findsOneWidget);
  });

  testWidgets('a company brand with no page linked has no AI poster style', (
    WidgetTester tester,
  ) async {
    prefs = _Prefs(_companyPage.copyWith(companyPageId: null));
    await pump(tester);
    expect(find.text('Default poster style'), findsNothing);
    expect(find.text('Poster template'), findsOneWidget);
  });

  testWidgets('a Studio design becomes the poster template, and back', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Launch frame'));
    await tester.pumpAndSettle();
    expect(prefs.patches.last, <String, dynamic>{'posterTemplateId': 'd1'});
    expect(
      find.text(
        'Poster template set — new posters will use your Studio design.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Default — AI hero and overlay (no template)'));
    await tester.pumpAndSettle();
    expect(prefs.patches.last, <String, dynamic>{'posterTemplateId': null});
  });

  testWidgets('Auto-generate builds a template from the brand', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Auto-generate from my brand'));
    await tester.pumpAndSettle();
    expect(settings.generated, 1);
    expect(find.textContaining('Brand template created'), findsOneWidget);
  });
}
