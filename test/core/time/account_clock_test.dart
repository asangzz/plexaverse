import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/time/account_clock.dart';
import 'package:plexaverse/features/posts/presentation/post_words.dart';

void main() {
  tearDown(() => AccountClock.setZone(null));

  test('no zone reads the device clock', () {
    final DateTime at = DateTime.utc(2026, 12, 21, 3, 30);
    expect(AccountClock.wall(at), at.toLocal());
    expect(AccountClock.at(2026, 12, 21, 9), DateTime(2026, 12, 21, 9));
  });

  test('a zone reads and sets times on that clock', () {
    AccountClock.setZone('Asia/Kolkata');
    final DateTime at = DateTime.utc(2026, 12, 21, 3, 30); // 09:00 IST
    final DateTime wall = AccountClock.wall(at);
    expect(
      <int>[wall.year, wall.month, wall.day, wall.hour, wall.minute],
      <int>[2026, 12, 21, 9, 0],
    );
    expect(AccountClock.at(2026, 12, 21, 9), at);
    expect(AccountClock.fromWall(wall), at);
    expect(clock(at), '9:00 am');
  });

  test('the wall day follows the zone across midnight', () {
    AccountClock.setZone('America/New_York');
    // 02:00 UTC on the 22nd is 21:00 on the 21st in New York (EST).
    final DateTime at = DateTime.utc(2026, 12, 22, 2);
    expect(AccountClock.wall(at).day, 21);
    expect(clock(at), '9:00 pm');
  });

  test('an unknown zone falls back to the device clock', () {
    AccountClock.setZone('Not/AZone');
    final DateTime at = DateTime.utc(2026, 12, 21, 3, 30);
    expect(AccountClock.wall(at), at.toLocal());
    expect(AccountClock.note(), isNull);
  });
}
