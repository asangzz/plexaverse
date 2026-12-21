import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/platform/file_picking.dart';
import 'package:plexaverse/features/pricing/domain/autopay.dart';
import 'package:plexaverse/features/profile/domain/public_profile.dart';
import 'package:plexaverse/features/profile/domain/public_profile_words.dart';
import 'package:plexaverse/features/profile/presentation/profile_format.dart';

/// The Profile page's pure rules — the web's components/profile/account/
/// format.ts, said the same way.
void main() {
  test('a URL as the board prints it', () {
    expect(
      displayUrl('https://www.plexaverse.com/asha/'),
      'plexaverse.com/asha',
    );
    expect(displayUrl('http://plexaverse.com/x'), 'plexaverse.com/x');
  });

  test('counts in threes; rupees as India writes them', () {
    expect(grouped(1284), '1,284');
    expect(grouped(1000000), '1,000,000');
    expect(grouped(12), '12');
    expect(rupees(119900, 0), '1,199');
    expect(rupees(10000000, 0), '1,00,000');
    expect(rupees(9950, 0), '99.5');
    expect(rupees(null, kPlanRupees), '399');
  });

  test('dates on India time', () {
    // 20:00 UTC on 15 Dec is 01:30 on 16 Dec in India.
    expect(istDay(DateTime.utc(2026, 12, 15, 20)), '16 Dec');
  });

  test('the hero draws only the counts that exist, never a 0 stand-in', () {
    expect(heroStats(), isEmpty);
    final List<HeroStat> some = heroStats(connections: 1284, posts: 38);
    expect(some.map((HeroStat s) => '${s.value} ${s.label}'), <String>[
      '1,284 connections',
      '38 posts',
    ]);
    expect(followersLine(1), '1 follower');
    expect(followersLine(23), '23 followers');
  });

  test('the CV line is the one copy of its words', () {
    expect(cvLine().startsWith('Your CV is '), isTrue);
    expect(
      cvLine().substring('Your CV is '.length).toLowerCase(),
      kCvDownloadLine.toLowerCase(),
    );
  });

  group('the plan card', () {
    final DateTime trialEnd = DateTime.utc(2027, 1, 10, 6);
    test('UPI AutoPay that can debit: the price and the free month', () {
      final PlanCardView v = planCardView(
        AutopayStatus(
          rail: 'token',
          canStop: true,
          inTrial: true,
          trialEndsAt: trialEnd,
          monthlyPaise: 39900,
        ),
        null,
      );
      expect(v.title, 'Plexaverse Personal');
      expect(
        v.line,
        'Free month until 10 Jan, then ₹399 a month by UPI AutoPay.',
      );
      expect(v.canStop, isTrue);
      expect(v.action, PlanAction.billing);
      expect(
        planCompactLavender(
          const AutopayStatus(rail: 'token', canStop: true),
          null,
        ),
        isTrue,
      );
    });

    test('AutoPay off says what is kept and that nothing more is taken', () {
      final PlanCardView v = planCardView(
        AutopayStatus(rail: 'token', accessUntil: trialEnd),
        null,
      );
      expect(
        v.line,
        'AutoPay is off. You keep your plan until 10 Jan. Nothing more is '
        'taken.',
      );
      expect(v.canStop, isFalse);
      expect(
        planCompactLavender(const AutopayStatus(rail: 'token'), null),
        isFalse,
      );
    });

    test('a pass, a lapsed plan, no plan, and nothing known', () {
      expect(
        planCardView(
          null,
          PlanFacts(
            entitled: true,
            reason: 'recent_purchase',
            accessEndsAt: trialEnd,
          ),
        ).line,
        'Your 30-day pass runs until 10 Jan. It does not renew on its own.',
      );
      expect(
        planCardView(
          null,
          const PlanFacts(entitled: false, reason: 'lapsed'),
        ).title,
        'Your plan has ended',
      );
      expect(
        planCardView(
          null,
          const PlanFacts(entitled: false, reason: 'none'),
        ).title,
        'No plan yet',
      );
      expect(planCardView(null, null), same(kPlanUnknownView));
    });

    test('Stop autopay promises exactly what the server keeps', () {
      final AutopayStatus s = AutopayStatus(
        rail: 'token',
        canStop: true,
        inTrial: true,
        trialEndsAt: trialEnd,
        nextChargeAt: trialEnd,
      );
      expect(
        stopConsequence(s),
        'You keep your free month until 10 Jan, and nothing is charged. '
        'After it ends, using the plan again means setting up AutoPay with a '
        'payment of ₹399.',
      );
      expect(stopTimeline(s).map((StopStep t) => t.when), <String>[
        'Today',
        'To 10 Jan',
        '10 Jan',
        'Later',
      ]);
      expect(stopTimeline(s)[2].what, 'No debit is taken.');
      expect(
        stopConsequence(const AutopayStatus(rail: 'token', canStop: true)),
        'Nothing more is taken.',
      );
    });

    test('no game words in anything the plan card can say', () {
      final List<String> lines = <String>[
        for (final PlanCardView v in <PlanCardView>[
          planCardView(const AutopayStatus(rail: 'token', canStop: true), null),
          planCardView(const AutopayStatus(rail: 'token'), null),
          planCardView(null, const PlanFacts(entitled: false, reason: 'none')),
          kPlanUnknownView,
        ]) ...<String>[v.title, v.line],
      ];
      for (final String l in lines) {
        expect(
          l,
          isNot(matches(RegExp(r'\bXP\b|level|streak|contest|!'))),
          reason: l,
        );
      }
    });
  });

  group('the LinkedIn PDF', () {
    PickedFile file(String name, int size) =>
        PickedFile(bytes: Uint8List(size), name: name);

    test('refused before sending: not a PDF, or over 5 MB', () {
      expect(pdfFileProblem(file('cv.pdf', 1024)), isNull);
      expect(pdfFileProblem(file('cv.PDF', 1024)), isNull);
      expect(
        pdfFileProblem(file('cv.docx', 1024))!.title,
        'That file isn’t a PDF',
      );
      final PdfProblem big = pdfFileProblem(
        file('cv.pdf', (7.2 * 1024 * 1024).round()),
      )!;
      expect(big.title, 'That file is too large');
      expect(
        big.detail,
        startsWith('It is 7.2 MB, and we can read up to 5 MB.'),
      );
      expect(megabytes(12 * 1024 * 1024), '12 MB');
    });

    test('a failed read is said by what went wrong', () {
      expect(
        pdfReadProblem(const ProfileTooManyTries()).title,
        'Too many tries just now',
      );
      expect(
        pdfReadProblem(const ProfilePdfEmpty()).title,
        'Nothing to fill in from that PDF',
      );
      expect(
        pdfReadProblem(Exception('x')).title,
        'We couldn’t read the text in that PDF',
      );
    });

    test('only what the PDF had is sent', () {
      final LinkedInPdfDetails d = LinkedInPdfDetails.fromParsed(
        <String, dynamic>{
          'headline': '  Analyst ',
          'summary': '',
          'positions': <Object>[],
          'education': <Object>[
            <String, dynamic>{'school': 'IIT'},
          ],
          'skills': <Object>['SQL', 3],
        },
      );
      expect(d.patch, <String, dynamic>{
        'headline': 'Analyst',
        'education': <Object>[
          <String, dynamic>{'school': 'IIT'},
        ],
        'skills': <String>['SQL'],
      });
      expect(
        LinkedInPdfDetails.fromParsed(const <String, dynamic>{}).isEmpty,
        isTrue,
      );
    });
  });

  test('skills typed with commas: trimmed, once each, at most 50', () {
    expect(parseSkills('SQL, Power BI ,, sql,  Excel  '), <String>[
      'SQL',
      'Power BI',
      'Excel',
    ]);
    expect(
      parseSkills(List<String>.generate(60, (int i) => 's$i').join(',')).length,
      50,
    );
  });

  test('a typed role keeps only what was typed', () {
    expect(
      ProfilePosition.typed(
        title: 'Analyst',
        company: 'Acme',
        duration: ' ',
      ).raw,
      <String, dynamic>{'title': 'Analyst', 'company': 'Acme'},
    );
    expect(const ProfilePosition(<String, dynamic>{}).shown, isFalse);
  });
}
