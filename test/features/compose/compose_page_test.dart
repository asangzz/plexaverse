import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plexaverse/core/config/env.dart';
import 'package:plexaverse/core/plan/plan_refusal.dart';
import 'package:plexaverse/features/compose/application/compose_controller.dart';
import 'package:plexaverse/features/compose/domain/compose_context.dart';
import 'package:plexaverse/features/compose/domain/linkedin_account.dart';
import 'package:plexaverse/features/preferences/domain/user_preferences.dart';
import 'package:plexaverse/features/compose/presentation/pages/compose_page.dart';
import 'package:plexaverse/features/compose/presentation/widgets/write_states.dart';

/// Who the post goes out as, without the session store a test cannot reach.
class _Context extends ComposeContextController {
  @override
  Future<ComposeContextState> build() async => const ComposeContextState(
    preferences: UserPreferences(
      exists: true,
      brandType: 'personal',
      preferredTime: '09:00',
    ),
    accounts: <LinkedinAccount>[
      LinkedinAccount(
        id: 'a1',
        profileName: 'Riya Kapoor',
        profileHeadline: 'Analyst',
      ),
    ],
  );
}

/// The composer on the LandingCreate / LandingWrite* boards, against the
/// mock flavour's fake repositories.
Future<void> _pump(WidgetTester tester, {double height = 667}) async {
  tester.view.physicalSize = Size(375, height) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => const ComposePage()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        envProvider.overrideWithValue(Env.mock),
        composeContextControllerProvider.overrideWith(_Context.new),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  // The fakes answer after a delay.
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _settle(WidgetTester tester, int ms) async {
  for (int t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('the first screen is the board: notes first, the commit bar '
      'pinned', (WidgetTester tester) async {
    await _pump(tester);

    expect(find.text('A post of your own'), findsOneWidget);
    expect(find.text('What happened?'), findsOneWidget);
    expect(
      find.text(
        'Tell Plexa in your words. The post is written by AI from your notes.',
      ),
      findsOneWidget,
    );
    for (final String role in <String>['Teach', 'Story', 'Opinion']) {
      expect(find.text(role), findsOneWidget);
    }
    expect(find.text('Your notes'), findsOneWidget);
    expect(find.text('Poster · 4:5'), findsOneWidget);
    expect(find.text('Write it'), findsOneWidget);
    expect(find.text('Save draft'), findsOneWidget);
    expect(find.text('Submit for approval'), findsOneWidget);
    expect(find.text('Write or paste your post first.'), findsOneWidget);
  });

  testWidgets('every section lays out, and the preview invents nothing', (
    WidgetTester tester,
  ) async {
    await _pump(tester, height: 5200);

    expect(tester.takeException(), isNull);
    expect(find.text('How Plexa writes it'), findsOneWidget);
    expect(find.text('Start typing to see the review.'), findsOneWidget);
    expect(
      find.text('No image yet. Photos are portrait, 4:5.'),
      findsOneWidget,
    );
    expect(find.text('Goes out'), findsOneWidget);
    expect(find.text('No time yet'), findsOneWidget);
    expect(find.text('Connected as Riya Kapoor'), findsOneWidget);
    expect(find.text('LinkedIn preview'), findsOneWidget);
    expect(find.text('Your post shows here as you write it.'), findsOneWidget);
    // The old preview drew reactions and comments a draft does not have.
    expect(find.textContaining('247'), findsNothing);
    expect(find.textContaining('comments'), findsNothing);
  });

  testWidgets('Write it fills the draft; editing it changes the chip; a '
      'rewrite over edits asks first', (WidgetTester tester) async {
    await _pump(tester, height: 5200);

    await tester.enterText(
      find.byType(TextField).first,
      'Rebuilt the weekly report so people read it',
    );
    await tester.pump();
    await tester.tap(find.text('Story'));
    await tester.tap(find.text('Write it'));
    await tester.pump();
    expect(find.text('Writing from your notes…'), findsOneWidget);
    expect(find.text('You can submit once the draft is here.'), findsOneWidget);
    expect(find.text('Plexa is writing the post.'), findsOneWidget);

    await _settle(tester, 2000);
    expect(tester.takeException(), isNull);
    expect(find.text('AI draft'), findsOneWidget);
    expect(find.text('Rewrite'), findsOneWidget);
    expect(find.text('Poster made from the post'), findsOneWidget);
    expect(find.text('It won’t go out until you approve it.'), findsOneWidget);

    final Finder body = find.byWidgetPredicate(
      (Widget w) =>
          w is TextField &&
          w.decoration?.hintText == 'What would you like to share on LinkedIn?',
    );
    // An edit that keeps Plexa's words is "Edited by you" (the web's
    // draftOriginOf); a full replacement is the person's own and has no chip.
    final String drafted = tester.widget<TextField>(body).controller!.text;
    await tester.enterText(body, '$drafted And one line of mine.');
    await tester.pump();
    expect(find.text('Edited by you'), findsOneWidget);
    // While the post is being edited, the foot is "Done editing".
    expect(find.text('Done editing'), findsOneWidget);
    await tester.tap(find.text('Done editing'));
    await tester.pump();
    expect(find.text('Save draft'), findsOneWidget);

    await tester.tap(find.text('Rewrite'));
    await tester.pumpAndSettle();
    expect(find.text('Rewrite replaces your edits'), findsOneWidget);
    await tester.tap(find.text('Keep my edits'));
    await tester.pumpAndSettle();
    expect(find.text('Edited by you'), findsOneWidget);
  });

  testWidgets('Save draft says so and starts the next post clean', (
    WidgetTester tester,
  ) async {
    await _pump(tester, height: 5200);

    final Finder body = find.byWidgetPredicate(
      (Widget w) =>
          w is TextField &&
          w.decoration?.hintText == 'What would you like to share on LinkedIn?',
    );
    await tester.enterText(body, 'A post I wrote myself.');
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.text('Save draft'));
    await _settle(tester, 800);

    expect(
      find.text('Saved as a draft. You can finish it from Posts.'),
      findsOneWidget,
    );
    expect(find.text('A post I wrote myself.'), findsNothing);
  });

  testWidgets('a refusal opens the board sheet', (WidgetTester tester) async {
    Future<void> show(PlanRefusal? r) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => showWriteRefusalSheet(context, r),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    await show(null);
    expect(find.text('Writing posts needs a plan'), findsOneWidget);
    expect(find.text('See plans'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Writing posts needs a plan'), findsNothing);

    await show(
      const PlanRefusal(
        kind: PlanRefusalKind.limitReached,
        message: 'Used up.',
        key: 'ai_generate_post',
        limit: 14,
        period: 'week',
      ),
    );
    expect(find.text('No posts left this week'), findsOneWidget);
    expect(
      find.text(
        'You’ve written 14 of 14 posts this week. Writing comes back on '
        'Sunday at 12:00 am India time (IST).',
      ),
      findsOneWidget,
    );
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('See all your allowances'), findsOneWidget);
  });
}
