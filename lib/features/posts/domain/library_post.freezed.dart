// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'library_post.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PostMetrics {

 int get impressions; int get comments; int get shares; int get reactions;
/// Create a copy of PostMetrics
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostMetricsCopyWith<PostMetrics> get copyWith => _$PostMetricsCopyWithImpl<PostMetrics>(this as PostMetrics, _$identity);

  /// Serializes this PostMetrics to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostMetrics&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.shares, shares) || other.shares == shares)&&(identical(other.reactions, reactions) || other.reactions == reactions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impressions,comments,shares,reactions);

@override
String toString() {
  return 'PostMetrics(impressions: $impressions, comments: $comments, shares: $shares, reactions: $reactions)';
}


}

/// @nodoc
abstract mixin class $PostMetricsCopyWith<$Res>  {
  factory $PostMetricsCopyWith(PostMetrics value, $Res Function(PostMetrics) _then) = _$PostMetricsCopyWithImpl;
@useResult
$Res call({
 int impressions, int comments, int shares, int reactions
});




}
/// @nodoc
class _$PostMetricsCopyWithImpl<$Res>
    implements $PostMetricsCopyWith<$Res> {
  _$PostMetricsCopyWithImpl(this._self, this._then);

  final PostMetrics _self;
  final $Res Function(PostMetrics) _then;

/// Create a copy of PostMetrics
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impressions = null,Object? comments = null,Object? shares = null,Object? reactions = null,}) {
  return _then(_self.copyWith(
impressions: null == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int,comments: null == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int,shares: null == shares ? _self.shares : shares // ignore: cast_nullable_to_non_nullable
as int,reactions: null == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PostMetrics].
extension PostMetricsPatterns on PostMetrics {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostMetrics value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostMetrics() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostMetrics value)  $default,){
final _that = this;
switch (_that) {
case _PostMetrics():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostMetrics value)?  $default,){
final _that = this;
switch (_that) {
case _PostMetrics() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int impressions,  int comments,  int shares,  int reactions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostMetrics() when $default != null:
return $default(_that.impressions,_that.comments,_that.shares,_that.reactions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int impressions,  int comments,  int shares,  int reactions)  $default,) {final _that = this;
switch (_that) {
case _PostMetrics():
return $default(_that.impressions,_that.comments,_that.shares,_that.reactions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int impressions,  int comments,  int shares,  int reactions)?  $default,) {final _that = this;
switch (_that) {
case _PostMetrics() when $default != null:
return $default(_that.impressions,_that.comments,_that.shares,_that.reactions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostMetrics implements PostMetrics {
  const _PostMetrics({this.impressions = 0, this.comments = 0, this.shares = 0, this.reactions = 0});
  factory _PostMetrics.fromJson(Map<String, dynamic> json) => _$PostMetricsFromJson(json);

@override@JsonKey() final  int impressions;
@override@JsonKey() final  int comments;
@override@JsonKey() final  int shares;
@override@JsonKey() final  int reactions;

/// Create a copy of PostMetrics
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostMetricsCopyWith<_PostMetrics> get copyWith => __$PostMetricsCopyWithImpl<_PostMetrics>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostMetricsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostMetrics&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.shares, shares) || other.shares == shares)&&(identical(other.reactions, reactions) || other.reactions == reactions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impressions,comments,shares,reactions);

@override
String toString() {
  return 'PostMetrics(impressions: $impressions, comments: $comments, shares: $shares, reactions: $reactions)';
}


}

/// @nodoc
abstract mixin class _$PostMetricsCopyWith<$Res> implements $PostMetricsCopyWith<$Res> {
  factory _$PostMetricsCopyWith(_PostMetrics value, $Res Function(_PostMetrics) _then) = __$PostMetricsCopyWithImpl;
@override @useResult
$Res call({
 int impressions, int comments, int shares, int reactions
});




}
/// @nodoc
class __$PostMetricsCopyWithImpl<$Res>
    implements _$PostMetricsCopyWith<$Res> {
  __$PostMetricsCopyWithImpl(this._self, this._then);

  final _PostMetrics _self;
  final $Res Function(_PostMetrics) _then;

/// Create a copy of PostMetrics
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impressions = null,Object? comments = null,Object? shares = null,Object? reactions = null,}) {
  return _then(_PostMetrics(
impressions: null == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int,comments: null == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int,shares: null == shares ? _self.shares : shares // ignore: cast_nullable_to_non_nullable
as int,reactions: null == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$PostAuthor {

 String get id; String? get profileName;
/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<PostAuthor> get copyWith => _$PostAuthorCopyWithImpl<PostAuthor>(this as PostAuthor, _$identity);

  /// Serializes this PostAuthor to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostAuthor&&(identical(other.id, id) || other.id == id)&&(identical(other.profileName, profileName) || other.profileName == profileName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,profileName);

@override
String toString() {
  return 'PostAuthor(id: $id, profileName: $profileName)';
}


}

/// @nodoc
abstract mixin class $PostAuthorCopyWith<$Res>  {
  factory $PostAuthorCopyWith(PostAuthor value, $Res Function(PostAuthor) _then) = _$PostAuthorCopyWithImpl;
@useResult
$Res call({
 String id, String? profileName
});




}
/// @nodoc
class _$PostAuthorCopyWithImpl<$Res>
    implements $PostAuthorCopyWith<$Res> {
  _$PostAuthorCopyWithImpl(this._self, this._then);

  final PostAuthor _self;
  final $Res Function(PostAuthor) _then;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? profileName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,profileName: freezed == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostAuthor].
extension PostAuthorPatterns on PostAuthor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostAuthor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostAuthor value)  $default,){
final _that = this;
switch (_that) {
case _PostAuthor():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostAuthor value)?  $default,){
final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? profileName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
return $default(_that.id,_that.profileName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? profileName)  $default,) {final _that = this;
switch (_that) {
case _PostAuthor():
return $default(_that.id,_that.profileName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? profileName)?  $default,) {final _that = this;
switch (_that) {
case _PostAuthor() when $default != null:
return $default(_that.id,_that.profileName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostAuthor implements PostAuthor {
  const _PostAuthor({required this.id, this.profileName});
  factory _PostAuthor.fromJson(Map<String, dynamic> json) => _$PostAuthorFromJson(json);

@override final  String id;
@override final  String? profileName;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostAuthorCopyWith<_PostAuthor> get copyWith => __$PostAuthorCopyWithImpl<_PostAuthor>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostAuthorToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostAuthor&&(identical(other.id, id) || other.id == id)&&(identical(other.profileName, profileName) || other.profileName == profileName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,profileName);

@override
String toString() {
  return 'PostAuthor(id: $id, profileName: $profileName)';
}


}

/// @nodoc
abstract mixin class _$PostAuthorCopyWith<$Res> implements $PostAuthorCopyWith<$Res> {
  factory _$PostAuthorCopyWith(_PostAuthor value, $Res Function(_PostAuthor) _then) = __$PostAuthorCopyWithImpl;
@override @useResult
$Res call({
 String id, String? profileName
});




}
/// @nodoc
class __$PostAuthorCopyWithImpl<$Res>
    implements _$PostAuthorCopyWith<$Res> {
  __$PostAuthorCopyWithImpl(this._self, this._then);

  final _PostAuthor _self;
  final $Res Function(_PostAuthor) _then;

/// Create a copy of PostAuthor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? profileName = freezed,}) {
  return _then(_PostAuthor(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,profileName: freezed == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PostFailure {

 String get kind;/// When it was stopped, when known.
 DateTime? get at;/// For a held post: the writing rules it still breaks, in words.
 List<String> get notes;@JsonKey(fromJson: _trueOnly) bool get noAccount;
/// Create a copy of PostFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostFailureCopyWith<PostFailure> get copyWith => _$PostFailureCopyWithImpl<PostFailure>(this as PostFailure, _$identity);

  /// Serializes this PostFailure to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostFailure&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.at, at) || other.at == at)&&const DeepCollectionEquality().equals(other.notes, notes)&&(identical(other.noAccount, noAccount) || other.noAccount == noAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,at,const DeepCollectionEquality().hash(notes),noAccount);

@override
String toString() {
  return 'PostFailure(kind: $kind, at: $at, notes: $notes, noAccount: $noAccount)';
}


}

/// @nodoc
abstract mixin class $PostFailureCopyWith<$Res>  {
  factory $PostFailureCopyWith(PostFailure value, $Res Function(PostFailure) _then) = _$PostFailureCopyWithImpl;
@useResult
$Res call({
 String kind, DateTime? at, List<String> notes,@JsonKey(fromJson: _trueOnly) bool noAccount
});




}
/// @nodoc
class _$PostFailureCopyWithImpl<$Res>
    implements $PostFailureCopyWith<$Res> {
  _$PostFailureCopyWithImpl(this._self, this._then);

  final PostFailure _self;
  final $Res Function(PostFailure) _then;

/// Create a copy of PostFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? at = freezed,Object? notes = null,Object? noAccount = null,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,at: freezed == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime?,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as List<String>,noAccount: null == noAccount ? _self.noAccount : noAccount // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PostFailure].
extension PostFailurePatterns on PostFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostFailure value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostFailure() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostFailure value)  $default,){
final _that = this;
switch (_that) {
case _PostFailure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostFailure value)?  $default,){
final _that = this;
switch (_that) {
case _PostFailure() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String kind,  DateTime? at,  List<String> notes, @JsonKey(fromJson: _trueOnly)  bool noAccount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostFailure() when $default != null:
return $default(_that.kind,_that.at,_that.notes,_that.noAccount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String kind,  DateTime? at,  List<String> notes, @JsonKey(fromJson: _trueOnly)  bool noAccount)  $default,) {final _that = this;
switch (_that) {
case _PostFailure():
return $default(_that.kind,_that.at,_that.notes,_that.noAccount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String kind,  DateTime? at,  List<String> notes, @JsonKey(fromJson: _trueOnly)  bool noAccount)?  $default,) {final _that = this;
switch (_that) {
case _PostFailure() when $default != null:
return $default(_that.kind,_that.at,_that.notes,_that.noAccount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostFailure implements PostFailure {
  const _PostFailure({this.kind = 'other', this.at, final  List<String> notes = const <String>[], @JsonKey(fromJson: _trueOnly) this.noAccount = false}): _notes = notes;
  factory _PostFailure.fromJson(Map<String, dynamic> json) => _$PostFailureFromJson(json);

@override@JsonKey() final  String kind;
/// When it was stopped, when known.
@override final  DateTime? at;
/// For a held post: the writing rules it still breaks, in words.
 final  List<String> _notes;
/// For a held post: the writing rules it still breaks, in words.
@override@JsonKey() List<String> get notes {
  if (_notes is EqualUnmodifiableListView) return _notes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_notes);
}

@override@JsonKey(fromJson: _trueOnly) final  bool noAccount;

/// Create a copy of PostFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostFailureCopyWith<_PostFailure> get copyWith => __$PostFailureCopyWithImpl<_PostFailure>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostFailureToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostFailure&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.at, at) || other.at == at)&&const DeepCollectionEquality().equals(other._notes, _notes)&&(identical(other.noAccount, noAccount) || other.noAccount == noAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,at,const DeepCollectionEquality().hash(_notes),noAccount);

@override
String toString() {
  return 'PostFailure(kind: $kind, at: $at, notes: $notes, noAccount: $noAccount)';
}


}

/// @nodoc
abstract mixin class _$PostFailureCopyWith<$Res> implements $PostFailureCopyWith<$Res> {
  factory _$PostFailureCopyWith(_PostFailure value, $Res Function(_PostFailure) _then) = __$PostFailureCopyWithImpl;
@override @useResult
$Res call({
 String kind, DateTime? at, List<String> notes,@JsonKey(fromJson: _trueOnly) bool noAccount
});




}
/// @nodoc
class __$PostFailureCopyWithImpl<$Res>
    implements _$PostFailureCopyWith<$Res> {
  __$PostFailureCopyWithImpl(this._self, this._then);

  final _PostFailure _self;
  final $Res Function(_PostFailure) _then;

/// Create a copy of PostFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? at = freezed,Object? notes = null,Object? noAccount = null,}) {
  return _then(_PostFailure(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,at: freezed == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime?,notes: null == notes ? _self._notes : notes // ignore: cast_nullable_to_non_nullable
as List<String>,noAccount: null == noAccount ? _self.noAccount : noAccount // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$PostMaterial {

 String get text; String get kind; DateTime? get addedAt;
/// Create a copy of PostMaterial
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostMaterialCopyWith<PostMaterial> get copyWith => _$PostMaterialCopyWithImpl<PostMaterial>(this as PostMaterial, _$identity);

  /// Serializes this PostMaterial to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostMaterial&&(identical(other.text, text) || other.text == text)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,kind,addedAt);

@override
String toString() {
  return 'PostMaterial(text: $text, kind: $kind, addedAt: $addedAt)';
}


}

/// @nodoc
abstract mixin class $PostMaterialCopyWith<$Res>  {
  factory $PostMaterialCopyWith(PostMaterial value, $Res Function(PostMaterial) _then) = _$PostMaterialCopyWithImpl;
@useResult
$Res call({
 String text, String kind, DateTime? addedAt
});




}
/// @nodoc
class _$PostMaterialCopyWithImpl<$Res>
    implements $PostMaterialCopyWith<$Res> {
  _$PostMaterialCopyWithImpl(this._self, this._then);

  final PostMaterial _self;
  final $Res Function(PostMaterial) _then;

/// Create a copy of PostMaterial
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? kind = null,Object? addedAt = freezed,}) {
  return _then(_self.copyWith(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,addedAt: freezed == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostMaterial].
extension PostMaterialPatterns on PostMaterial {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostMaterial value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostMaterial() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostMaterial value)  $default,){
final _that = this;
switch (_that) {
case _PostMaterial():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostMaterial value)?  $default,){
final _that = this;
switch (_that) {
case _PostMaterial() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  String kind,  DateTime? addedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostMaterial() when $default != null:
return $default(_that.text,_that.kind,_that.addedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  String kind,  DateTime? addedAt)  $default,) {final _that = this;
switch (_that) {
case _PostMaterial():
return $default(_that.text,_that.kind,_that.addedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  String kind,  DateTime? addedAt)?  $default,) {final _that = this;
switch (_that) {
case _PostMaterial() when $default != null:
return $default(_that.text,_that.kind,_that.addedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostMaterial implements PostMaterial {
  const _PostMaterial({this.text = '', this.kind = '', this.addedAt});
  factory _PostMaterial.fromJson(Map<String, dynamic> json) => _$PostMaterialFromJson(json);

@override@JsonKey() final  String text;
@override@JsonKey() final  String kind;
@override final  DateTime? addedAt;

/// Create a copy of PostMaterial
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostMaterialCopyWith<_PostMaterial> get copyWith => __$PostMaterialCopyWithImpl<_PostMaterial>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostMaterialToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostMaterial&&(identical(other.text, text) || other.text == text)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.addedAt, addedAt) || other.addedAt == addedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,text,kind,addedAt);

@override
String toString() {
  return 'PostMaterial(text: $text, kind: $kind, addedAt: $addedAt)';
}


}

/// @nodoc
abstract mixin class _$PostMaterialCopyWith<$Res> implements $PostMaterialCopyWith<$Res> {
  factory _$PostMaterialCopyWith(_PostMaterial value, $Res Function(_PostMaterial) _then) = __$PostMaterialCopyWithImpl;
@override @useResult
$Res call({
 String text, String kind, DateTime? addedAt
});




}
/// @nodoc
class __$PostMaterialCopyWithImpl<$Res>
    implements _$PostMaterialCopyWith<$Res> {
  __$PostMaterialCopyWithImpl(this._self, this._then);

  final _PostMaterial _self;
  final $Res Function(_PostMaterial) _then;

/// Create a copy of PostMaterial
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? kind = null,Object? addedAt = freezed,}) {
  return _then(_PostMaterial(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,addedAt: freezed == addedAt ? _self.addedAt : addedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$PostReview {

 bool get ok; List<String> get errors; List<String> get warnings;@JsonKey(fromJson: _trueOnly) bool get refined;
/// Create a copy of PostReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostReviewCopyWith<PostReview> get copyWith => _$PostReviewCopyWithImpl<PostReview>(this as PostReview, _$identity);

  /// Serializes this PostReview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostReview&&(identical(other.ok, ok) || other.ok == ok)&&const DeepCollectionEquality().equals(other.errors, errors)&&const DeepCollectionEquality().equals(other.warnings, warnings)&&(identical(other.refined, refined) || other.refined == refined));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,const DeepCollectionEquality().hash(errors),const DeepCollectionEquality().hash(warnings),refined);

@override
String toString() {
  return 'PostReview(ok: $ok, errors: $errors, warnings: $warnings, refined: $refined)';
}


}

/// @nodoc
abstract mixin class $PostReviewCopyWith<$Res>  {
  factory $PostReviewCopyWith(PostReview value, $Res Function(PostReview) _then) = _$PostReviewCopyWithImpl;
@useResult
$Res call({
 bool ok, List<String> errors, List<String> warnings,@JsonKey(fromJson: _trueOnly) bool refined
});




}
/// @nodoc
class _$PostReviewCopyWithImpl<$Res>
    implements $PostReviewCopyWith<$Res> {
  _$PostReviewCopyWithImpl(this._self, this._then);

  final PostReview _self;
  final $Res Function(PostReview) _then;

/// Create a copy of PostReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? errors = null,Object? warnings = null,Object? refined = null,}) {
  return _then(_self.copyWith(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,errors: null == errors ? _self.errors : errors // ignore: cast_nullable_to_non_nullable
as List<String>,warnings: null == warnings ? _self.warnings : warnings // ignore: cast_nullable_to_non_nullable
as List<String>,refined: null == refined ? _self.refined : refined // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PostReview].
extension PostReviewPatterns on PostReview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostReview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostReview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostReview value)  $default,){
final _that = this;
switch (_that) {
case _PostReview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostReview value)?  $default,){
final _that = this;
switch (_that) {
case _PostReview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok,  List<String> errors,  List<String> warnings, @JsonKey(fromJson: _trueOnly)  bool refined)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostReview() when $default != null:
return $default(_that.ok,_that.errors,_that.warnings,_that.refined);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok,  List<String> errors,  List<String> warnings, @JsonKey(fromJson: _trueOnly)  bool refined)  $default,) {final _that = this;
switch (_that) {
case _PostReview():
return $default(_that.ok,_that.errors,_that.warnings,_that.refined);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok,  List<String> errors,  List<String> warnings, @JsonKey(fromJson: _trueOnly)  bool refined)?  $default,) {final _that = this;
switch (_that) {
case _PostReview() when $default != null:
return $default(_that.ok,_that.errors,_that.warnings,_that.refined);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostReview implements PostReview {
  const _PostReview({this.ok = false, final  List<String> errors = const <String>[], final  List<String> warnings = const <String>[], @JsonKey(fromJson: _trueOnly) this.refined = false}): _errors = errors,_warnings = warnings;
  factory _PostReview.fromJson(Map<String, dynamic> json) => _$PostReviewFromJson(json);

@override@JsonKey() final  bool ok;
 final  List<String> _errors;
@override@JsonKey() List<String> get errors {
  if (_errors is EqualUnmodifiableListView) return _errors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_errors);
}

 final  List<String> _warnings;
@override@JsonKey() List<String> get warnings {
  if (_warnings is EqualUnmodifiableListView) return _warnings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_warnings);
}

@override@JsonKey(fromJson: _trueOnly) final  bool refined;

/// Create a copy of PostReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostReviewCopyWith<_PostReview> get copyWith => __$PostReviewCopyWithImpl<_PostReview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostReviewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostReview&&(identical(other.ok, ok) || other.ok == ok)&&const DeepCollectionEquality().equals(other._errors, _errors)&&const DeepCollectionEquality().equals(other._warnings, _warnings)&&(identical(other.refined, refined) || other.refined == refined));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,const DeepCollectionEquality().hash(_errors),const DeepCollectionEquality().hash(_warnings),refined);

@override
String toString() {
  return 'PostReview(ok: $ok, errors: $errors, warnings: $warnings, refined: $refined)';
}


}

/// @nodoc
abstract mixin class _$PostReviewCopyWith<$Res> implements $PostReviewCopyWith<$Res> {
  factory _$PostReviewCopyWith(_PostReview value, $Res Function(_PostReview) _then) = __$PostReviewCopyWithImpl;
@override @useResult
$Res call({
 bool ok, List<String> errors, List<String> warnings,@JsonKey(fromJson: _trueOnly) bool refined
});




}
/// @nodoc
class __$PostReviewCopyWithImpl<$Res>
    implements _$PostReviewCopyWith<$Res> {
  __$PostReviewCopyWithImpl(this._self, this._then);

  final _PostReview _self;
  final $Res Function(_PostReview) _then;

/// Create a copy of PostReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? errors = null,Object? warnings = null,Object? refined = null,}) {
  return _then(_PostReview(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,errors: null == errors ? _self._errors : errors // ignore: cast_nullable_to_non_nullable
as List<String>,warnings: null == warnings ? _self._warnings : warnings // ignore: cast_nullable_to_non_nullable
as List<String>,refined: null == refined ? _self.refined : refined // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$PostPlannedSlot {

 int get weekNumber; int get dayIndex;
/// Create a copy of PostPlannedSlot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostPlannedSlotCopyWith<PostPlannedSlot> get copyWith => _$PostPlannedSlotCopyWithImpl<PostPlannedSlot>(this as PostPlannedSlot, _$identity);

  /// Serializes this PostPlannedSlot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostPlannedSlot&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.dayIndex, dayIndex) || other.dayIndex == dayIndex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,weekNumber,dayIndex);

@override
String toString() {
  return 'PostPlannedSlot(weekNumber: $weekNumber, dayIndex: $dayIndex)';
}


}

/// @nodoc
abstract mixin class $PostPlannedSlotCopyWith<$Res>  {
  factory $PostPlannedSlotCopyWith(PostPlannedSlot value, $Res Function(PostPlannedSlot) _then) = _$PostPlannedSlotCopyWithImpl;
@useResult
$Res call({
 int weekNumber, int dayIndex
});




}
/// @nodoc
class _$PostPlannedSlotCopyWithImpl<$Res>
    implements $PostPlannedSlotCopyWith<$Res> {
  _$PostPlannedSlotCopyWithImpl(this._self, this._then);

  final PostPlannedSlot _self;
  final $Res Function(PostPlannedSlot) _then;

/// Create a copy of PostPlannedSlot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weekNumber = null,Object? dayIndex = null,}) {
  return _then(_self.copyWith(
weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PostPlannedSlot].
extension PostPlannedSlotPatterns on PostPlannedSlot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostPlannedSlot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostPlannedSlot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostPlannedSlot value)  $default,){
final _that = this;
switch (_that) {
case _PostPlannedSlot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostPlannedSlot value)?  $default,){
final _that = this;
switch (_that) {
case _PostPlannedSlot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int weekNumber,  int dayIndex)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostPlannedSlot() when $default != null:
return $default(_that.weekNumber,_that.dayIndex);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int weekNumber,  int dayIndex)  $default,) {final _that = this;
switch (_that) {
case _PostPlannedSlot():
return $default(_that.weekNumber,_that.dayIndex);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int weekNumber,  int dayIndex)?  $default,) {final _that = this;
switch (_that) {
case _PostPlannedSlot() when $default != null:
return $default(_that.weekNumber,_that.dayIndex);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostPlannedSlot implements PostPlannedSlot {
  const _PostPlannedSlot({required this.weekNumber, required this.dayIndex});
  factory _PostPlannedSlot.fromJson(Map<String, dynamic> json) => _$PostPlannedSlotFromJson(json);

@override final  int weekNumber;
@override final  int dayIndex;

/// Create a copy of PostPlannedSlot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostPlannedSlotCopyWith<_PostPlannedSlot> get copyWith => __$PostPlannedSlotCopyWithImpl<_PostPlannedSlot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostPlannedSlotToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostPlannedSlot&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.dayIndex, dayIndex) || other.dayIndex == dayIndex));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,weekNumber,dayIndex);

@override
String toString() {
  return 'PostPlannedSlot(weekNumber: $weekNumber, dayIndex: $dayIndex)';
}


}

/// @nodoc
abstract mixin class _$PostPlannedSlotCopyWith<$Res> implements $PostPlannedSlotCopyWith<$Res> {
  factory _$PostPlannedSlotCopyWith(_PostPlannedSlot value, $Res Function(_PostPlannedSlot) _then) = __$PostPlannedSlotCopyWithImpl;
@override @useResult
$Res call({
 int weekNumber, int dayIndex
});




}
/// @nodoc
class __$PostPlannedSlotCopyWithImpl<$Res>
    implements _$PostPlannedSlotCopyWith<$Res> {
  __$PostPlannedSlotCopyWithImpl(this._self, this._then);

  final _PostPlannedSlot _self;
  final $Res Function(_PostPlannedSlot) _then;

/// Create a copy of PostPlannedSlot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? weekNumber = null,Object? dayIndex = null,}) {
  return _then(_PostPlannedSlot(
weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$PostReach {

 int? get impressions; int? get reactions; int? get comments; int? get reposts;
/// Create a copy of PostReach
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostReachCopyWith<PostReach> get copyWith => _$PostReachCopyWithImpl<PostReach>(this as PostReach, _$identity);

  /// Serializes this PostReach to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostReach&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.reactions, reactions) || other.reactions == reactions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.reposts, reposts) || other.reposts == reposts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impressions,reactions,comments,reposts);

@override
String toString() {
  return 'PostReach(impressions: $impressions, reactions: $reactions, comments: $comments, reposts: $reposts)';
}


}

/// @nodoc
abstract mixin class $PostReachCopyWith<$Res>  {
  factory $PostReachCopyWith(PostReach value, $Res Function(PostReach) _then) = _$PostReachCopyWithImpl;
@useResult
$Res call({
 int? impressions, int? reactions, int? comments, int? reposts
});




}
/// @nodoc
class _$PostReachCopyWithImpl<$Res>
    implements $PostReachCopyWith<$Res> {
  _$PostReachCopyWithImpl(this._self, this._then);

  final PostReach _self;
  final $Res Function(PostReach) _then;

/// Create a copy of PostReach
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? impressions = freezed,Object? reactions = freezed,Object? comments = freezed,Object? reposts = freezed,}) {
  return _then(_self.copyWith(
impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,reactions: freezed == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,reposts: freezed == reposts ? _self.reposts : reposts // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [PostReach].
extension PostReachPatterns on PostReach {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostReach value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostReach() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostReach value)  $default,){
final _that = this;
switch (_that) {
case _PostReach():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostReach value)?  $default,){
final _that = this;
switch (_that) {
case _PostReach() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? impressions,  int? reactions,  int? comments,  int? reposts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostReach() when $default != null:
return $default(_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? impressions,  int? reactions,  int? comments,  int? reposts)  $default,) {final _that = this;
switch (_that) {
case _PostReach():
return $default(_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? impressions,  int? reactions,  int? comments,  int? reposts)?  $default,) {final _that = this;
switch (_that) {
case _PostReach() when $default != null:
return $default(_that.impressions,_that.reactions,_that.comments,_that.reposts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PostReach implements PostReach {
  const _PostReach({this.impressions, this.reactions, this.comments, this.reposts});
  factory _PostReach.fromJson(Map<String, dynamic> json) => _$PostReachFromJson(json);

@override final  int? impressions;
@override final  int? reactions;
@override final  int? comments;
@override final  int? reposts;

/// Create a copy of PostReach
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostReachCopyWith<_PostReach> get copyWith => __$PostReachCopyWithImpl<_PostReach>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PostReachToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostReach&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.reactions, reactions) || other.reactions == reactions)&&(identical(other.comments, comments) || other.comments == comments)&&(identical(other.reposts, reposts) || other.reposts == reposts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,impressions,reactions,comments,reposts);

@override
String toString() {
  return 'PostReach(impressions: $impressions, reactions: $reactions, comments: $comments, reposts: $reposts)';
}


}

/// @nodoc
abstract mixin class _$PostReachCopyWith<$Res> implements $PostReachCopyWith<$Res> {
  factory _$PostReachCopyWith(_PostReach value, $Res Function(_PostReach) _then) = __$PostReachCopyWithImpl;
@override @useResult
$Res call({
 int? impressions, int? reactions, int? comments, int? reposts
});




}
/// @nodoc
class __$PostReachCopyWithImpl<$Res>
    implements _$PostReachCopyWith<$Res> {
  __$PostReachCopyWithImpl(this._self, this._then);

  final _PostReach _self;
  final $Res Function(_PostReach) _then;

/// Create a copy of PostReach
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? impressions = freezed,Object? reactions = freezed,Object? comments = freezed,Object? reposts = freezed,}) {
  return _then(_PostReach(
impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,reactions: freezed == reactions ? _self.reactions : reactions // ignore: cast_nullable_to_non_nullable
as int?,comments: freezed == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as int?,reposts: freezed == reposts ? _self.reposts : reposts // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$LibraryPost {

 String get id; String? get title; String get content; String? get imageUrl;/// The ~5–15 KB thumbnail the upload pipeline writes. Prefer it in a list;
/// a library of 50 rows must not pull 50 LinkedIn-sized artifacts.
 String? get imageThumbUrl; List<String> get imageUrls;@JsonKey(unknownEnumValue: PostLibraryStatus.draft) PostLibraryStatus get status; String? get linkedinUrl; DateTime get createdAt; DateTime? get updatedAt; DateTime? get publishedAt; DateTime? get scheduledFor; PostMetrics? get metrics;/// Detail payload only.
 PostAuthor? get account;/// Detail payload only: the user edited the text themselves. The publish
/// gate passes an edited playbook post as it is, so its review is advice,
/// not a hold — and "Fix with AI" would rewrite the user's own words.
@JsonKey(fromJson: _trueOnly) bool get contentEdited;/// Detail payload only: Plexa wrote it (the meta line's "Written by
/// Plexa on …", as the web's post page says).
@JsonKey(fromJson: _trueOnly) bool get aiWritten;/// Detail payload only: why a `failed` post did not go out.
 PostFailure? get failure;/// Detail payload only: the material it was written from.
 List<PostMaterial> get writtenFrom;/// Detail payload only: the stored review of the text it holds.
 PostReview? get review;/// Detail payload only: the planner day it fills, if any.
 PostPlannedSlot? get plannedSlot;/// Detail payload only: the figures the user typed, and when they were
/// true (null when none were typed).
 PostReach? get reach; DateTime? get reachMeasuredAt;/// Detail payload only: the LinkedIn poll a poll-format post carries.
@JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson) PostPoll? get poll;
/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LibraryPostCopyWith<LibraryPost> get copyWith => _$LibraryPostCopyWithImpl<LibraryPost>(this as LibraryPost, _$identity);

  /// Serializes this LibraryPost to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LibraryPost&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.content, content) || other.content == content)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.imageThumbUrl, imageThumbUrl) || other.imageThumbUrl == imageThumbUrl)&&const DeepCollectionEquality().equals(other.imageUrls, imageUrls)&&(identical(other.status, status) || other.status == status)&&(identical(other.linkedinUrl, linkedinUrl) || other.linkedinUrl == linkedinUrl)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&(identical(other.metrics, metrics) || other.metrics == metrics)&&(identical(other.account, account) || other.account == account)&&(identical(other.contentEdited, contentEdited) || other.contentEdited == contentEdited)&&(identical(other.aiWritten, aiWritten) || other.aiWritten == aiWritten)&&(identical(other.failure, failure) || other.failure == failure)&&const DeepCollectionEquality().equals(other.writtenFrom, writtenFrom)&&(identical(other.review, review) || other.review == review)&&(identical(other.plannedSlot, plannedSlot) || other.plannedSlot == plannedSlot)&&(identical(other.reach, reach) || other.reach == reach)&&(identical(other.reachMeasuredAt, reachMeasuredAt) || other.reachMeasuredAt == reachMeasuredAt)&&(identical(other.poll, poll) || other.poll == poll));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,content,imageUrl,imageThumbUrl,const DeepCollectionEquality().hash(imageUrls),status,linkedinUrl,createdAt,updatedAt,publishedAt,scheduledFor,metrics,account,contentEdited,aiWritten,failure,const DeepCollectionEquality().hash(writtenFrom),review,plannedSlot,reach,reachMeasuredAt,poll]);

@override
String toString() {
  return 'LibraryPost(id: $id, title: $title, content: $content, imageUrl: $imageUrl, imageThumbUrl: $imageThumbUrl, imageUrls: $imageUrls, status: $status, linkedinUrl: $linkedinUrl, createdAt: $createdAt, updatedAt: $updatedAt, publishedAt: $publishedAt, scheduledFor: $scheduledFor, metrics: $metrics, account: $account, contentEdited: $contentEdited, aiWritten: $aiWritten, failure: $failure, writtenFrom: $writtenFrom, review: $review, plannedSlot: $plannedSlot, reach: $reach, reachMeasuredAt: $reachMeasuredAt, poll: $poll)';
}


}

/// @nodoc
abstract mixin class $LibraryPostCopyWith<$Res>  {
  factory $LibraryPostCopyWith(LibraryPost value, $Res Function(LibraryPost) _then) = _$LibraryPostCopyWithImpl;
@useResult
$Res call({
 String id, String? title, String content, String? imageUrl, String? imageThumbUrl, List<String> imageUrls,@JsonKey(unknownEnumValue: PostLibraryStatus.draft) PostLibraryStatus status, String? linkedinUrl, DateTime createdAt, DateTime? updatedAt, DateTime? publishedAt, DateTime? scheduledFor, PostMetrics? metrics, PostAuthor? account,@JsonKey(fromJson: _trueOnly) bool contentEdited,@JsonKey(fromJson: _trueOnly) bool aiWritten, PostFailure? failure, List<PostMaterial> writtenFrom, PostReview? review, PostPlannedSlot? plannedSlot, PostReach? reach, DateTime? reachMeasuredAt,@JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson) PostPoll? poll
});


$PostMetricsCopyWith<$Res>? get metrics;$PostAuthorCopyWith<$Res>? get account;$PostFailureCopyWith<$Res>? get failure;$PostReviewCopyWith<$Res>? get review;$PostPlannedSlotCopyWith<$Res>? get plannedSlot;$PostReachCopyWith<$Res>? get reach;

}
/// @nodoc
class _$LibraryPostCopyWithImpl<$Res>
    implements $LibraryPostCopyWith<$Res> {
  _$LibraryPostCopyWithImpl(this._self, this._then);

  final LibraryPost _self;
  final $Res Function(LibraryPost) _then;

/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = freezed,Object? content = null,Object? imageUrl = freezed,Object? imageThumbUrl = freezed,Object? imageUrls = null,Object? status = null,Object? linkedinUrl = freezed,Object? createdAt = null,Object? updatedAt = freezed,Object? publishedAt = freezed,Object? scheduledFor = freezed,Object? metrics = freezed,Object? account = freezed,Object? contentEdited = null,Object? aiWritten = null,Object? failure = freezed,Object? writtenFrom = null,Object? review = freezed,Object? plannedSlot = freezed,Object? reach = freezed,Object? reachMeasuredAt = freezed,Object? poll = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,imageThumbUrl: freezed == imageThumbUrl ? _self.imageThumbUrl : imageThumbUrl // ignore: cast_nullable_to_non_nullable
as String?,imageUrls: null == imageUrls ? _self.imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PostLibraryStatus,linkedinUrl: freezed == linkedinUrl ? _self.linkedinUrl : linkedinUrl // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime?,metrics: freezed == metrics ? _self.metrics : metrics // ignore: cast_nullable_to_non_nullable
as PostMetrics?,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as PostAuthor?,contentEdited: null == contentEdited ? _self.contentEdited : contentEdited // ignore: cast_nullable_to_non_nullable
as bool,aiWritten: null == aiWritten ? _self.aiWritten : aiWritten // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as PostFailure?,writtenFrom: null == writtenFrom ? _self.writtenFrom : writtenFrom // ignore: cast_nullable_to_non_nullable
as List<PostMaterial>,review: freezed == review ? _self.review : review // ignore: cast_nullable_to_non_nullable
as PostReview?,plannedSlot: freezed == plannedSlot ? _self.plannedSlot : plannedSlot // ignore: cast_nullable_to_non_nullable
as PostPlannedSlot?,reach: freezed == reach ? _self.reach : reach // ignore: cast_nullable_to_non_nullable
as PostReach?,reachMeasuredAt: freezed == reachMeasuredAt ? _self.reachMeasuredAt : reachMeasuredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,poll: freezed == poll ? _self.poll : poll // ignore: cast_nullable_to_non_nullable
as PostPoll?,
  ));
}
/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostMetricsCopyWith<$Res>? get metrics {
    if (_self.metrics == null) {
    return null;
  }

  return $PostMetricsCopyWith<$Res>(_self.metrics!, (value) {
    return _then(_self.copyWith(metrics: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $PostAuthorCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $PostFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostReviewCopyWith<$Res>? get review {
    if (_self.review == null) {
    return null;
  }

  return $PostReviewCopyWith<$Res>(_self.review!, (value) {
    return _then(_self.copyWith(review: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostPlannedSlotCopyWith<$Res>? get plannedSlot {
    if (_self.plannedSlot == null) {
    return null;
  }

  return $PostPlannedSlotCopyWith<$Res>(_self.plannedSlot!, (value) {
    return _then(_self.copyWith(plannedSlot: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostReachCopyWith<$Res>? get reach {
    if (_self.reach == null) {
    return null;
  }

  return $PostReachCopyWith<$Res>(_self.reach!, (value) {
    return _then(_self.copyWith(reach: value));
  });
}
}


/// Adds pattern-matching-related methods to [LibraryPost].
extension LibraryPostPatterns on LibraryPost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LibraryPost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LibraryPost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LibraryPost value)  $default,){
final _that = this;
switch (_that) {
case _LibraryPost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LibraryPost value)?  $default,){
final _that = this;
switch (_that) {
case _LibraryPost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? title,  String content,  String? imageUrl,  String? imageThumbUrl,  List<String> imageUrls, @JsonKey(unknownEnumValue: PostLibraryStatus.draft)  PostLibraryStatus status,  String? linkedinUrl,  DateTime createdAt,  DateTime? updatedAt,  DateTime? publishedAt,  DateTime? scheduledFor,  PostMetrics? metrics,  PostAuthor? account, @JsonKey(fromJson: _trueOnly)  bool contentEdited, @JsonKey(fromJson: _trueOnly)  bool aiWritten,  PostFailure? failure,  List<PostMaterial> writtenFrom,  PostReview? review,  PostPlannedSlot? plannedSlot,  PostReach? reach,  DateTime? reachMeasuredAt, @JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson)  PostPoll? poll)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LibraryPost() when $default != null:
return $default(_that.id,_that.title,_that.content,_that.imageUrl,_that.imageThumbUrl,_that.imageUrls,_that.status,_that.linkedinUrl,_that.createdAt,_that.updatedAt,_that.publishedAt,_that.scheduledFor,_that.metrics,_that.account,_that.contentEdited,_that.aiWritten,_that.failure,_that.writtenFrom,_that.review,_that.plannedSlot,_that.reach,_that.reachMeasuredAt,_that.poll);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? title,  String content,  String? imageUrl,  String? imageThumbUrl,  List<String> imageUrls, @JsonKey(unknownEnumValue: PostLibraryStatus.draft)  PostLibraryStatus status,  String? linkedinUrl,  DateTime createdAt,  DateTime? updatedAt,  DateTime? publishedAt,  DateTime? scheduledFor,  PostMetrics? metrics,  PostAuthor? account, @JsonKey(fromJson: _trueOnly)  bool contentEdited, @JsonKey(fromJson: _trueOnly)  bool aiWritten,  PostFailure? failure,  List<PostMaterial> writtenFrom,  PostReview? review,  PostPlannedSlot? plannedSlot,  PostReach? reach,  DateTime? reachMeasuredAt, @JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson)  PostPoll? poll)  $default,) {final _that = this;
switch (_that) {
case _LibraryPost():
return $default(_that.id,_that.title,_that.content,_that.imageUrl,_that.imageThumbUrl,_that.imageUrls,_that.status,_that.linkedinUrl,_that.createdAt,_that.updatedAt,_that.publishedAt,_that.scheduledFor,_that.metrics,_that.account,_that.contentEdited,_that.aiWritten,_that.failure,_that.writtenFrom,_that.review,_that.plannedSlot,_that.reach,_that.reachMeasuredAt,_that.poll);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? title,  String content,  String? imageUrl,  String? imageThumbUrl,  List<String> imageUrls, @JsonKey(unknownEnumValue: PostLibraryStatus.draft)  PostLibraryStatus status,  String? linkedinUrl,  DateTime createdAt,  DateTime? updatedAt,  DateTime? publishedAt,  DateTime? scheduledFor,  PostMetrics? metrics,  PostAuthor? account, @JsonKey(fromJson: _trueOnly)  bool contentEdited, @JsonKey(fromJson: _trueOnly)  bool aiWritten,  PostFailure? failure,  List<PostMaterial> writtenFrom,  PostReview? review,  PostPlannedSlot? plannedSlot,  PostReach? reach,  DateTime? reachMeasuredAt, @JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson)  PostPoll? poll)?  $default,) {final _that = this;
switch (_that) {
case _LibraryPost() when $default != null:
return $default(_that.id,_that.title,_that.content,_that.imageUrl,_that.imageThumbUrl,_that.imageUrls,_that.status,_that.linkedinUrl,_that.createdAt,_that.updatedAt,_that.publishedAt,_that.scheduledFor,_that.metrics,_that.account,_that.contentEdited,_that.aiWritten,_that.failure,_that.writtenFrom,_that.review,_that.plannedSlot,_that.reach,_that.reachMeasuredAt,_that.poll);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LibraryPost extends LibraryPost {
  const _LibraryPost({required this.id, this.title, this.content = '', this.imageUrl, this.imageThumbUrl, final  List<String> imageUrls = const <String>[], @JsonKey(unknownEnumValue: PostLibraryStatus.draft) this.status = PostLibraryStatus.draft, this.linkedinUrl, required this.createdAt, this.updatedAt, this.publishedAt, this.scheduledFor, this.metrics, this.account, @JsonKey(fromJson: _trueOnly) this.contentEdited = false, @JsonKey(fromJson: _trueOnly) this.aiWritten = false, this.failure, final  List<PostMaterial> writtenFrom = const <PostMaterial>[], this.review, this.plannedSlot, this.reach, this.reachMeasuredAt, @JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson) this.poll}): _imageUrls = imageUrls,_writtenFrom = writtenFrom,super._();
  factory _LibraryPost.fromJson(Map<String, dynamic> json) => _$LibraryPostFromJson(json);

@override final  String id;
@override final  String? title;
@override@JsonKey() final  String content;
@override final  String? imageUrl;
/// The ~5–15 KB thumbnail the upload pipeline writes. Prefer it in a list;
/// a library of 50 rows must not pull 50 LinkedIn-sized artifacts.
@override final  String? imageThumbUrl;
 final  List<String> _imageUrls;
@override@JsonKey() List<String> get imageUrls {
  if (_imageUrls is EqualUnmodifiableListView) return _imageUrls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_imageUrls);
}

@override@JsonKey(unknownEnumValue: PostLibraryStatus.draft) final  PostLibraryStatus status;
@override final  String? linkedinUrl;
@override final  DateTime createdAt;
@override final  DateTime? updatedAt;
@override final  DateTime? publishedAt;
@override final  DateTime? scheduledFor;
@override final  PostMetrics? metrics;
/// Detail payload only.
@override final  PostAuthor? account;
/// Detail payload only: the user edited the text themselves. The publish
/// gate passes an edited playbook post as it is, so its review is advice,
/// not a hold — and "Fix with AI" would rewrite the user's own words.
@override@JsonKey(fromJson: _trueOnly) final  bool contentEdited;
/// Detail payload only: Plexa wrote it (the meta line's "Written by
/// Plexa on …", as the web's post page says).
@override@JsonKey(fromJson: _trueOnly) final  bool aiWritten;
/// Detail payload only: why a `failed` post did not go out.
@override final  PostFailure? failure;
/// Detail payload only: the material it was written from.
 final  List<PostMaterial> _writtenFrom;
/// Detail payload only: the material it was written from.
@override@JsonKey() List<PostMaterial> get writtenFrom {
  if (_writtenFrom is EqualUnmodifiableListView) return _writtenFrom;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_writtenFrom);
}

/// Detail payload only: the stored review of the text it holds.
@override final  PostReview? review;
/// Detail payload only: the planner day it fills, if any.
@override final  PostPlannedSlot? plannedSlot;
/// Detail payload only: the figures the user typed, and when they were
/// true (null when none were typed).
@override final  PostReach? reach;
@override final  DateTime? reachMeasuredAt;
/// Detail payload only: the LinkedIn poll a poll-format post carries.
@override@JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson) final  PostPoll? poll;

/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LibraryPostCopyWith<_LibraryPost> get copyWith => __$LibraryPostCopyWithImpl<_LibraryPost>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LibraryPostToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LibraryPost&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.content, content) || other.content == content)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.imageThumbUrl, imageThumbUrl) || other.imageThumbUrl == imageThumbUrl)&&const DeepCollectionEquality().equals(other._imageUrls, _imageUrls)&&(identical(other.status, status) || other.status == status)&&(identical(other.linkedinUrl, linkedinUrl) || other.linkedinUrl == linkedinUrl)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&(identical(other.metrics, metrics) || other.metrics == metrics)&&(identical(other.account, account) || other.account == account)&&(identical(other.contentEdited, contentEdited) || other.contentEdited == contentEdited)&&(identical(other.aiWritten, aiWritten) || other.aiWritten == aiWritten)&&(identical(other.failure, failure) || other.failure == failure)&&const DeepCollectionEquality().equals(other._writtenFrom, _writtenFrom)&&(identical(other.review, review) || other.review == review)&&(identical(other.plannedSlot, plannedSlot) || other.plannedSlot == plannedSlot)&&(identical(other.reach, reach) || other.reach == reach)&&(identical(other.reachMeasuredAt, reachMeasuredAt) || other.reachMeasuredAt == reachMeasuredAt)&&(identical(other.poll, poll) || other.poll == poll));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,title,content,imageUrl,imageThumbUrl,const DeepCollectionEquality().hash(_imageUrls),status,linkedinUrl,createdAt,updatedAt,publishedAt,scheduledFor,metrics,account,contentEdited,aiWritten,failure,const DeepCollectionEquality().hash(_writtenFrom),review,plannedSlot,reach,reachMeasuredAt,poll]);

@override
String toString() {
  return 'LibraryPost(id: $id, title: $title, content: $content, imageUrl: $imageUrl, imageThumbUrl: $imageThumbUrl, imageUrls: $imageUrls, status: $status, linkedinUrl: $linkedinUrl, createdAt: $createdAt, updatedAt: $updatedAt, publishedAt: $publishedAt, scheduledFor: $scheduledFor, metrics: $metrics, account: $account, contentEdited: $contentEdited, aiWritten: $aiWritten, failure: $failure, writtenFrom: $writtenFrom, review: $review, plannedSlot: $plannedSlot, reach: $reach, reachMeasuredAt: $reachMeasuredAt, poll: $poll)';
}


}

/// @nodoc
abstract mixin class _$LibraryPostCopyWith<$Res> implements $LibraryPostCopyWith<$Res> {
  factory _$LibraryPostCopyWith(_LibraryPost value, $Res Function(_LibraryPost) _then) = __$LibraryPostCopyWithImpl;
@override @useResult
$Res call({
 String id, String? title, String content, String? imageUrl, String? imageThumbUrl, List<String> imageUrls,@JsonKey(unknownEnumValue: PostLibraryStatus.draft) PostLibraryStatus status, String? linkedinUrl, DateTime createdAt, DateTime? updatedAt, DateTime? publishedAt, DateTime? scheduledFor, PostMetrics? metrics, PostAuthor? account,@JsonKey(fromJson: _trueOnly) bool contentEdited,@JsonKey(fromJson: _trueOnly) bool aiWritten, PostFailure? failure, List<PostMaterial> writtenFrom, PostReview? review, PostPlannedSlot? plannedSlot, PostReach? reach, DateTime? reachMeasuredAt,@JsonKey(name: 'pollData', fromJson: _pollOf, toJson: _pollToJson) PostPoll? poll
});


@override $PostMetricsCopyWith<$Res>? get metrics;@override $PostAuthorCopyWith<$Res>? get account;@override $PostFailureCopyWith<$Res>? get failure;@override $PostReviewCopyWith<$Res>? get review;@override $PostPlannedSlotCopyWith<$Res>? get plannedSlot;@override $PostReachCopyWith<$Res>? get reach;

}
/// @nodoc
class __$LibraryPostCopyWithImpl<$Res>
    implements _$LibraryPostCopyWith<$Res> {
  __$LibraryPostCopyWithImpl(this._self, this._then);

  final _LibraryPost _self;
  final $Res Function(_LibraryPost) _then;

/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = freezed,Object? content = null,Object? imageUrl = freezed,Object? imageThumbUrl = freezed,Object? imageUrls = null,Object? status = null,Object? linkedinUrl = freezed,Object? createdAt = null,Object? updatedAt = freezed,Object? publishedAt = freezed,Object? scheduledFor = freezed,Object? metrics = freezed,Object? account = freezed,Object? contentEdited = null,Object? aiWritten = null,Object? failure = freezed,Object? writtenFrom = null,Object? review = freezed,Object? plannedSlot = freezed,Object? reach = freezed,Object? reachMeasuredAt = freezed,Object? poll = freezed,}) {
  return _then(_LibraryPost(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,content: null == content ? _self.content : content // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,imageThumbUrl: freezed == imageThumbUrl ? _self.imageThumbUrl : imageThumbUrl // ignore: cast_nullable_to_non_nullable
as String?,imageUrls: null == imageUrls ? _self._imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PostLibraryStatus,linkedinUrl: freezed == linkedinUrl ? _self.linkedinUrl : linkedinUrl // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime?,metrics: freezed == metrics ? _self.metrics : metrics // ignore: cast_nullable_to_non_nullable
as PostMetrics?,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as PostAuthor?,contentEdited: null == contentEdited ? _self.contentEdited : contentEdited // ignore: cast_nullable_to_non_nullable
as bool,aiWritten: null == aiWritten ? _self.aiWritten : aiWritten // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as PostFailure?,writtenFrom: null == writtenFrom ? _self._writtenFrom : writtenFrom // ignore: cast_nullable_to_non_nullable
as List<PostMaterial>,review: freezed == review ? _self.review : review // ignore: cast_nullable_to_non_nullable
as PostReview?,plannedSlot: freezed == plannedSlot ? _self.plannedSlot : plannedSlot // ignore: cast_nullable_to_non_nullable
as PostPlannedSlot?,reach: freezed == reach ? _self.reach : reach // ignore: cast_nullable_to_non_nullable
as PostReach?,reachMeasuredAt: freezed == reachMeasuredAt ? _self.reachMeasuredAt : reachMeasuredAt // ignore: cast_nullable_to_non_nullable
as DateTime?,poll: freezed == poll ? _self.poll : poll // ignore: cast_nullable_to_non_nullable
as PostPoll?,
  ));
}

/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostMetricsCopyWith<$Res>? get metrics {
    if (_self.metrics == null) {
    return null;
  }

  return $PostMetricsCopyWith<$Res>(_self.metrics!, (value) {
    return _then(_self.copyWith(metrics: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostAuthorCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $PostAuthorCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostFailureCopyWith<$Res>? get failure {
    if (_self.failure == null) {
    return null;
  }

  return $PostFailureCopyWith<$Res>(_self.failure!, (value) {
    return _then(_self.copyWith(failure: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostReviewCopyWith<$Res>? get review {
    if (_self.review == null) {
    return null;
  }

  return $PostReviewCopyWith<$Res>(_self.review!, (value) {
    return _then(_self.copyWith(review: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostPlannedSlotCopyWith<$Res>? get plannedSlot {
    if (_self.plannedSlot == null) {
    return null;
  }

  return $PostPlannedSlotCopyWith<$Res>(_self.plannedSlot!, (value) {
    return _then(_self.copyWith(plannedSlot: value));
  });
}/// Create a copy of LibraryPost
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PostReachCopyWith<$Res>? get reach {
    if (_self.reach == null) {
    return null;
  }

  return $PostReachCopyWith<$Res>(_self.reach!, (value) {
    return _then(_self.copyWith(reach: value));
  });
}
}

/// @nodoc
mixin _$PostPage {

 List<LibraryPost> get posts; String? get nextCursor; bool get hasMore;
/// Create a copy of PostPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PostPageCopyWith<PostPage> get copyWith => _$PostPageCopyWithImpl<PostPage>(this as PostPage, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PostPage&&const DeepCollectionEquality().equals(other.posts, posts)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(posts),nextCursor,hasMore);

@override
String toString() {
  return 'PostPage(posts: $posts, nextCursor: $nextCursor, hasMore: $hasMore)';
}


}

/// @nodoc
abstract mixin class $PostPageCopyWith<$Res>  {
  factory $PostPageCopyWith(PostPage value, $Res Function(PostPage) _then) = _$PostPageCopyWithImpl;
@useResult
$Res call({
 List<LibraryPost> posts, String? nextCursor, bool hasMore
});




}
/// @nodoc
class _$PostPageCopyWithImpl<$Res>
    implements $PostPageCopyWith<$Res> {
  _$PostPageCopyWithImpl(this._self, this._then);

  final PostPage _self;
  final $Res Function(PostPage) _then;

/// Create a copy of PostPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? posts = null,Object? nextCursor = freezed,Object? hasMore = null,}) {
  return _then(_self.copyWith(
posts: null == posts ? _self.posts : posts // ignore: cast_nullable_to_non_nullable
as List<LibraryPost>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PostPage].
extension PostPagePatterns on PostPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PostPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PostPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PostPage value)  $default,){
final _that = this;
switch (_that) {
case _PostPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PostPage value)?  $default,){
final _that = this;
switch (_that) {
case _PostPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<LibraryPost> posts,  String? nextCursor,  bool hasMore)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PostPage() when $default != null:
return $default(_that.posts,_that.nextCursor,_that.hasMore);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<LibraryPost> posts,  String? nextCursor,  bool hasMore)  $default,) {final _that = this;
switch (_that) {
case _PostPage():
return $default(_that.posts,_that.nextCursor,_that.hasMore);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<LibraryPost> posts,  String? nextCursor,  bool hasMore)?  $default,) {final _that = this;
switch (_that) {
case _PostPage() when $default != null:
return $default(_that.posts,_that.nextCursor,_that.hasMore);case _:
  return null;

}
}

}

/// @nodoc


class _PostPage implements PostPage {
  const _PostPage({final  List<LibraryPost> posts = const <LibraryPost>[], this.nextCursor, this.hasMore = false}): _posts = posts;
  

 final  List<LibraryPost> _posts;
@override@JsonKey() List<LibraryPost> get posts {
  if (_posts is EqualUnmodifiableListView) return _posts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_posts);
}

@override final  String? nextCursor;
@override@JsonKey() final  bool hasMore;

/// Create a copy of PostPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PostPageCopyWith<_PostPage> get copyWith => __$PostPageCopyWithImpl<_PostPage>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PostPage&&const DeepCollectionEquality().equals(other._posts, _posts)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_posts),nextCursor,hasMore);

@override
String toString() {
  return 'PostPage(posts: $posts, nextCursor: $nextCursor, hasMore: $hasMore)';
}


}

/// @nodoc
abstract mixin class _$PostPageCopyWith<$Res> implements $PostPageCopyWith<$Res> {
  factory _$PostPageCopyWith(_PostPage value, $Res Function(_PostPage) _then) = __$PostPageCopyWithImpl;
@override @useResult
$Res call({
 List<LibraryPost> posts, String? nextCursor, bool hasMore
});




}
/// @nodoc
class __$PostPageCopyWithImpl<$Res>
    implements _$PostPageCopyWith<$Res> {
  __$PostPageCopyWithImpl(this._self, this._then);

  final _PostPage _self;
  final $Res Function(_PostPage) _then;

/// Create a copy of PostPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? posts = null,Object? nextCursor = freezed,Object? hasMore = null,}) {
  return _then(_PostPage(
posts: null == posts ? _self._posts : posts // ignore: cast_nullable_to_non_nullable
as List<LibraryPost>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
