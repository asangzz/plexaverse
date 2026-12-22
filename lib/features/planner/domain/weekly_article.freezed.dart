// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'weekly_article.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$WeeklyArticle {

 String get id; int get weekNumber; int get season;/// The headline. Chosen by the SEASON plan, not the week — all ten weeks
/// are titled in one model call so they read as one arc.
 String get title;/// The arguable claim the article defends. A topic says what the week is
/// ABOUT; a thesis says what it CLAIMS.
 String? get thesis;/// The line under the headline (the server's `subtitle`), shown under
/// the title as the web's newsletter panel does. Null when none was
/// written.
 String? get subtitle;/// The body, 1200–1800 words. What the user pastes into LinkedIn.
///
/// **Empty on the summary.** `GET /planner/article` stopped sending it —
/// it was 6,422 of that response's 7,148 bytes for text the planner screen
/// never shows. It arrives from `GET /planner/article/body`, fetched when
/// the sheet opens or Copy is tapped. Check [hasBody] before using it.
 String get body; List<String> get sections;/// 'ready' once written; stamped published only by the user.
/// Reading time, in minutes, as the SERVER counted it.
///
/// It used to be derived here by counting words in [body] — which is
/// precisely what would have kept the body in the list payload.
 int get readingMinutes; String get status; String? get publishedAt; String? get publishedUrl;/// When the user means to publish it — ISO 8601, or null for no reminder.
///
/// **Not a publish time.** There is no articles or newsletter endpoint on
/// the scopes this product holds, so the only thing a time buys is a Cloud
/// Task that nudges the user at it; they still paste the article across
/// themselves. Any UI that implies otherwise is lying about what the
/// product can do.
///
/// It has been on the wire since the column existed — the mobile route
/// spreads the service's row — and had no field to land in, so a reminder
/// set on the web was sent to the phone and dropped. The nudge arrived for
/// a time the app had never shown and could not change.
 String? get scheduledFor;/// Five candidate names for the newsletter, written with the FIRST
/// article and empty on every one after it.
///
/// Already on the wire — the mobile route spreads the service's row and
/// strips only `body` — and dropped on the floor until the naming flow
/// existed to use them. Naming a newsletter from nothing is the hardest
/// blank page in the product, so the model is asked for candidates in the
/// same call that writes the article.
 List<String> get newsletterNameSuggestions;/// The post this article expands (the Thursday card's "Expands
/// Wednesday's post"), or null when it was written from the week's best.
 String? get sourcePostId;
/// Create a copy of WeeklyArticle
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeeklyArticleCopyWith<WeeklyArticle> get copyWith => _$WeeklyArticleCopyWithImpl<WeeklyArticle>(this as WeeklyArticle, _$identity);

  /// Serializes this WeeklyArticle to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeeklyArticle&&(identical(other.id, id) || other.id == id)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.title, title) || other.title == title)&&(identical(other.thesis, thesis) || other.thesis == thesis)&&(identical(other.subtitle, subtitle) || other.subtitle == subtitle)&&(identical(other.body, body) || other.body == body)&&const DeepCollectionEquality().equals(other.sections, sections)&&(identical(other.readingMinutes, readingMinutes) || other.readingMinutes == readingMinutes)&&(identical(other.status, status) || other.status == status)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.publishedUrl, publishedUrl) || other.publishedUrl == publishedUrl)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&const DeepCollectionEquality().equals(other.newsletterNameSuggestions, newsletterNameSuggestions)&&(identical(other.sourcePostId, sourcePostId) || other.sourcePostId == sourcePostId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,weekNumber,season,title,thesis,subtitle,body,const DeepCollectionEquality().hash(sections),readingMinutes,status,publishedAt,publishedUrl,scheduledFor,const DeepCollectionEquality().hash(newsletterNameSuggestions),sourcePostId);

@override
String toString() {
  return 'WeeklyArticle(id: $id, weekNumber: $weekNumber, season: $season, title: $title, thesis: $thesis, subtitle: $subtitle, body: $body, sections: $sections, readingMinutes: $readingMinutes, status: $status, publishedAt: $publishedAt, publishedUrl: $publishedUrl, scheduledFor: $scheduledFor, newsletterNameSuggestions: $newsletterNameSuggestions, sourcePostId: $sourcePostId)';
}


}

