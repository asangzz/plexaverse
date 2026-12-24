import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/compose/domain/write_chat_models.dart';
import 'package:plexaverse/features/compose/domain/write_chat_rules.dart';

void main() {
  group('SLAY parts (lib/slay.ts slayParts)', () {
    test('a full post has all four', () {
      const String post =
          'Last month our report took 40 seconds to load.\n\n'
          'The lesson: speed is part of the message.\n\n'
          'Try this: cut every chart nobody clicked.\n\n'
          'What is the slowest report you still send?';
      expect(localSlay(post), <String, bool>{
        'story': true,
        'lesson': true,
        'actionable': true,
        'you': true,
      });
    });

    test('a vague post with no question is missing the story and the Y', () {
      final Map<String, bool> parts = localSlay(
        'Reports matter.\nPeople read them.\nThat is all.',
      );
      expect(parts['story'], isFalse);
      expect(parts['lesson'], isFalse);
      expect(parts['you'], isFalse);
    });
  });

  group('a post for the reader (lib/audience-brief.ts audienceParts)', () {
    const String post =
        'Ten apps. One login. None saw your password.\n\n'
        'So what did they see?\n\n'
        'A signed message that says who you are.\n\n'
        'Open one app and look for “Sign in with”.\n\n'
        'Which login would you least like to lose?';

    test('a full one has all four, under their own names', () {
      expect(audienceParts(post), <String, bool>{
        'problem': true,
        'useful': true,
        'step': true,
        'question': true,
      });
      expect(
        draftTags(
          post,
          PostStyle.audience,
        ).map(((SlayStep, bool) t) => t.$1.name),
        <String>['Problem', 'Useful', 'Step', 'Question'],
      );
      expect(
        draftTags(post, PostStyle.slay).map(((SlayStep, bool) t) => t.$1.name),
        <String>['Story', 'Lesson', 'Actionable', 'You'],
      );
    });

    test('opening on the author is not the reader’s problem; “I/O” is', () {
      for (final String mine in <String>['I built one.', 'We’ve one rule.']) {
        expect(audienceParts('$mine\n$post')['problem'], isFalse);
      }
      expect(audienceParts('I/O is slow.\n$post')['problem'], isTrue);
      expect(audienceParts('')['problem'], isFalse);
    });
  });

  test('the planner day a post is saved on', () {
    const Map<String, dynamic> day = <String, dynamic>{
      'weekNumber': 5,
      'dayIndex': 0,
    };
    // From their field: no idea, so the day drops the topic it was planned with.
    expect(
      planSlotOf(
        day,
        const WriteDraft(content: 'x', style: PostStyle.audience),
      ),
      day,
    );
    expect(
      (planSlotOf(day, const WriteDraft(content: 'x'))['idea']!
          as Map<String, dynamic>)['label'],
      'Your story',
    );
  });

  test('changed spans are marked and clipped, never thrown on', () {
    final List<Segment> s = highlightSegments(
      'Hello world',
      const <ChangedSpan>[ChangedSpan(6, 11), ChangedSpan(9, 40)],
    );
    expect(s.map((Segment x) => x.text).join(), 'Hello world');
    expect(
      s.where((Segment x) => x.changed).map((Segment x) => x.text).join(),
      'world',
    );
  });

  test('the rewrite line', () {
    expect(
      changedLine(0),
      'I kept the words as they were. Tell me more about what to change.',
    );
    expect(
      changedLine(1),
      'Done. I changed one place — marked in your post above.',
    );
    expect(
      changedLine(3),
      'Done. I changed 3 places — marked in your post above.',
    );
  });

  test('times: clock label, kicker, passed judged now, the default pick', () {
    expect(clockLabel('17:30'), '5:30 pm');
    expect(clockLabel('00:05'), '12:05 am');
    final DateTime now = DateTime.utc(2026, 12, 21, 10);
    final List<TimingOption> options = <TimingOption>[
      TimingOption(
        id: 'planner',
        at: now.add(const Duration(seconds: 30)).toIso8601String(),
        localTime: '15:30',
        recommended: true,
      ),
      TimingOption(
        id: 'later',
        at: now.add(const Duration(hours: 2)).toIso8601String(),
        localTime: '17:30',
      ),
    ];
    expect(timingKicker(options.first), 'Your planner slot · Recommended');
    final List<TimingOption> live = withLivePast(options, now);
    expect(live.first.past, isTrue, reason: 'inside the minute of slack');
    expect(defaultTimingId(live), 'later');
  });

  test('saved line in the timing answer’s own words', () {
    expect(
      savedLine(approved: false),
      'Saved as a draft. It’s in Posts whenever you want it.',
    );
    expect(
      savedLine(
        approved: true,
        localTime: '17:30',
        dateIso: '2026-12-21',
        todayIso: '2026-12-21',
      ),
      'Approved. It goes out at 5:30 pm today.',
    );
    expect(
      savedLine(
        approved: true,
        localTime: '09:00',
        dateIso: '2026-12-23',
        todayIso: '2026-12-21',
      ),
      'Approved. It goes out at 9:00 am on Wednesday 23 Dec.',
    );
  });

  test(
    'a failed write goes back to the draft, else the shape, else the topic',
    () {
      expect(
        stepAfterFailedWrite(hasDraft: true, hasMaterial: true),
        ChatStep.draft,
      );
      expect(
        stepAfterFailedWrite(hasDraft: false, hasMaterial: true),
        ChatStep.structure,
      );
      expect(
        stepAfterFailedWrite(hasDraft: false, hasMaterial: false),
        ChatStep.topic,
      );
    },
  );

  test('the Written-by-Plexa marker (components/create/ai-written.ts)', () {
    const String ai = 'one two three four five six seven eight';
    expect(aiWrittenMarker(ai, ai), (aiWritten: true, aiEdited: false));
    expect(aiWrittenMarker('$ai nine', ai), (aiWritten: true, aiEdited: true));
    expect(aiWrittenMarker('all my own words now', ai), (
      aiWritten: false,
      aiEdited: false,
    ));
    expect(aiWrittenMarker('anything', null), (
      aiWritten: false,
      aiEdited: false,
    ));
  });

  test('plan line names the day, the idea and the shape', () {
    expect(
      planLine(
        const WritePlannedDay(
          weekday: 'Wednesday',
          idea: WriteIdea(
            key: 'k',
            source: IdeaSource.storyBank,
            label: 'The slow report',
          ),
          structureName: 'I stopped doing X',
        ),
      ),
      'Your plan for Wednesday is “The slow report”, in the shape “I stopped doing X”. Shall I write it, or would you like a different topic?',
    );
  });

  test('a day with no topic is written for the reader', () {
    expect(
      planLine(const WritePlannedDay(weekday: 'Friday')),
      'For Friday I’d write something useful to your readers, from your field and experience. Shall I, or would you like a different topic?',
    );
  });

  test('a bank topic is known by its key, whatever source it comes under', () {
    for (final String source in <String>[
      'audience_bank',
      'structure',
      'story_bank',
    ]) {
      expect(
        WriteIdea.fromJson(<String, dynamic>{
          'key': 'bank:t1',
          'source': source,
          'label': 'T',
        }).source,
        IdeaSource.audienceBank,
      );
    }
    expect(IdeaSource.audienceBank.label, 'For your readers');
  });

  test('models read the twins leniently', () {
    final WriteIdeas ideas = WriteIdeas.fromJson(<String, dynamic>{
      'ideas': <Object?>[
        <String, dynamic>{'key': 'a', 'source': 'best_post', 'label': 'Best'},
        <String, dynamic>{'nokey': true},
      ],
      'planned': <String, dynamic>{'weekday': 'Monday', 'idea': null},
    });
    expect(ideas.ideas.single.source, IdeaSource.bestPost);
    expect(ideas.planned?.weekday, 'Monday');
    expect(ideas.planned?.idea, isNull);

    final DraftAnswer q = DraftAnswer.fromJson(<String, dynamic>{
      'kind': 'question',
      'question': 'When?',
    });
    expect(q, isA<DraftQuestion>());
    final DraftAnswer d = DraftAnswer.fromJson(<String, dynamic>{
      'kind': 'draft',
      'draft': <String, dynamic>{
        'content': 'Hi',
        'substanceIds': <String>['s1'],
        'structure': <String, dynamic>{'label': 'X'},
      },
    });
    expect((d as DraftWritten).draft.substanceIds, <String>['s1']);
    expect(d.draft.structureLabel, 'X');
    expect(d.draft.style, isNull, reason: 'a server that sends none');
    // …is not one that said "their own story": the day keeps its topic.
    expect(
      planSlotOf(<String, dynamic>{'weekNumber': 1}, d.draft),
      hasLength(1),
    );

    final RewriteResult r = RewriteResult.fromJson(<String, dynamic>{
      'content': 'abc',
      'changes': <Object?>[
        <String, dynamic>{'start': 0, 'end': 1},
        'junk',
      ],
    });
    expect(r.changes.single.end, 1);
  });

  group('structures are filed by role (lib/idea-pool.ts structureRole)', () {
    test('the server sends no role: it is read from hook and step kinds', () {
      Map<String, dynamic> st(String id, String hook, List<String> kinds) =>
          <String, dynamic>{
            'id': id,
            'name': id,
            'hookType': hook,
            'steps': <Object?>[
              for (final String k in kinds)
                <String, dynamic>{'kind': k, 'label': k.toUpperCase()},
            ],
          };
      final WriteStructures list = WriteStructures.fromJson(<String, dynamic>{
        'mine': <Object?>[
          st('a', 'list', <String>['hook']),
        ],
        'library': <Object?>[
          st('b', 'moment', <String>[]),
          st('c', 'contrarian', <String>[]),
          st('d', 'mistake', <String>['fix']),
          st('e', 'number', <String>['contrast']),
        ],
      });
      final Map<String, StructureRole?> roles = <String, StructureRole?>{
        for (final WriteStructure s in list.all) s.id: s.role,
      };
      expect(roles['a'], StructureRole.teach);
      expect(roles['b'], StructureRole.story);
      expect(roles['c'], StructureRole.opinion);
      expect(roles['d'], StructureRole.teach);
      expect(roles['e'], StructureRole.opinion);
      expect(list.all.first.sequence, 'HOOK');
      expect(
        structuresByRole(list.all).map((r) => r.role).toList(),
        <StructureRole?>[
          StructureRole.teach,
          StructureRole.story,
          StructureRole.opinion,
        ],
      );
    });
  });

  group('today in the preference zone', () {
    test('read off a time option, not the phone', () {
      // 20:30 UTC on 21 Dec is 02:00 on 22 Dec in India.
      const TimingOption o = TimingOption(
        id: 'evening',
        at: '2026-12-22T12:00:00.000Z',
        localTime: '17:30',
      );
      expect(zoneTodayIso(o, DateTime.utc(2026, 12, 21, 20, 30)), '2026-12-22');
      expect(zoneTodayIso(o, DateTime.utc(2026, 12, 21, 10)), '2026-12-21');
      const TimingOption west = TimingOption(
        id: 'evening',
        at: '2026-12-22T01:30:00.000Z',
        localTime: '17:30',
      );
      expect(zoneTodayIso(west, DateTime.utc(2026, 12, 22, 3)), '2026-12-21');
    });
  });
}
