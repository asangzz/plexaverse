// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'habit_levels.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HabitLevelView {

/// `stories`, `steal` or `numbers_import`.
 String get kind;@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus get status;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) HabitReason? get reason; String? get dayKey; int get points;/// Null until settled; 0 when settled while scoring was paused.
 int? get pointsApplied; NodeProgress get progress;
/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HabitLevelViewCopyWith<HabitLevelView> get copyWith => _$HabitLevelViewCopyWithImpl<HabitLevelView>(this as HabitLevelView, _$identity);

  /// Serializes this HabitLevelView to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HabitLevelView&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.dayKey, dayKey) || other.dayKey == dayKey)&&(identical(other.points, points) || other.points == points)&&(identical(other.pointsApplied, pointsApplied) || other.pointsApplied == pointsApplied)&&(identical(other.progress, progress) || other.progress == progress));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,status,reason,dayKey,points,pointsApplied,progress);

@override
String toString() {
  return 'HabitLevelView(kind: $kind, status: $status, reason: $reason, dayKey: $dayKey, points: $points, pointsApplied: $pointsApplied, progress: $progress)';
}


}

/// @nodoc
abstract mixin class $HabitLevelViewCopyWith<$Res>  {
  factory $HabitLevelViewCopyWith(HabitLevelView value, $Res Function(HabitLevelView) _then) = _$HabitLevelViewCopyWithImpl;
@useResult
$Res call({
 String kind,@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus status,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) HabitReason? reason, String? dayKey, int points, int? pointsApplied, NodeProgress progress
});


$NodeProgressCopyWith<$Res> get progress;

}
/// @nodoc
class _$HabitLevelViewCopyWithImpl<$Res>
    implements $HabitLevelViewCopyWith<$Res> {
  _$HabitLevelViewCopyWithImpl(this._self, this._then);

  final HabitLevelView _self;
  final $Res Function(HabitLevelView) _then;

/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? status = null,Object? reason = freezed,Object? dayKey = freezed,Object? points = null,Object? pointsApplied = freezed,Object? progress = null,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HabitStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as HabitReason?,dayKey: freezed == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,pointsApplied: freezed == pointsApplied ? _self.pointsApplied : pointsApplied // ignore: cast_nullable_to_non_nullable
as int?,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as NodeProgress,
  ));
}
/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NodeProgressCopyWith<$Res> get progress {
  
  return $NodeProgressCopyWith<$Res>(_self.progress, (value) {
    return _then(_self.copyWith(progress: value));
  });
}
}


/// Adds pattern-matching-related methods to [HabitLevelView].
extension HabitLevelViewPatterns on HabitLevelView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HabitLevelView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HabitLevelView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HabitLevelView value)  $default,){
final _that = this;
switch (_that) {
case _HabitLevelView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HabitLevelView value)?  $default,){
final _that = this;
switch (_that) {
case _HabitLevelView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String kind, @JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  HabitReason? reason,  String? dayKey,  int points,  int? pointsApplied,  NodeProgress progress)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HabitLevelView() when $default != null:
return $default(_that.kind,_that.status,_that.reason,_that.dayKey,_that.points,_that.pointsApplied,_that.progress);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String kind, @JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  HabitReason? reason,  String? dayKey,  int points,  int? pointsApplied,  NodeProgress progress)  $default,) {final _that = this;
switch (_that) {
case _HabitLevelView():
return $default(_that.kind,_that.status,_that.reason,_that.dayKey,_that.points,_that.pointsApplied,_that.progress);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String kind, @JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  HabitReason? reason,  String? dayKey,  int points,  int? pointsApplied,  NodeProgress progress)?  $default,) {final _that = this;
switch (_that) {
case _HabitLevelView() when $default != null:
return $default(_that.kind,_that.status,_that.reason,_that.dayKey,_that.points,_that.pointsApplied,_that.progress);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HabitLevelView extends HabitLevelView {
  const _HabitLevelView({this.kind = '', @JsonKey(unknownEnumValue: HabitStatus.unavailable) this.status = HabitStatus.unavailable, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.reason, this.dayKey, this.points = 0, this.pointsApplied, this.progress = const NodeProgress()}): super._();
  factory _HabitLevelView.fromJson(Map<String, dynamic> json) => _$HabitLevelViewFromJson(json);

/// `stories`, `steal` or `numbers_import`.
@override@JsonKey() final  String kind;
@override@JsonKey(unknownEnumValue: HabitStatus.unavailable) final  HabitStatus status;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  HabitReason? reason;
@override final  String? dayKey;
@override@JsonKey() final  int points;
/// Null until settled; 0 when settled while scoring was paused.
@override final  int? pointsApplied;
@override@JsonKey() final  NodeProgress progress;

/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HabitLevelViewCopyWith<_HabitLevelView> get copyWith => __$HabitLevelViewCopyWithImpl<_HabitLevelView>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HabitLevelViewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HabitLevelView&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.dayKey, dayKey) || other.dayKey == dayKey)&&(identical(other.points, points) || other.points == points)&&(identical(other.pointsApplied, pointsApplied) || other.pointsApplied == pointsApplied)&&(identical(other.progress, progress) || other.progress == progress));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,status,reason,dayKey,points,pointsApplied,progress);

@override
String toString() {
  return 'HabitLevelView(kind: $kind, status: $status, reason: $reason, dayKey: $dayKey, points: $points, pointsApplied: $pointsApplied, progress: $progress)';
}


}

/// @nodoc
abstract mixin class _$HabitLevelViewCopyWith<$Res> implements $HabitLevelViewCopyWith<$Res> {
  factory _$HabitLevelViewCopyWith(_HabitLevelView value, $Res Function(_HabitLevelView) _then) = __$HabitLevelViewCopyWithImpl;
@override @useResult
$Res call({
 String kind,@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus status,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) HabitReason? reason, String? dayKey, int points, int? pointsApplied, NodeProgress progress
});


@override $NodeProgressCopyWith<$Res> get progress;

}
/// @nodoc
class __$HabitLevelViewCopyWithImpl<$Res>
    implements _$HabitLevelViewCopyWith<$Res> {
  __$HabitLevelViewCopyWithImpl(this._self, this._then);

  final _HabitLevelView _self;
  final $Res Function(_HabitLevelView) _then;

/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? status = null,Object? reason = freezed,Object? dayKey = freezed,Object? points = null,Object? pointsApplied = freezed,Object? progress = null,}) {
  return _then(_HabitLevelView(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HabitStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as HabitReason?,dayKey: freezed == dayKey ? _self.dayKey : dayKey // ignore: cast_nullable_to_non_nullable
as String?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,pointsApplied: freezed == pointsApplied ? _self.pointsApplied : pointsApplied // ignore: cast_nullable_to_non_nullable
as int?,progress: null == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as NodeProgress,
  ));
}

/// Create a copy of HabitLevelView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NodeProgressCopyWith<$Res> get progress {
  
  return $NodeProgressCopyWith<$Res>(_self.progress, (value) {
    return _then(_self.copyWith(progress: value));
  });
}
}


/// @nodoc
mixin _$HabitSettleResult {

 HabitLevelView get view; int get pointsApplied;
/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HabitSettleResultCopyWith<HabitSettleResult> get copyWith => _$HabitSettleResultCopyWithImpl<HabitSettleResult>(this as HabitSettleResult, _$identity);

  /// Serializes this HabitSettleResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HabitSettleResult&&(identical(other.view, view) || other.view == view)&&(identical(other.pointsApplied, pointsApplied) || other.pointsApplied == pointsApplied));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,view,pointsApplied);

@override
String toString() {
  return 'HabitSettleResult(view: $view, pointsApplied: $pointsApplied)';
}


}

