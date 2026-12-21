// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppNotification {

 String get id; String get title;@JsonKey(readValue: _readBody) String get body;// A value from a newer server we don't know about degrades to `system`
// rather than throwing during deserialisation.
@JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory) NotificationCategory get category; DateTime get createdAt;@JsonKey(readValue: _readRead) bool get read;@JsonKey(includeIfNull: false, readValue: _readRoute) String? get route;/// The server's own `type` (`info`, `warning`, `error`, …), kept as sent.
/// Null for a push or fixture row, which only carries a [category].
@JsonKey(includeIfNull: false) String? get type;/// The feed's `timePassed` (`GET /notifications?include=read`): the
/// notice's own window is over. Never "new", filed under Activity.
 bool get timePassed;/// The feed's derived outcome — what the notice asked for has happened
/// (`published`: LinkedIn published the post; `reconnected`: the account
/// is connected again). Null when nothing is known.
@JsonKey(includeIfNull: false, readValue: _readOutcomeKind) String? get outcomeKind;/// When the post went out, for a `published` outcome.
@JsonKey(includeIfNull: false, readValue: _readOutcomeAt) DateTime? get outcomeAt;
/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppNotificationCopyWith<AppNotification> get copyWith => _$AppNotificationCopyWithImpl<AppNotification>(this as AppNotification, _$identity);

  /// Serializes this AppNotification to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppNotification&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&(identical(other.category, category) || other.category == category)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.read, read) || other.read == read)&&(identical(other.route, route) || other.route == route)&&(identical(other.type, type) || other.type == type)&&(identical(other.timePassed, timePassed) || other.timePassed == timePassed)&&(identical(other.outcomeKind, outcomeKind) || other.outcomeKind == outcomeKind)&&(identical(other.outcomeAt, outcomeAt) || other.outcomeAt == outcomeAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,body,category,createdAt,read,route,type,timePassed,outcomeKind,outcomeAt);

@override
String toString() {
  return 'AppNotification(id: $id, title: $title, body: $body, category: $category, createdAt: $createdAt, read: $read, route: $route, type: $type, timePassed: $timePassed, outcomeKind: $outcomeKind, outcomeAt: $outcomeAt)';
}


}

/// @nodoc
abstract mixin class $AppNotificationCopyWith<$Res>  {
  factory $AppNotificationCopyWith(AppNotification value, $Res Function(AppNotification) _then) = _$AppNotificationCopyWithImpl;
@useResult
$Res call({
 String id, String title,@JsonKey(readValue: _readBody) String body,@JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory) NotificationCategory category, DateTime createdAt,@JsonKey(readValue: _readRead) bool read,@JsonKey(includeIfNull: false, readValue: _readRoute) String? route,@JsonKey(includeIfNull: false) String? type, bool timePassed,@JsonKey(includeIfNull: false, readValue: _readOutcomeKind) String? outcomeKind,@JsonKey(includeIfNull: false, readValue: _readOutcomeAt) DateTime? outcomeAt
});




}
/// @nodoc
class _$AppNotificationCopyWithImpl<$Res>
    implements $AppNotificationCopyWith<$Res> {
  _$AppNotificationCopyWithImpl(this._self, this._then);

  final AppNotification _self;
  final $Res Function(AppNotification) _then;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? body = null,Object? category = null,Object? createdAt = null,Object? read = null,Object? route = freezed,Object? type = freezed,Object? timePassed = null,Object? outcomeKind = freezed,Object? outcomeAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,read: null == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool,route: freezed == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,timePassed: null == timePassed ? _self.timePassed : timePassed // ignore: cast_nullable_to_non_nullable
as bool,outcomeKind: freezed == outcomeKind ? _self.outcomeKind : outcomeKind // ignore: cast_nullable_to_non_nullable
as String?,outcomeAt: freezed == outcomeAt ? _self.outcomeAt : outcomeAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppNotification].
extension AppNotificationPatterns on AppNotification {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppNotification value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppNotification value)  $default,){
final _that = this;
switch (_that) {
case _AppNotification():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppNotification value)?  $default,){
final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title, @JsonKey(readValue: _readBody)  String body, @JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory)  NotificationCategory category,  DateTime createdAt, @JsonKey(readValue: _readRead)  bool read, @JsonKey(includeIfNull: false, readValue: _readRoute)  String? route, @JsonKey(includeIfNull: false)  String? type,  bool timePassed, @JsonKey(includeIfNull: false, readValue: _readOutcomeKind)  String? outcomeKind, @JsonKey(includeIfNull: false, readValue: _readOutcomeAt)  DateTime? outcomeAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that.id,_that.title,_that.body,_that.category,_that.createdAt,_that.read,_that.route,_that.type,_that.timePassed,_that.outcomeKind,_that.outcomeAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title, @JsonKey(readValue: _readBody)  String body, @JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory)  NotificationCategory category,  DateTime createdAt, @JsonKey(readValue: _readRead)  bool read, @JsonKey(includeIfNull: false, readValue: _readRoute)  String? route, @JsonKey(includeIfNull: false)  String? type,  bool timePassed, @JsonKey(includeIfNull: false, readValue: _readOutcomeKind)  String? outcomeKind, @JsonKey(includeIfNull: false, readValue: _readOutcomeAt)  DateTime? outcomeAt)  $default,) {final _that = this;
switch (_that) {
case _AppNotification():
return $default(_that.id,_that.title,_that.body,_that.category,_that.createdAt,_that.read,_that.route,_that.type,_that.timePassed,_that.outcomeKind,_that.outcomeAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title, @JsonKey(readValue: _readBody)  String body, @JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory)  NotificationCategory category,  DateTime createdAt, @JsonKey(readValue: _readRead)  bool read, @JsonKey(includeIfNull: false, readValue: _readRoute)  String? route, @JsonKey(includeIfNull: false)  String? type,  bool timePassed, @JsonKey(includeIfNull: false, readValue: _readOutcomeKind)  String? outcomeKind, @JsonKey(includeIfNull: false, readValue: _readOutcomeAt)  DateTime? outcomeAt)?  $default,) {final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that.id,_that.title,_that.body,_that.category,_that.createdAt,_that.read,_that.route,_that.type,_that.timePassed,_that.outcomeKind,_that.outcomeAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppNotification extends AppNotification {
  const _AppNotification({required this.id, required this.title, @JsonKey(readValue: _readBody) required this.body, @JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory) required this.category, required this.createdAt, @JsonKey(readValue: _readRead) required this.read, @JsonKey(includeIfNull: false, readValue: _readRoute) this.route, @JsonKey(includeIfNull: false) this.type, this.timePassed = false, @JsonKey(includeIfNull: false, readValue: _readOutcomeKind) this.outcomeKind, @JsonKey(includeIfNull: false, readValue: _readOutcomeAt) this.outcomeAt}): super._();
  factory _AppNotification.fromJson(Map<String, dynamic> json) => _$AppNotificationFromJson(json);

@override final  String id;
@override final  String title;
@override@JsonKey(readValue: _readBody) final  String body;
// A value from a newer server we don't know about degrades to `system`
// rather than throwing during deserialisation.
@override@JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory) final  NotificationCategory category;
@override final  DateTime createdAt;
@override@JsonKey(readValue: _readRead) final  bool read;
@override@JsonKey(includeIfNull: false, readValue: _readRoute) final  String? route;
/// The server's own `type` (`info`, `warning`, `error`, …), kept as sent.
/// Null for a push or fixture row, which only carries a [category].
@override@JsonKey(includeIfNull: false) final  String? type;
/// The feed's `timePassed` (`GET /notifications?include=read`): the
/// notice's own window is over. Never "new", filed under Activity.
@override@JsonKey() final  bool timePassed;
/// The feed's derived outcome — what the notice asked for has happened
/// (`published`: LinkedIn published the post; `reconnected`: the account
/// is connected again). Null when nothing is known.
@override@JsonKey(includeIfNull: false, readValue: _readOutcomeKind) final  String? outcomeKind;
/// When the post went out, for a `published` outcome.
@override@JsonKey(includeIfNull: false, readValue: _readOutcomeAt) final  DateTime? outcomeAt;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppNotificationCopyWith<_AppNotification> get copyWith => __$AppNotificationCopyWithImpl<_AppNotification>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppNotificationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppNotification&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&(identical(other.category, category) || other.category == category)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.read, read) || other.read == read)&&(identical(other.route, route) || other.route == route)&&(identical(other.type, type) || other.type == type)&&(identical(other.timePassed, timePassed) || other.timePassed == timePassed)&&(identical(other.outcomeKind, outcomeKind) || other.outcomeKind == outcomeKind)&&(identical(other.outcomeAt, outcomeAt) || other.outcomeAt == outcomeAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,body,category,createdAt,read,route,type,timePassed,outcomeKind,outcomeAt);

