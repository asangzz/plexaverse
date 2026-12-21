import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_models.freezed.dart';
part 'notification_models.g.dart';

/// The kind of a notification — drives the inbox row's icon + tint and maps
/// onto the persisted Drift `type` column. Plexaverse's own product
/// categories (post lifecycle + Odyssey gamification), not ProHealth's
/// order/delivery taxonomy.
enum NotificationCategory {
  @JsonValue('post_published')
  postPublished,
  @JsonValue('post_scheduled')
  postScheduled,
  @JsonValue('post_failed')
  postFailed,
  @JsonValue('mission_complete')
  missionComplete,
  @JsonValue('xp_earned')
  xpEarned,
  @JsonValue('analytics')
  analytics,
  @JsonValue('general')
  system,
}

/// Maps the persisted / wire `type` string onto a [NotificationCategory].
/// Unknown values from a newer server degrade to [system] rather than
/// throwing. The string forms mirror the legacy Drift `type` literals
/// (`post_published`, `xp_earned`, …) so the existing drawer icons/colours
/// keep working across the migration.
extension NotificationCategoryX on NotificationCategory {
  /// The wire / Drift `type` literal for this category.
  String get wire => switch (this) {
    NotificationCategory.postPublished => 'post_published',
    NotificationCategory.postScheduled => 'post_scheduled',
    NotificationCategory.postFailed => 'post_failed',
    NotificationCategory.missionComplete => 'mission_complete',
    NotificationCategory.xpEarned => 'xp_earned',
    NotificationCategory.analytics => 'analytics',
    NotificationCategory.system => 'general',
  };

  static NotificationCategory fromWire(String? raw) => switch (raw) {
    'post_published' => NotificationCategory.postPublished,
    'post_scheduled' => NotificationCategory.postScheduled,
    'post_failed' => NotificationCategory.postFailed,
    'mission_complete' => NotificationCategory.missionComplete,
    'xp_earned' => NotificationCategory.xpEarned,
    'analytics' => NotificationCategory.analytics,
    _ => NotificationCategory.system,
  };
}

/// One inbox notification (`GET /notifications`) and the in-app banner
/// payload for a foreground FCM push (same shape, so a push reconciles with
/// the list). `createdAt` is a full date-time. `route` is the in-app deep
/// link opened on tap (parsed from the FCM `data['route']` per RULINGS #15).
///
/// **Two wire shapes.** The server's inbox
/// (`/api/mobile/v1/notifications`, the web's `listNotifications`) sends
/// `{ id, title, message, link, isRead, type, createdAt }`, where `type` is
/// the web's `info | success | warning | error | task`. The mock fixture and
/// FCM pushes use the app's own `{ body, category, read, route }`. Each field
/// reads either name ([_readBody] and friends), so both parse; [type] keeps
/// the server's own type, which is what says a notice needs doing.
@freezed
abstract class AppNotification with _$AppNotification {
  const AppNotification._();

  const factory AppNotification({
    required String id,
    required String title,
    @JsonKey(readValue: _readBody) required String body,
    // A value from a newer server we don't know about degrades to `system`
    // rather than throwing during deserialisation.
    @JsonKey(
      unknownEnumValue: NotificationCategory.system,
      readValue: _readCategory,
    )
    required NotificationCategory category,
    required DateTime createdAt,
    @JsonKey(readValue: _readRead) required bool read,
    @JsonKey(includeIfNull: false, readValue: _readRoute) String? route,

    /// The server's own `type` (`info`, `warning`, `error`, …), kept as sent.
    /// Null for a push or fixture row, which only carries a [category].
    @JsonKey(includeIfNull: false) String? type,

    /// The feed's `timePassed` (`GET /notifications?include=read`): the
    /// notice's own window is over. Never "new", filed under Activity.
    @Default(false) bool timePassed,

    /// The feed's derived outcome — what the notice asked for has happened
    /// (`published`: LinkedIn published the post; `reconnected`: the account
    /// is connected again). Null when nothing is known.
    @JsonKey(includeIfNull: false, readValue: _readOutcomeKind)
    String? outcomeKind,

    /// When the post went out, for a `published` outcome.
    @JsonKey(includeIfNull: false, readValue: _readOutcomeAt)
    DateTime? outcomeAt,
  }) = _AppNotification;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);

  /// The type string stored on the inbox row and read by the page: the
  /// server's type when it sent one, else the category's wire literal.
  String get wireType {
    final String? raw = type?.trim();
    return raw == null || raw.isEmpty ? category.wire : raw;
  }
}

Object? _readBody(Map<dynamic, dynamic> json, String key) =>
    json['body'] ?? json['message'] ?? '';

Object? _readCategory(Map<dynamic, dynamic> json, String key) =>
    json['category'] ?? json['type'] ?? 'general';

Object? _readRead(Map<dynamic, dynamic> json, String key) =>
    json['read'] ?? json['isRead'] ?? false;

Object? _readRoute(Map<dynamic, dynamic> json, String key) =>
    json['route'] ?? json['link'];

Object? _readOutcomeKind(Map<dynamic, dynamic> json, String key) {
  final Object? o = json['outcome'];
  if (o is Map) return o['kind'];
  return json[key];
}

Object? _readOutcomeAt(Map<dynamic, dynamic> json, String key) {
  final Object? o = json['outcome'];
  if (o is Map) return o['at'];
  return json[key];
}

/// What the inbox knows about a server notice beyond the cached row: its
/// window passed, or what it asked for was done. Held in memory from the
/// last sync, keyed by the server id — never stored.
class NoticeStatus {
  const NoticeStatus({
    this.timePassed = false,
    this.outcomeKind,
    this.outcomeAt,
  });

  final bool timePassed;
  final String? outcomeKind;
  final DateTime? outcomeAt;

  bool get done => outcomeKind == 'published' || outcomeKind == 'reconnected';
}