/// @nodoc
abstract mixin class $HabitSettleResultCopyWith<$Res>  {
  factory $HabitSettleResultCopyWith(HabitSettleResult value, $Res Function(HabitSettleResult) _then) = _$HabitSettleResultCopyWithImpl;
@useResult
$Res call({
 HabitLevelView view, int pointsApplied
});


$HabitLevelViewCopyWith<$Res> get view;

}
/// @nodoc
class _$HabitSettleResultCopyWithImpl<$Res>
    implements $HabitSettleResultCopyWith<$Res> {
  _$HabitSettleResultCopyWithImpl(this._self, this._then);

  final HabitSettleResult _self;
  final $Res Function(HabitSettleResult) _then;

/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? view = null,Object? pointsApplied = null,}) {
  return _then(_self.copyWith(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as HabitLevelView,pointsApplied: null == pointsApplied ? _self.pointsApplied : pointsApplied // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HabitLevelViewCopyWith<$Res> get view {
  
  return $HabitLevelViewCopyWith<$Res>(_self.view, (value) {
    return _then(_self.copyWith(view: value));
  });
}
}


/// Adds pattern-matching-related methods to [HabitSettleResult].
extension HabitSettleResultPatterns on HabitSettleResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HabitSettleResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HabitSettleResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HabitSettleResult value)  $default,){
final _that = this;
switch (_that) {
case _HabitSettleResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HabitSettleResult value)?  $default,){
final _that = this;
switch (_that) {
case _HabitSettleResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( HabitLevelView view,  int pointsApplied)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HabitSettleResult() when $default != null:
return $default(_that.view,_that.pointsApplied);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( HabitLevelView view,  int pointsApplied)  $default,) {final _that = this;
switch (_that) {
case _HabitSettleResult():
return $default(_that.view,_that.pointsApplied);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( HabitLevelView view,  int pointsApplied)?  $default,) {final _that = this;
switch (_that) {
case _HabitSettleResult() when $default != null:
return $default(_that.view,_that.pointsApplied);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HabitSettleResult implements HabitSettleResult {
  const _HabitSettleResult({this.view = const HabitLevelView(), this.pointsApplied = 0});
  factory _HabitSettleResult.fromJson(Map<String, dynamic> json) => _$HabitSettleResultFromJson(json);

@override@JsonKey() final  HabitLevelView view;
@override@JsonKey() final  int pointsApplied;

/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HabitSettleResultCopyWith<_HabitSettleResult> get copyWith => __$HabitSettleResultCopyWithImpl<_HabitSettleResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HabitSettleResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HabitSettleResult&&(identical(other.view, view) || other.view == view)&&(identical(other.pointsApplied, pointsApplied) || other.pointsApplied == pointsApplied));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,view,pointsApplied);

@override
String toString() {
  return 'HabitSettleResult(view: $view, pointsApplied: $pointsApplied)';
}


}

/// @nodoc
abstract mixin class _$HabitSettleResultCopyWith<$Res> implements $HabitSettleResultCopyWith<$Res> {
  factory _$HabitSettleResultCopyWith(_HabitSettleResult value, $Res Function(_HabitSettleResult) _then) = __$HabitSettleResultCopyWithImpl;
@override @useResult
$Res call({
 HabitLevelView view, int pointsApplied
});


@override $HabitLevelViewCopyWith<$Res> get view;

}
/// @nodoc
class __$HabitSettleResultCopyWithImpl<$Res>
    implements _$HabitSettleResultCopyWith<$Res> {
  __$HabitSettleResultCopyWithImpl(this._self, this._then);

  final _HabitSettleResult _self;
  final $Res Function(_HabitSettleResult) _then;

/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? view = null,Object? pointsApplied = null,}) {
  return _then(_HabitSettleResult(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as HabitLevelView,pointsApplied: null == pointsApplied ? _self.pointsApplied : pointsApplied // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of HabitSettleResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HabitLevelViewCopyWith<$Res> get view {
  
  return $HabitLevelViewCopyWith<$Res>(_self.view, (value) {
    return _then(_self.copyWith(view: value));
  });
}
}


/// @nodoc
mixin _$FirstCommentView {

@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus get status;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FirstCommentReason? get reason;/// `post` or `article`.
 String get target;/// What POST takes back (`post:<id>` / `article:<occurrence>`).
 String get occurrence; String? get postId; String? get article; String? get title;/// The comment Plexa drafted; null when there is none.
 String? get comment;/// The post on LinkedIn, or the article's claimed link. Opened, never
/// fetched.
 String? get openUrl; String? get opensAt;
/// Create a copy of FirstCommentView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FirstCommentViewCopyWith<FirstCommentView> get copyWith => _$FirstCommentViewCopyWithImpl<FirstCommentView>(this as FirstCommentView, _$identity);

  /// Serializes this FirstCommentView to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FirstCommentView&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.target, target) || other.target == target)&&(identical(other.occurrence, occurrence) || other.occurrence == occurrence)&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.article, article) || other.article == article)&&(identical(other.title, title) || other.title == title)&&(identical(other.comment, comment) || other.comment == comment)&&(identical(other.openUrl, openUrl) || other.openUrl == openUrl)&&(identical(other.opensAt, opensAt) || other.opensAt == opensAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,reason,target,occurrence,postId,article,title,comment,openUrl,opensAt);

@override
String toString() {
  return 'FirstCommentView(status: $status, reason: $reason, target: $target, occurrence: $occurrence, postId: $postId, article: $article, title: $title, comment: $comment, openUrl: $openUrl, opensAt: $opensAt)';
}


}

/// @nodoc
abstract mixin class $FirstCommentViewCopyWith<$Res>  {
  factory $FirstCommentViewCopyWith(FirstCommentView value, $Res Function(FirstCommentView) _then) = _$FirstCommentViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus status,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FirstCommentReason? reason, String target, String occurrence, String? postId, String? article, String? title, String? comment, String? openUrl, String? opensAt
});




}
/// @nodoc
class _$FirstCommentViewCopyWithImpl<$Res>
    implements $FirstCommentViewCopyWith<$Res> {
  _$FirstCommentViewCopyWithImpl(this._self, this._then);

  final FirstCommentView _self;
  final $Res Function(FirstCommentView) _then;

/// Create a copy of FirstCommentView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? reason = freezed,Object? target = null,Object? occurrence = null,Object? postId = freezed,Object? article = freezed,Object? title = freezed,Object? comment = freezed,Object? openUrl = freezed,Object? opensAt = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HabitStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as FirstCommentReason?,target: null == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String,occurrence: null == occurrence ? _self.occurrence : occurrence // ignore: cast_nullable_to_non_nullable
as String,postId: freezed == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String?,article: freezed == article ? _self.article : article // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,openUrl: freezed == openUrl ? _self.openUrl : openUrl // ignore: cast_nullable_to_non_nullable
as String?,opensAt: freezed == opensAt ? _self.opensAt : opensAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FirstCommentView].
extension FirstCommentViewPatterns on FirstCommentView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FirstCommentView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FirstCommentView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FirstCommentView value)  $default,){
final _that = this;
switch (_that) {
case _FirstCommentView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FirstCommentView value)?  $default,){
final _that = this;
switch (_that) {
case _FirstCommentView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FirstCommentReason? reason,  String target,  String occurrence,  String? postId,  String? article,  String? title,  String? comment,  String? openUrl,  String? opensAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FirstCommentView() when $default != null:
return $default(_that.status,_that.reason,_that.target,_that.occurrence,_that.postId,_that.article,_that.title,_that.comment,_that.openUrl,_that.opensAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FirstCommentReason? reason,  String target,  String occurrence,  String? postId,  String? article,  String? title,  String? comment,  String? openUrl,  String? opensAt)  $default,) {final _that = this;
switch (_that) {
case _FirstCommentView():
return $default(_that.status,_that.reason,_that.target,_that.occurrence,_that.postId,_that.article,_that.title,_that.comment,_that.openUrl,_that.opensAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: HabitStatus.unavailable)  HabitStatus status, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  FirstCommentReason? reason,  String target,  String occurrence,  String? postId,  String? article,  String? title,  String? comment,  String? openUrl,  String? opensAt)?  $default,) {final _that = this;
switch (_that) {
case _FirstCommentView() when $default != null:
return $default(_that.status,_that.reason,_that.target,_that.occurrence,_that.postId,_that.article,_that.title,_that.comment,_that.openUrl,_that.opensAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FirstCommentView extends FirstCommentView {
  const _FirstCommentView({@JsonKey(unknownEnumValue: HabitStatus.unavailable) this.status = HabitStatus.unavailable, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.reason, this.target = 'post', this.occurrence = '', this.postId, this.article, this.title, this.comment, this.openUrl, this.opensAt}): super._();
  factory _FirstCommentView.fromJson(Map<String, dynamic> json) => _$FirstCommentViewFromJson(json);

@override@JsonKey(unknownEnumValue: HabitStatus.unavailable) final  HabitStatus status;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  FirstCommentReason? reason;
/// `post` or `article`.
@override@JsonKey() final  String target;
/// What POST takes back (`post:<id>` / `article:<occurrence>`).
@override@JsonKey() final  String occurrence;
@override final  String? postId;
@override final  String? article;
@override final  String? title;
/// The comment Plexa drafted; null when there is none.
@override final  String? comment;
/// The post on LinkedIn, or the article's claimed link. Opened, never
/// fetched.
@override final  String? openUrl;
@override final  String? opensAt;

/// Create a copy of FirstCommentView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FirstCommentViewCopyWith<_FirstCommentView> get copyWith => __$FirstCommentViewCopyWithImpl<_FirstCommentView>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FirstCommentViewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FirstCommentView&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.target, target) || other.target == target)&&(identical(other.occurrence, occurrence) || other.occurrence == occurrence)&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.article, article) || other.article == article)&&(identical(other.title, title) || other.title == title)&&(identical(other.comment, comment) || other.comment == comment)&&(identical(other.openUrl, openUrl) || other.openUrl == openUrl)&&(identical(other.opensAt, opensAt) || other.opensAt == opensAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,reason,target,occurrence,postId,article,title,comment,openUrl,opensAt);

@override
String toString() {
  return 'FirstCommentView(status: $status, reason: $reason, target: $target, occurrence: $occurrence, postId: $postId, article: $article, title: $title, comment: $comment, openUrl: $openUrl, opensAt: $opensAt)';
}


}

/// @nodoc
abstract mixin class _$FirstCommentViewCopyWith<$Res> implements $FirstCommentViewCopyWith<$Res> {
  factory _$FirstCommentViewCopyWith(_FirstCommentView value, $Res Function(_FirstCommentView) _then) = __$FirstCommentViewCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: HabitStatus.unavailable) HabitStatus status,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) FirstCommentReason? reason, String target, String occurrence, String? postId, String? article, String? title, String? comment, String? openUrl, String? opensAt
});




}
/// @nodoc
class __$FirstCommentViewCopyWithImpl<$Res>
    implements _$FirstCommentViewCopyWith<$Res> {
  __$FirstCommentViewCopyWithImpl(this._self, this._then);

  final _FirstCommentView _self;
  final $Res Function(_FirstCommentView) _then;

/// Create a copy of FirstCommentView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? reason = freezed,Object? target = null,Object? occurrence = null,Object? postId = freezed,Object? article = freezed,Object? title = freezed,Object? comment = freezed,Object? openUrl = freezed,Object? opensAt = freezed,}) {
  return _then(_FirstCommentView(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as HabitStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as FirstCommentReason?,target: null == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String,occurrence: null == occurrence ? _self.occurrence : occurrence // ignore: cast_nullable_to_non_nullable
as String,postId: freezed == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String?,article: freezed == article ? _self.article : article // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,openUrl: freezed == openUrl ? _self.openUrl : openUrl // ignore: cast_nullable_to_non_nullable
as String?,opensAt: freezed == opensAt ? _self.opensAt : opensAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$FirstCommentResult {

 FirstCommentView get view; bool get alreadyDone;
/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FirstCommentResultCopyWith<FirstCommentResult> get copyWith => _$FirstCommentResultCopyWithImpl<FirstCommentResult>(this as FirstCommentResult, _$identity);

  /// Serializes this FirstCommentResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FirstCommentResult&&(identical(other.view, view) || other.view == view)&&(identical(other.alreadyDone, alreadyDone) || other.alreadyDone == alreadyDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,view,alreadyDone);

@override
String toString() {
  return 'FirstCommentResult(view: $view, alreadyDone: $alreadyDone)';
}


}

/// @nodoc
abstract mixin class $FirstCommentResultCopyWith<$Res>  {
  factory $FirstCommentResultCopyWith(FirstCommentResult value, $Res Function(FirstCommentResult) _then) = _$FirstCommentResultCopyWithImpl;
@useResult
$Res call({
 FirstCommentView view, bool alreadyDone
});


$FirstCommentViewCopyWith<$Res> get view;

}
/// @nodoc
class _$FirstCommentResultCopyWithImpl<$Res>
    implements $FirstCommentResultCopyWith<$Res> {
  _$FirstCommentResultCopyWithImpl(this._self, this._then);

  final FirstCommentResult _self;
  final $Res Function(FirstCommentResult) _then;

/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? view = null,Object? alreadyDone = null,}) {
  return _then(_self.copyWith(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as FirstCommentView,alreadyDone: null == alreadyDone ? _self.alreadyDone : alreadyDone // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FirstCommentViewCopyWith<$Res> get view {
  
  return $FirstCommentViewCopyWith<$Res>(_self.view, (value) {
    return _then(_self.copyWith(view: value));
  });
}
}


/// Adds pattern-matching-related methods to [FirstCommentResult].
extension FirstCommentResultPatterns on FirstCommentResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FirstCommentResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FirstCommentResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FirstCommentResult value)  $default,){
final _that = this;
switch (_that) {
case _FirstCommentResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FirstCommentResult value)?  $default,){
final _that = this;
switch (_that) {
case _FirstCommentResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( FirstCommentView view,  bool alreadyDone)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FirstCommentResult() when $default != null:
return $default(_that.view,_that.alreadyDone);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( FirstCommentView view,  bool alreadyDone)  $default,) {final _that = this;
switch (_that) {
case _FirstCommentResult():
return $default(_that.view,_that.alreadyDone);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( FirstCommentView view,  bool alreadyDone)?  $default,) {final _that = this;
switch (_that) {
case _FirstCommentResult() when $default != null:
return $default(_that.view,_that.alreadyDone);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FirstCommentResult implements FirstCommentResult {
  const _FirstCommentResult({this.view = const FirstCommentView(), this.alreadyDone = false});
  factory _FirstCommentResult.fromJson(Map<String, dynamic> json) => _$FirstCommentResultFromJson(json);

@override@JsonKey() final  FirstCommentView view;
@override@JsonKey() final  bool alreadyDone;

/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FirstCommentResultCopyWith<_FirstCommentResult> get copyWith => __$FirstCommentResultCopyWithImpl<_FirstCommentResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FirstCommentResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FirstCommentResult&&(identical(other.view, view) || other.view == view)&&(identical(other.alreadyDone, alreadyDone) || other.alreadyDone == alreadyDone));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,view,alreadyDone);

@override
String toString() {
  return 'FirstCommentResult(view: $view, alreadyDone: $alreadyDone)';
}


}

/// @nodoc
abstract mixin class _$FirstCommentResultCopyWith<$Res> implements $FirstCommentResultCopyWith<$Res> {
  factory _$FirstCommentResultCopyWith(_FirstCommentResult value, $Res Function(_FirstCommentResult) _then) = __$FirstCommentResultCopyWithImpl;
@override @useResult
$Res call({
 FirstCommentView view, bool alreadyDone
});


@override $FirstCommentViewCopyWith<$Res> get view;

}
/// @nodoc
class __$FirstCommentResultCopyWithImpl<$Res>
    implements _$FirstCommentResultCopyWith<$Res> {
  __$FirstCommentResultCopyWithImpl(this._self, this._then);

  final _FirstCommentResult _self;
  final $Res Function(_FirstCommentResult) _then;

/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? view = null,Object? alreadyDone = null,}) {
  return _then(_FirstCommentResult(
view: null == view ? _self.view : view // ignore: cast_nullable_to_non_nullable
as FirstCommentView,alreadyDone: null == alreadyDone ? _self.alreadyDone : alreadyDone // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of FirstCommentResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FirstCommentViewCopyWith<$Res> get view {
  
  return $FirstCommentViewCopyWith<$Res>(_self.view, (value) {
    return _then(_self.copyWith(view: value));
  });
}
}


/// @nodoc
mixin _$StructureStep {

 String get kind; String get label; String get guide;
/// Create a copy of StructureStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StructureStepCopyWith<StructureStep> get copyWith => _$StructureStepCopyWithImpl<StructureStep>(this as StructureStep, _$identity);

  /// Serializes this StructureStep to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StructureStep&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.guide, guide) || other.guide == guide));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,label,guide);

@override
String toString() {
  return 'StructureStep(kind: $kind, label: $label, guide: $guide)';
}


}

/// @nodoc
abstract mixin class $StructureStepCopyWith<$Res>  {
  factory $StructureStepCopyWith(StructureStep value, $Res Function(StructureStep) _then) = _$StructureStepCopyWithImpl;
@useResult
$Res call({
 String kind, String label, String guide
});




}
/// @nodoc
class _$StructureStepCopyWithImpl<$Res>
    implements $StructureStepCopyWith<$Res> {
  _$StructureStepCopyWithImpl(this._self, this._then);

  final StructureStep _self;
  final $Res Function(StructureStep) _then;

/// Create a copy of StructureStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? label = null,Object? guide = null,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,guide: null == guide ? _self.guide : guide // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StructureStep].
extension StructureStepPatterns on StructureStep {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StructureStep value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StructureStep() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StructureStep value)  $default,){
final _that = this;
switch (_that) {
case _StructureStep():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StructureStep value)?  $default,){
final _that = this;
switch (_that) {
case _StructureStep() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String kind,  String label,  String guide)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StructureStep() when $default != null:
return $default(_that.kind,_that.label,_that.guide);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String kind,  String label,  String guide)  $default,) {final _that = this;
switch (_that) {
case _StructureStep():
return $default(_that.kind,_that.label,_that.guide);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String kind,  String label,  String guide)?  $default,) {final _that = this;
switch (_that) {
case _StructureStep() when $default != null:
return $default(_that.kind,_that.label,_that.guide);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StructureStep implements StructureStep {
  const _StructureStep({this.kind = '', this.label = '', this.guide = ''});
  factory _StructureStep.fromJson(Map<String, dynamic> json) => _$StructureStepFromJson(json);

@override@JsonKey() final  String kind;
@override@JsonKey() final  String label;
@override@JsonKey() final  String guide;

/// Create a copy of StructureStep
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StructureStepCopyWith<_StructureStep> get copyWith => __$StructureStepCopyWithImpl<_StructureStep>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StructureStepToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StructureStep&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.label, label) || other.label == label)&&(identical(other.guide, guide) || other.guide == guide));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,label,guide);

@override
String toString() {
  return 'StructureStep(kind: $kind, label: $label, guide: $guide)';
}


}

