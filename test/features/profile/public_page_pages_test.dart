import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/profile/data/profile_repositories.dart';
import 'package:plexaverse/features/profile/domain/public_profile.dart';
import 'package:plexaverse/features/profile/presentation/pages/edit_page_page.dart';
import 'package:plexaverse/features/profile/presentation/pages/public_page_page.dart';

import 'profile_harness.dart';

/// "Your public page" (LandingProfilePage) and "Edit my page"
/// (LandingProfileEdit), opened from the Profile page.
void main() {
  ProfileWorld published({List<ProfilePosition>? positions}) => ProfileWorld(
    profile: FakeProfileRepository(
      latency: Duration.zero,
      handle: 'asha-rao',
      positions: positions,
      takenHandles: <String>{'asha-rao', 'ravi-k'},
    ),
  );

  Future<ProfileWorld> openPage(WidgetTester tester, ProfileWorld w) async {
    await pumpProfile(tester, w);
    await tapText(tester, 'View your public page');
    expect(find.byType(PublicPagePage), findsOneWidget);
    return w;
  }

  group('Your public page', () {
    testWidgets('the address, Online, and what visitors see — from the '
        'record only', (WidgetTester tester) async {
      await openPage(tester, published());
      expect(find.text('Your public page'), findsOneWidget);
      expect(find.text('plexaverse.com/asha-rao'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
      expect(find.text('What visitors see'), findsOneWidget);
      expect(find.text('23 followers on Plexaverse'), findsOneWidget);
      expect(
        find.text('Six years of dashboards that people actually open.'),
        findsOneWidget,
      );
      expect(find.text('SQL'), findsOneWidget);
      // No experience on record: the owner's nudge, never a made-up role.
      expect(find.text('Only you see this'), findsOneWidget);
      await tapText(tester, 'Dismiss');
      expect(find.text('Only you see this'), findsNothing);
    });

    testWidgets('a role on record is listed', (WidgetTester tester) async {
      await openPage(
        tester,
        published(
          positions: <ProfilePosition>[
            ProfilePosition.typed(
              title: 'Analyst',
              company: 'Acme',
              duration: '2022 – now',
            ),
          ],
        ),
      );
      expect(find.text('Analyst'), findsOneWidget);
      expect(find.text('Acme · 2022 – now'), findsOneWidget);
      expect(find.text('Only you see this'), findsNothing);
    });

    testWidgets('Share link copies the address and says so', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openPage(tester, published());
      await tapText(tester, 'Share link');
      expect(w.clipboard, <String>['https://www.plexaverse.com/asha-rao']);
      expect(find.text('Link copied'), findsOneWidget);
      await settle(tester, ms: 2200);
      expect(find.text('Share link'), findsOneWidget);
    });

    testWidgets('Take my page offline asks first, then takes it offline', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openPage(tester, published());
      // The page's posts and newsletter sit above it now: scroll down first.
      await tester.scrollUntilVisible(
        find.text('Take my page offline'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tapText(tester, 'Take my page offline');
      expect(find.text('Take your page offline?'), findsOneWidget);
      await tapText(tester, 'Keep it online');
      expect(w.profile.writes, isEmpty);

      await tapText(tester, 'Take my page offline');
      await tapText(tester, 'Take it offline');
      expect(w.profile.writes, <String>['unpublish']);
      expect(find.byType(PublicPagePage), findsNothing);
      expect(find.text('Publish your profile'), findsOneWidget);
    });
  });

  group('Edit my page', () {
    Future<ProfileWorld> openEdit(WidgetTester tester, ProfileWorld w) async {
      await openPage(tester, w);
      await tapText(tester, 'Edit my page');
      expect(find.byType(EditPagePage), findsOneWidget);
      return w;
    }

    PrimaryButton save(WidgetTester tester) => tester.widget<PrimaryButton>(
      find.widgetWithText(PrimaryButton, 'Save changes'),
    );

    testWidgets('nothing changed, nothing to save; a change sends only '
        'itself', (WidgetTester tester) async {
      final ProfileWorld w = await openEdit(tester, published());
      expect(find.text('Online for anyone'), findsOneWidget);
      expect(find.text('23 followers'), findsOneWidget);
      expect(save(tester).onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'I turn messy data into decisions'),
        'Analyst who ships dashboards',
      );
      await settle(tester);
      expect(save(tester).onPressed, isNotNull);
      await tapText(tester, 'Save changes');
      expect(w.prefsRepo.patches.single, <String, dynamic>{
        'headline': 'Analyst who ships dashboards',
      });
      expect(find.text('Saved. Your page shows it now.'), findsOneWidget);
      expect(save(tester).onPressed, isNull, reason: 'saved, nothing left');
    });

    testWidgets('the role can be changed, never emptied', (
      WidgetTester tester,
    ) async {
      await openEdit(tester, published());
      await tester.enterText(
        find.widgetWithText(TextField, 'Data analyst'),
        '   ',
      );
      await settle(tester);
      expect(
        find.text(
          'Your role is the one thing your posts need. Type it to save.',
        ),
        findsOneWidget,
      );
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('a role typed in is saved with the experience', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openEdit(tester, published());
      await tapText(tester, 'Type it');
      await tester.enterText(
        find.byWidgetPredicate(
          (Widget t) => t is TextField && t.decoration?.hintText == 'Job title',
        ),
        'Analyst',
      );
      await tester.enterText(
        find.byWidgetPredicate(
          (Widget t) => t is TextField && t.decoration?.hintText == 'Company',
        ),
        'Acme',
      );
      await settle(tester);
      await tapText(tester, 'Add role');
      expect(find.text('Acme'), findsOneWidget);
      await tapText(tester, 'Save changes');
      expect(w.prefsRepo.patches.single, <String, dynamic>{
        'positions': <Map<String, dynamic>>[
          <String, dynamic>{'title': 'Analyst', 'company': 'Acme'},
        ],
      });
    });

    testWidgets('skills typed with commas replace the list', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openEdit(tester, published());
      await tapText(tester, 'Edit skills');
      await tester.enterText(
        find.widgetWithText(TextField, 'SQL, Power BI'),
        'SQL, Excel, sql',
      );
      await settle(tester);
      await tapText(tester, 'Done');
      expect(find.text('Excel'), findsOneWidget);
      await tapText(tester, 'Save changes');
      expect(w.prefsRepo.patches.single, <String, dynamic>{
        'skills': <String>['SQL', 'Excel'],
      });
    });

    testWidgets('a new address is checked, then saved through the page', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openEdit(tester, published());
      final Finder address = find.widgetWithText(TextField, 'asha-rao');
      await tester.enterText(address, 'ravi-k');
      await settle(tester);
      expect(find.text('That handle is taken. Try another.'), findsOneWidget);
      expect(save(tester).onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'ravi-k'),
        'asha-data',
      );
      await settle(tester);
      expect(find.text('plexaverse.com/asha-data is free.'), findsOneWidget);
      await tapText(tester, 'Save changes');
      expect(w.profile.writes, <String>['publish:asha-data']);
      expect(w.prefsRepo.patches, isEmpty);
      expect(
        find.text('Saved. Your page is now at plexaverse.com/asha-data.'),
        findsOneWidget,
      );
    });

    testWidgets('a failed save says nothing changed', (
      WidgetTester tester,
    ) async {
      final ProfileWorld w = await openEdit(tester, published());
      w.prefsRepo.failNext = true;
      await tester.enterText(
        find.widgetWithText(TextField, 'Data analyst'),
        'Lead analyst',
      );
      await settle(tester);
      await tapText(tester, 'Save changes');
      expect(find.text('We couldn’t save that'), findsOneWidget);
      expect(find.text('Nothing changed. Try once more.'), findsOneWidget);
      expect(save(tester).onPressed, isNotNull, reason: 'still to save');
    });
  });
}
