// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'practice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PracticeUpgrade {

 String get said; String get better; String get why;/// grammar | phrasing | vocabulary | tone | clarity.
 String get kind;
/// Create a copy of PracticeUpgrade
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PracticeUpgradeCopyWith<PracticeUpgrade> get copyWith => _$PracticeUpgradeCopyWithImpl<PracticeUpgrade>(this as PracticeUpgrade, _$identity);

  /// Serializes this PracticeUpgrade to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PracticeUpgrade&&(identical(other.said, said) || other.said == said)&&(identical(other.better, better) || other.better == better)&&(identical(other.why, why) || other.why == why)&&(identical(other.kind, kind) || other.kind == kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,said,better,why,kind);

@override
String toString() {
  return 'PracticeUpgrade(said: $said, better: $better, why: $why, kind: $kind)';
}


}

/// @nodoc
abstract mixin class $PracticeUpgradeCopyWith<$Res>  {
  factory $PracticeUpgradeCopyWith(PracticeUpgrade value, $Res Function(PracticeUpgrade) _then) = _$PracticeUpgradeCopyWithImpl;
@useResult
$Res call({
 String said, String better, String why, String kind
});




}
/// @nodoc
class _$PracticeUpgradeCopyWithImpl<$Res>
    implements $PracticeUpgradeCopyWith<$Res> {
  _$PracticeUpgradeCopyWithImpl(this._self, this._then);

  final PracticeUpgrade _self;
  final $Res Function(PracticeUpgrade) _then;

/// Create a copy of PracticeUpgrade
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? said = null,Object? better = null,Object? why = null,Object? kind = null,}) {
  return _then(_self.copyWith(
said: null == said ? _self.said : said // ignore: cast_nullable_to_non_nullable
as String,better: null == better ? _self.better : better // ignore: cast_nullable_to_non_nullable
as String,why: null == why ? _self.why : why // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PracticeUpgrade].
extension PracticeUpgradePatterns on PracticeUpgrade {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PracticeUpgrade value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PracticeUpgrade() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PracticeUpgrade value)  $default,){
final _that = this;
switch (_that) {
case _PracticeUpgrade():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PracticeUpgrade value)?  $default,){
final _that = this;
switch (_that) {
case _PracticeUpgrade() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String said,  String better,  String why,  String kind)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PracticeUpgrade() when $default != null:
return $default(_that.said,_that.better,_that.why,_that.kind);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String said,  String better,  String why,  String kind)  $default,) {final _that = this;
switch (_that) {
case _PracticeUpgrade():
return $default(_that.said,_that.better,_that.why,_that.kind);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String said,  String better,  String why,  String kind)?  $default,) {final _that = this;
switch (_that) {
case _PracticeUpgrade() when $default != null:
return $default(_that.said,_that.better,_that.why,_that.kind);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PracticeUpgrade implements PracticeUpgrade {
  const _PracticeUpgrade({required this.said, required this.better, this.why = '', this.kind = 'phrasing'});
  factory _PracticeUpgrade.fromJson(Map<String, dynamic> json) => _$PracticeUpgradeFromJson(json);

@override final  String said;
@override final  String better;
@override@JsonKey() final  String why;
/// grammar | phrasing | vocabulary | tone | clarity.
@override@JsonKey() final  String kind;

/// Create a copy of PracticeUpgrade
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PracticeUpgradeCopyWith<_PracticeUpgrade> get copyWith => __$PracticeUpgradeCopyWithImpl<_PracticeUpgrade>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PracticeUpgradeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PracticeUpgrade&&(identical(other.said, said) || other.said == said)&&(identical(other.better, better) || other.better == better)&&(identical(other.why, why) || other.why == why)&&(identical(other.kind, kind) || other.kind == kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,said,better,why,kind);

@override
String toString() {
  return 'PracticeUpgrade(said: $said, better: $better, why: $why, kind: $kind)';
}


}

/// @nodoc
abstract mixin class _$PracticeUpgradeCopyWith<$Res> implements $PracticeUpgradeCopyWith<$Res> {
  factory _$PracticeUpgradeCopyWith(_PracticeUpgrade value, $Res Function(_PracticeUpgrade) _then) = __$PracticeUpgradeCopyWithImpl;
@override @useResult
$Res call({
 String said, String better, String why, String kind
});




}
/// @nodoc
class __$PracticeUpgradeCopyWithImpl<$Res>
    implements _$PracticeUpgradeCopyWith<$Res> {
  __$PracticeUpgradeCopyWithImpl(this._self, this._then);

  final _PracticeUpgrade _self;
  final $Res Function(_PracticeUpgrade) _then;

/// Create a copy of PracticeUpgrade
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? said = null,Object? better = null,Object? why = null,Object? kind = null,}) {
  return _then(_PracticeUpgrade(
said: null == said ? _self.said : said // ignore: cast_nullable_to_non_nullable
as String,better: null == better ? _self.better : better // ignore: cast_nullable_to_non_nullable
as String,why: null == why ? _self.why : why // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PracticeSession {

 String get id; String get scenario; String get status; String get startedAt; int? get durationSeconds; List<PracticeUpgrade> get upgrades;
/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PracticeSessionCopyWith<PracticeSession> get copyWith => _$PracticeSessionCopyWithImpl<PracticeSession>(this as PracticeSession, _$identity);

  /// Serializes this PracticeSession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PracticeSession&&(identical(other.id, id) || other.id == id)&&(identical(other.scenario, scenario) || other.scenario == scenario)&&(identical(other.status, status) || other.status == status)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds)&&const DeepCollectionEquality().equals(other.upgrades, upgrades));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,scenario,status,startedAt,durationSeconds,const DeepCollectionEquality().hash(upgrades));

@override
String toString() {
  return 'PracticeSession(id: $id, scenario: $scenario, status: $status, startedAt: $startedAt, durationSeconds: $durationSeconds, upgrades: $upgrades)';
}


}

/// @nodoc
abstract mixin class $PracticeSessionCopyWith<$Res>  {
  factory $PracticeSessionCopyWith(PracticeSession value, $Res Function(PracticeSession) _then) = _$PracticeSessionCopyWithImpl;
@useResult
$Res call({
 String id, String scenario, String status, String startedAt, int? durationSeconds, List<PracticeUpgrade> upgrades
});




}
/// @nodoc
class _$PracticeSessionCopyWithImpl<$Res>
    implements $PracticeSessionCopyWith<$Res> {
  _$PracticeSessionCopyWithImpl(this._self, this._then);

  final PracticeSession _self;
  final $Res Function(PracticeSession) _then;

/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? scenario = null,Object? status = null,Object? startedAt = null,Object? durationSeconds = freezed,Object? upgrades = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,scenario: null == scenario ? _self.scenario : scenario // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String,durationSeconds: freezed == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int?,upgrades: null == upgrades ? _self.upgrades : upgrades // ignore: cast_nullable_to_non_nullable
as List<PracticeUpgrade>,
  ));
}

}


/// Adds pattern-matching-related methods to [PracticeSession].
extension PracticeSessionPatterns on PracticeSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PracticeSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PracticeSession value)  $default,){
final _that = this;
switch (_that) {
case _PracticeSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PracticeSession value)?  $default,){
final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String scenario,  String status,  String startedAt,  int? durationSeconds,  List<PracticeUpgrade> upgrades)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that.id,_that.scenario,_that.status,_that.startedAt,_that.durationSeconds,_that.upgrades);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String scenario,  String status,  String startedAt,  int? durationSeconds,  List<PracticeUpgrade> upgrades)  $default,) {final _that = this;
switch (_that) {
case _PracticeSession():
return $default(_that.id,_that.scenario,_that.status,_that.startedAt,_that.durationSeconds,_that.upgrades);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String scenario,  String status,  String startedAt,  int? durationSeconds,  List<PracticeUpgrade> upgrades)?  $default,) {final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that.id,_that.scenario,_that.status,_that.startedAt,_that.durationSeconds,_that.upgrades);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PracticeSession implements PracticeSession {
  const _PracticeSession({required this.id, required this.scenario, required this.status, required this.startedAt, this.durationSeconds, final  List<PracticeUpgrade> upgrades = const <PracticeUpgrade>[]}): _upgrades = upgrades;
  factory _PracticeSession.fromJson(Map<String, dynamic> json) => _$PracticeSessionFromJson(json);

@override final  String id;
@override final  String scenario;
@override final  String status;
@override final  String startedAt;
@override final  int? durationSeconds;
 final  List<PracticeUpgrade> _upgrades;
@override@JsonKey() List<PracticeUpgrade> get upgrades {
  if (_upgrades is EqualUnmodifiableListView) return _upgrades;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_upgrades);
}