/// @nodoc
abstract mixin class $WeeklyArticleCopyWith<$Res>  {
  factory $WeeklyArticleCopyWith(WeeklyArticle value, $Res Function(WeeklyArticle) _then) = _$WeeklyArticleCopyWithImpl;
@useResult
$Res call({
 String id, int weekNumber, int season, String title, String? thesis, String? subtitle, String body, List<String> sections, int readingMinutes, String status, String? publishedAt, String? publishedUrl, String? scheduledFor, List<String> newsletterNameSuggestions, String? sourcePostId
});




}
/// @nodoc
class _$WeeklyArticleCopyWithImpl<$Res>
    implements $WeeklyArticleCopyWith<$Res> {
  _$WeeklyArticleCopyWithImpl(this._self, this._then);

  final WeeklyArticle _self;
  final $Res Function(WeeklyArticle) _then;

/// Create a copy of WeeklyArticle
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? weekNumber = null,Object? season = null,Object? title = null,Object? thesis = freezed,Object? subtitle = freezed,Object? body = null,Object? sections = null,Object? readingMinutes = null,Object? status = null,Object? publishedAt = freezed,Object? publishedUrl = freezed,Object? scheduledFor = freezed,Object? newsletterNameSuggestions = null,Object? sourcePostId = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,thesis: freezed == thesis ? _self.thesis : thesis // ignore: cast_nullable_to_non_nullable
as String?,subtitle: freezed == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String?,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,sections: null == sections ? _self.sections : sections // ignore: cast_nullable_to_non_nullable
as List<String>,readingMinutes: null == readingMinutes ? _self.readingMinutes : readingMinutes // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as String?,publishedUrl: freezed == publishedUrl ? _self.publishedUrl : publishedUrl // ignore: cast_nullable_to_non_nullable
as String?,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as String?,newsletterNameSuggestions: null == newsletterNameSuggestions ? _self.newsletterNameSuggestions : newsletterNameSuggestions // ignore: cast_nullable_to_non_nullable
as List<String>,sourcePostId: freezed == sourcePostId ? _self.sourcePostId : sourcePostId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WeeklyArticle].
extension WeeklyArticlePatterns on WeeklyArticle {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WeeklyArticle value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WeeklyArticle() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WeeklyArticle value)  $default,){
final _that = this;
switch (_that) {
case _WeeklyArticle():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WeeklyArticle value)?  $default,){
final _that = this;
switch (_that) {
case _WeeklyArticle() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int weekNumber,  int season,  String title,  String? thesis,  String? subtitle,  String body,  List<String> sections,  int readingMinutes,  String status,  String? publishedAt,  String? publishedUrl,  String? scheduledFor,  List<String> newsletterNameSuggestions,  String? sourcePostId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WeeklyArticle() when $default != null:
return $default(_that.id,_that.weekNumber,_that.season,_that.title,_that.thesis,_that.subtitle,_that.body,_that.sections,_that.readingMinutes,_that.status,_that.publishedAt,_that.publishedUrl,_that.scheduledFor,_that.newsletterNameSuggestions,_that.sourcePostId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int weekNumber,  int season,  String title,  String? thesis,  String? subtitle,  String body,  List<String> sections,  int readingMinutes,  String status,  String? publishedAt,  String? publishedUrl,  String? scheduledFor,  List<String> newsletterNameSuggestions,  String? sourcePostId)  $default,) {final _that = this;
switch (_that) {
case _WeeklyArticle():
return $default(_that.id,_that.weekNumber,_that.season,_that.title,_that.thesis,_that.subtitle,_that.body,_that.sections,_that.readingMinutes,_that.status,_that.publishedAt,_that.publishedUrl,_that.scheduledFor,_that.newsletterNameSuggestions,_that.sourcePostId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int weekNumber,  int season,  String title,  String? thesis,  String? subtitle,  String body,  List<String> sections,  int readingMinutes,  String status,  String? publishedAt,  String? publishedUrl,  String? scheduledFor,  List<String> newsletterNameSuggestions,  String? sourcePostId)?  $default,) {final _that = this;
switch (_that) {
case _WeeklyArticle() when $default != null:
return $default(_that.id,_that.weekNumber,_that.season,_that.title,_that.thesis,_that.subtitle,_that.body,_that.sections,_that.readingMinutes,_that.status,_that.publishedAt,_that.publishedUrl,_that.scheduledFor,_that.newsletterNameSuggestions,_that.sourcePostId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WeeklyArticle extends WeeklyArticle {
  const _WeeklyArticle({required this.id, required this.weekNumber, required this.season, this.title = '', this.thesis, this.subtitle, this.body = '', final  List<String> sections = const <String>[], this.readingMinutes = 0, this.status = 'ready', this.publishedAt, this.publishedUrl, this.scheduledFor, final  List<String> newsletterNameSuggestions = const <String>[], this.sourcePostId}): _sections = sections,_newsletterNameSuggestions = newsletterNameSuggestions,super._();
  factory _WeeklyArticle.fromJson(Map<String, dynamic> json) => _$WeeklyArticleFromJson(json);

@override final  String id;
@override final  int weekNumber;
@override final  int season;
/// The headline. Chosen by the SEASON plan, not the week — all ten weeks
/// are titled in one model call so they read as one arc.
@override@JsonKey() final  String title;
/// The arguable claim the article defends. A topic says what the week is
/// ABOUT; a thesis says what it CLAIMS.
@override final  String? thesis;
/// The line under the headline (the server's `subtitle`), shown under
/// the title as the web's newsletter panel does. Null when none was
/// written.
@override final  String? subtitle;
/// The body, 1200–1800 words. What the user pastes into LinkedIn.
///
/// **Empty on the summary.** `GET /planner/article` stopped sending it —
/// it was 6,422 of that response's 7,148 bytes for text the planner screen
/// never shows. It arrives from `GET /planner/article/body`, fetched when
/// the sheet opens or Copy is tapped. Check [hasBody] before using it.
@override@JsonKey() final  String body;
 final  List<String> _sections;
@override@JsonKey() List<String> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}

/// 'ready' once written; stamped published only by the user.
/// Reading time, in minutes, as the SERVER counted it.
///
/// It used to be derived here by counting words in [body] — which is
/// precisely what would have kept the body in the list payload.
@override@JsonKey() final  int readingMinutes;
@override@JsonKey() final  String status;
@override final  String? publishedAt;
@override final  String? publishedUrl;
/// When the user means to publish it — ISO 8601, or null for no reminder.
///
/// **Not a publish time.** There is no articles or newsletter endpoint on
/// the scopes this product holds, so the only thing a time buys is a Cloud
/// Task that nudges the user at it; they still paste the article across
/// themselves. Any UI that implies otherwise is lying about what the
/// product can do.
///
/// It has been on the wire since the column existed — the mobile route
/// spreads the service's row — and had no field to land in, so a reminder
/// set on the web was sent to the phone and dropped. The nudge arrived for
/// a time the app had never shown and could not change.
@override final  String? scheduledFor;
/// Five candidate names for the newsletter, written with the FIRST
/// article and empty on every one after it.
///
/// Already on the wire — the mobile route spreads the service's row and
/// strips only `body` — and dropped on the floor until the naming flow
/// existed to use them. Naming a newsletter from nothing is the hardest
/// blank page in the product, so the model is asked for candidates in the
/// same call that writes the article.
 final  List<String> _newsletterNameSuggestions;
/// Five candidate names for the newsletter, written with the FIRST
/// article and empty on every one after it.
///
/// Already on the wire — the mobile route spreads the service's row and
/// strips only `body` — and dropped on the floor until the naming flow
/// existed to use them. Naming a newsletter from nothing is the hardest
/// blank page in the product, so the model is asked for candidates in the
/// same call that writes the article.
@override@JsonKey() List<String> get newsletterNameSuggestions {
  if (_newsletterNameSuggestions is EqualUnmodifiableListView) return _newsletterNameSuggestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_newsletterNameSuggestions);
}

/// The post this article expands (the Thursday card's "Expands
/// Wednesday's post"), or null when it was written from the week's best.
@override final  String? sourcePostId;

/// Create a copy of WeeklyArticle
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeeklyArticleCopyWith<_WeeklyArticle> get copyWith => __$WeeklyArticleCopyWithImpl<_WeeklyArticle>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeeklyArticleToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeeklyArticle&&(identical(other.id, id) || other.id == id)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.title, title) || other.title == title)&&(identical(other.thesis, thesis) || other.thesis == thesis)&&(identical(other.subtitle, subtitle) || other.subtitle == subtitle)&&(identical(other.body, body) || other.body == body)&&const DeepCollectionEquality().equals(other._sections, _sections)&&(identical(other.readingMinutes, readingMinutes) || other.readingMinutes == readingMinutes)&&(identical(other.status, status) || other.status == status)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.publishedUrl, publishedUrl) || other.publishedUrl == publishedUrl)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&const DeepCollectionEquality().equals(other._newsletterNameSuggestions, _newsletterNameSuggestions)&&(identical(other.sourcePostId, sourcePostId) || other.sourcePostId == sourcePostId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,weekNumber,season,title,thesis,subtitle,body,const DeepCollectionEquality().hash(_sections),readingMinutes,status,publishedAt,publishedUrl,scheduledFor,const DeepCollectionEquality().hash(_newsletterNameSuggestions),sourcePostId);

