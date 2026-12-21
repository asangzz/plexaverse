import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/planner/presentation/sheets/article_sheet.dart';

void main() {
  test('the first week of the month reads Week 1', () {
    expect(
      articleWeekLine(words: 0, weekPosition: 0, weekCount: 5),
      'Week 1 of 5',
    );
  });

  test('words lead the line when the article has any', () {
    expect(
      articleWeekLine(words: 1240, weekPosition: 2, weekCount: 5),
      '1,240 words · Week 3 of 5',
    );
  });

  test('the planner passes the 0-based position, never position + 1', () {
    // The page used to add 1 and the sheet added 1 again ("Week 2" for the
    // first week). The sheet owns the +1; the call site passes it as is.
    final String page = File(
      'lib/features/planner/presentation/pages/planner_page.dart',
    ).readAsStringSync();
    expect(page, contains('weekPosition: day.week.position,'));
    expect(page, isNot(contains('weekPosition: day.week.position + 1')));
  });
}