/// @nodoc
abstract mixin class _$StructureStepCopyWith<$Res> implements $StructureStepCopyWith<$Res> {
  factory _$StructureStepCopyWith(_StructureStep value, $Res Function(_StructureStep) _then) = __$StructureStepCopyWithImpl;
@override @useResult
$Res call({
 String kind, String label, String guide
});




}
/// @nodoc
class __$StructureStepCopyWithImpl<$Res>
    implements _$StructureStepCopyWith<$Res> {
  __$StructureStepCopyWithImpl(this._self, this._then);

  final _StructureStep _self;
  final $Res Function(_StructureStep) _then;

/// Create a copy of StructureStep
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? label = null,Object? guide = null,}) {
  return _then(_StructureStep(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,guide: null == guide ? _self.guide : guide // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$StolenStructure {

 String get name; String get hookType; String get hookLine; String get hookLabel; List<StructureStep> get steps; String get lengthLine; String get whyItWorked;
/// Create a copy of StolenStructure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StolenStructureCopyWith<StolenStructure> get copyWith => _$StolenStructureCopyWithImpl<StolenStructure>(this as StolenStructure, _$identity);

  /// Serializes this StolenStructure to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StolenStructure&&(identical(other.name, name) || other.name == name)&&(identical(other.hookType, hookType) || other.hookType == hookType)&&(identical(other.hookLine, hookLine) || other.hookLine == hookLine)&&(identical(other.hookLabel, hookLabel) || other.hookLabel == hookLabel)&&const DeepCollectionEquality().equals(other.steps, steps)&&(identical(other.lengthLine, lengthLine) || other.lengthLine == lengthLine)&&(identical(other.whyItWorked, whyItWorked) || other.whyItWorked == whyItWorked));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,hookType,hookLine,hookLabel,const DeepCollectionEquality().hash(steps),lengthLine,whyItWorked);

@override
String toString() {
  return 'StolenStructure(name: $name, hookType: $hookType, hookLine: $hookLine, hookLabel: $hookLabel, steps: $steps, lengthLine: $lengthLine, whyItWorked: $whyItWorked)';
}


}

/// @nodoc
abstract mixin class $StolenStructureCopyWith<$Res>  {
  factory $StolenStructureCopyWith(StolenStructure value, $Res Function(StolenStructure) _then) = _$StolenStructureCopyWithImpl;
@useResult
$Res call({
 String name, String hookType, String hookLine, String hookLabel, List<StructureStep> steps, String lengthLine, String whyItWorked
});




}
/// @nodoc
class _$StolenStructureCopyWithImpl<$Res>
    implements $StolenStructureCopyWith<$Res> {
  _$StolenStructureCopyWithImpl(this._self, this._then);

  final StolenStructure _self;
  final $Res Function(StolenStructure) _then;

/// Create a copy of StolenStructure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? hookType = null,Object? hookLine = null,Object? hookLabel = null,Object? steps = null,Object? lengthLine = null,Object? whyItWorked = null,}) {
  return _then(_self.copyWith(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hookType: null == hookType ? _self.hookType : hookType // ignore: cast_nullable_to_non_nullable
as String,hookLine: null == hookLine ? _self.hookLine : hookLine // ignore: cast_nullable_to_non_nullable
as String,hookLabel: null == hookLabel ? _self.hookLabel : hookLabel // ignore: cast_nullable_to_non_nullable
as String,steps: null == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as List<StructureStep>,lengthLine: null == lengthLine ? _self.lengthLine : lengthLine // ignore: cast_nullable_to_non_nullable
as String,whyItWorked: null == whyItWorked ? _self.whyItWorked : whyItWorked // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StolenStructure].
extension StolenStructurePatterns on StolenStructure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StolenStructure value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StolenStructure() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StolenStructure value)  $default,){
final _that = this;
switch (_that) {
case _StolenStructure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StolenStructure value)?  $default,){
final _that = this;
switch (_that) {
case _StolenStructure() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String hookType,  String hookLine,  String hookLabel,  List<StructureStep> steps,  String lengthLine,  String whyItWorked)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StolenStructure() when $default != null:
return $default(_that.name,_that.hookType,_that.hookLine,_that.hookLabel,_that.steps,_that.lengthLine,_that.whyItWorked);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String hookType,  String hookLine,  String hookLabel,  List<StructureStep> steps,  String lengthLine,  String whyItWorked)  $default,) {final _that = this;
switch (_that) {
case _StolenStructure():
return $default(_that.name,_that.hookType,_that.hookLine,_that.hookLabel,_that.steps,_that.lengthLine,_that.whyItWorked);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String hookType,  String hookLine,  String hookLabel,  List<StructureStep> steps,  String lengthLine,  String whyItWorked)?  $default,) {final _that = this;
switch (_that) {
case _StolenStructure() when $default != null:
return $default(_that.name,_that.hookType,_that.hookLine,_that.hookLabel,_that.steps,_that.lengthLine,_that.whyItWorked);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StolenStructure implements StolenStructure {
  const _StolenStructure({this.name = '', this.hookType = '', this.hookLine = '', this.hookLabel = '', final  List<StructureStep> steps = const <StructureStep>[], this.lengthLine = '', this.whyItWorked = ''}): _steps = steps;
  factory _StolenStructure.fromJson(Map<String, dynamic> json) => _$StolenStructureFromJson(json);

@override@JsonKey() final  String name;
@override@JsonKey() final  String hookType;
@override@JsonKey() final  String hookLine;
@override@JsonKey() final  String hookLabel;
 final  List<StructureStep> _steps;
@override@JsonKey() List<StructureStep> get steps {
  if (_steps is EqualUnmodifiableListView) return _steps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_steps);
}

@override@JsonKey() final  String lengthLine;
@override@JsonKey() final  String whyItWorked;

/// Create a copy of StolenStructure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StolenStructureCopyWith<_StolenStructure> get copyWith => __$StolenStructureCopyWithImpl<_StolenStructure>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StolenStructureToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StolenStructure&&(identical(other.name, name) || other.name == name)&&(identical(other.hookType, hookType) || other.hookType == hookType)&&(identical(other.hookLine, hookLine) || other.hookLine == hookLine)&&(identical(other.hookLabel, hookLabel) || other.hookLabel == hookLabel)&&const DeepCollectionEquality().equals(other._steps, _steps)&&(identical(other.lengthLine, lengthLine) || other.lengthLine == lengthLine)&&(identical(other.whyItWorked, whyItWorked) || other.whyItWorked == whyItWorked));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,hookType,hookLine,hookLabel,const DeepCollectionEquality().hash(_steps),lengthLine,whyItWorked);

@override
String toString() {
  return 'StolenStructure(name: $name, hookType: $hookType, hookLine: $hookLine, hookLabel: $hookLabel, steps: $steps, lengthLine: $lengthLine, whyItWorked: $whyItWorked)';
}


}

/// @nodoc
abstract mixin class _$StolenStructureCopyWith<$Res> implements $StolenStructureCopyWith<$Res> {
  factory _$StolenStructureCopyWith(_StolenStructure value, $Res Function(_StolenStructure) _then) = __$StolenStructureCopyWithImpl;
@override @useResult
$Res call({
 String name, String hookType, String hookLine, String hookLabel, List<StructureStep> steps, String lengthLine, String whyItWorked
});




}
/// @nodoc
class __$StolenStructureCopyWithImpl<$Res>
    implements _$StolenStructureCopyWith<$Res> {
  __$StolenStructureCopyWithImpl(this._self, this._then);

  final _StolenStructure _self;
  final $Res Function(_StolenStructure) _then;

/// Create a copy of StolenStructure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? hookType = null,Object? hookLine = null,Object? hookLabel = null,Object? steps = null,Object? lengthLine = null,Object? whyItWorked = null,}) {
  return _then(_StolenStructure(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hookType: null == hookType ? _self.hookType : hookType // ignore: cast_nullable_to_non_nullable
as String,hookLine: null == hookLine ? _self.hookLine : hookLine // ignore: cast_nullable_to_non_nullable
as String,hookLabel: null == hookLabel ? _self.hookLabel : hookLabel // ignore: cast_nullable_to_non_nullable
as String,steps: null == steps ? _self._steps : steps // ignore: cast_nullable_to_non_nullable
as List<StructureStep>,lengthLine: null == lengthLine ? _self.lengthLine : lengthLine // ignore: cast_nullable_to_non_nullable
as String,whyItWorked: null == whyItWorked ? _self.whyItWorked : whyItWorked // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$StructureMatch {

 String get id; String get name; String get sourceLine; String? get savedLine;
/// Create a copy of StructureMatch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StructureMatchCopyWith<StructureMatch> get copyWith => _$StructureMatchCopyWithImpl<StructureMatch>(this as StructureMatch, _$identity);

  /// Serializes this StructureMatch to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StructureMatch&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sourceLine, sourceLine) || other.sourceLine == sourceLine)&&(identical(other.savedLine, savedLine) || other.savedLine == savedLine));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,sourceLine,savedLine);

@override
String toString() {
  return 'StructureMatch(id: $id, name: $name, sourceLine: $sourceLine, savedLine: $savedLine)';
}


}

/// @nodoc
abstract mixin class $StructureMatchCopyWith<$Res>  {
  factory $StructureMatchCopyWith(StructureMatch value, $Res Function(StructureMatch) _then) = _$StructureMatchCopyWithImpl;
@useResult
$Res call({
 String id, String name, String sourceLine, String? savedLine
});




}
/// @nodoc
class _$StructureMatchCopyWithImpl<$Res>
    implements $StructureMatchCopyWith<$Res> {
  _$StructureMatchCopyWithImpl(this._self, this._then);

  final StructureMatch _self;
  final $Res Function(StructureMatch) _then;

/// Create a copy of StructureMatch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? sourceLine = null,Object? savedLine = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sourceLine: null == sourceLine ? _self.sourceLine : sourceLine // ignore: cast_nullable_to_non_nullable
as String,savedLine: freezed == savedLine ? _self.savedLine : savedLine // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StructureMatch].
extension StructureMatchPatterns on StructureMatch {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StructureMatch value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StructureMatch() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StructureMatch value)  $default,){
final _that = this;
switch (_that) {
case _StructureMatch():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StructureMatch value)?  $default,){
final _that = this;
switch (_that) {
case _StructureMatch() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String sourceLine,  String? savedLine)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StructureMatch() when $default != null:
return $default(_that.id,_that.name,_that.sourceLine,_that.savedLine);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String sourceLine,  String? savedLine)  $default,) {final _that = this;
switch (_that) {
case _StructureMatch():
return $default(_that.id,_that.name,_that.sourceLine,_that.savedLine);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String sourceLine,  String? savedLine)?  $default,) {final _that = this;
switch (_that) {
case _StructureMatch() when $default != null:
return $default(_that.id,_that.name,_that.sourceLine,_that.savedLine);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StructureMatch implements StructureMatch {
  const _StructureMatch({this.id = '', this.name = '', this.sourceLine = '', this.savedLine});
  factory _StructureMatch.fromJson(Map<String, dynamic> json) => _$StructureMatchFromJson(json);

@override@JsonKey() final  String id;
@override@JsonKey() final  String name;
@override@JsonKey() final  String sourceLine;
@override final  String? savedLine;

/// Create a copy of StructureMatch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StructureMatchCopyWith<_StructureMatch> get copyWith => __$StructureMatchCopyWithImpl<_StructureMatch>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StructureMatchToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StructureMatch&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.sourceLine, sourceLine) || other.sourceLine == sourceLine)&&(identical(other.savedLine, savedLine) || other.savedLine == savedLine));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,sourceLine,savedLine);

@override
String toString() {
  return 'StructureMatch(id: $id, name: $name, sourceLine: $sourceLine, savedLine: $savedLine)';
}


}

/// @nodoc
abstract mixin class _$StructureMatchCopyWith<$Res> implements $StructureMatchCopyWith<$Res> {
  factory _$StructureMatchCopyWith(_StructureMatch value, $Res Function(_StructureMatch) _then) = __$StructureMatchCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String sourceLine, String? savedLine
});




}
/// @nodoc
class __$StructureMatchCopyWithImpl<$Res>
    implements _$StructureMatchCopyWith<$Res> {
  __$StructureMatchCopyWithImpl(this._self, this._then);

  final _StructureMatch _self;
  final $Res Function(_StructureMatch) _then;

/// Create a copy of StructureMatch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? sourceLine = null,Object? savedLine = freezed,}) {
  return _then(_StructureMatch(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,sourceLine: null == sourceLine ? _self.sourceLine : sourceLine // ignore: cast_nullable_to_non_nullable
as String,savedLine: freezed == savedLine ? _self.savedLine : savedLine // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$BestPost {

 String get postId; String? get title; String get excerpt; String? get publishedAt; int? get impressions; int? get reactions; int? get comments; int? get reposts;
/// Create a copy of BestPost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BestPostCopyWith<BestPost> get copyWith => _$BestPostCopyWithImpl<BestPost>(this as BestPost, _$identity);

  /// Serializes this BestPost to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BestPost&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.title, title) || other.title == title)&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.reactions, reactions) || other.reactions == reactions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.reposts, reposts) || other.reposts == reposts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,postId,title,excerpt,publishedAt,impressions,reactions,comments,reposts);

@override
String toString() {
  return 'BestPost(postId: $postId, title: $title, excerpt: $excerpt, publishedAt: $publishedAt, impressions: $impressions, reactions: $reactions, comments: $comments, reposts: $reposts)';
}


}

/// @nodoc
abstract mixin class $BestPostCopyWith<$Res>  {
  factory $BestPostCopyWith(BestPost value, $Res Function(BestPost) _then) = _$BestPostCopyWithImpl;
@useResult
$Res call({
 String postId, String? title, String excerpt, String? publishedAt, int? impressions, int? reactions, int? comments, int? reposts
});




}
/// @nodoc
class _$BestPostCopyWithImpl<$Res>
    implements $BestPostCopyWith<$Res> {
  _$BestPostCopyWithImpl(this._self, this._then);

  final BestPost _self;
  final $Res Function(BestPost) _then;

/// Create a copy of BestPost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? postId = null,Object? title = freezed,Object? excerpt = null,Object? publishedAt = freezed,Object? impressions = freezed,Object? reactions = freezed,Object? comments = freezed,Object? reposts = freezed,}) {
  return _then(_self.copyWith(
postId: null == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,excerpt: null == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as String?,impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,reactions: freezed == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,reposts: freezed == reposts ? _self.reposts : reposts // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [BestPost].
extension BestPostPatterns on BestPost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BestPost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BestPost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BestPost value)  $default,){
final _that = this;
switch (_that) {
case _BestPost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BestPost value)?  $default,){
final _that = this;
switch (_that) {
case _BestPost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String postId,  String? title,  String excerpt,  String? publishedAt,  int? impressions,  int? reactions,  int? comments,  int? reposts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BestPost() when $default != null:
return $default(_that.postId,_that.title,_that.excerpt,_that.publishedAt,_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String postId,  String? title,  String excerpt,  String? publishedAt,  int? impressions,  int? reactions,  int? comments,  int? reposts)  $default,) {final _that = this;
switch (_that) {
case _BestPost():
return $default(_that.postId,_that.title,_that.excerpt,_that.publishedAt,_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String postId,  String? title,  String excerpt,  String? publishedAt,  int? impressions,  int? reactions,  int? comments,  int? reposts)?  $default,) {final _that = this;
switch (_that) {
case _BestPost() when $default != null:
return $default(_that.postId,_that.title,_that.excerpt,_that.publishedAt,_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BestPost implements BestPost {
  const _BestPost({this.postId = '', this.title, this.excerpt = '', this.publishedAt, this.impressions, this.reactions, this.comments, this.reposts});
  factory _BestPost.fromJson(Map<String, dynamic> json) => _$BestPostFromJson(json);

@override@JsonKey() final  String postId;
@override final  String? title;
@override@JsonKey() final  String excerpt;
@override final  String? publishedAt;
@override final  int? impressions;
@override final  int? reactions;
@override final  int? comments;
@override final  int? reposts;

/// Create a copy of BestPost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BestPostCopyWith<_BestPost> get copyWith => __$BestPostCopyWithImpl<_BestPost>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BestPostToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BestPost&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.title, title) || other.title == title)&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.reactions, reactions) || other.reactions == reactions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.reposts, reposts) || other.reposts == reposts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,postId,title,excerpt,publishedAt,impressions,reactions,comments,reposts);

@override
String toString() {
  return 'BestPost(postId: $postId, title: $title, excerpt: $excerpt, publishedAt: $publishedAt, impressions: $impressions, reactions: $reactions, comments: $comments, reposts: $reposts)';
}


}

/// @nodoc
abstract mixin class _$BestPostCopyWith<$Res> implements $BestPostCopyWith<$Res> {
  factory _$BestPostCopyWith(_BestPost value, $Res Function(_BestPost) _then) = __$BestPostCopyWithImpl;
@override @useResult
$Res call({
 String postId, String? title, String excerpt, String? publishedAt, int? impressions, int? reactions, int? comments, int? reposts
});




}
/// @nodoc
class __$BestPostCopyWithImpl<$Res>
    implements _$BestPostCopyWith<$Res> {
  __$BestPostCopyWithImpl(this._self, this._then);

  final _BestPost _self;
  final $Res Function(_BestPost) _then;

/// Create a copy of BestPost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? postId = null,Object? title = freezed,Object? excerpt = null,Object? publishedAt = freezed,Object? impressions = freezed,Object? reactions = freezed,Object? comments = freezed,Object? reposts = freezed,}) {
  return _then(_BestPost(
postId: null == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,excerpt: null == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as String?,impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,reactions: freezed == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,reposts: freezed == reposts ? _self.reposts : reposts // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$LastReachImport {

 String get at; String get source; int get matched; int? get followers;
/// Create a copy of LastReachImport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LastReachImportCopyWith<LastReachImport> get copyWith => _$LastReachImportCopyWithImpl<LastReachImport>(this as LastReachImport, _$identity);

  /// Serializes this LastReachImport to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LastReachImport&&(identical(other.at, at) || other.at == at)&&(identical(other.source, source) || other.source == source)&&(identical(other.matched, matched) || other.matched == matched)&&(identical(other.followers, followers) || other.followers == followers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,at,source,matched,followers);

@override
String toString() {
  return 'LastReachImport(at: $at, source: $source, matched: $matched, followers: $followers)';
}


}

/// @nodoc
abstract mixin class $LastReachImportCopyWith<$Res>  {
  factory $LastReachImportCopyWith(LastReachImport value, $Res Function(LastReachImport) _then) = _$LastReachImportCopyWithImpl;
@useResult
$Res call({
 String at, String source, int matched, int? followers
});




}
/// @nodoc
class _$LastReachImportCopyWithImpl<$Res>
    implements $LastReachImportCopyWith<$Res> {
  _$LastReachImportCopyWithImpl(this._self, this._then);

  final LastReachImport _self;
  final $Res Function(LastReachImport) _then;

/// Create a copy of LastReachImport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? at = null,Object? source = null,Object? matched = null,Object? followers = freezed,}) {
  return _then(_self.copyWith(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,matched: null == matched ? _self.matched : matched // ignore: cast_nullable_to_non_nullable
as int,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [LastReachImport].
extension LastReachImportPatterns on LastReachImport {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LastReachImport value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LastReachImport() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LastReachImport value)  $default,){
final _that = this;
switch (_that) {
case _LastReachImport():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LastReachImport value)?  $default,){
final _that = this;
switch (_that) {
case _LastReachImport() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String at,  String source,  int matched,  int? followers)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LastReachImport() when $default != null:
return $default(_that.at,_that.source,_that.matched,_that.followers);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String at,  String source,  int matched,  int? followers)  $default,) {final _that = this;
switch (_that) {
case _LastReachImport():
return $default(_that.at,_that.source,_that.matched,_that.followers);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String at,  String source,  int matched,  int? followers)?  $default,) {final _that = this;
switch (_that) {
case _LastReachImport() when $default != null:
return $default(_that.at,_that.source,_that.matched,_that.followers);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LastReachImport implements LastReachImport {
  const _LastReachImport({this.at = '', this.source = 'linkedin_export', this.matched = 0, this.followers});
  factory _LastReachImport.fromJson(Map<String, dynamic> json) => _$LastReachImportFromJson(json);

@override@JsonKey() final  String at;
@override@JsonKey() final  String source;
@override@JsonKey() final  int matched;
@override final  int? followers;

/// Create a copy of LastReachImport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LastReachImportCopyWith<_LastReachImport> get copyWith => __$LastReachImportCopyWithImpl<_LastReachImport>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LastReachImportToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LastReachImport&&(identical(other.at, at) || other.at == at)&&(identical(other.source, source) || other.source == source)&&(identical(other.matched, matched) || other.matched == matched)&&(identical(other.followers, followers) || other.followers == followers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,at,source,matched,followers);

@override
String toString() {
  return 'LastReachImport(at: $at, source: $source, matched: $matched, followers: $followers)';
}


}

/// @nodoc
abstract mixin class _$LastReachImportCopyWith<$Res> implements $LastReachImportCopyWith<$Res> {
  factory _$LastReachImportCopyWith(_LastReachImport value, $Res Function(_LastReachImport) _then) = __$LastReachImportCopyWithImpl;
@override @useResult
$Res call({
 String at, String source, int matched, int? followers
});




}
/// @nodoc
class __$LastReachImportCopyWithImpl<$Res>
    implements _$LastReachImportCopyWith<$Res> {
  __$LastReachImportCopyWithImpl(this._self, this._then);

  final _LastReachImport _self;
  final $Res Function(_LastReachImport) _then;

/// Create a copy of LastReachImport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? at = null,Object? source = null,Object? matched = null,Object? followers = freezed,}) {
  return _then(_LastReachImport(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,matched: null == matched ? _self.matched : matched // ignore: cast_nullable_to_non_nullable
as int,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$ReachImportStatus {

 LastReachImport? get lastImport; BestPost? get best;
/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReachImportStatusCopyWith<ReachImportStatus> get copyWith => _$ReachImportStatusCopyWithImpl<ReachImportStatus>(this as ReachImportStatus, _$identity);

  /// Serializes this ReachImportStatus to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReachImportStatus&&(identical(other.lastImport, lastImport) || other.lastImport == lastImport)&&(identical(other.best, best) || other.best == best));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lastImport,best);

@override
String toString() {
  return 'ReachImportStatus(lastImport: $lastImport, best: $best)';
}


}

/// @nodoc
abstract mixin class $ReachImportStatusCopyWith<$Res>  {
  factory $ReachImportStatusCopyWith(ReachImportStatus value, $Res Function(ReachImportStatus) _then) = _$ReachImportStatusCopyWithImpl;
@useResult
$Res call({
 LastReachImport? lastImport, BestPost? best
});


$LastReachImportCopyWith<$Res>? get lastImport;$BestPostCopyWith<$Res>? get best;

}
/// @nodoc
class _$ReachImportStatusCopyWithImpl<$Res>
    implements $ReachImportStatusCopyWith<$Res> {
  _$ReachImportStatusCopyWithImpl(this._self, this._then);

  final ReachImportStatus _self;
  final $Res Function(ReachImportStatus) _then;

/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lastImport = freezed,Object? best = freezed,}) {
  return _then(_self.copyWith(
lastImport: freezed == lastImport ? _self.lastImport : lastImport // ignore: cast_nullable_to_non_nullable
as LastReachImport?,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as BestPost?,
  ));
}
/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LastReachImportCopyWith<$Res>? get lastImport {
    if (_self.lastImport == null) {
    return null;
  }

  return $LastReachImportCopyWith<$Res>(_self.lastImport!, (value) {
    return _then(_self.copyWith(lastImport: value));
  });
}/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BestPostCopyWith<$Res>? get best {
    if (_self.best == null) {
    return null;
  }

  return $BestPostCopyWith<$Res>(_self.best!, (value) {
    return _then(_self.copyWith(best: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReachImportStatus].
extension ReachImportStatusPatterns on ReachImportStatus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReachImportStatus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReachImportStatus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReachImportStatus value)  $default,){
final _that = this;
switch (_that) {
case _ReachImportStatus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReachImportStatus value)?  $default,){
final _that = this;
switch (_that) {
case _ReachImportStatus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LastReachImport? lastImport,  BestPost? best)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReachImportStatus() when $default != null:
return $default(_that.lastImport,_that.best);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LastReachImport? lastImport,  BestPost? best)  $default,) {final _that = this;
switch (_that) {
case _ReachImportStatus():
return $default(_that.lastImport,_that.best);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LastReachImport? lastImport,  BestPost? best)?  $default,) {final _that = this;
switch (_that) {
case _ReachImportStatus() when $default != null:
return $default(_that.lastImport,_that.best);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReachImportStatus implements ReachImportStatus {
  const _ReachImportStatus({this.lastImport, this.best});
  factory _ReachImportStatus.fromJson(Map<String, dynamic> json) => _$ReachImportStatusFromJson(json);

@override final  LastReachImport? lastImport;
@override final  BestPost? best;

/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReachImportStatusCopyWith<_ReachImportStatus> get copyWith => __$ReachImportStatusCopyWithImpl<_ReachImportStatus>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReachImportStatusToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReachImportStatus&&(identical(other.lastImport, lastImport) || other.lastImport == lastImport)&&(identical(other.best, best) || other.best == best));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,lastImport,best);

@override
String toString() {
  return 'ReachImportStatus(lastImport: $lastImport, best: $best)';
}


}

/// @nodoc
abstract mixin class _$ReachImportStatusCopyWith<$Res> implements $ReachImportStatusCopyWith<$Res> {
  factory _$ReachImportStatusCopyWith(_ReachImportStatus value, $Res Function(_ReachImportStatus) _then) = __$ReachImportStatusCopyWithImpl;
@override @useResult
$Res call({
 LastReachImport? lastImport, BestPost? best
});


@override $LastReachImportCopyWith<$Res>? get lastImport;@override $BestPostCopyWith<$Res>? get best;

}
/// @nodoc
class __$ReachImportStatusCopyWithImpl<$Res>
    implements _$ReachImportStatusCopyWith<$Res> {
  __$ReachImportStatusCopyWithImpl(this._self, this._then);

  final _ReachImportStatus _self;
  final $Res Function(_ReachImportStatus) _then;

/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lastImport = freezed,Object? best = freezed,}) {
  return _then(_ReachImportStatus(
lastImport: freezed == lastImport ? _self.lastImport : lastImport // ignore: cast_nullable_to_non_nullable
as LastReachImport?,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as BestPost?,
  ));
}

/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LastReachImportCopyWith<$Res>? get lastImport {
    if (_self.lastImport == null) {
    return null;
  }

  return $LastReachImportCopyWith<$Res>(_self.lastImport!, (value) {
    return _then(_self.copyWith(lastImport: value));
  });
}/// Create a copy of ReachImportStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BestPostCopyWith<$Res>? get best {
    if (_self.best == null) {
    return null;
  }

  return $BestPostCopyWith<$Res>(_self.best!, (value) {
    return _then(_self.copyWith(best: value));
  });
}
}


/// @nodoc
mixin _$ReachImportResult {

/// `linkedin_export` or `screenshot`.
 String get source; int get matched; int get unmatched; int? get followers; BestPost? get best;
/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReachImportResultCopyWith<ReachImportResult> get copyWith => _$ReachImportResultCopyWithImpl<ReachImportResult>(this as ReachImportResult, _$identity);

  /// Serializes this ReachImportResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReachImportResult&&(identical(other.source, source) || other.source == source)&&(identical(other.matched, matched) || other.matched == matched)&&(identical(other.unmatched, unmatched) || other.unmatched == unmatched)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.best, best) || other.best == best));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,matched,unmatched,followers,best);

@override
String toString() {
  return 'ReachImportResult(source: $source, matched: $matched, unmatched: $unmatched, followers: $followers, best: $best)';
}


}

/// @nodoc
abstract mixin class $ReachImportResultCopyWith<$Res>  {
  factory $ReachImportResultCopyWith(ReachImportResult value, $Res Function(ReachImportResult) _then) = _$ReachImportResultCopyWithImpl;
@useResult
$Res call({
 String source, int matched, int unmatched, int? followers, BestPost? best
});


$BestPostCopyWith<$Res>? get best;

}
/// @nodoc
class _$ReachImportResultCopyWithImpl<$Res>
    implements $ReachImportResultCopyWith<$Res> {
  _$ReachImportResultCopyWithImpl(this._self, this._then);

  final ReachImportResult _self;
  final $Res Function(ReachImportResult) _then;

/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? source = null,Object? matched = null,Object? unmatched = null,Object? followers = freezed,Object? best = freezed,}) {
  return _then(_self.copyWith(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,matched: null == matched ? _self.matched : matched // ignore: cast_nullable_to_non_nullable
as int,unmatched: null == unmatched ? _self.unmatched : unmatched // ignore: cast_nullable_to_non_nullable
as int,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as BestPost?,
  ));
}
/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BestPostCopyWith<$Res>? get best {
    if (_self.best == null) {
    return null;
  }

  return $BestPostCopyWith<$Res>(_self.best!, (value) {
    return _then(_self.copyWith(best: value));
  });
}
}


/// Adds pattern-matching-related methods to [ReachImportResult].
extension ReachImportResultPatterns on ReachImportResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReachImportResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReachImportResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReachImportResult value)  $default,){
final _that = this;
switch (_that) {
case _ReachImportResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReachImportResult value)?  $default,){
final _that = this;
switch (_that) {
case _ReachImportResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String source,  int matched,  int unmatched,  int? followers,  BestPost? best)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReachImportResult() when $default != null:
return $default(_that.source,_that.matched,_that.unmatched,_that.followers,_that.best);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String source,  int matched,  int unmatched,  int? followers,  BestPost? best)  $default,) {final _that = this;
switch (_that) {
case _ReachImportResult():
return $default(_that.source,_that.matched,_that.unmatched,_that.followers,_that.best);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String source,  int matched,  int unmatched,  int? followers,  BestPost? best)?  $default,) {final _that = this;
switch (_that) {
case _ReachImportResult() when $default != null:
return $default(_that.source,_that.matched,_that.unmatched,_that.followers,_that.best);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ReachImportResult implements ReachImportResult {
  const _ReachImportResult({this.source = 'linkedin_export', this.matched = 0, this.unmatched = 0, this.followers, this.best});
  factory _ReachImportResult.fromJson(Map<String, dynamic> json) => _$ReachImportResultFromJson(json);

/// `linkedin_export` or `screenshot`.
@override@JsonKey() final  String source;
@override@JsonKey() final  int matched;
@override@JsonKey() final  int unmatched;
@override final  int? followers;
@override final  BestPost? best;

/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReachImportResultCopyWith<_ReachImportResult> get copyWith => __$ReachImportResultCopyWithImpl<_ReachImportResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReachImportResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReachImportResult&&(identical(other.source, source) || other.source == source)&&(identical(other.matched, matched) || other.matched == matched)&&(identical(other.unmatched, unmatched) || other.unmatched == unmatched)&&(identical(other.followers, followers) || other.followers == followers)&&(identical(other.best, best) || other.best == best));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,source,matched,unmatched,followers,best);

@override
String toString() {
  return 'ReachImportResult(source: $source, matched: $matched, unmatched: $unmatched, followers: $followers, best: $best)';
}


}

/// @nodoc
abstract mixin class _$ReachImportResultCopyWith<$Res> implements $ReachImportResultCopyWith<$Res> {
  factory _$ReachImportResultCopyWith(_ReachImportResult value, $Res Function(_ReachImportResult) _then) = __$ReachImportResultCopyWithImpl;
@override @useResult
$Res call({
 String source, int matched, int unmatched, int? followers, BestPost? best
});


@override $BestPostCopyWith<$Res>? get best;

}
/// @nodoc
class __$ReachImportResultCopyWithImpl<$Res>
    implements _$ReachImportResultCopyWith<$Res> {
  __$ReachImportResultCopyWithImpl(this._self, this._then);

  final _ReachImportResult _self;
  final $Res Function(_ReachImportResult) _then;

/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? source = null,Object? matched = null,Object? unmatched = null,Object? followers = freezed,Object? best = freezed,}) {
  return _then(_ReachImportResult(
source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,matched: null == matched ? _self.matched : matched // ignore: cast_nullable_to_non_nullable
as int,unmatched: null == unmatched ? _self.unmatched : unmatched // ignore: cast_nullable_to_non_nullable
as int,followers: freezed == followers ? _self.followers : followers // ignore: cast_nullable_to_non_nullable
as int?,best: freezed == best ? _self.best : best // ignore: cast_nullable_to_non_nullable
as BestPost?,
  ));
}

/// Create a copy of ReachImportResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BestPostCopyWith<$Res>? get best {
    if (_self.best == null) {
    return null;
  }

  return $BestPostCopyWith<$Res>(_self.best!, (value) {
    return _then(_self.copyWith(best: value));
  });
}
}


/// @nodoc
mixin _$AppealRecord {

 String get message; String get at;/// `open`, `upheld` or `reversed`.
 String get status; String get respondBy; String? get decidedAt; String? get note; int? get restored;
/// Create a copy of AppealRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppealRecordCopyWith<AppealRecord> get copyWith => _$AppealRecordCopyWithImpl<AppealRecord>(this as AppealRecord, _$identity);

  /// Serializes this AppealRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppealRecord&&(identical(other.message, message) || other.message == message)&&(identical(other.at, at) || other.at == at)&&(identical(other.status, status) || other.status == status)&&(identical(other.respondBy, respondBy) || other.respondBy == respondBy)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.restored, restored) || other.restored == restored));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,message,at,status,respondBy,decidedAt,note,restored);

@override
String toString() {
  return 'AppealRecord(message: $message, at: $at, status: $status, respondBy: $respondBy, decidedAt: $decidedAt, note: $note, restored: $restored)';
}


}

/// @nodoc
abstract mixin class $AppealRecordCopyWith<$Res>  {
  factory $AppealRecordCopyWith(AppealRecord value, $Res Function(AppealRecord) _then) = _$AppealRecordCopyWithImpl;
@useResult
$Res call({
 String message, String at, String status, String respondBy, String? decidedAt, String? note, int? restored
});




}
/// @nodoc
class _$AppealRecordCopyWithImpl<$Res>
    implements $AppealRecordCopyWith<$Res> {
  _$AppealRecordCopyWithImpl(this._self, this._then);

  final AppealRecord _self;
  final $Res Function(AppealRecord) _then;

/// Create a copy of AppealRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? message = null,Object? at = null,Object? status = null,Object? respondBy = null,Object? decidedAt = freezed,Object? note = freezed,Object? restored = freezed,}) {
  return _then(_self.copyWith(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,respondBy: null == respondBy ? _self.respondBy : respondBy // ignore: cast_nullable_to_non_nullable
as String,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,restored: freezed == restored ? _self.restored : restored // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppealRecord].
extension AppealRecordPatterns on AppealRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppealRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppealRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppealRecord value)  $default,){
final _that = this;
switch (_that) {
case _AppealRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppealRecord value)?  $default,){
final _that = this;
switch (_that) {
case _AppealRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String message,  String at,  String status,  String respondBy,  String? decidedAt,  String? note,  int? restored)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppealRecord() when $default != null:
return $default(_that.message,_that.at,_that.status,_that.respondBy,_that.decidedAt,_that.note,_that.restored);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String message,  String at,  String status,  String respondBy,  String? decidedAt,  String? note,  int? restored)  $default,) {final _that = this;
switch (_that) {
case _AppealRecord():
return $default(_that.message,_that.at,_that.status,_that.respondBy,_that.decidedAt,_that.note,_that.restored);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String message,  String at,  String status,  String respondBy,  String? decidedAt,  String? note,  int? restored)?  $default,) {final _that = this;
switch (_that) {
case _AppealRecord() when $default != null:
return $default(_that.message,_that.at,_that.status,_that.respondBy,_that.decidedAt,_that.note,_that.restored);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppealRecord implements AppealRecord {
  const _AppealRecord({this.message = '', this.at = '', this.status = 'open', this.respondBy = '', this.decidedAt, this.note, this.restored});
  factory _AppealRecord.fromJson(Map<String, dynamic> json) => _$AppealRecordFromJson(json);

@override@JsonKey() final  String message;
@override@JsonKey() final  String at;
/// `open`, `upheld` or `reversed`.
@override@JsonKey() final  String status;
@override@JsonKey() final  String respondBy;
@override final  String? decidedAt;
@override final  String? note;
@override final  int? restored;

/// Create a copy of AppealRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppealRecordCopyWith<_AppealRecord> get copyWith => __$AppealRecordCopyWithImpl<_AppealRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppealRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppealRecord&&(identical(other.message, message) || other.message == message)&&(identical(other.at, at) || other.at == at)&&(identical(other.status, status) || other.status == status)&&(identical(other.respondBy, respondBy) || other.respondBy == respondBy)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.note, note) || other.note == note)&&(identical(other.restored, restored) || other.restored == restored));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,message,at,status,respondBy,decidedAt,note,restored);

@override
String toString() {
  return 'AppealRecord(message: $message, at: $at, status: $status, respondBy: $respondBy, decidedAt: $decidedAt, note: $note, restored: $restored)';
}


}

/// @nodoc
abstract mixin class _$AppealRecordCopyWith<$Res> implements $AppealRecordCopyWith<$Res> {
  factory _$AppealRecordCopyWith(_AppealRecord value, $Res Function(_AppealRecord) _then) = __$AppealRecordCopyWithImpl;
@override @useResult
$Res call({
 String message, String at, String status, String respondBy, String? decidedAt, String? note, int? restored
});




}
/// @nodoc
class __$AppealRecordCopyWithImpl<$Res>
    implements _$AppealRecordCopyWith<$Res> {
  __$AppealRecordCopyWithImpl(this._self, this._then);

  final _AppealRecord _self;
  final $Res Function(_AppealRecord) _then;

/// Create a copy of AppealRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? message = null,Object? at = null,Object? status = null,Object? respondBy = null,Object? decidedAt = freezed,Object? note = freezed,Object? restored = freezed,}) {
  return _then(_AppealRecord(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,respondBy: null == respondBy ? _self.respondBy : respondBy // ignore: cast_nullable_to_non_nullable
as String,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,restored: freezed == restored ? _self.restored : restored // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$RevokedClaim {

 String get taskId; String get kind; String get kindLabel; String get occurrence;/// `revoked` while it stands; `reinstated` once reversed on appeal.
 String get state; String? get reason; int get pointsDeducted; String get revokedAt; String get appealBy; bool get canAppeal; AppealRecord? get appeal;
/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RevokedClaimCopyWith<RevokedClaim> get copyWith => _$RevokedClaimCopyWithImpl<RevokedClaim>(this as RevokedClaim, _$identity);

  /// Serializes this RevokedClaim to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RevokedClaim&&(identical(other.taskId, taskId) || other.taskId == taskId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.kindLabel, kindLabel) || other.kindLabel == kindLabel)&&(identical(other.occurrence, occurrence) || other.occurrence == occurrence)&&(identical(other.state, state) || other.state == state)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.pointsDeducted, pointsDeducted) || other.pointsDeducted == pointsDeducted)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.appealBy, appealBy) || other.appealBy == appealBy)&&(identical(other.canAppeal, canAppeal) || other.canAppeal == canAppeal)&&(identical(other.appeal, appeal) || other.appeal == appeal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,taskId,kind,kindLabel,occurrence,state,reason,pointsDeducted,revokedAt,appealBy,canAppeal,appeal);

@override
String toString() {
  return 'RevokedClaim(taskId: $taskId, kind: $kind, kindLabel: $kindLabel, occurrence: $occurrence, state: $state, reason: $reason, pointsDeducted: $pointsDeducted, revokedAt: $revokedAt, appealBy: $appealBy, canAppeal: $canAppeal, appeal: $appeal)';
}


}

/// @nodoc
abstract mixin class $RevokedClaimCopyWith<$Res>  {
  factory $RevokedClaimCopyWith(RevokedClaim value, $Res Function(RevokedClaim) _then) = _$RevokedClaimCopyWithImpl;
@useResult
$Res call({
 String taskId, String kind, String kindLabel, String occurrence, String state, String? reason, int pointsDeducted, String revokedAt, String appealBy, bool canAppeal, AppealRecord? appeal
});


$AppealRecordCopyWith<$Res>? get appeal;

}
/// @nodoc
class _$RevokedClaimCopyWithImpl<$Res>
    implements $RevokedClaimCopyWith<$Res> {
  _$RevokedClaimCopyWithImpl(this._self, this._then);

  final RevokedClaim _self;
  final $Res Function(RevokedClaim) _then;

/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? taskId = null,Object? kind = null,Object? kindLabel = null,Object? occurrence = null,Object? state = null,Object? reason = freezed,Object? pointsDeducted = null,Object? revokedAt = null,Object? appealBy = null,Object? canAppeal = null,Object? appeal = freezed,}) {
  return _then(_self.copyWith(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,kindLabel: null == kindLabel ? _self.kindLabel : kindLabel // ignore: cast_nullable_to_non_nullable
as String,occurrence: null == occurrence ? _self.occurrence : occurrence // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,pointsDeducted: null == pointsDeducted ? _self.pointsDeducted : pointsDeducted // ignore: cast_nullable_to_non_nullable
as int,revokedAt: null == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as String,appealBy: null == appealBy ? _self.appealBy : appealBy // ignore: cast_nullable_to_non_nullable
as String,canAppeal: null == canAppeal ? _self.canAppeal : canAppeal // ignore: cast_nullable_to_non_nullable
as bool,appeal: freezed == appeal ? _self.appeal : appeal // ignore: cast_nullable_to_non_nullable
as AppealRecord?,
  ));
}
/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppealRecordCopyWith<$Res>? get appeal {
    if (_self.appeal == null) {
    return null;
  }

  return $AppealRecordCopyWith<$Res>(_self.appeal!, (value) {
    return _then(_self.copyWith(appeal: value));
  });
}
}


/// Adds pattern-matching-related methods to [RevokedClaim].
extension RevokedClaimPatterns on RevokedClaim {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RevokedClaim value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RevokedClaim() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RevokedClaim value)  $default,){
final _that = this;
switch (_that) {
case _RevokedClaim():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RevokedClaim value)?  $default,){
final _that = this;
switch (_that) {
case _RevokedClaim() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String taskId,  String kind,  String kindLabel,  String occurrence,  String state,  String? reason,  int pointsDeducted,  String revokedAt,  String appealBy,  bool canAppeal,  AppealRecord? appeal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RevokedClaim() when $default != null:
return $default(_that.taskId,_that.kind,_that.kindLabel,_that.occurrence,_that.state,_that.reason,_that.pointsDeducted,_that.revokedAt,_that.appealBy,_that.canAppeal,_that.appeal);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String taskId,  String kind,  String kindLabel,  String occurrence,  String state,  String? reason,  int pointsDeducted,  String revokedAt,  String appealBy,  bool canAppeal,  AppealRecord? appeal)  $default,) {final _that = this;
switch (_that) {
case _RevokedClaim():
return $default(_that.taskId,_that.kind,_that.kindLabel,_that.occurrence,_that.state,_that.reason,_that.pointsDeducted,_that.revokedAt,_that.appealBy,_that.canAppeal,_that.appeal);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String taskId,  String kind,  String kindLabel,  String occurrence,  String state,  String? reason,  int pointsDeducted,  String revokedAt,  String appealBy,  bool canAppeal,  AppealRecord? appeal)?  $default,) {final _that = this;
switch (_that) {
case _RevokedClaim() when $default != null:
return $default(_that.taskId,_that.kind,_that.kindLabel,_that.occurrence,_that.state,_that.reason,_that.pointsDeducted,_that.revokedAt,_that.appealBy,_that.canAppeal,_that.appeal);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RevokedClaim implements RevokedClaim {
  const _RevokedClaim({this.taskId = '', this.kind = '', this.kindLabel = '', this.occurrence = '', this.state = 'revoked', this.reason, this.pointsDeducted = 0, this.revokedAt = '', this.appealBy = '', this.canAppeal = false, this.appeal});
  factory _RevokedClaim.fromJson(Map<String, dynamic> json) => _$RevokedClaimFromJson(json);

@override@JsonKey() final  String taskId;
@override@JsonKey() final  String kind;
@override@JsonKey() final  String kindLabel;
@override@JsonKey() final  String occurrence;
/// `revoked` while it stands; `reinstated` once reversed on appeal.
@override@JsonKey() final  String state;
@override final  String? reason;
@override@JsonKey() final  int pointsDeducted;
@override@JsonKey() final  String revokedAt;
@override@JsonKey() final  String appealBy;
@override@JsonKey() final  bool canAppeal;
@override final  AppealRecord? appeal;

/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RevokedClaimCopyWith<_RevokedClaim> get copyWith => __$RevokedClaimCopyWithImpl<_RevokedClaim>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RevokedClaimToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RevokedClaim&&(identical(other.taskId, taskId) || other.taskId == taskId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.kindLabel, kindLabel) || other.kindLabel == kindLabel)&&(identical(other.occurrence, occurrence) || other.occurrence == occurrence)&&(identical(other.state, state) || other.state == state)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.pointsDeducted, pointsDeducted) || other.pointsDeducted == pointsDeducted)&&(identical(other.revokedAt, revokedAt) || other.revokedAt == revokedAt)&&(identical(other.appealBy, appealBy) || other.appealBy == appealBy)&&(identical(other.canAppeal, canAppeal) || other.canAppeal == canAppeal)&&(identical(other.appeal, appeal) || other.appeal == appeal));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,taskId,kind,kindLabel,occurrence,state,reason,pointsDeducted,revokedAt,appealBy,canAppeal,appeal);

@override
String toString() {
  return 'RevokedClaim(taskId: $taskId, kind: $kind, kindLabel: $kindLabel, occurrence: $occurrence, state: $state, reason: $reason, pointsDeducted: $pointsDeducted, revokedAt: $revokedAt, appealBy: $appealBy, canAppeal: $canAppeal, appeal: $appeal)';
}


}

/// @nodoc
abstract mixin class _$RevokedClaimCopyWith<$Res> implements $RevokedClaimCopyWith<$Res> {
  factory _$RevokedClaimCopyWith(_RevokedClaim value, $Res Function(_RevokedClaim) _then) = __$RevokedClaimCopyWithImpl;
@override @useResult
$Res call({
 String taskId, String kind, String kindLabel, String occurrence, String state, String? reason, int pointsDeducted, String revokedAt, String appealBy, bool canAppeal, AppealRecord? appeal
});


@override $AppealRecordCopyWith<$Res>? get appeal;

}
/// @nodoc
class __$RevokedClaimCopyWithImpl<$Res>
    implements _$RevokedClaimCopyWith<$Res> {
  __$RevokedClaimCopyWithImpl(this._self, this._then);

  final _RevokedClaim _self;
  final $Res Function(_RevokedClaim) _then;

/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? taskId = null,Object? kind = null,Object? kindLabel = null,Object? occurrence = null,Object? state = null,Object? reason = freezed,Object? pointsDeducted = null,Object? revokedAt = null,Object? appealBy = null,Object? canAppeal = null,Object? appeal = freezed,}) {
  return _then(_RevokedClaim(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,kindLabel: null == kindLabel ? _self.kindLabel : kindLabel // ignore: cast_nullable_to_non_nullable
as String,occurrence: null == occurrence ? _self.occurrence : occurrence // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,pointsDeducted: null == pointsDeducted ? _self.pointsDeducted : pointsDeducted // ignore: cast_nullable_to_non_nullable
as int,revokedAt: null == revokedAt ? _self.revokedAt : revokedAt // ignore: cast_nullable_to_non_nullable
as String,appealBy: null == appealBy ? _self.appealBy : appealBy // ignore: cast_nullable_to_non_nullable
as String,canAppeal: null == canAppeal ? _self.canAppeal : canAppeal // ignore: cast_nullable_to_non_nullable
as bool,appeal: freezed == appeal ? _self.appeal : appeal // ignore: cast_nullable_to_non_nullable
as AppealRecord?,
  ));
}

/// Create a copy of RevokedClaim
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AppealRecordCopyWith<$Res>? get appeal {
    if (_self.appeal == null) {
    return null;
  }

  return $AppealRecordCopyWith<$Res>(_self.appeal!, (value) {
    return _then(_self.copyWith(appeal: value));
  });
}
}


/// @nodoc
mixin _$MyRevokedClaims {

 List<RevokedClaim> get claims; int get windowDays; int get decisionDays; int get authorityDays;
/// Create a copy of MyRevokedClaims
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyRevokedClaimsCopyWith<MyRevokedClaims> get copyWith => _$MyRevokedClaimsCopyWithImpl<MyRevokedClaims>(this as MyRevokedClaims, _$identity);

  /// Serializes this MyRevokedClaims to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyRevokedClaims&&const DeepCollectionEquality().equals(other.claims, claims)&&(identical(other.windowDays, windowDays) || other.windowDays == windowDays)&&(identical(other.decisionDays, decisionDays) || other.decisionDays == decisionDays)&&(identical(other.authorityDays, authorityDays) || other.authorityDays == authorityDays));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(claims),windowDays,decisionDays,authorityDays);

@override
String toString() {
  return 'MyRevokedClaims(claims: $claims, windowDays: $windowDays, decisionDays: $decisionDays, authorityDays: $authorityDays)';
}


}

/// @nodoc
abstract mixin class $MyRevokedClaimsCopyWith<$Res>  {
  factory $MyRevokedClaimsCopyWith(MyRevokedClaims value, $Res Function(MyRevokedClaims) _then) = _$MyRevokedClaimsCopyWithImpl;
@useResult
$Res call({
 List<RevokedClaim> claims, int windowDays, int decisionDays, int authorityDays
});




}
/// @nodoc
class _$MyRevokedClaimsCopyWithImpl<$Res>
    implements $MyRevokedClaimsCopyWith<$Res> {
  _$MyRevokedClaimsCopyWithImpl(this._self, this._then);

  final MyRevokedClaims _self;
  final $Res Function(MyRevokedClaims) _then;

/// Create a copy of MyRevokedClaims
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? claims = null,Object? windowDays = null,Object? decisionDays = null,Object? authorityDays = null,}) {
  return _then(_self.copyWith(
claims: null == claims ? _self.claims : claims // ignore: cast_nullable_to_non_nullable
as List<RevokedClaim>,windowDays: null == windowDays ? _self.windowDays : windowDays // ignore: cast_nullable_to_non_nullable
as int,decisionDays: null == decisionDays ? _self.decisionDays : decisionDays // ignore: cast_nullable_to_non_nullable
as int,authorityDays: null == authorityDays ? _self.authorityDays : authorityDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MyRevokedClaims].
extension MyRevokedClaimsPatterns on MyRevokedClaims {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyRevokedClaims value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyRevokedClaims() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyRevokedClaims value)  $default,){
final _that = this;
switch (_that) {
case _MyRevokedClaims():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyRevokedClaims value)?  $default,){
final _that = this;
switch (_that) {
case _MyRevokedClaims() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<RevokedClaim> claims,  int windowDays,  int decisionDays,  int authorityDays)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyRevokedClaims() when $default != null:
return $default(_that.claims,_that.windowDays,_that.decisionDays,_that.authorityDays);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<RevokedClaim> claims,  int windowDays,  int decisionDays,  int authorityDays)  $default,) {final _that = this;
switch (_that) {
case _MyRevokedClaims():
return $default(_that.claims,_that.windowDays,_that.decisionDays,_that.authorityDays);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<RevokedClaim> claims,  int windowDays,  int decisionDays,  int authorityDays)?  $default,) {final _that = this;
switch (_that) {
case _MyRevokedClaims() when $default != null:
return $default(_that.claims,_that.windowDays,_that.decisionDays,_that.authorityDays);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MyRevokedClaims implements MyRevokedClaims {
  const _MyRevokedClaims({final  List<RevokedClaim> claims = const <RevokedClaim>[], this.windowDays = 15, this.decisionDays = 15, this.authorityDays = 30}): _claims = claims;
  factory _MyRevokedClaims.fromJson(Map<String, dynamic> json) => _$MyRevokedClaimsFromJson(json);

 final  List<RevokedClaim> _claims;
@override@JsonKey() List<RevokedClaim> get claims {
  if (_claims is EqualUnmodifiableListView) return _claims;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_claims);
}

@override@JsonKey() final  int windowDays;
@override@JsonKey() final  int decisionDays;
@override@JsonKey() final  int authorityDays;

/// Create a copy of MyRevokedClaims
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyRevokedClaimsCopyWith<_MyRevokedClaims> get copyWith => __$MyRevokedClaimsCopyWithImpl<_MyRevokedClaims>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MyRevokedClaimsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyRevokedClaims&&const DeepCollectionEquality().equals(other._claims, _claims)&&(identical(other.windowDays, windowDays) || other.windowDays == windowDays)&&(identical(other.decisionDays, decisionDays) || other.decisionDays == decisionDays)&&(identical(other.authorityDays, authorityDays) || other.authorityDays == authorityDays));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_claims),windowDays,decisionDays,authorityDays);

@override
String toString() {
  return 'MyRevokedClaims(claims: $claims, windowDays: $windowDays, decisionDays: $decisionDays, authorityDays: $authorityDays)';
}


}

/// @nodoc
abstract mixin class _$MyRevokedClaimsCopyWith<$Res> implements $MyRevokedClaimsCopyWith<$Res> {
  factory _$MyRevokedClaimsCopyWith(_MyRevokedClaims value, $Res Function(_MyRevokedClaims) _then) = __$MyRevokedClaimsCopyWithImpl;
@override @useResult
$Res call({
 List<RevokedClaim> claims, int windowDays, int decisionDays, int authorityDays
});




}
/// @nodoc
class __$MyRevokedClaimsCopyWithImpl<$Res>
    implements _$MyRevokedClaimsCopyWith<$Res> {
  __$MyRevokedClaimsCopyWithImpl(this._self, this._then);

  final _MyRevokedClaims _self;
  final $Res Function(_MyRevokedClaims) _then;

/// Create a copy of MyRevokedClaims
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? claims = null,Object? windowDays = null,Object? decisionDays = null,Object? authorityDays = null,}) {
  return _then(_MyRevokedClaims(
claims: null == claims ? _self._claims : claims // ignore: cast_nullable_to_non_nullable
as List<RevokedClaim>,windowDays: null == windowDays ? _self.windowDays : windowDays // ignore: cast_nullable_to_non_nullable
as int,decisionDays: null == decisionDays ? _self.decisionDays : decisionDays // ignore: cast_nullable_to_non_nullable
as int,authorityDays: null == authorityDays ? _self.authorityDays : authorityDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
