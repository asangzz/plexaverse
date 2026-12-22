import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/home/presentation/widgets/connection_checkpoint.dart';
import 'package:plexaverse/core/platform/file_picking.dart';
import 'package:plexaverse/core/ui/landing/landing_kit.dart';
import 'package:plexaverse/features/contest/domain/contest_consistency.dart';
import 'package:plexaverse/features/contest/domain/shoutout_words.dart';
import 'package:plexaverse/features/pricing/application/pricing_controller.dart';
import 'package:plexaverse/features/pricing/domain/autopay.dart';
import 'package:plexaverse/features/profile/data/profile_repositories.dart';
import 'package:plexaverse/features/profile/domain/public_profile_words.dart';
import 'package:plexaverse/features/profile/presentation/pages/profile_page.dart';
import 'package:plexaverse/features/profile/presentation/widgets/public_page_card.dart';
import 'package:plexaverse/features/settings/domain/settings_entities.dart';

import 'profile_harness.dart';

/// The Profile page in the Landing style (LandingProfile, LandingProfileStates1,
/// LandingProfileStopAutopay, LandingProfilePdf): true values only, every
/// live action kept.
void main() {
  group('the page', () {
    testWidgets('while the account loads: the skeleton and its status', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld(), accountNeverLoads: true);
      expect(find.text('Loading your profile and plan'), findsOneWidget);
      expect(find.text('Asha Rao'), findsNothing);
    });

    testWidgets('the hero: name, headline, address, and only the counts '
        'that exist', (WidgetTester tester) async {
      await pumpProfile(
        tester,
        ProfileWorld(
          profile: FakeProfileRepository(
            latency: Duration.zero,
            handle: 'asha-rao',
          ),
        ),
      );
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('I turn messy data into decisions'), findsOneWidget);
      expect(find.text('plexaverse.com/asha-rao'), findsOneWidget);
      // No follower count was ever typed: left out, never a 0.
      expect(find.text('followers'), findsNothing);
      expect(find.text('312'), findsOneWidget);
      expect(find.text('connections'), findsOneWidget);
      expect(find.text('38'), findsOneWidget);
      expect(find.text('posts'), findsOneWidget);
    });

    testWidgets('the rows say their state and open their sections', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld());
      expect(find.text('Public profile'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      // The row, and the card further down that it opens.
      expect(find.text('GST details'), findsWidgets);
      expect(find.text('Maharashtra (27)'), findsWidgets);
      // Business English practice, with today's calls left (the mock
      // overview has used one of three).
      // The row, and the web's EnglishCard further down that it opens.
      expect(
        find.text('Business English practice', skipOffstage: false),
        findsNWidgets(2),
      );
      expect(find.text('2 calls left today'), findsOneWidget);
      await tester.tap(find.text('Business English practice').first);
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Practise with Plexa'), findsOneWidget);
      expect(find.text('We never record or store the audio.'), findsOneWidget);
      // The four LinkedIn steps, each one tap from its chat.
      expect(
        find.text('Your LinkedIn profile', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Edit headline', skipOffstage: false), findsOneWidget);
      expect(
        find.text('Make my free guide', skipOffstage: false),
        findsOneWidget,
      );
      // The GST card: the State, the invoices (none yet), Change State.
      await tester.tap(find.text('GST details').first);
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('GST invoices'), findsOneWidget);
      expect(find.text('None yet.'), findsOneWidget);
      expect(find.text('Change State'), findsOneWidget);
      // The web's phone has no Settings row (the menu opens Settings), and
      // Public profile scrolls to "Your public page" (#public-page-settings).
      expect(find.text('Settings', skipOffstage: false), findsNothing);
      await tester.ensureVisible(
        find.text('Public profile', skipOffstage: false),
      );
      await tester.pump();
      await tester.tap(find.text('Public profile'));
      await settle(tester);
      expect(find.text('Your public page'), findsOneWidget);
      expect(find.text(kPublicProfileToggleLabel), findsOneWidget);
      expect(find.text('Settings page'), findsNothing);
    });

    testWidgets('Your data & privacy: the rights rows and Log out', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld());
      await tester.scrollUntilVisible(
        find.text('Log out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ConnectionCheckpoint), findsOneWidget);
      expect(find.text('Your data & privacy'), findsOneWidget);
      expect(find.text('Your data & consent'), findsOneWidget);
      expect(find.text('Download your data'), findsOneWidget);
      expect(find.text('Delete your account'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      await tapText(tester, 'Your data & consent');
      expect(find.text('Settings page'), findsOneWidget);
    });

    testWidgets('the consistency card shows the meter, and hides while off', (
      WidgetTester tester,
    ) async {
      await pumpProfile(
        tester,
        ProfileWorld(
          consistency: const ConsistencyView(
            state: ConsistencyState.measuring,
            percent: 82,
          ),
        ),
      );
      expect(find.text('Consistency this month'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.byType(MeterTicks), findsOneWidget);
    });

    testWidgets('no consistency card while the meter is off', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld());
      expect(find.text('Consistency this month'), findsNothing);
    });

    testWidgets('a failed re-read keeps the copy on screen and says so', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(tester, ProfileWorld());
      expect(find.text('Couldn’t load your profile'), findsNothing);
      world.autopayFails = true;
      ProviderScope.containerOf(
        tester.element(find.byType(ProfilePage)),
      ).invalidate(autopayStatusProvider);
      await settle(tester);
      expect(find.text('Couldn’t load your profile'), findsOneWidget);
      expect(
        find.text('Check your connection. You’re seeing an earlier copy.'),
        findsOneWidget,
      );
      world.autopayFails = false;
      final int before = world.pricing.statusReads;
      await tapText(tester, 'Try again');
      expect(world.pricing.statusReads, greaterThan(before));
      expect(find.text('Couldn’t load your profile'), findsNothing);
    });
  });

  group('the plan', () {
    final DateTime trialEnd = DateTime.utc(2027, 1, 10, 6);
    ProfileWorld autopayWorld() => ProfileWorld(
      autopay: AutopayStatus(
        rail: 'token',
        canStop: true,
        inTrial: true,
        trialEndsAt: trialEnd,
        accessUntil: trialEnd,
        nextChargeAt: trialEnd,
        monthlyPaise: 39900,
      ),
    );

    testWidgets('a 30-day pass: what it is, and Plan & billing', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld());
      expect(find.text('30-day pass'), findsOneWidget);
      expect(find.text('Stop autopay'), findsNothing);
      await tapText(tester, 'Plan & billing');
      expect(find.text('Plan & billing page'), findsOneWidget);
    });

    testWidgets('Stop autopay: what happens, then the stop, then AutoPay off', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(tester, autopayWorld());
      expect(
        find.text('Free month until 10 Jan, then ₹399 a month by UPI AutoPay.'),
        findsOneWidget,
      );
      await tapText(tester, 'Stop autopay');
      expect(find.text('Stop autopay?'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Keep autopay'), findsOneWidget);
      // "Keep autopay" changes nothing.
      await tapText(tester, 'Keep autopay');
      expect(world.pricing.stops, 0);

      await tapText(tester, 'Stop autopay');
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(PrimaryButton, 'Stop autopay'),
        ),
      );
      await settle(tester);
      expect(world.pricing.stops, 1);
      expect(find.text('Stop autopay?'), findsNothing);
      expect(find.text('AutoPay off'), findsOneWidget);
    });

    testWidgets('the policy line opens the refund & cancellation policy', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(tester, autopayWorld());
      await tapText(tester, 'Stop autopay');
      final Finder policy = find.textContaining(
        'You can also stop AutoPay in your UPI app',
        findRichText: true,
      );
      await tester.ensureVisible(policy);
      await tester.tap(policy);
      await settle(tester);
      expect(world.opener.opened, <String>[
        'https://www.plexaverse.com/refund-policy',
      ]);
    });

    testWidgets('no plan: See plans goes to the plans page', (
      WidgetTester tester,
    ) async {
      await pumpProfile(
        tester,
        ProfileWorld(
          subscription: const SubscriptionState(
            entitled: false,
            entitlementReason: 'none',
          ),
        ),
      );
      expect(find.text('No plan yet'), findsOneWidget);
      await tapText(tester, 'See plans');
      expect(find.text('Plans page'), findsOneWidget);
    });
  });

  group('publishing the page', () {
    testWidgets('nothing is published before the tick; the 18+ tick is asked '
        'when none is on record', (WidgetTester tester) async {
      final FakeProfileRepository repo = FakeProfileRepository(
        latency: Duration.zero,
        adultDeclared: false,
      );
      await pumpProfile(tester, ProfileWorld(profile: repo));
      await tapText(tester, 'Publish your profile');
      expect(find.text(kPublicProfileConsentText), findsOneWidget);
      expect(find.text('priya-sharma'), findsOneWidget);
      expect(find.text(kAdultDeclarationLabel), findsNothing);
      GhostButton publish() => tester.widget<GhostButton>(
        find.widgetWithText(GhostButton, 'Publish my page'),
      );
      expect(publish().onPressed, isNull);

      await tapText(tester, kPublicProfileConsentText);
      expect(find.text(kAdultDeclarationLabel), findsOneWidget);
      expect(publish().onPressed, isNull, reason: 'no 18+ yet');
      await tapText(tester, kAdultDeclarationLabel);
      await tapText(tester, 'Publish my page');
      expect(repo.writes, <String>['publish:priya-sharma:adult']);
      expect(find.text(kPublicProfileConsentText), findsNothing);
      expect(
        find.text('Your page is live.', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('View your public page', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('a taken handle is said and cannot be published', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository repo = FakeProfileRepository(
        latency: Duration.zero,
      );
      await pumpProfile(tester, ProfileWorld(profile: repo));
      await tapText(tester, 'Publish your profile');
      await tester.enterText(
        find.descendant(
          of: find.byType(PublicPageCard),
          matching: find.byType(TextField),
        ),
        'asha-rao',
      );
      await settle(tester);
      expect(find.text('That handle is taken. Try another.'), findsOneWidget);
      await tapText(tester, kPublicProfileConsentText);
      expect(
        tester
            .widget<GhostButton>(
              find.widgetWithText(GhostButton, 'Publish my page'),
            )
            .onPressed,
        isNull,
      );
      expect(repo.writes, isEmpty);
    });

    testWidgets('the switch opens the step inline; live, the card counts its '
        'followers and changes the handle with Save handle', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository repo = FakeProfileRepository(
        latency: Duration.zero,
        handle: 'priya-sharma',
      );
      await pumpProfile(tester, ProfileWorld(profile: repo));
      final Finder card = find.byType(PublicPageCard);
      await tester.ensureVisible(card);
      await settle(tester);
      // The web's PublicPageCard, inline: the count and the way to a new
      // handle, never a sheet.
      expect(find.text('23'), findsOneWidget);
      expect(
        find.text('people follow your page. You see how many, never who.'),
        findsOneWidget,
      );
      await tapText(tester, 'Change your handle');
      expect(
        find.text('Your old address stops working once the new one is saved.'),
        findsOneWidget,
      );
      GhostButton saveHandle() => tester.widget<GhostButton>(
        find.widgetWithText(GhostButton, 'Save handle'),
      );
      expect(saveHandle().onPressed, isNull, reason: 'unchanged');
      await tester.enterText(
        find.descendant(of: card, matching: find.byType(TextField)),
        'priya-writes',
      );
      await settle(tester);
      await tapText(tester, 'Save handle');
      expect(repo.writes, <String>['publish:priya-writes']);
      expect(
        find.text('Your page is now at plexaverse.com/priya-writes.'),
        findsOneWidget,
      );
      expect(find.text('Save handle'), findsNothing);
    });

    testWidgets('switching the live page off asks first, in the web’s words', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository repo = FakeProfileRepository(
        latency: Duration.zero,
        handle: 'priya-sharma',
      );
      await pumpProfile(tester, ProfileWorld(profile: repo));
      await tapText(tester, kPublicProfileToggleLabel);
      expect(find.text('Take your page offline?'), findsOneWidget);
      expect(find.text(kPublicPageOfflineNote), findsWidgets);
      expect(find.text('Keep it on'), findsOneWidget);
      expect(repo.writes, isEmpty);
      await tapText(tester, 'Take it offline');
      expect(repo.writes, <String>['unpublish']);
      expect(
        find.text(
          'Your page is offline and your handle is freed.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    });
  });

  group('the CV and the LinkedIn PDF', () {
    testWidgets('Download ATS CV hands the PDF to the share sheet', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(tester, ProfileWorld());
      expect(find.text(cvLineForTest()), findsOneWidget);
      await tapText(tester, 'Download ATS CV (PDF)');
      expect(world.sharing.files.single.$1, 'Priya-Sharma-CV.pdf');
      expect(
        utf8.decode(world.sharing.files.single.$2).startsWith('%PDF-'),
        isTrue,
      );
    });

    testWidgets('nothing for a CV yet: the button opens the PDF sheet', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(
        tester,
        ProfileWorld(
          profile: FakeProfileRepository(
            latency: Duration.zero,
            cvReady: false,
          ),
        ),
      );
      await tapText(tester, 'Download ATS CV (PDF)');
      expect(world.sharing.files, isEmpty);
      expect(find.text('Add your LinkedIn PDF'), findsOneWidget);
      expect(find.text(kCvEmptyMessage), findsOneWidget);
    });

    testWidgets('Edit profile: the PDF is read and only what it had is saved', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(
        tester,
        ProfileWorld(picks: <FilePickResult>[pdf('Profile.pdf')]),
      );
      await tapText(tester, 'Edit profile');
      expect(find.text('Add your LinkedIn PDF'), findsOneWidget);
      await tapText(tester, 'Choose the PDF');
      expect(world.profile.writes, <String>['pdf:Profile.pdf']);
      expect(world.prefsRepo.patches.single, <String, dynamic>{
        'headline': 'Product designer',
        'skills': <String>['Research', 'Prototyping'],
      });
      expect(
        find.text(
          'Your details are updated. Your page and your CV show them now.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Done');
      expect(find.text('Add your LinkedIn PDF'), findsNothing);
      // The page is longer now (the Business English row), so the hero may
      // have scrolled out of the built list: bring it back first.
      await tester.scrollUntilVisible(
        find.text('Product designer'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Product designer'), findsOneWidget, reason: 'hero');
    });

    testWidgets('a file that is not a PDF is refused before it is sent', (
      WidgetTester tester,
    ) async {
      final ProfileWorld world = await pumpProfile(
        tester,
        ProfileWorld(picks: <FilePickResult>[pdf('cv.docx')]),
      );
      await tapText(tester, 'Edit profile');
      await tapText(tester, 'Choose the PDF');
      expect(find.text('That file isn’t a PDF'), findsOneWidget);
      expect(world.profile.writes, isEmpty);
      expect(find.text('Choose another'), findsOneWidget);
    });

    testWidgets('nothing usable in the PDF is said; Type my role opens Your '
        'background, which saves the role', (WidgetTester tester) async {
      final ProfileWorld world = ProfileWorld(
        picks: <FilePickResult>[pdf('scan.pdf')],
      );
      world.profile.pdfRead = null;
      await pumpProfile(tester, world);
      await tapText(tester, 'Edit profile');
      await tapText(tester, 'Choose the PDF');
      expect(find.text('Nothing to fill in from that PDF'), findsOneWidget);
      expect(world.prefsRepo.patches, isEmpty);

      await tapText(tester, 'Type my role');
      expect(find.text('Your background'), findsOneWidget);
      // ignore: avoid_print
      await tester.enterText(
        find.widgetWithText(TextField, 'Data analyst'),
        'Senior data analyst',
      );
      await settle(tester);
      await tapText(tester, 'Save');
      expect(world.prefsRepo.patches.single, <String, dynamic>{
        'profession': 'Senior data analyst',
        'headline': 'I turn messy data into decisions',
        'summary': 'Six years of dashboards that people actually open.',
      });
      expect(
        find.text('Saved. Your posts and your page use it from now on.'),
        findsOneWidget,
      );
    });

    testWidgets('?edit=pdf opens the LinkedIn PDF sheet once', (
      WidgetTester tester,
    ) async {
      await pumpProfile(tester, ProfileWorld(), editPdf: true);
      expect(find.text('Choose the PDF'), findsOneWidget);
    });
  });
}

/// The board's CV sentence, built the same way the page builds it.
String cvLineForTest() =>
    'Your CV is ${kCvDownloadLine[0].toLowerCase()}'
    '${kCvDownloadLine.substring(1)}';
