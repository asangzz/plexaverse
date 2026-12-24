import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/features/compose/application/compose_controller.dart';
import 'package:plexaverse/features/compose/domain/compose_context.dart';
import 'package:plexaverse/features/compose/domain/linkedin_account.dart';
import 'package:plexaverse/features/compose/presentation/pages/write_chat_page.dart';
import 'package:plexaverse/features/preferences/domain/user_preferences.dart';

class _Context extends ComposeContextController {
  _Context(this.brand);
  final String brand;

  @override
  Future<ComposeContextState> build() async => ComposeContextState(
    preferences: UserPreferences(
      exists: true,
      brandType: brand,
      companyPageId: brand == 'company' ? '123' : null,
    ),
    accounts: const <LinkedinAccount>[
      LinkedinAccount(
        id: 'a1',
        profileName: 'Riya Kapoor',
        profileHeadline: 'Analyst',
      ),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  String brand = 'personal',
}) async {
  // The test font draws every glyph 1em wide, so chips need room a real
  // phone font does not; 430 is the widest phone.
  tester.view.physicalSize = const Size(430, 2400) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[GoRoute(path: '/', builder: (_, _) => page)],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        envProvider.overrideWithValue(Env.mock),
        composeContextControllerProvider.overrideWith(() => _Context(brand)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await _settle(tester, 600);
}

Future<void> _settle(WidgetTester tester, int ms) async {
  for (int t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'the chat walks topic → shape → draft → image → time → preview → saved',
    (WidgetTester tester) async {
      await _pump(tester, const WriteChatPage());

      expect(find.text('Write a post'), findsOneWidget);
      expect(
        find.text(
          'What do you want to post about? Pick one of these, or tell me something new.',
        ),
        findsOneWidget,
      );
      expect(find.text('Or tell Plexa what happened…'), findsWidgets);
      // The box is as tall as its words, level with its Send button (two
      // lines here: the test font is wide) — not a 120px text area.
      expect(tester.getSize(find.byType(TextField)).height, lessThan(100));

      await tester.tap(find.text('Sample story: a slow report you made fast'));
      await _settle(tester, 800);
      expect(find.text('Recommended for this post'), findsOneWidget);
      expect(find.textContaining('Why: Sample reason'), findsOneWidget);
      // Each row's heading as the web's ScrollRow draws it: the category,
      // " · " its note, and the category's accent dot.
      expect(find.text('Teach · Something worth saving'), findsOneWidget);
      expect(find.text('Story · Who you are, with proof'), findsOneWidget);
      expect(find.text('Opinion · What you believe'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
              <Color?>[
                const Color(0xFF7B6CFF),
                const Color(0xFF3DD68C),
                const Color(0xFFF2B441),
              ].contains((w.decoration! as BoxDecoration).color),
        ),
        findsNWidgets(3),
      );
      expect(find.text('Steal a post’s structure'), findsOneWidget);
      // Folded behind "Steal one", as on the web.
      expect(find.text('Read its structure'), findsNothing);
      await tester.ensureVisible(find.text('Steal one'));
      await tester.pump();
      await tester.ensureVisible(find.text('Steal one'));
      await tester.tap(find.text('Steal one'));
      await tester.pump();
      expect(find.text('Read its structure'), findsOneWidget);
      expect(find.text('Steal one'), findsNothing);
      // The pinned bar names the shape it will write in.
      expect(find.textContaining('Shape: '), findsOneWidget);

      await tester.ensureVisible(find.text('Write my post'));
      await tester.tap(find.text('Write my post'));
      await tester.pump();
      expect(
        find.text(
          'Writing your post: the point, one step, a question for your readers…',
        ),
        findsOneWidget,
      );
      await _settle(tester, 1200);
      expect(find.text('Your post'), findsWidgets);
      expect(find.text('Story'), findsOneWidget);
      expect(find.text('Tell Plexa what to change…'), findsWidgets);

      await tester.ensureVisible(find.text('Looks good — add an image'));
      await tester.tap(find.text('Looks good — add an image'));
      await _settle(tester, 800);
      expect(find.text('Card from the post'), findsOneWidget);
      expect(find.text('Try another design'), findsOneWidget);

      await tester.ensureVisible(find.text('Use this image'));
      await tester.tap(find.text('Use this image'));
      await _settle(tester, 400);
      expect(find.text('When should it go out?'), findsOneWidget);
      expect(find.text('Your planner slot · Recommended'), findsOneWidget);

      await tester.ensureVisible(find.text('Use this time'));
      await tester.tap(find.text('Use this time'));
      await _settle(tester, 400);
      expect(find.text('First comment'), findsOneWidget);
      expect(find.text('Card · 4:5'), findsOneWidget);
      expect(
        find.textContaining('/ 1250 · no links or hashtags'),
        findsOneWidget,
      );
      final Finder approve = find.textContaining('Approve for');
      expect(approve, findsOneWidget);

      await tester.ensureVisible(approve);
      await tester.tap(approve);
      await _settle(tester, 1200);
      expect(find.textContaining('Approved. It goes out at'), findsOneWidget);
      expect(find.text('Open Posts'), findsOneWidget);
      expect(find.text('Write another'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a topic for the readers is written at once, with its own tags', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const WriteChatPage());
    expect(find.text('For your readers'), findsOneWidget);
    // Written at once, so its row says what the post will be made of.
    expect(
      find.text('The problem → What helps → One step → A question'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sample topic: when a chart needs no legend'));
    await tester.pump();
    expect(
      find.text(
        'Writing it for your readers: their problem, what helps, one step, a question…',
      ),
      findsOneWidget,
    );
    await _settle(tester, 1200);
    expect(find.text('Recommended for this post'), findsNothing);
    for (final String tag in <String>[
      'Problem',
      'Useful',
      'Step',
      'Question',
    ]) {
      expect(find.text(tag), findsOneWidget);
    }
    expect(find.text('Lesson'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a planner day opens on its plan and skips the shape', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      WriteChatPage.fromQuery(const <String, String>{'week': '4', 'day': '2'}),
    );
    // The header is the web's: Plexa over "Write a post" and Close, no day
    // line — the chat names the day.
    expect(find.text('Wednesday’s post'), findsNothing);
    expect(find.textContaining('Your plan for Wednesday is'), findsOneWidget);
    // The web's PlanChoice: the planned idea's own row, then another topic.
    expect(find.text('Pick another topic'), findsOneWidget);
    await tester.tap(find.text('The planned topic'));
    await _settle(tester, 1200);
    expect(find.text('Go with the plan.'), findsNothing);
    expect(find.text('Recommended for this post'), findsNothing);
    expect(
      find.text(
        'Here’s your post. Tell me what to change, or edit it yourself.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('/create gives a company page the composer', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      const CreatePostEntry(
        query: <String, String>{},
        composer: Text('composer'),
      ),
      brand: 'company',
    );
    expect(find.text('composer'), findsOneWidget);
    expect(find.text('Write a post'), findsNothing);
  });
}