/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PracticeSessionCopyWith<_PracticeSession> get copyWith => __$PracticeSessionCopyWithImpl<_PracticeSession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PracticeSessionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PracticeSession&&(identical(other.id, id) || other.id == id)&&(identical(other.scenario, scenario) || other.scenario == scenario)&&(identical(other.status, status) || other.status == status)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds)&&const DeepCollectionEquality().equals(other._upgrades, _upgrades));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,scenario,status,startedAt,durationSeconds,const DeepCollectionEquality().hash(_upgrades));

@override
String toString() {
  return 'PracticeSession(id: $id, scenario: $scenario, status: $status, startedAt: $startedAt, durationSeconds: $durationSeconds, upgrades: $upgrades)';
}


}

/// @nodoc
abstract mixin class _$PracticeSessionCopyWith<$Res> implements $PracticeSessionCopyWith<$Res> {
  factory _$PracticeSessionCopyWith(_PracticeSession value, $Res Function(_PracticeSession) _then) = __$PracticeSessionCopyWithImpl;
@override @useResult
$Res call({
 String id, String scenario, String status, String startedAt, int? durationSeconds, List<PracticeUpgrade> upgrades
});




}
/// @nodoc
class __$PracticeSessionCopyWithImpl<$Res>
    implements _$PracticeSessionCopyWith<$Res> {
  __$PracticeSessionCopyWithImpl(this._self, this._then);

  final _PracticeSession _self;
  final $Res Function(_PracticeSession) _then;

/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? scenario = null,Object? status = null,Object? startedAt = null,Object? durationSeconds = freezed,Object? upgrades = null,}) {
  return _then(_PracticeSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,scenario: null == scenario ? _self.scenario : scenario // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as String,durationSeconds: freezed == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int?,upgrades: null == upgrades ? _self._upgrades : upgrades // ignore: cast_nullable_to_non_nullable
as List<PracticeUpgrade>,
  ));
}


}