@override
String toString() {
  return 'WeeklyArticle(id: $id, weekNumber: $weekNumber, season: $season, title: $title, thesis: $thesis, subtitle: $subtitle, body: $body, sections: $sections, readingMinutes: $readingMinutes, status: $status, publishedAt: $publishedAt, publishedUrl: $publishedUrl, scheduledFor: $scheduledFor, newsletterNameSuggestions: $newsletterNameSuggestions, sourcePostId: $sourcePostId)';
}


}

/// @nodoc
abstract mixin class _$WeeklyArticleCopyWith<$Res> implements $WeeklyArticleCopyWith<$Res> {
  factory _$WeeklyArticleCopyWith(_WeeklyArticle value, $Res Function(_WeeklyArticle) _then) = __$WeeklyArticleCopyWithImpl;
@override @useResult
$Res call({
 String id, int weekNumber, int season, String title, String? thesis, String? subtitle, String body, List<String> sections, int readingMinutes, String status, String? publishedAt, String? publishedUrl, String? scheduledFor, List<String> newsletterNameSuggestions, String? sourcePostId
});




}
/// @nodoc
class __$WeeklyArticleCopyWithImpl<$Res>
    implements _$WeeklyArticleCopyWith<$Res> {
  __$WeeklyArticleCopyWithImpl(this._self, this._then);

  final _WeeklyArticle _self;
  final $Res Function(_WeeklyArticle) _then;

/// Create a copy of WeeklyArticle
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? weekNumber = null,Object? season = null,Object? title = null,Object? thesis = freezed,Object? subtitle = freezed,Object? body = null,Object? sections = null,Object? readingMinutes = null,Object? status = null,Object? publishedAt = freezed,Object? publishedUrl = freezed,Object? scheduledFor = freezed,Object? newsletterNameSuggestions = null,Object? sourcePostId = freezed,}) {
  return _then(_WeeklyArticle(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,thesis: freezed == thesis ? _self.thesis : thesis // ignore: cast_nullable_to_non_nullable
as String?,subtitle: freezed == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String?,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,sections: null == sections ? _self._sections : sections // ignore: cast_nullable_to_non_nullable
as List<String>,readingMinutes: null == readingMinutes ? _self.readingMinutes : readingMinutes // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as String?,publishedUrl: freezed == publishedUrl ? _self.publishedUrl : publishedUrl // ignore: cast_nullable_to_non_nullable
as String?,scheduledFor: freezed == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as String?,newsletterNameSuggestions: null == newsletterNameSuggestions ? _self._newsletterNameSuggestions : newsletterNameSuggestions // ignore: cast_nullable_to_non_nullable
as List<String>,sourcePostId: freezed == sourcePostId ? _self.sourcePostId : sourcePostId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ArticleState {

 WeeklyArticle? get article; String? get newsletterName; String? get newsletterCreatedAt; bool get isFirstArticle; int get weekNumber; int get season;/// The post the article expands, when it is still there (additive).
 ArticleSourceOption? get source;/// The posts it could expand instead — this week's and last week's that
/// went out or are approved, newest first ("Pick another post").
 List<ArticleSourceOption> get sourceOptions;
/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ArticleStateCopyWith<ArticleState> get copyWith => _$ArticleStateCopyWithImpl<ArticleState>(this as ArticleState, _$identity);

  /// Serializes this ArticleState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ArticleState&&(identical(other.article, article) || other.article == article)&&(identical(other.newsletterName, newsletterName) || other.newsletterName == newsletterName)&&(identical(other.newsletterCreatedAt, newsletterCreatedAt) || other.newsletterCreatedAt == newsletterCreatedAt)&&(identical(other.isFirstArticle, isFirstArticle) || other.isFirstArticle == isFirstArticle)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.source, source) || other.source == source)&&const DeepCollectionEquality().equals(other.sourceOptions, sourceOptions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,article,newsletterName,newsletterCreatedAt,isFirstArticle,weekNumber,season,source,const DeepCollectionEquality().hash(sourceOptions));

@override
String toString() {
  return 'ArticleState(article: $article, newsletterName: $newsletterName, newsletterCreatedAt: $newsletterCreatedAt, isFirstArticle: $isFirstArticle, weekNumber: $weekNumber, season: $season, source: $source, sourceOptions: $sourceOptions)';
}


}

/// @nodoc
abstract mixin class $ArticleStateCopyWith<$Res>  {
  factory $ArticleStateCopyWith(ArticleState value, $Res Function(ArticleState) _then) = _$ArticleStateCopyWithImpl;
@useResult
$Res call({
 WeeklyArticle? article, String? newsletterName, String? newsletterCreatedAt, bool isFirstArticle, int weekNumber, int season, ArticleSourceOption? source, List<ArticleSourceOption> sourceOptions
});


$WeeklyArticleCopyWith<$Res>? get article;$ArticleSourceOptionCopyWith<$Res>? get source;

}
/// @nodoc
class _$ArticleStateCopyWithImpl<$Res>
    implements $ArticleStateCopyWith<$Res> {
  _$ArticleStateCopyWithImpl(this._self, this._then);

  final ArticleState _self;
  final $Res Function(ArticleState) _then;

/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? article = freezed,Object? newsletterName = freezed,Object? newsletterCreatedAt = freezed,Object? isFirstArticle = null,Object? weekNumber = null,Object? season = null,Object? source = freezed,Object? sourceOptions = null,}) {
  return _then(_self.copyWith(
article: freezed == article ? _self.article : article // ignore: cast_nullable_to_non_nullable
as WeeklyArticle?,newsletterName: freezed == newsletterName ? _self.newsletterName : newsletterName // ignore: cast_nullable_to_non_nullable
as String?,newsletterCreatedAt: freezed == newsletterCreatedAt ? _self.newsletterCreatedAt : newsletterCreatedAt // ignore: cast_nullable_to_non_nullable
as String?,isFirstArticle: null == isFirstArticle ? _self.isFirstArticle : isFirstArticle // ignore: cast_nullable_to_non_nullable
as bool,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ArticleSourceOption?,sourceOptions: null == sourceOptions ? _self.sourceOptions : sourceOptions // ignore: cast_nullable_to_non_nullable
as List<ArticleSourceOption>,
  ));
}
/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WeeklyArticleCopyWith<$Res>? get article {
    if (_self.article == null) {
    return null;
  }

  return $WeeklyArticleCopyWith<$Res>(_self.article!, (value) {
    return _then(_self.copyWith(article: value));
  });
}/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ArticleSourceOptionCopyWith<$Res>? get source {
    if (_self.source == null) {
    return null;
  }

  return $ArticleSourceOptionCopyWith<$Res>(_self.source!, (value) {
    return _then(_self.copyWith(source: value));
  });
}
}


/// Adds pattern-matching-related methods to [ArticleState].
extension ArticleStatePatterns on ArticleState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ArticleState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ArticleState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ArticleState value)  $default,){
final _that = this;
switch (_that) {
case _ArticleState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ArticleState value)?  $default,){
final _that = this;
switch (_that) {
case _ArticleState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WeeklyArticle? article,  String? newsletterName,  String? newsletterCreatedAt,  bool isFirstArticle,  int weekNumber,  int season,  ArticleSourceOption? source,  List<ArticleSourceOption> sourceOptions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ArticleState() when $default != null:
return $default(_that.article,_that.newsletterName,_that.newsletterCreatedAt,_that.isFirstArticle,_that.weekNumber,_that.season,_that.source,_that.sourceOptions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WeeklyArticle? article,  String? newsletterName,  String? newsletterCreatedAt,  bool isFirstArticle,  int weekNumber,  int season,  ArticleSourceOption? source,  List<ArticleSourceOption> sourceOptions)  $default,) {final _that = this;
switch (_that) {
case _ArticleState():
return $default(_that.article,_that.newsletterName,_that.newsletterCreatedAt,_that.isFirstArticle,_that.weekNumber,_that.season,_that.source,_that.sourceOptions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WeeklyArticle? article,  String? newsletterName,  String? newsletterCreatedAt,  bool isFirstArticle,  int weekNumber,  int season,  ArticleSourceOption? source,  List<ArticleSourceOption> sourceOptions)?  $default,) {final _that = this;
switch (_that) {
case _ArticleState() when $default != null:
return $default(_that.article,_that.newsletterName,_that.newsletterCreatedAt,_that.isFirstArticle,_that.weekNumber,_that.season,_that.source,_that.sourceOptions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ArticleState extends ArticleState {
  const _ArticleState({this.article, this.newsletterName, this.newsletterCreatedAt, this.isFirstArticle = false, this.weekNumber = 1, this.season = 1, this.source, final  List<ArticleSourceOption> sourceOptions = const <ArticleSourceOption>[]}): _sourceOptions = sourceOptions,super._();
  factory _ArticleState.fromJson(Map<String, dynamic> json) => _$ArticleStateFromJson(json);

@override final  WeeklyArticle? article;
@override final  String? newsletterName;
@override final  String? newsletterCreatedAt;
@override@JsonKey() final  bool isFirstArticle;
@override@JsonKey() final  int weekNumber;
@override@JsonKey() final  int season;
/// The post the article expands, when it is still there (additive).
@override final  ArticleSourceOption? source;
/// The posts it could expand instead — this week's and last week's that
/// went out or are approved, newest first ("Pick another post").
 final  List<ArticleSourceOption> _sourceOptions;
/// The posts it could expand instead — this week's and last week's that
/// went out or are approved, newest first ("Pick another post").
@override@JsonKey() List<ArticleSourceOption> get sourceOptions {
  if (_sourceOptions is EqualUnmodifiableListView) return _sourceOptions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sourceOptions);
}


/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ArticleStateCopyWith<_ArticleState> get copyWith => __$ArticleStateCopyWithImpl<_ArticleState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ArticleStateToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ArticleState&&(identical(other.article, article) || other.article == article)&&(identical(other.newsletterName, newsletterName) || other.newsletterName == newsletterName)&&(identical(other.newsletterCreatedAt, newsletterCreatedAt) || other.newsletterCreatedAt == newsletterCreatedAt)&&(identical(other.isFirstArticle, isFirstArticle) || other.isFirstArticle == isFirstArticle)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.source, source) || other.source == source)&&const DeepCollectionEquality().equals(other._sourceOptions, _sourceOptions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,article,newsletterName,newsletterCreatedAt,isFirstArticle,weekNumber,season,source,const DeepCollectionEquality().hash(_sourceOptions));

@override
String toString() {
  return 'ArticleState(article: $article, newsletterName: $newsletterName, newsletterCreatedAt: $newsletterCreatedAt, isFirstArticle: $isFirstArticle, weekNumber: $weekNumber, season: $season, source: $source, sourceOptions: $sourceOptions)';
}


}

/// @nodoc
abstract mixin class _$ArticleStateCopyWith<$Res> implements $ArticleStateCopyWith<$Res> {
  factory _$ArticleStateCopyWith(_ArticleState value, $Res Function(_ArticleState) _then) = __$ArticleStateCopyWithImpl;
@override @useResult
$Res call({
 WeeklyArticle? article, String? newsletterName, String? newsletterCreatedAt, bool isFirstArticle, int weekNumber, int season, ArticleSourceOption? source, List<ArticleSourceOption> sourceOptions
});


@override $WeeklyArticleCopyWith<$Res>? get article;@override $ArticleSourceOptionCopyWith<$Res>? get source;

}
/// @nodoc
class __$ArticleStateCopyWithImpl<$Res>
    implements _$ArticleStateCopyWith<$Res> {
  __$ArticleStateCopyWithImpl(this._self, this._then);

  final _ArticleState _self;
  final $Res Function(_ArticleState) _then;

/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? article = freezed,Object? newsletterName = freezed,Object? newsletterCreatedAt = freezed,Object? isFirstArticle = null,Object? weekNumber = null,Object? season = null,Object? source = freezed,Object? sourceOptions = null,}) {
  return _then(_ArticleState(
article: freezed == article ? _self.article : article // ignore: cast_nullable_to_non_nullable
as WeeklyArticle?,newsletterName: freezed == newsletterName ? _self.newsletterName : newsletterName // ignore: cast_nullable_to_non_nullable
as String?,newsletterCreatedAt: freezed == newsletterCreatedAt ? _self.newsletterCreatedAt : newsletterCreatedAt // ignore: cast_nullable_to_non_nullable
as String?,isFirstArticle: null == isFirstArticle ? _self.isFirstArticle : isFirstArticle // ignore: cast_nullable_to_non_nullable
as bool,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as ArticleSourceOption?,sourceOptions: null == sourceOptions ? _self._sourceOptions : sourceOptions // ignore: cast_nullable_to_non_nullable
as List<ArticleSourceOption>,
  ));
}

/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WeeklyArticleCopyWith<$Res>? get article {
    if (_self.article == null) {
    return null;
  }

  return $WeeklyArticleCopyWith<$Res>(_self.article!, (value) {
    return _then(_self.copyWith(article: value));
  });
}/// Create a copy of ArticleState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ArticleSourceOptionCopyWith<$Res>? get source {
    if (_self.source == null) {
    return null;
  }

  return $ArticleSourceOptionCopyWith<$Res>(_self.source!, (value) {
    return _then(_self.copyWith(source: value));
  });
}
}


