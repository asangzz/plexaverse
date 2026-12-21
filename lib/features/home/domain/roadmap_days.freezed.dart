// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'roadmap_days.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RoadmapDayFigure {

 int get done; int get offered; int get percent;
/// Create a copy of RoadmapDayFigure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoadmapDayFigureCopyWith<RoadmapDayFigure> get copyWith => _$RoadmapDayFigureCopyWithImpl<RoadmapDayFigure>(this as RoadmapDayFigure, _$identity);

  /// Serializes this RoadmapDayFigure to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoadmapDayFigure&&(identical(other.done, done) || other.done == done)&&(identical(other.offered, offered) || other.offered == offered)&&(identical(other.percent, percent) || other.percent == percent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,done,offered,percent);

@override
String toString() {
  return 'RoadmapDayFigure(done: $done, offered: $offered, percent: $percent)';
}


}

/// @nodoc
abstract mixin class $RoadmapDayFigureCopyWith<$Res>  {
  factory $RoadmapDayFigureCopyWith(RoadmapDayFigure value, $Res Function(RoadmapDayFigure) _then) = _$RoadmapDayFigureCopyWithImpl;
@useResult
$Res call({
 int done, int offered, int percent
});




}
/// @nodoc
class _$RoadmapDayFigureCopyWithImpl<$Res>
    implements $RoadmapDayFigureCopyWith<$Res> {
  _$RoadmapDayFigureCopyWithImpl(this._self, this._then);

  final RoadmapDayFigure _self;
  final $Res Function(RoadmapDayFigure) _then;

/// Create a copy of RoadmapDayFigure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? done = null,Object? offered = null,Object? percent = null,}) {
  return _then(_self.copyWith(
done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as int,offered: null == offered ? _self.offered : offered // ignore: cast_nullable_to_non_nullable
as int,percent: null == percent ? _self.percent : percent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RoadmapDayFigure].
extension RoadmapDayFigurePatterns on RoadmapDayFigure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoadmapDayFigure value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoadmapDayFigure() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoadmapDayFigure value)  $default,){
final _that = this;
switch (_that) {
case _RoadmapDayFigure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoadmapDayFigure value)?  $default,){
final _that = this;
switch (_that) {
case _RoadmapDayFigure() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int done,  int offered,  int percent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoadmapDayFigure() when $default != null:
return $default(_that.done,_that.offered,_that.percent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int done,  int offered,  int percent)  $default,) {final _that = this;
switch (_that) {
case _RoadmapDayFigure():
return $default(_that.done,_that.offered,_that.percent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int done,  int offered,  int percent)?  $default,) {final _that = this;
switch (_that) {
case _RoadmapDayFigure() when $default != null:
return $default(_that.done,_that.offered,_that.percent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoadmapDayFigure implements RoadmapDayFigure {
  const _RoadmapDayFigure({this.done = 0, this.offered = 0, this.percent = 0});
  factory _RoadmapDayFigure.fromJson(Map<String, dynamic> json) => _$RoadmapDayFigureFromJson(json);

@override@JsonKey() final  int done;
@override@JsonKey() final  int offered;
@override@JsonKey() final  int percent;

/// Create a copy of RoadmapDayFigure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoadmapDayFigureCopyWith<_RoadmapDayFigure> get copyWith => __$RoadmapDayFigureCopyWithImpl<_RoadmapDayFigure>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoadmapDayFigureToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoadmapDayFigure&&(identical(other.done, done) || other.done == done)&&(identical(other.offered, offered) || other.offered == offered)&&(identical(other.percent, percent) || other.percent == percent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,done,offered,percent);

@override
String toString() {
  return 'RoadmapDayFigure(done: $done, offered: $offered, percent: $percent)';
}


}

/// @nodoc
abstract mixin class _$RoadmapDayFigureCopyWith<$Res> implements $RoadmapDayFigureCopyWith<$Res> {
  factory _$RoadmapDayFigureCopyWith(_RoadmapDayFigure value, $Res Function(_RoadmapDayFigure) _then) = __$RoadmapDayFigureCopyWithImpl;
@override @useResult
$Res call({
 int done, int offered, int percent
});




}
/// @nodoc
class __$RoadmapDayFigureCopyWithImpl<$Res>
    implements _$RoadmapDayFigureCopyWith<$Res> {
  __$RoadmapDayFigureCopyWithImpl(this._self, this._then);

  final _RoadmapDayFigure _self;
  final $Res Function(_RoadmapDayFigure) _then;

/// Create a copy of RoadmapDayFigure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? done = null,Object? offered = null,Object? percent = null,}) {
  return _then(_RoadmapDayFigure(
done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as int,offered: null == offered ? _self.offered : offered // ignore: cast_nullable_to_non_nullable
as int,percent: null == percent ? _self.percent : percent // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$RoadmapDayRecord {

/// The journey day (1–1000).
 int get day;/// `YYYY-MM-DD` on the calendar the levels count on.
 String get dayKey;/// Null when the day has no figure — never drawn as 0%.
 RoadmapDayFigure? get figure;/// Phrases, in the server's order ("post published", "logged 612 connections").
 List<String> get notes;
/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoadmapDayRecordCopyWith<RoadmapDayRecord> get copyWith => _$RoadmapDayRecordCopyWithImpl<RoadmapDayRecord>(this as RoadmapDayRecord, _$identity);

  /// Serializes this RoadmapDayRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoadmapDayRecord&&(identical(other.day, day) || other.day == day)&&(identical(other.dayKey, dayKey) || other.dayKey == dayKey)&&(identical(other.figure, figure) || other.figure == figure)&&const DeepCollectionEquality().equals(other.notes, notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,day,dayKey,figure,const DeepCollectionEquality().hash(notes));

@override
String toString() {
  return 'RoadmapDayRecord(day: $day, dayKey: $dayKey, figure: $figure, notes: $notes)';
}


}

/// @nodoc
abstract mixin class $RoadmapDayRecordCopyWith<$Res>  {
  factory $RoadmapDayRecordCopyWith(RoadmapDayRecord value, $Res Function(RoadmapDayRecord) _then) = _$RoadmapDayRecordCopyWithImpl;
@useResult
$Res call({
 int day, String dayKey, RoadmapDayFigure? figure, List<String> notes
});


$RoadmapDayFigureCopyWith<$Res>? get figure;

}
/// @nodoc
class _$RoadmapDayRecordCopyWithImpl<$Res>
    implements $RoadmapDayRecordCopyWith<$Res> {
  _$RoadmapDayRecordCopyWithImpl(this._self, this._then);

  final RoadmapDayRecord _self;
  final $Res Function(RoadmapDayRecord) _then;

/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? day = null,Object? dayKey = null,Object? figure = freezed,Object? notes = null,}) {
  return _then(_self.copyWith(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as int,dayKey: null == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String,figure: freezed == figure ? _self.figure : figure // ignore: cast_nullable_to_non_nullable
as RoadmapDayFigure?,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RoadmapDayFigureCopyWith<$Res>? get figure {
    if (_self.figure == null) {
    return null;
  }

  return $RoadmapDayFigureCopyWith<$Res>(_self.figure!, (value) {
    return _then(_self.copyWith(figure: value));
  });
}
}


/// Adds pattern-matching-related methods to [RoadmapDayRecord].
extension RoadmapDayRecordPatterns on RoadmapDayRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoadmapDayRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoadmapDayRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoadmapDayRecord value)  $default,){
final _that = this;
switch (_that) {
case _RoadmapDayRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoadmapDayRecord value)?  $default,){
final _that = this;
switch (_that) {
case _RoadmapDayRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int day,  String dayKey,  RoadmapDayFigure? figure,  List<String> notes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoadmapDayRecord() when $default != null:
return $default(_that.day,_that.dayKey,_that.figure,_that.notes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int day,  String dayKey,  RoadmapDayFigure? figure,  List<String> notes)  $default,) {final _that = this;
switch (_that) {
case _RoadmapDayRecord():
return $default(_that.day,_that.dayKey,_that.figure,_that.notes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int day,  String dayKey,  RoadmapDayFigure? figure,  List<String> notes)?  $default,) {final _that = this;
switch (_that) {
case _RoadmapDayRecord() when $default != null:
return $default(_that.day,_that.dayKey,_that.figure,_that.notes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoadmapDayRecord implements RoadmapDayRecord {
  const _RoadmapDayRecord({required this.day, this.dayKey = '', this.figure, final  List<String> notes = const <String>[]}): _notes = notes;
  factory _RoadmapDayRecord.fromJson(Map<String, dynamic> json) => _$RoadmapDayRecordFromJson(json);

/// The journey day (1–1000).
@override final  int day;
/// `YYYY-MM-DD` on the calendar the levels count on.
@override@JsonKey() final  String dayKey;
/// Null when the day has no figure — never drawn as 0%.
@override final  RoadmapDayFigure? figure;
/// Phrases, in the server's order ("post published", "logged 612 connections").
 final  List<String> _notes;
/// Phrases, in the server's order ("post published", "logged 612 connections").
@override@JsonKey() List<String> get notes {
  if (_notes is EqualUnmodifiableListView) return _notes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_notes);
}


/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoadmapDayRecordCopyWith<_RoadmapDayRecord> get copyWith => __$RoadmapDayRecordCopyWithImpl<_RoadmapDayRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoadmapDayRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoadmapDayRecord&&(identical(other.day, day) || other.day == day)&&(identical(other.dayKey, dayKey) || other.dayKey == dayKey)&&(identical(other.figure, figure) || other.figure == figure)&&const DeepCollectionEquality().equals(other._notes, _notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,day,dayKey,figure,const DeepCollectionEquality().hash(_notes));

@override
String toString() {
  return 'RoadmapDayRecord(day: $day, dayKey: $dayKey, figure: $figure, notes: $notes)';
}


}

/// @nodoc
abstract mixin class _$RoadmapDayRecordCopyWith<$Res> implements $RoadmapDayRecordCopyWith<$Res> {
  factory _$RoadmapDayRecordCopyWith(_RoadmapDayRecord value, $Res Function(_RoadmapDayRecord) _then) = __$RoadmapDayRecordCopyWithImpl;
@override @useResult
$Res call({
 int day, String dayKey, RoadmapDayFigure? figure, List<String> notes
});


@override $RoadmapDayFigureCopyWith<$Res>? get figure;

}
/// @nodoc
class __$RoadmapDayRecordCopyWithImpl<$Res>
    implements _$RoadmapDayRecordCopyWith<$Res> {
  __$RoadmapDayRecordCopyWithImpl(this._self, this._then);

  final _RoadmapDayRecord _self;
  final $Res Function(_RoadmapDayRecord) _then;

/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? day = null,Object? dayKey = null,Object? figure = freezed,Object? notes = null,}) {
  return _then(_RoadmapDayRecord(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as int,dayKey: null == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String,figure: freezed == figure ? _self.figure : figure // ignore: cast_nullable_to_non_nullable
as RoadmapDayFigure?,notes: null == notes ? _self._notes : notes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of RoadmapDayRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RoadmapDayFigureCopyWith<$Res>? get figure {
    if (_self.figure == null) {
    return null;
  }

  return $RoadmapDayFigureCopyWith<$Res>(_self.figure!, (value) {
    return _then(_self.copyWith(figure: value));
  });
}
}


/// @nodoc
mixin _$RoadmapDays {

 int get today; String get todayKey;/// Oldest first, as the server sends them.
 List<RoadmapDayRecord> get days;
/// Create a copy of RoadmapDays
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoadmapDaysCopyWith<RoadmapDays> get copyWith => _$RoadmapDaysCopyWithImpl<RoadmapDays>(this as RoadmapDays, _$identity);

  /// Serializes this RoadmapDays to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoadmapDays&&(identical(other.today, today) || other.today == today)&&(identical(other.todayKey, todayKey) || other.todayKey == todayKey)&&const DeepCollectionEquality().equals(other.days, days));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,today,todayKey,const DeepCollectionEquality().hash(days));

@override
String toString() {
  return 'RoadmapDays(today: $today, todayKey: $todayKey, days: $days)';
}


}

/// @nodoc
abstract mixin class $RoadmapDaysCopyWith<$Res>  {
  factory $RoadmapDaysCopyWith(RoadmapDays value, $Res Function(RoadmapDays) _then) = _$RoadmapDaysCopyWithImpl;
@useResult
$Res call({
 int today, String todayKey, List<RoadmapDayRecord> days
});




}
/// @nodoc
class _$RoadmapDaysCopyWithImpl<$Res>
    implements $RoadmapDaysCopyWith<$Res> {
  _$RoadmapDaysCopyWithImpl(this._self, this._then);

  final RoadmapDays _self;
  final $Res Function(RoadmapDays) _then;

/// Create a copy of RoadmapDays
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? today = null,Object? todayKey = null,Object? days = null,}) {
  return _then(_self.copyWith(
today: null == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as int,todayKey: null == todayKey ? _self.todayKey : todayKey // ignore: cast_nullable_to_non_nullable
as String,days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as List<RoadmapDayRecord>,
  ));
}

}


/// Adds pattern-matching-related methods to [RoadmapDays].
extension RoadmapDaysPatterns on RoadmapDays {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoadmapDays value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoadmapDays() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoadmapDays value)  $default,){
final _that = this;
switch (_that) {
case _RoadmapDays():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoadmapDays value)?  $default,){
final _that = this;
switch (_that) {
case _RoadmapDays() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int today,  String todayKey,  List<RoadmapDayRecord> days)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoadmapDays() when $default != null:
return $default(_that.today,_that.todayKey,_that.days);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int today,  String todayKey,  List<RoadmapDayRecord> days)  $default,) {final _that = this;
switch (_that) {
case _RoadmapDays():
return $default(_that.today,_that.todayKey,_that.days);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int today,  String todayKey,  List<RoadmapDayRecord> days)?  $default,) {final _that = this;
switch (_that) {
case _RoadmapDays() when $default != null:
return $default(_that.today,_that.todayKey,_that.days);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoadmapDays implements RoadmapDays {
  const _RoadmapDays({required this.today, this.todayKey = '', final  List<RoadmapDayRecord> days = const <RoadmapDayRecord>[]}): _days = days;
  factory _RoadmapDays.fromJson(Map<String, dynamic> json) => _$RoadmapDaysFromJson(json);

@override final  int today;
@override@JsonKey() final  String todayKey;
/// Oldest first, as the server sends them.
 final  List<RoadmapDayRecord> _days;
/// Oldest first, as the server sends them.
@override@JsonKey() List<RoadmapDayRecord> get days {
  if (_days is EqualUnmodifiableListView) return _days;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_days);
}


/// Create a copy of RoadmapDays
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoadmapDaysCopyWith<_RoadmapDays> get copyWith => __$RoadmapDaysCopyWithImpl<_RoadmapDays>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoadmapDaysToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoadmapDays&&(identical(other.today, today) || other.today == today)&&(identical(other.todayKey, todayKey) || other.todayKey == todayKey)&&const DeepCollectionEquality().equals(other._days, _days));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,today,todayKey,const DeepCollectionEquality().hash(_days));

@override
String toString() {
  return 'RoadmapDays(today: $today, todayKey: $todayKey, days: $days)';
}


}

/// @nodoc
abstract mixin class _$RoadmapDaysCopyWith<$Res> implements $RoadmapDaysCopyWith<$Res> {
  factory _$RoadmapDaysCopyWith(_RoadmapDays value, $Res Function(_RoadmapDays) _then) = __$RoadmapDaysCopyWithImpl;
@override @useResult
$Res call({
 int today, String todayKey, List<RoadmapDayRecord> days
});




}
/// @nodoc
class __$RoadmapDaysCopyWithImpl<$Res>
    implements _$RoadmapDaysCopyWith<$Res> {
  __$RoadmapDaysCopyWithImpl(this._self, this._then);

  final _RoadmapDays _self;
  final $Res Function(_RoadmapDays) _then;

/// Create a copy of RoadmapDays
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? today = null,Object? todayKey = null,Object? days = null,}) {
  return _then(_RoadmapDays(
today: null == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as int,todayKey: null == todayKey ? _self.todayKey : todayKey // ignore: cast_nullable_to_non_nullable
as String,days: null == days ? _self._days : days // ignore: cast_nullable_to_non_nullable
as List<RoadmapDayRecord>,
  ));
}


}

// dart format on