/// @nodoc
mixin _$PracticeOverview {

/// The server has an OpenAI key. False → "not switched on yet".
 bool get configured;/// The `voice_practice` consent is current.
 bool get consented;/// The plan covers a call. Read as `== false` only (a server that predates
/// the field must not lock everyone out) — hence the default true.
 bool get entitled; String? get upgradeUrl; int get sessionMaxSeconds; int get dailyLimit; int get usedToday;/// When a call frees up, if the user is at the limit (ISO-8601).
 String? get nextSlotAt; List<PracticeSession> get recent;
/// Create a copy of PracticeOverview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PracticeOverviewCopyWith<PracticeOverview> get copyWith => _$PracticeOverviewCopyWithImpl<PracticeOverview>(this as PracticeOverview, _$identity);

  /// Serializes this PracticeOverview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PracticeOverview&&(identical(other.configured, configured) || other.configured == configured)&&(identical(other.consented, consented) || other.consented == consented)&&(identical(other.entitled, entitled) || other.entitled == entitled)&&(identical(other.upgradeUrl, upgradeUrl) || other.upgradeUrl == upgradeUrl)&&(identical(other.sessionMaxSeconds, sessionMaxSeconds) || other.sessionMaxSeconds == sessionMaxSeconds)&&(identical(other.dailyLimit, dailyLimit) || other.dailyLimit == dailyLimit)&&(identical(other.usedToday, usedToday) || other.usedToday == usedToday)&&(identical(other.nextSlotAt, nextSlotAt) || other.nextSlotAt == nextSlotAt)&&const DeepCollectionEquality().equals(other.recent, recent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,configured,consented,entitled,upgradeUrl,sessionMaxSeconds,dailyLimit,usedToday,nextSlotAt,const DeepCollectionEquality().hash(recent));

@override
String toString() {
  return 'PracticeOverview(configured: $configured, consented: $consented, entitled: $entitled, upgradeUrl: $upgradeUrl, sessionMaxSeconds: $sessionMaxSeconds, dailyLimit: $dailyLimit, usedToday: $usedToday, nextSlotAt: $nextSlotAt, recent: $recent)';
}


}

