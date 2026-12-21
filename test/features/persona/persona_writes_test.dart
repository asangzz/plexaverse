import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/persona/application/persona_write_controller.dart';
import 'package:plexaverse/features/persona/data/persona_repositories.dart';
import 'package:plexaverse/features/persona/data/persona_writes_repository.dart';
import 'package:plexaverse/features/persona/domain/reach_reading.dart';
import 'package:plexaverse/features/persona/presentation/pages/persona_page.dart';

/// The persona's writes beyond the audience: the Substance Bank's add and
/// remove, and the reach typed by hand.
void main() {
  test('a typed count: blank is unreported, words are refused', () {
    expect(parseCount(''), isNull);
    expect(parseCount('1,240'), 1240);
    expect(parseCount('12k'), invalidCount);
  });

  test(
    'the mock flavor: added material shows in the bank, removed goes',
    () async {
      final FakePersonaRepository persona = FakePersonaRepository();
      final FakePersonaWritesRepository writes = FakePersonaWritesRepository(
        persona,
      );
      final int before = (await persona.fetchPersona()).bank.availableCount;
      final item = await writes.addMaterial(
        text: 'Shipped the billing rewrite in two weeks.',
        kind: 'project',
      );
      final bank = (await persona.fetchPersona()).bank;
      expect(bank.availableCount, before + 1);
      expect(bank.available.first.id, item.id);

      await writes.removeMaterial(item.id);
      expect((await persona.fetchPersona()).bank.availableCount, before);
    },
  );

  group('the controller', () {
    late FakePersonaWritesRepository writes;
    late ProviderContainer c;

    setUp(() {
      writes = FakePersonaWritesRepository();
      c = ProviderContainer(
        overrides: <Override>[
          envProvider.overrideWithValue(Env.mock),
          personaWritesRepositoryProvider.overrideWithValue(writes),
        ],
      );
      addTearDown(c.dispose);
    });

    test('adds and removes material', () async {
      final PersonaWriteController w = c.read(
        personaWriteControllerProvider.notifier,
      );
      c.listen(personaWriteControllerProvider, (_, _) {});
      expect(
        await w.addMaterial(
          text: 'Shipped the billing rewrite in two weeks',
          kind: 'project',
        ),
        isNull,
      );
      expect(writes.added.single.kind, 'project');
      expect(await w.removeMaterial(writes.added.single.id), isNull);
      expect(writes.added, isEmpty);
    });

    test('saves a reading', () async {
      c.listen(personaWriteControllerProvider, (_, _) {});
      expect(
        await c
            .read(personaWriteControllerProvider.notifier)
            .saveReading(const ReachReadingInput(followers: 812)),
        isNull,
      );
      expect(writes.readings.single.followers, 812);
      expect(writes.readings.single.source, 'manual');
    });
  });

  testWidgets('Type the numbers: a word is refused before anything is sent', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(402, 874) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final FakePersonaWritesRepository writes = FakePersonaWritesRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          envProvider.overrideWithValue(Env.mock),
          personaWritesRepositoryProvider.overrideWithValue(writes),
        ],
        child: const MaterialApp(home: PersonaPage()),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    await tester.dragUntilVisible(
      find.text('Type the numbers'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.ensureVisible(find.text('Type the numbers'));
    await tester.pump();
    await tester.tap(find.text('Type the numbers'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(LandingField, 'Impressions'),
        matching: find.byType(TextField),
      ),
      'lots',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    // Centred: the page's header sits over the top of the scroll view.
    await Scrollable.ensureVisible(
      tester.element(find.text('Save')),
      alignment: 0.5,
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Use whole numbers only, like 1,240.'), findsOneWidget);
    expect(writes.readings, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
