import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/settings/application/account_extras_controller.dart';
import 'package:plexaverse/features/settings/data/account_extras_repository.dart';
import 'package:plexaverse/features/settings/domain/account_extras.dart';
import 'package:plexaverse/features/settings/domain/settings_repository.dart';
import 'package:plexaverse/features/settings/presentation/widgets/gstin_section.dart';
import 'package:plexaverse/features/settings/presentation/widgets/studio_token_section.dart';
import 'package:plexaverse/features/settings/presentation/widgets/your_voice_section.dart';

/// The account extras (Dec 2026 web parity): the name, the Studio token,
/// the voice summary and the GSTIN, each through its mobile twin.
class _Repo extends FakeAccountExtrasRepository {
  int tokenReads = 0;
  String? savedName;
  AccountExtrasRefusal? refuseGstin;

  @override
  Future<String> saveName(String name) async => savedName = name;

  @override
  Future<String> studioToken() async {
    tokenReads++;
    return 'abc123';
  }

  @override
  Future<String> newStudioToken() async => 'def456';

  final List<String> samples = <String>[];

  @override
  Future<void> addVoiceSample(String text) async => samples.add(text);

  @override
  Future<BuyerGstin> saveGstin({
    required String gstin,
    required String legalName,
    required String address,
    required String source,
  }) async {
    final AccountExtrasRefusal? r = refuseGstin;
    if (r != null) throw r;
    return stored = BuyerGstin(
      gstin: gstin,
      legalName: legalName,
      address: address,
    );
  }

  BuyerGstin? stored;

  @override
  Future<BuyerGstin?> gstin() async => stored;
}

void main() {
  test('a past concern reads the grievance row, and an odd row is skipped', () {
    final PastConcern? c = PastConcern.fromJson(<String, dynamic>{
      'id': 'g1',
      'category': 'data_erasure',
      'status': 'resolved',
      'message': 'Delete my old posts.',
      'response': ' ',
    });
    expect(c, isNotNull);
    expect(c!.categoryLabel, 'Deleting my data');
    expect(c.statusLabel, 'Resolved');
    expect(c.isOpen, isFalse);
    expect(c.response, isNull);
    expect(PastConcern.fromJson(<String, dynamic>{'id': 'g2'}), isNull);
    expect(PastConcern.fromJson('nope'), isNull);
  });

  late _Repo repo;
  List<Override> overrides() => <Override>[
    envProvider.overrideWithValue(Env.mock),
    accountExtrasRepositoryProvider.overrideWithValue(repo),
  ];

  setUp(() => repo = _Repo());

  test('saveName trims and says it saved', () async {
    final ProviderContainer c = ProviderContainer(overrides: overrides());
    addTearDown(c.dispose);
    final AccountWriteResult r = await c
        .read(accountExtrasWriteProvider.notifier)
        .saveName('  Riya Kapoor ');
    expect(r.ok, isTrue);
    expect(repo.savedName, 'Riya Kapoor');
  });

  test('a GSTIN refusal keeps its field errors and its 409', () async {
    final ProviderContainer c = ProviderContainer(overrides: overrides());
    addTearDown(c.dispose);
    repo.refuseGstin = const AccountExtrasRefusal(
      'Bad',
      fields: <String, String>{'gstin': 'That is not a valid GSTIN.'},
    );
    AccountWriteResult r = await c
        .read(accountExtrasWriteProvider.notifier)
        .saveGstin(gstin: 'x', legalName: 'n', address: 'a');
    expect(r.ok, isFalse);
    expect(r.fields['gstin'], 'That is not a valid GSTIN.');
    repo.refuseGstin = const AccountExtrasRefusal('Moved', conflict: true);
    r = await c
        .read(accountExtrasWriteProvider.notifier)
        .saveGstin(gstin: 'x', legalName: 'n', address: 'a');
    expect(r.conflict, isTrue);
    expect(c.read(accountExtrasWriteProvider), isEmpty);
  });

  test('voiceCountLine reads like the board', () {
    expect(
      voiceCountLine(
        VoiceSummary(
          count: 3,
          screenshots: 1,
          written: 2,
          lastUpdatedAt: DateTime(2026, 12, 2),
        ),
      ),
      '3 writing samples · last taught 2 Dec',
    );
    expect(
      voiceCountLine(const VoiceSummary(count: 0, screenshots: 0, written: 0)),
      'No writing samples yet',
    );
  });

  testWidgets('the Studio token is fetched only when asked for, then renewed', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: StudioTokenSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.tokenReads, 0);
    await tester.tap(find.text('Show my token'));
    await tester.pumpAndSettle();
    expect(repo.tokenReads, 1);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('abc123'), findsNothing); // hidden until shown
    await tester.tap(find.bySemanticsLabel('Show token'));
    await tester.pumpAndSettle();
    expect(find.text('abc123'), findsOneWidget);
    await tester.tap(find.text('Make a new token'));
    await tester.pumpAndSettle();
    expect(find.text('def456'), findsOneWidget);
    expect(
      find.text('New token made. The old one no longer works.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Your voice shows the count and the way to teach more', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: YourVoiceSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 writing samples · last taught 2 Dec'), findsOneWidget);
    expect(find.text('Teach my voice again'), findsOneWidget);
  });

  testWidgets('Teach my voice again opens the Plexa chat and saves a sample', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: YourVoiceSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teach my voice again'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(
      find.text("I've already learnt from 3 samples of your writing."),
      findsOneWidget,
    );
    expect(find.text('Your voice · 3 samples learnt'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);

    await tester.tap(find.text('Write a sample'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Too short');
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text(
        'A bit more would help — aim for 2 short sentences in your real voice.',
      ),
      findsOneWidget,
    );
    expect(repo.samples, isEmpty);

    const String sample =
        'I ship small changes daily. Every change is one I can explain.';
    await tester.enterText(find.byType(TextField), sample);
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(repo.samples, <String>[sample]);
    expect(
      find.text(
        "Saved. I'll match this voice in everything I generate for you.",
      ),
      findsOneWidget,
    );
    expect(find.text('Teach me more'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Teach me more'), findsNothing);
  });

  testWidgets('GSTIN: none, then added through the sheet', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: GstinSection())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('None'), findsOneWidget);
    await tester.tap(find.text('Add GSTIN'));
    await tester.pumpAndSettle();
    // All three are needed (Rule 46(e)).
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text(GstinCopy.legalNameMissing), findsOneWidget);
    final Finder fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '27AAAPL1234C1Z5');
    await tester.enterText(fields.at(1), 'Riya Kapoor');
    await tester.enterText(fields.at(2), '12 Sample Road, Pune');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text(GstinCopy.saved), findsOneWidget);
    expect(find.text('27AAAPL1234C1Z5'), findsOneWidget);
  });

  test('the nominee is offered in India only (privacyRegion)', () {
    const List<ConsentPurposeState> none = <ConsentPurposeState>[];
    expect(
      const ConsentLedger(noticeVersion: 'v', purposes: none).offersNominee,
      isTrue,
    );
    expect(
      const ConsentLedger(
        noticeVersion: 'v',
        purposes: none,
        privacyRegion: 'INTL',
      ).offersNominee,
      isFalse,
    );
  });
}