/// @nodoc
abstract mixin class $PracticeOverviewCopyWith<$Res>  {
  factory $PracticeOverviewCopyWith(PracticeOverview value, $Res Function(PracticeOverview) _then) = _$PracticeOverviewCopyWithImpl;
@useResult
$Res call({
 bool configured, bool consented, bool entitled, String? upgradeUrl, int sessionMaxSeconds, int dailyLimit, int usedToday, String? nextSlotAt, List<PracticeSession> recent
});




}
/// @nodoc
class _$PracticeOverviewCopyWithImpl<$Res>
    implements $PracticeOverviewCopyWith<$Res> {
  _$PracticeOverviewCopyWithImpl(this._self, this._then);

  final PracticeOverview _self;
  final $Res Function(PracticeOverview) _then;

/// Create a copy of PracticeOverview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? configured = null,Object? consented = null,Object? entitled = null,Object? upgradeUrl = freezed,Object? sessionMaxSeconds = null,Object? dailyLimit = null,Object? usedToday = null,Object? nextSlotAt = freezed,Object? recent = null,}) {
  return _then(_self.copyWith(
configured: null == configured ? _self.configured : configured // ignore: cast_nullable_to_non_nullable
as bool,consented: null == consented ? _self.consented : consented // ignore: cast_nullable_to_non_nullable
as bool,entitled: null == entitled ? _self.entitled : entitled // ignore: cast_nullable_to_non_nullable
as bool,upgradeUrl: freezed == upgradeUrl ? _self.upgradeUrl : upgradeUrl // ignore: cast_nullable_to_non_nullable
as String?,sessionMaxSeconds: null == sessionMaxSeconds ? _self.sessionMaxSeconds : sessionMaxSeconds // ignore: cast_nullable_to_non_nullable
as int,dailyLimit: null == dailyLimit ? _self.dailyLimit : dailyLimit // ignore: cast_nullable_to_non_nullable
as int,usedToday: null == usedToday ? _self.usedToday : usedToday // ignore: cast_nullable_to_non_nullable
as int,nextSlotAt: freezed == nextSlotAt ? _self.nextSlotAt : nextSlotAt // ignore: cast_nullable_to_non_nullable
as String?,recent: null == recent ? _self.recent : recent // ignore: cast_nullable_to_non_nullable
as List<PracticeSession>,
  ));
}

}


