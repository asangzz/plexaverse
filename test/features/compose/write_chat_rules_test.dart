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

    final RewriteResult r = RewriteResult.fromJson(<String, dynamic>{
      'content': 'abc',
      'changes': <Object?>[
        <String, dynamic>{'start': 0, 'end': 1},
        'junk',
      ],
    });
    expect(r.changes.single.end, 1);
  });
}