@override
String toString() {
  return 'AppNotification(id: $id, title: $title, body: $body, category: $category, createdAt: $createdAt, read: $read, route: $route, type: $type, timePassed: $timePassed, outcomeKind: $outcomeKind, outcomeAt: $outcomeAt)';
}


}

/// @nodoc
abstract mixin class _$AppNotificationCopyWith<$Res> implements $AppNotificationCopyWith<$Res> {
  factory _$AppNotificationCopyWith(_AppNotification value, $Res Function(_AppNotification) _then) = __$AppNotificationCopyWithImpl;
@override @useResult
$Res call({
 String id, String title,@JsonKey(readValue: _readBody) String body,@JsonKey(unknownEnumValue: NotificationCategory.system, readValue: _readCategory) NotificationCategory category, DateTime createdAt,@JsonKey(readValue: _readRead) bool read,@JsonKey(includeIfNull: false, readValue: _readRoute) String? route,@JsonKey(includeIfNull: false) String? type, bool timePassed,@JsonKey(includeIfNull: false, readValue: _readOutcomeKind) String? outcomeKind,@JsonKey(includeIfNull: false, readValue: _readOutcomeAt) DateTime? outcomeAt
});




}
/// @nodoc
class __$AppNotificationCopyWithImpl<$Res>
    implements _$AppNotificationCopyWith<$Res> {
  __$AppNotificationCopyWithImpl(this._self, this._then);

  final _AppNotification _self;
  final $Res Function(_AppNotification) _then;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? body = null,Object? category = null,Object? createdAt = null,Object? read = null,Object? route = freezed,Object? type = freezed,Object? timePassed = null,Object? outcomeKind = freezed,Object? outcomeAt = freezed,}) {
  return _then(_AppNotification(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,read: null == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool,route: freezed == route ? _self.route : route // ignore: cast_nullable_to_non_nullable
as String?,type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String?,timePassed: null == timePassed ? _self.timePassed : timePassed // ignore: cast_nullable_to_non_nullable
as bool,outcomeKind: freezed == outcomeKind ? _self.outcomeKind : outcomeKind // ignore: cast_nullable_to_non_nullable
as String?,outcomeAt: freezed == outcomeAt ? _self.outcomeAt : outcomeAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
