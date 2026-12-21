import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/router/zave_routes.dart';
import 'package:plexaverse/features/compose/presentation/pages/write_chat_page.dart';

void main() {
  test('a SLAY day opens the chat Write on that planner day', () {
    final String link = ZaveRoutes.createForDay(12, 2, season: 1);
    expect(link, '/create?week=12&day=2&season=1');
    final Uri uri = Uri.parse(link);
    final WriteChatPage page = WriteChatPage.fromQuery(uri.queryParameters);
    expect(page.week, 12);
    expect(page.day, 2);
    expect(page.season, 1);
  });

  test('the season is left out when unknown', () {
    expect(ZaveRoutes.createForDay(3, 0), '/create?week=3&day=0');
  });
}
