import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/core/network/dio_client.dart';
import 'package:plexaverse/core/platform/notifications_service.dart';
import 'package:plexaverse/features/notifications/data/notification_repositories.dart';
import 'package:plexaverse/features/notifications/domain/notification_repository.dart';

/// The server's inbox row, as `/api/mobile/v1/notifications` sends it (the
/// web's `listNotifications` → `transform`): `message`, `link`, `isRead` and
/// the web's own `type`. It used to fail to parse at all, so the phone's
/// inbox never held a single server notice.
void main() {
  Map<String, dynamic> serverRow({
    String type = 'warning',
    String? link = '/accounts',
    bool isRead = false,
  }) => <String, dynamic>{
    'id': '3f1c2a9e-0000-4000-8000-000000000001',
    'title': 'Reconnect LinkedIn',
    'message': 'Your LinkedIn sign-in expires in 3 days.',
    'link': link,
    'isRead': isRead,
    'type': type,
    'createdAt': '2026-12-20T09:15:00.000Z',
  };

  test('a server row parses, keeping its message, link and read state', () {
    final AppNotification n = AppNotification.fromJson(serverRow());

    expect(n.id, '3f1c2a9e-0000-4000-8000-000000000001');
    expect(n.title, 'Reconnect LinkedIn');
    expect(n.body, 'Your LinkedIn sign-in expires in 3 days.');
    expect(n.route, '/accounts');
    expect(n.read, isFalse);
    expect(n.createdAt, DateTime.parse('2026-12-20T09:15:00.000Z'));
  });

  test('the server type is kept as sent and is what the row stores', () {
    for (final String type in <String>[
      'info',
      'success',
      'warning',
      'error',
      'task',
    ]) {
      final AppNotification n = AppNotification.fromJson(serverRow(type: type));
      expect(n.type, type);
      expect(n.wireType, type);
      // Not one of the app's own categories: the enum degrades, the type
      // does not.
      expect(n.category, NotificationCategory.system);
    }
  });

  test('a null link and a read row parse', () {
    final AppNotification n = AppNotification.fromJson(
      serverRow(link: null, isRead: true),
    );
    expect(n.route, isNull);
    expect(n.read, isTrue);
  });

  test('the app shape still parses, and its type is the category', () {
    final AppNotification n = AppNotification.fromJson(<String, dynamic>{
      'id': 'ntf-1',
      'title': 'Your post is live',
      'body': 'It went out on LinkedIn.',
      'category': 'post_failed',
      'createdAt': '2026-12-20T09:15:00.000Z',
      'read': true,
      'route': '/posts',
    });
    expect(n.body, 'It went out on LinkedIn.');
    expect(n.category, NotificationCategory.postFailed);
    expect(n.type, isNull);
    expect(n.wireType, 'post_failed');
    expect(n.read, isTrue);
    expect(n.route, '/posts');
  });

  test(
    'fetchInbox reads the real envelope: rows, type and the cursor',
    () async {
      final _Canned adapter = _Canned(<String, dynamic>{
        'data': <Map<String, dynamic>>[
          serverRow(type: 'error', link: '/posts/p1'),
          serverRow(type: 'info', link: '/planner', isRead: true),
        ],
        'error': null,
        'meta': <String, dynamic>{
          'pagination': <String, dynamic>{
            'cursor': 'next-1',
            'hasMore': true,
            'limit': 20,
          },
        },
      });
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter;
      final ApiNotificationRepository repo = ApiNotificationRepository(
        NotificationsService.unavailable(),
        DioClient(dio),
      );

      final NotificationPage page = await repo.fetchInbox();

      expect(page.notifications, hasLength(2));
      expect(page.notifications.first.wireType, 'error');
      expect(page.notifications.first.route, '/posts/p1');
      expect(page.notifications.last.read, isTrue);
      expect(page.nextCursor, 'next-1');
      expect(page.hasMore, isTrue);
    },
  );
}

class _Canned implements HttpClientAdapter {
  _Canned(this.body);

  final Object body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