/// @nodoc
mixin _$ArticleSourceOption {

 String get postId; int get weekNumber; int get dayIndex;/// 'Mon' … 'Sun'.
 String get day; String get title;/// The reach the user logged for it, or null.
 int? get impressions; String get status;
/// Create a copy of ArticleSourceOption
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ArticleSourceOptionCopyWith<ArticleSourceOption> get copyWith => _$ArticleSourceOptionCopyWithImpl<ArticleSourceOption>(this as ArticleSourceOption, _$identity);

  /// Serializes this ArticleSourceOption to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ArticleSourceOption&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.dayIndex, dayIndex) || other.dayIndex == dayIndex)&&(identical(other.day, day) || other.day == day)&&(identical(other.title, title) || other.title == title)&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,postId,weekNumber,dayIndex,day,title,impressions,status);

@override
String toString() {
  return 'ArticleSourceOption(postId: $postId, weekNumber: $weekNumber, dayIndex: $dayIndex, day: $day, title: $title, impressions: $impressions, status: $status)';
}


}

/// @nodoc
abstract mixin class $ArticleSourceOptionCopyWith<$Res>  {
  factory $ArticleSourceOptionCopyWith(ArticleSourceOption value, $Res Function(ArticleSourceOption) _then) = _$ArticleSourceOptionCopyWithImpl;
@useResult
$Res call({
 String postId, int weekNumber, int dayIndex, String day, String title, int? impressions, String status
});




}
/// @nodoc
class _$ArticleSourceOptionCopyWithImpl<$Res>
    implements $ArticleSourceOptionCopyWith<$Res> {
  _$ArticleSourceOptionCopyWithImpl(this._self, this._then);

  final ArticleSourceOption _self;
  final $Res Function(ArticleSourceOption) _then;

/// Create a copy of ArticleSourceOption
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? postId = null,Object? weekNumber = null,Object? dayIndex = null,Object? day = null,Object? title = null,Object? impressions = freezed,Object? status = null,}) {
  return _then(_self.copyWith(
postId: null == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ArticleSourceOption].
extension ArticleSourceOptionPatterns on ArticleSourceOption {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ArticleSourceOption value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ArticleSourceOption() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ArticleSourceOption value)  $default,){
final _that = this;
switch (_that) {
case _ArticleSourceOption():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ArticleSourceOption value)?  $default,){
final _that = this;
switch (_that) {
case _ArticleSourceOption() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String postId,  int weekNumber,  int dayIndex,  String day,  String title,  int? impressions,  String status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ArticleSourceOption() when $default != null:
return $default(_that.postId,_that.weekNumber,_that.dayIndex,_that.day,_that.title,_that.impressions,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String postId,  int weekNumber,  int dayIndex,  String day,  String title,  int? impressions,  String status)  $default,) {final _that = this;
switch (_that) {
case _ArticleSourceOption():
return $default(_that.postId,_that.weekNumber,_that.dayIndex,_that.day,_that.title,_that.impressions,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String postId,  int weekNumber,  int dayIndex,  String day,  String title,  int? impressions,  String status)?  $default,) {final _that = this;
switch (_that) {
case _ArticleSourceOption() when $default != null:
return $default(_that.postId,_that.weekNumber,_that.dayIndex,_that.day,_that.title,_that.impressions,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ArticleSourceOption extends ArticleSourceOption {
  const _ArticleSourceOption({required this.postId, required this.weekNumber, this.dayIndex = 0, this.day = '', this.title = '', this.impressions, this.status = ''}): super._();
  factory _ArticleSourceOption.fromJson(Map<String, dynamic> json) => _$ArticleSourceOptionFromJson(json);

@override final  String postId;
@override final  int weekNumber;
@override@JsonKey() final  int dayIndex;
/// 'Mon' … 'Sun'.
@override@JsonKey() final  String day;
@override@JsonKey() final  String title;
/// The reach the user logged for it, or null.
@override final  int? impressions;
@override@JsonKey() final  String status;

/// Create a copy of ArticleSourceOption
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ArticleSourceOptionCopyWith<_ArticleSourceOption> get copyWith => __$ArticleSourceOptionCopyWithImpl<_ArticleSourceOption>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ArticleSourceOptionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ArticleSourceOption&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.dayIndex, dayIndex) || other.dayIndex == dayIndex)&&(identical(other.day, day) || other.day == day)&&(identical(other.title, title) || other.title == title)&&(identical(other.impressions, impressions) || other.impressions == impressions)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,postId,weekNumber,dayIndex,day,title,impressions,status);

@override
String toString() {
  return 'ArticleSourceOption(postId: $postId, weekNumber: $weekNumber, dayIndex: $dayIndex, day: $day, title: $title, impressions: $impressions, status: $status)';
}


}

/// @nodoc
abstract mixin class _$ArticleSourceOptionCopyWith<$Res> implements $ArticleSourceOptionCopyWith<$Res> {
  factory _$ArticleSourceOptionCopyWith(_ArticleSourceOption value, $Res Function(_ArticleSourceOption) _then) = __$ArticleSourceOptionCopyWithImpl;
@override @useResult
$Res call({
 String postId, int weekNumber, int dayIndex, String day, String title, int? impressions, String status
});




}
/// @nodoc
class __$ArticleSourceOptionCopyWithImpl<$Res>
    implements _$ArticleSourceOptionCopyWith<$Res> {
  __$ArticleSourceOptionCopyWithImpl(this._self, this._then);

  final _ArticleSourceOption _self;
  final $Res Function(_ArticleSourceOption) _then;

/// Create a copy of ArticleSourceOption
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? postId = null,Object? weekNumber = null,Object? dayIndex = null,Object? day = null,Object? title = null,Object? impressions = freezed,Object? status = null,}) {
  return _then(_ArticleSourceOption(
postId: null == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,dayIndex: null == dayIndex ? _self.dayIndex : dayIndex // ignore: cast_nullable_to_non_nullable
as int,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,impressions: freezed == impressions ? _self.impressions : impressions // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