/// Adds pattern-matching-related methods to [PracticeOverview].
extension PracticeOverviewPatterns on PracticeOverview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PracticeOverview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PracticeOverview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PracticeOverview value)  $default,){
final _that = this;
switch (_that) {
case _PracticeOverview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PracticeOverview value)?  $default,){
final _that = this;
switch (_that) {
case _PracticeOverview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool configured,  bool consented,  bool entitled,  String? upgradeUrl,  int sessionMaxSeconds,  int dailyLimit,  int usedToday,  String? nextSlotAt,  List<PracticeSession> recent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PracticeOverview() when $default != null:
return $default(_that.configured,_that.consented,_that.entitled,_that.upgradeUrl,_that.sessionMaxSeconds,_that.dailyLimit,_that.usedToday,_that.nextSlotAt,_that.recent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool configured,  bool consented,  bool entitled,  String? upgradeUrl,  int sessionMaxSeconds,  int dailyLimit,  int usedToday,  String? nextSlotAt,  List<PracticeSession> recent)  $default,) {final _that = this;
switch (_that) {
case _PracticeOverview():
return $default(_that.configured,_that.consented,_that.entitled,_that.upgradeUrl,_that.sessionMaxSeconds,_that.dailyLimit,_that.usedToday,_that.nextSlotAt,_that.recent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool configured,  bool consented,  bool entitled,  String? upgradeUrl,  int sessionMaxSeconds,  int dailyLimit,  int usedToday,  String? nextSlotAt,  List<PracticeSession> recent)?  $default,) {final _that = this;
switch (_that) {
case _PracticeOverview() when $default != null:
return $default(_that.configured,_that.consented,_that.entitled,_that.upgradeUrl,_that.sessionMaxSeconds,_that.dailyLimit,_that.usedToday,_that.nextSlotAt,_that.recent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PracticeOverview extends PracticeOverview {
  const _PracticeOverview({this.configured = false, this.consented = false, this.entitled = true, this.upgradeUrl, this.sessionMaxSeconds = 300, this.dailyLimit = 3, this.usedToday = 0, this.nextSlotAt, final  List<PracticeSession> recent = const <PracticeSession>[]}): _recent = recent,super._();
  factory _PracticeOverview.fromJson(Map<String, dynamic> json) => _$PracticeOverviewFromJson(json);

/// The server has an OpenAI key. False → "not switched on yet".
@override@JsonKey() final  bool configured;
/// The `voice_practice` consent is current.
@override@JsonKey() final  bool consented;
/// The plan covers a call. Read as `== false` only (a server that predates
/// the field must not lock everyone out) — hence the default true.
@override@JsonKey() final  bool entitled;
@override final  String? upgradeUrl;
@override@JsonKey() final  int sessionMaxSeconds;
@override@JsonKey() final  int dailyLimit;
@override@JsonKey() final  int usedToday;
/// When a call frees up, if the user is at the limit (ISO-8601).
@override final  String? nextSlotAt;
 final  List<PracticeSession> _recent;
@override@JsonKey() List<PracticeSession> get recent {
  if (_recent is EqualUnmodifiableListView) return _recent;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recent);
}


/// Create a copy of PracticeOverview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PracticeOverviewCopyWith<_PracticeOverview> get copyWith => __$PracticeOverviewCopyWithImpl<_PracticeOverview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PracticeOverviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PracticeOverview&&(identical(other.configured, configured) || other.configured == configured)&&(identical(other.consented, consented) || other.consented == consented)&&(identical(other.entitled, entitled) || other.entitled == entitled)&&(identical(other.upgradeUrl, upgradeUrl) || other.upgradeUrl == upgradeUrl)&&(identical(other.sessionMaxSeconds, sessionMaxSeconds) || other.sessionMaxSeconds == sessionMaxSeconds)&&(identical(other.dailyLimit, dailyLimit) || other.dailyLimit == dailyLimit)&&(identical(other.usedToday, usedToday) || other.usedToday == usedToday)&&(identical(other.nextSlotAt, nextSlotAt) || other.nextSlotAt == nextSlotAt)&&const DeepCollectionEquality().equals(other._recent, _recent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,configured,consented,entitled,upgradeUrl,sessionMaxSeconds,dailyLimit,usedToday,nextSlotAt,const DeepCollectionEquality().hash(_recent));

@override
String toString() {
  return 'PracticeOverview(configured: $configured, consented: $consented, entitled: $entitled, upgradeUrl: $upgradeUrl, sessionMaxSeconds: $sessionMaxSeconds, dailyLimit: $dailyLimit, usedToday: $usedToday, nextSlotAt: $nextSlotAt, recent: $recent)';
}


}

/// @nodoc
abstract mixin class _$PracticeOverviewCopyWith<$Res> implements $PracticeOverviewCopyWith<$Res> {
  factory _$PracticeOverviewCopyWith(_PracticeOverview value, $Res Function(_PracticeOverview) _then) = __$PracticeOverviewCopyWithImpl;
@override @useResult
$Res call({
 bool configured, bool consented, bool entitled, String? upgradeUrl, int sessionMaxSeconds, int dailyLimit, int usedToday, String? nextSlotAt, List<PracticeSession> recent
});




}
/// @nodoc
class __$PracticeOverviewCopyWithImpl<$Res>
    implements _$PracticeOverviewCopyWith<$Res> {
  __$PracticeOverviewCopyWithImpl(this._self, this._then);

  final _PracticeOverview _self;
  final $Res Function(_PracticeOverview) _then;

/// Create a copy of PracticeOverview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? configured = null,Object? consented = null,Object? entitled = null,Object? upgradeUrl = freezed,Object? sessionMaxSeconds = null,Object? dailyLimit = null,Object? usedToday = null,Object? nextSlotAt = freezed,Object? recent = null,}) {
  return _then(_PracticeOverview(
configured: null == configured ? _self.configured : configured // ignore: cast_nullable_to_non_nullable
as bool,consented: null == consented ? _self.consented : consented // ignore: cast_nullable_to_non_nullable
as bool,entitled: null == entitled ? _self.entitled : entitled // ignore: cast_nullable_to_non_nullable
as bool,upgradeUrl: freezed == upgradeUrl ? _self.upgradeUrl : upgradeUrl // ignore: cast_nullable_to_non_nullable
as String?,sessionMaxSeconds: null == sessionMaxSeconds ? _self.sessionMaxSeconds : sessionMaxSeconds // ignore: cast_nullable_to_non_nullable
as int,dailyLimit: null == dailyLimit ? _self.dailyLimit : dailyLimit // ignore: cast_nullable_to_non_nullable
as int,usedToday: null == usedToday ? _self.usedToday : usedToday // ignore: cast_nullable_to_non_nullable
as int,nextSlotAt: freezed == nextSlotAt ? _self.nextSlotAt : nextSlotAt // ignore: cast_nullable_to_non_nullable
as String?,recent: null == recent ? _self._recent : recent // ignore: cast_nullable_to_non_nullable
as List<PracticeSession>,
  ));
}


}


/// @nodoc
mixin _$StartedCall {

 String get sessionId;/// OpenAI's SDP answer.
 String get sdp; String get endsAt; int get maxSeconds;
/// Create a copy of StartedCall
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartedCallCopyWith<StartedCall> get copyWith => _$StartedCallCopyWithImpl<StartedCall>(this as StartedCall, _$identity);

  /// Serializes this StartedCall to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartedCall&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sdp, sdp) || other.sdp == sdp)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.maxSeconds, maxSeconds) || other.maxSeconds == maxSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionId,sdp,endsAt,maxSeconds);

@override
String toString() {
  return 'StartedCall(sessionId: $sessionId, sdp: $sdp, endsAt: $endsAt, maxSeconds: $maxSeconds)';
}


}

/// @nodoc
abstract mixin class $StartedCallCopyWith<$Res>  {
  factory $StartedCallCopyWith(StartedCall value, $Res Function(StartedCall) _then) = _$StartedCallCopyWithImpl;
@useResult
$Res call({
 String sessionId, String sdp, String endsAt, int maxSeconds
});




}
/// @nodoc
class _$StartedCallCopyWithImpl<$Res>
    implements $StartedCallCopyWith<$Res> {
  _$StartedCallCopyWithImpl(this._self, this._then);

  final StartedCall _self;
  final $Res Function(StartedCall) _then;

/// Create a copy of StartedCall
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? sdp = null,Object? endsAt = null,Object? maxSeconds = null,}) {
  return _then(_self.copyWith(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sdp: null == sdp ? _self.sdp : sdp // ignore: cast_nullable_to_non_nullable
as String,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as String,maxSeconds: null == maxSeconds ? _self.maxSeconds : maxSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [StartedCall].
extension StartedCallPatterns on StartedCall {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartedCall value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartedCall() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartedCall value)  $default,){
final _that = this;
switch (_that) {
case _StartedCall():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartedCall value)?  $default,){
final _that = this;
switch (_that) {
case _StartedCall() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionId,  String sdp,  String endsAt,  int maxSeconds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartedCall() when $default != null:
return $default(_that.sessionId,_that.sdp,_that.endsAt,_that.maxSeconds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionId,  String sdp,  String endsAt,  int maxSeconds)  $default,) {final _that = this;
switch (_that) {
case _StartedCall():
return $default(_that.sessionId,_that.sdp,_that.endsAt,_that.maxSeconds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionId,  String sdp,  String endsAt,  int maxSeconds)?  $default,) {final _that = this;
switch (_that) {
case _StartedCall() when $default != null:
return $default(_that.sessionId,_that.sdp,_that.endsAt,_that.maxSeconds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StartedCall implements StartedCall {
  const _StartedCall({required this.sessionId, required this.sdp, required this.endsAt, this.maxSeconds = 300});
  factory _StartedCall.fromJson(Map<String, dynamic> json) => _$StartedCallFromJson(json);

@override final  String sessionId;
/// OpenAI's SDP answer.
@override final  String sdp;
@override final  String endsAt;
@override@JsonKey() final  int maxSeconds;

/// Create a copy of StartedCall
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartedCallCopyWith<_StartedCall> get copyWith => __$StartedCallCopyWithImpl<_StartedCall>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StartedCallToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartedCall&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sdp, sdp) || other.sdp == sdp)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.maxSeconds, maxSeconds) || other.maxSeconds == maxSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionId,sdp,endsAt,maxSeconds);

@override
String toString() {
  return 'StartedCall(sessionId: $sessionId, sdp: $sdp, endsAt: $endsAt, maxSeconds: $maxSeconds)';
}


}

/// @nodoc
abstract mixin class _$StartedCallCopyWith<$Res> implements $StartedCallCopyWith<$Res> {
  factory _$StartedCallCopyWith(_StartedCall value, $Res Function(_StartedCall) _then) = __$StartedCallCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String sdp, String endsAt, int maxSeconds
});




}
/// @nodoc
class __$StartedCallCopyWithImpl<$Res>
    implements _$StartedCallCopyWith<$Res> {
  __$StartedCallCopyWithImpl(this._self, this._then);

  final _StartedCall _self;
  final $Res Function(_StartedCall) _then;

/// Create a copy of StartedCall
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? sdp = null,Object? endsAt = null,Object? maxSeconds = null,}) {
  return _then(_StartedCall(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sdp: null == sdp ? _self.sdp : sdp // ignore: cast_nullable_to_non_nullable
as String,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as String,maxSeconds: null == maxSeconds ? _self.maxSeconds : maxSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
