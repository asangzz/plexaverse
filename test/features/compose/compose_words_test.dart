import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/compose/presentation/compose_words.dart';

/// The web's `when.ts`, `compose-topic.ts` and `fold.ts`, ported.
void main() {
  // Wednesday 25 Nov 2026, 08:00.
  final DateTime now = DateTime(2026, 11, 25, 8);

  test('the slot line names the weekday within the week, the date after', () {
    expect(
      postSlotLabel(DateTime(2026, 11, 25, 9), now: now),
      'Wednesday’s post · 9:00',
    );
    expect(
      postSlotLabel(DateTime(2026, 12, 1, 18, 30), now: now),
      'Tuesday’s post · 18:30',
    );
    expect(
      postSlotLabel(DateTime(2026, 12, 9, 9), now: now),
      'Your post · Wed 9 Dec, 9:00',
    );
  });

  test('times read as the boards write them', () {
    expect(fullPostTime(DateTime(2026, 11, 25, 9)), 'Wed 25 Nov, 9:00');
    expect(clockTime(DateTime(2026, 11, 25, 14, 5)), '14:05');
    expect(clockFromHhMm('09:00'), '9:00');
  });

  test('Goes out offers the next seven days at the usual time', () {
    final List<({DateTime at, String label})> opts = goesOutOptions(
      '09:00',
      now: now,
    );
    expect(opts, hasLength(7));
    expect(opts.first.label, 'Wed 25 · 9:00 (your usual time)');
    expect(opts[1].label, 'Thu 26 · 9:00');

    // A time already gone today is skipped.
    final List<({DateTime at, String label})> late = goesOutOptions(
      '07:00',
      now: now,
    );
    expect(late.first.label, 'Thu 26 · 7:00 (your usual time)');
    expect(late, hasLength(7));
  });

  test('the role rides on the topic; no role sends the notes alone', () {
    expect(composeTopic('  my notes  ', null), 'my notes');
    expect(
      composeTopic('my notes', PostRole.story),
      'my notes\n\nWrite it as a story post: who I am, with evidence (what '
      'happened, what I did, what changed).',
    );
    expect(composeTopic('x' * 5000, null).length, maxTopicLength);
  });

  test('the fold falls after about three lines', () {
    final List<String> p = paragraphsOf('${'a' * 100}\n\n${'b' * 60}\nc');
    expect(p, hasLength(3));
    expect(foldAfter(p, phoneFoldChars), 0);
    expect(foldAfter(p, computerFoldChars), -1);
    expect(foldAfter(<String>['x' * 300], phoneFoldChars), 0);
  });

  test('periods are said as the server counts them', () {
    expect(periodPhrase('week'), 'this week');
    expect(periodPhrase(null), 'today');
    expect(periodComesBack('month'), 'next month');
  });
}
