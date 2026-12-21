// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plan_slot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlanSlot {

/// 'Monday' … 'Sunday'.
 String get day;/// The content type — 'niche', 'general', 'productive', 'poll'.
 String get type;/// 'text' | 'image' | 'poll' | 'carousel'.
 String get format;/// The day's poster, when one has been generated.
///
/// Derived by the server on read (`getWeekPlan`) from the post this slot
/// points at — a thumbnail where one exists, never an inline `data:` URI.
/// Absent until the day is generated, and absent for a slot that produces
/// no image.
 String? get previewImageUrl;/// The same poster at full size, for the tap-to-open sheet.
///
/// Separate from [previewImageUrl] because that one is a 160px thumbnail —
/// right for the card, a smear at full width.
 String? get fullImageUrl;/// The editorial angle the model was given. Free text it may rewrite.
 String get angle; String get title; bool get titleEditedByUser; List<String> get hashtags;@JsonKey(unknownEnumValue: SlotStatus.planned) SlotStatus get status;/// The server id of the generated post, once one exists.
 String? get postId;/// What this day produces. **Absent on every plan written before the
/// pivot**, which is why it is nullable and why nothing reads it directly
/// — go through [kind], the mirror of the web's `slotKind()`.
///
/// Reading the raw field would resolve those rows to null and blank the
/// grid for anyone mid-week when this shipped.
@JsonKey(name: 'kind') String? get rawKind;/// A maintenance-mode rest day. Reduced-cadence users get these.
///
/// Pre-pivot rows carry only this, which is how [kind] reconstructs their
/// kind: the product had exactly two states then, rest or a post.
 bool get restDay;/// This slot carries a takeaway in its first comment. Decided by the
/// planner rather than at generation time, so the user can see which days
/// will have one before any of them are written.
 String? get artifact;/// Which poster style this day gets — 'comparison', 'infographic', …
/// A property of the WEEK, not a coin flip per post.
 String? get posterTag;/// The role the day asked for (`teach | story | opinion`). Go through
/// [role], which falls back to the format's own.
@JsonKey(name: 'role', fromJson: _stringOrNull) String? get rawRole;/// The playbook format (`numbered_steps`, `timeline`, …). Null on a
/// legacy day — never [format], which shipped builds print raw.
@JsonKey(fromJson: _stringOrNull) String? get formatId;/// How the image is made. Go through [imageKind].
@JsonKey(name: 'imageKind', fromJson: _stringOrNull) String? get rawImageKind;/// The role's own formats had no facts behind them, so the day fell back
/// to another list ("Add a real story to unlock story posts").
@JsonKey(fromJson: _boolOrFalse) bool get formatFellBack;/// The playbook review the server stored. Go through [review].
@JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawReview;/// The text a quote or text card prints.
@JsonKey(fromJson: _stringOrNull) String? get cardText;/// `{ path, uploadedAt }` in the PRIVATE bucket — a path, never a URL.
@JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawReferencePhoto;/// The week's news headlines, on the news day only. Go through [news].
@JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawNews;/// `'slay'` on a day planned from the idea pool (3 Dec 2026): the post is
/// written as a SLAY post. Go through [isSlay].
@JsonKey(fromJson: _stringOrNull) String? get writtenAs;/// `{ key, source, label, chosen, structureKey }` — where a SLAY day's
/// idea comes from. Go through [ideaSource] / [ideaLabel].
@JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawIdea;/// The library structure the day is written in ("Shape: …").
@JsonKey(fromJson: _stringOrNull) String? get structureName;/// "No image · Text only" was chosen for this day.
@JsonKey(fromJson: _boolOrFalse) bool get textOnly;/// A company page's poster style for this day (`professional`, `anime`,
/// … — the web's `lib/poster-style.ts`), or null for the page's default.
@JsonKey(fromJson: _stringOrNull) String? get posterStyle;
/// Create a copy of PlanSlot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanSlotCopyWith<PlanSlot> get copyWith => _$PlanSlotCopyWithImpl<PlanSlot>(this as PlanSlot, _$identity);

  /// Serializes this PlanSlot to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanSlot&&(identical(other.day, day) || other.day == day)&&(identical(other.type, type) || other.type == type)&&(identical(other.format, format) || other.format == format)&&(identical(other.previewImageUrl, previewImageUrl) || other.previewImageUrl == previewImageUrl)&&(identical(other.fullImageUrl, fullImageUrl) || other.fullImageUrl == fullImageUrl)&&(identical(other.angle, angle) || other.angle == angle)&&(identical(other.title, title) || other.title == title)&&(identical(other.titleEditedByUser, titleEditedByUser) || other.titleEditedByUser == titleEditedByUser)&&const DeepCollectionEquality().equals(other.hashtags, hashtags)&&(identical(other.status, status) || other.status == status)&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.rawKind, rawKind) || other.rawKind == rawKind)&&(identical(other.restDay, restDay) || other.restDay == restDay)&&(identical(other.artifact, artifact) || other.artifact == artifact)&&(identical(other.posterTag, posterTag) || other.posterTag == posterTag)&&(identical(other.rawRole, rawRole) || other.rawRole == rawRole)&&(identical(other.formatId, formatId) || other.formatId == formatId)&&(identical(other.rawImageKind, rawImageKind) || other.rawImageKind == rawImageKind)&&(identical(other.formatFellBack, formatFellBack) || other.formatFellBack == formatFellBack)&&const DeepCollectionEquality().equals(other.rawReview, rawReview)&&(identical(other.cardText, cardText) || other.cardText == cardText)&&const DeepCollectionEquality().equals(other.rawReferencePhoto, rawReferencePhoto)&&const DeepCollectionEquality().equals(other.rawNews, rawNews)&&(identical(other.writtenAs, writtenAs) || other.writtenAs == writtenAs)&&const DeepCollectionEquality().equals(other.rawIdea, rawIdea)&&(identical(other.structureName, structureName) || other.structureName == structureName)&&(identical(other.textOnly, textOnly) || other.textOnly == textOnly)&&(identical(other.posterStyle, posterStyle) || other.posterStyle == posterStyle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,day,type,format,previewImageUrl,fullImageUrl,angle,title,titleEditedByUser,const DeepCollectionEquality().hash(hashtags),status,postId,rawKind,restDay,artifact,posterTag,rawRole,formatId,rawImageKind,formatFellBack,const DeepCollectionEquality().hash(rawReview),cardText,const DeepCollectionEquality().hash(rawReferencePhoto),const DeepCollectionEquality().hash(rawNews),writtenAs,const DeepCollectionEquality().hash(rawIdea),structureName,textOnly,posterStyle]);

@override
String toString() {
  return 'PlanSlot(day: $day, type: $type, format: $format, previewImageUrl: $previewImageUrl, fullImageUrl: $fullImageUrl, angle: $angle, title: $title, titleEditedByUser: $titleEditedByUser, hashtags: $hashtags, status: $status, postId: $postId, rawKind: $rawKind, restDay: $restDay, artifact: $artifact, posterTag: $posterTag, rawRole: $rawRole, formatId: $formatId, rawImageKind: $rawImageKind, formatFellBack: $formatFellBack, rawReview: $rawReview, cardText: $cardText, rawReferencePhoto: $rawReferencePhoto, rawNews: $rawNews, writtenAs: $writtenAs, rawIdea: $rawIdea, structureName: $structureName, textOnly: $textOnly, posterStyle: $posterStyle)';
}


}

/// @nodoc
abstract mixin class $PlanSlotCopyWith<$Res>  {
  factory $PlanSlotCopyWith(PlanSlot value, $Res Function(PlanSlot) _then) = _$PlanSlotCopyWithImpl;
@useResult
$Res call({
 String day, String type, String format, String? previewImageUrl, String? fullImageUrl, String angle, String title, bool titleEditedByUser, List<String> hashtags,@JsonKey(unknownEnumValue: SlotStatus.planned) SlotStatus status, String? postId,@JsonKey(name: 'kind') String? rawKind, bool restDay, String? artifact, String? posterTag,@JsonKey(name: 'role', fromJson: _stringOrNull) String? rawRole,@JsonKey(fromJson: _stringOrNull) String? formatId,@JsonKey(name: 'imageKind', fromJson: _stringOrNull) String? rawImageKind,@JsonKey(fromJson: _boolOrFalse) bool formatFellBack,@JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawReview,@JsonKey(fromJson: _stringOrNull) String? cardText,@JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawReferencePhoto,@JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawNews,@JsonKey(fromJson: _stringOrNull) String? writtenAs,@JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawIdea,@JsonKey(fromJson: _stringOrNull) String? structureName,@JsonKey(fromJson: _boolOrFalse) bool textOnly,@JsonKey(fromJson: _stringOrNull) String? posterStyle
});




}
/// @nodoc
class _$PlanSlotCopyWithImpl<$Res>
    implements $PlanSlotCopyWith<$Res> {
  _$PlanSlotCopyWithImpl(this._self, this._then);

  final PlanSlot _self;
  final $Res Function(PlanSlot) _then;

/// Create a copy of PlanSlot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? day = null,Object? type = null,Object? format = null,Object? previewImageUrl = freezed,Object? fullImageUrl = freezed,Object? angle = null,Object? title = null,Object? titleEditedByUser = null,Object? hashtags = null,Object? status = null,Object? postId = freezed,Object? rawKind = freezed,Object? restDay = null,Object? artifact = freezed,Object? posterTag = freezed,Object? rawRole = freezed,Object? formatId = freezed,Object? rawImageKind = freezed,Object? formatFellBack = null,Object? rawReview = freezed,Object? cardText = freezed,Object? rawReferencePhoto = freezed,Object? rawNews = freezed,Object? writtenAs = freezed,Object? rawIdea = freezed,Object? structureName = freezed,Object? textOnly = null,Object? posterStyle = freezed,}) {
  return _then(_self.copyWith(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as String,previewImageUrl: freezed == previewImageUrl ? _self.previewImageUrl : previewImageUrl // ignore: cast_nullable_to_non_nullable
as String?,fullImageUrl: freezed == fullImageUrl ? _self.fullImageUrl : fullImageUrl // ignore: cast_nullable_to_non_nullable
as String?,angle: null == angle ? _self.angle : angle // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,titleEditedByUser: null == titleEditedByUser ? _self.titleEditedByUser : titleEditedByUser // ignore: cast_nullable_to_non_nullable
as bool,hashtags: null == hashtags ? _self.hashtags : hashtags // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SlotStatus,postId: freezed == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String?,rawKind: freezed == rawKind ? _self.rawKind : rawKind // ignore: cast_nullable_to_non_nullable
as String?,restDay: null == restDay ? _self.restDay : restDay // ignore: cast_nullable_to_non_nullable
as bool,artifact: freezed == artifact ? _self.artifact : artifact // ignore: cast_nullable_to_non_nullable
as String?,posterTag: freezed == posterTag ? _self.posterTag : posterTag // ignore: cast_nullable_to_non_nullable
as String?,rawRole: freezed == rawRole ? _self.rawRole : rawRole // ignore: cast_nullable_to_non_nullable
as String?,formatId: freezed == formatId ? _self.formatId : formatId // ignore: cast_nullable_to_non_nullable
as String?,rawImageKind: freezed == rawImageKind ? _self.rawImageKind : rawImageKind // ignore: cast_nullable_to_non_nullable
as String?,formatFellBack: null == formatFellBack ? _self.formatFellBack : formatFellBack // ignore: cast_nullable_to_non_nullable
as bool,rawReview: freezed == rawReview ? _self.rawReview : rawReview // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,cardText: freezed == cardText ? _self.cardText : cardText // ignore: cast_nullable_to_non_nullable
as String?,rawReferencePhoto: freezed == rawReferencePhoto ? _self.rawReferencePhoto : rawReferencePhoto // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,rawNews: freezed == rawNews ? _self.rawNews : rawNews // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,writtenAs: freezed == writtenAs ? _self.writtenAs : writtenAs // ignore: cast_nullable_to_non_nullable
as String?,rawIdea: freezed == rawIdea ? _self.rawIdea : rawIdea // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,structureName: freezed == structureName ? _self.structureName : structureName // ignore: cast_nullable_to_non_nullable
as String?,textOnly: null == textOnly ? _self.textOnly : textOnly // ignore: cast_nullable_to_non_nullable
as bool,posterStyle: freezed == posterStyle ? _self.posterStyle : posterStyle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlanSlot].
extension PlanSlotPatterns on PlanSlot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlanSlot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlanSlot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlanSlot value)  $default,){
final _that = this;
switch (_that) {
case _PlanSlot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlanSlot value)?  $default,){
final _that = this;
switch (_that) {
case _PlanSlot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String day,  String type,  String format,  String? previewImageUrl,  String? fullImageUrl,  String angle,  String title,  bool titleEditedByUser,  List<String> hashtags, @JsonKey(unknownEnumValue: SlotStatus.planned)  SlotStatus status,  String? postId, @JsonKey(name: 'kind')  String? rawKind,  bool restDay,  String? artifact,  String? posterTag, @JsonKey(name: 'role', fromJson: _stringOrNull)  String? rawRole, @JsonKey(fromJson: _stringOrNull)  String? formatId, @JsonKey(name: 'imageKind', fromJson: _stringOrNull)  String? rawImageKind, @JsonKey(fromJson: _boolOrFalse)  bool formatFellBack, @JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReview, @JsonKey(fromJson: _stringOrNull)  String? cardText, @JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReferencePhoto, @JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawNews, @JsonKey(fromJson: _stringOrNull)  String? writtenAs, @JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawIdea, @JsonKey(fromJson: _stringOrNull)  String? structureName, @JsonKey(fromJson: _boolOrFalse)  bool textOnly, @JsonKey(fromJson: _stringOrNull)  String? posterStyle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlanSlot() when $default != null:
return $default(_that.day,_that.type,_that.format,_that.previewImageUrl,_that.fullImageUrl,_that.angle,_that.title,_that.titleEditedByUser,_that.hashtags,_that.status,_that.postId,_that.rawKind,_that.restDay,_that.artifact,_that.posterTag,_that.rawRole,_that.formatId,_that.rawImageKind,_that.formatFellBack,_that.rawReview,_that.cardText,_that.rawReferencePhoto,_that.rawNews,_that.writtenAs,_that.rawIdea,_that.structureName,_that.textOnly,_that.posterStyle);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String day,  String type,  String format,  String? previewImageUrl,  String? fullImageUrl,  String angle,  String title,  bool titleEditedByUser,  List<String> hashtags, @JsonKey(unknownEnumValue: SlotStatus.planned)  SlotStatus status,  String? postId, @JsonKey(name: 'kind')  String? rawKind,  bool restDay,  String? artifact,  String? posterTag, @JsonKey(name: 'role', fromJson: _stringOrNull)  String? rawRole, @JsonKey(fromJson: _stringOrNull)  String? formatId, @JsonKey(name: 'imageKind', fromJson: _stringOrNull)  String? rawImageKind, @JsonKey(fromJson: _boolOrFalse)  bool formatFellBack, @JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReview, @JsonKey(fromJson: _stringOrNull)  String? cardText, @JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReferencePhoto, @JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawNews, @JsonKey(fromJson: _stringOrNull)  String? writtenAs, @JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawIdea, @JsonKey(fromJson: _stringOrNull)  String? structureName, @JsonKey(fromJson: _boolOrFalse)  bool textOnly, @JsonKey(fromJson: _stringOrNull)  String? posterStyle)  $default,) {final _that = this;
switch (_that) {
case _PlanSlot():
return $default(_that.day,_that.type,_that.format,_that.previewImageUrl,_that.fullImageUrl,_that.angle,_that.title,_that.titleEditedByUser,_that.hashtags,_that.status,_that.postId,_that.rawKind,_that.restDay,_that.artifact,_that.posterTag,_that.rawRole,_that.formatId,_that.rawImageKind,_that.formatFellBack,_that.rawReview,_that.cardText,_that.rawReferencePhoto,_that.rawNews,_that.writtenAs,_that.rawIdea,_that.structureName,_that.textOnly,_that.posterStyle);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String day,  String type,  String format,  String? previewImageUrl,  String? fullImageUrl,  String angle,  String title,  bool titleEditedByUser,  List<String> hashtags, @JsonKey(unknownEnumValue: SlotStatus.planned)  SlotStatus status,  String? postId, @JsonKey(name: 'kind')  String? rawKind,  bool restDay,  String? artifact,  String? posterTag, @JsonKey(name: 'role', fromJson: _stringOrNull)  String? rawRole, @JsonKey(fromJson: _stringOrNull)  String? formatId, @JsonKey(name: 'imageKind', fromJson: _stringOrNull)  String? rawImageKind, @JsonKey(fromJson: _boolOrFalse)  bool formatFellBack, @JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReview, @JsonKey(fromJson: _stringOrNull)  String? cardText, @JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawReferencePhoto, @JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawNews, @JsonKey(fromJson: _stringOrNull)  String? writtenAs, @JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawIdea, @JsonKey(fromJson: _stringOrNull)  String? structureName, @JsonKey(fromJson: _boolOrFalse)  bool textOnly, @JsonKey(fromJson: _stringOrNull)  String? posterStyle)?  $default,) {final _that = this;
switch (_that) {
case _PlanSlot() when $default != null:
return $default(_that.day,_that.type,_that.format,_that.previewImageUrl,_that.fullImageUrl,_that.angle,_that.title,_that.titleEditedByUser,_that.hashtags,_that.status,_that.postId,_that.rawKind,_that.restDay,_that.artifact,_that.posterTag,_that.rawRole,_that.formatId,_that.rawImageKind,_that.formatFellBack,_that.rawReview,_that.cardText,_that.rawReferencePhoto,_that.rawNews,_that.writtenAs,_that.rawIdea,_that.structureName,_that.textOnly,_that.posterStyle);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlanSlot extends PlanSlot {
  const _PlanSlot({required this.day, this.type = 'general', this.format = 'text', this.previewImageUrl, this.fullImageUrl, this.angle = '', this.title = '', this.titleEditedByUser = false, final  List<String> hashtags = const <String>[], @JsonKey(unknownEnumValue: SlotStatus.planned) this.status = SlotStatus.planned, this.postId, @JsonKey(name: 'kind') this.rawKind, this.restDay = false, this.artifact, this.posterTag, @JsonKey(name: 'role', fromJson: _stringOrNull) this.rawRole, @JsonKey(fromJson: _stringOrNull) this.formatId, @JsonKey(name: 'imageKind', fromJson: _stringOrNull) this.rawImageKind, @JsonKey(fromJson: _boolOrFalse) this.formatFellBack = false, @JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough) final  Map<String, dynamic>? rawReview, @JsonKey(fromJson: _stringOrNull) this.cardText, @JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough) final  Map<String, dynamic>? rawReferencePhoto, @JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough) final  Map<String, dynamic>? rawNews, @JsonKey(fromJson: _stringOrNull) this.writtenAs, @JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough) final  Map<String, dynamic>? rawIdea, @JsonKey(fromJson: _stringOrNull) this.structureName, @JsonKey(fromJson: _boolOrFalse) this.textOnly = false, @JsonKey(fromJson: _stringOrNull) this.posterStyle}): _hashtags = hashtags,_rawReview = rawReview,_rawReferencePhoto = rawReferencePhoto,_rawNews = rawNews,_rawIdea = rawIdea,super._();
  factory _PlanSlot.fromJson(Map<String, dynamic> json) => _$PlanSlotFromJson(json);

/// 'Monday' … 'Sunday'.
@override final  String day;
/// The content type — 'niche', 'general', 'productive', 'poll'.
@override@JsonKey() final  String type;
/// 'text' | 'image' | 'poll' | 'carousel'.
@override@JsonKey() final  String format;
/// The day's poster, when one has been generated.
///
/// Derived by the server on read (`getWeekPlan`) from the post this slot
/// points at — a thumbnail where one exists, never an inline `data:` URI.
/// Absent until the day is generated, and absent for a slot that produces
/// no image.
@override final  String? previewImageUrl;
/// The same poster at full size, for the tap-to-open sheet.
///
/// Separate from [previewImageUrl] because that one is a 160px thumbnail —
/// right for the card, a smear at full width.
@override final  String? fullImageUrl;
/// The editorial angle the model was given. Free text it may rewrite.
@override@JsonKey() final  String angle;
@override@JsonKey() final  String title;
@override@JsonKey() final  bool titleEditedByUser;
 final  List<String> _hashtags;
@override@JsonKey() List<String> get hashtags {
  if (_hashtags is EqualUnmodifiableListView) return _hashtags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hashtags);
}

@override@JsonKey(unknownEnumValue: SlotStatus.planned) final  SlotStatus status;
/// The server id of the generated post, once one exists.
@override final  String? postId;
/// What this day produces. **Absent on every plan written before the
/// pivot**, which is why it is nullable and why nothing reads it directly
/// — go through [kind], the mirror of the web's `slotKind()`.
///
/// Reading the raw field would resolve those rows to null and blank the
/// grid for anyone mid-week when this shipped.
@override@JsonKey(name: 'kind') final  String? rawKind;
/// A maintenance-mode rest day. Reduced-cadence users get these.
///
/// Pre-pivot rows carry only this, which is how [kind] reconstructs their
/// kind: the product had exactly two states then, rest or a post.
@override@JsonKey() final  bool restDay;
/// This slot carries a takeaway in its first comment. Decided by the
/// planner rather than at generation time, so the user can see which days
/// will have one before any of them are written.
@override final  String? artifact;
/// Which poster style this day gets — 'comparison', 'infographic', …
/// A property of the WEEK, not a coin flip per post.
@override final  String? posterTag;
/// The role the day asked for (`teach | story | opinion`). Go through
/// [role], which falls back to the format's own.
@override@JsonKey(name: 'role', fromJson: _stringOrNull) final  String? rawRole;
/// The playbook format (`numbered_steps`, `timeline`, …). Null on a
/// legacy day — never [format], which shipped builds print raw.
@override@JsonKey(fromJson: _stringOrNull) final  String? formatId;
/// How the image is made. Go through [imageKind].
@override@JsonKey(name: 'imageKind', fromJson: _stringOrNull) final  String? rawImageKind;
/// The role's own formats had no facts behind them, so the day fell back
/// to another list ("Add a real story to unlock story posts").
@override@JsonKey(fromJson: _boolOrFalse) final  bool formatFellBack;
/// The playbook review the server stored. Go through [review].
 final  Map<String, dynamic>? _rawReview;
/// The playbook review the server stored. Go through [review].
@override@JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawReview {
  final value = _rawReview;
  if (value == null) return null;
  if (_rawReview is EqualUnmodifiableMapView) return _rawReview;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// The text a quote or text card prints.
@override@JsonKey(fromJson: _stringOrNull) final  String? cardText;
/// `{ path, uploadedAt }` in the PRIVATE bucket — a path, never a URL.
 final  Map<String, dynamic>? _rawReferencePhoto;
/// `{ path, uploadedAt }` in the PRIVATE bucket — a path, never a URL.
@override@JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawReferencePhoto {
  final value = _rawReferencePhoto;
  if (value == null) return null;
  if (_rawReferencePhoto is EqualUnmodifiableMapView) return _rawReferencePhoto;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// The week's news headlines, on the news day only. Go through [news].
 final  Map<String, dynamic>? _rawNews;
/// The week's news headlines, on the news day only. Go through [news].
@override@JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawNews {
  final value = _rawNews;
  if (value == null) return null;
  if (_rawNews is EqualUnmodifiableMapView) return _rawNews;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// `'slay'` on a day planned from the idea pool (3 Dec 2026): the post is
/// written as a SLAY post. Go through [isSlay].
@override@JsonKey(fromJson: _stringOrNull) final  String? writtenAs;
/// `{ key, source, label, chosen, structureKey }` — where a SLAY day's
/// idea comes from. Go through [ideaSource] / [ideaLabel].
 final  Map<String, dynamic>? _rawIdea;
/// `{ key, source, label, chosen, structureKey }` — where a SLAY day's
/// idea comes from. Go through [ideaSource] / [ideaLabel].
@override@JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawIdea {
  final value = _rawIdea;
  if (value == null) return null;
  if (_rawIdea is EqualUnmodifiableMapView) return _rawIdea;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// The library structure the day is written in ("Shape: …").
@override@JsonKey(fromJson: _stringOrNull) final  String? structureName;
/// "No image · Text only" was chosen for this day.
@override@JsonKey(fromJson: _boolOrFalse) final  bool textOnly;
/// A company page's poster style for this day (`professional`, `anime`,
/// … — the web's `lib/poster-style.ts`), or null for the page's default.
@override@JsonKey(fromJson: _stringOrNull) final  String? posterStyle;

/// Create a copy of PlanSlot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlanSlotCopyWith<_PlanSlot> get copyWith => __$PlanSlotCopyWithImpl<_PlanSlot>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlanSlotToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlanSlot&&(identical(other.day, day) || other.day == day)&&(identical(other.type, type) || other.type == type)&&(identical(other.format, format) || other.format == format)&&(identical(other.previewImageUrl, previewImageUrl) || other.previewImageUrl == previewImageUrl)&&(identical(other.fullImageUrl, fullImageUrl) || other.fullImageUrl == fullImageUrl)&&(identical(other.angle, angle) || other.angle == angle)&&(identical(other.title, title) || other.title == title)&&(identical(other.titleEditedByUser, titleEditedByUser) || other.titleEditedByUser == titleEditedByUser)&&const DeepCollectionEquality().equals(other._hashtags, _hashtags)&&(identical(other.status, status) || other.status == status)&&(identical(other.postId, postId) || other.postId == postId)&&(identical(other.rawKind, rawKind) || other.rawKind == rawKind)&&(identical(other.restDay, restDay) || other.restDay == restDay)&&(identical(other.artifact, artifact) || other.artifact == artifact)&&(identical(other.posterTag, posterTag) || other.posterTag == posterTag)&&(identical(other.rawRole, rawRole) || other.rawRole == rawRole)&&(identical(other.formatId, formatId) || other.formatId == formatId)&&(identical(other.rawImageKind, rawImageKind) || other.rawImageKind == rawImageKind)&&(identical(other.formatFellBack, formatFellBack) || other.formatFellBack == formatFellBack)&&const DeepCollectionEquality().equals(other._rawReview, _rawReview)&&(identical(other.cardText, cardText) || other.cardText == cardText)&&const DeepCollectionEquality().equals(other._rawReferencePhoto, _rawReferencePhoto)&&const DeepCollectionEquality().equals(other._rawNews, _rawNews)&&(identical(other.writtenAs, writtenAs) || other.writtenAs == writtenAs)&&const DeepCollectionEquality().equals(other._rawIdea, _rawIdea)&&(identical(other.structureName, structureName) || other.structureName == structureName)&&(identical(other.textOnly, textOnly) || other.textOnly == textOnly)&&(identical(other.posterStyle, posterStyle) || other.posterStyle == posterStyle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,day,type,format,previewImageUrl,fullImageUrl,angle,title,titleEditedByUser,const DeepCollectionEquality().hash(_hashtags),status,postId,rawKind,restDay,artifact,posterTag,rawRole,formatId,rawImageKind,formatFellBack,const DeepCollectionEquality().hash(_rawReview),cardText,const DeepCollectionEquality().hash(_rawReferencePhoto),const DeepCollectionEquality().hash(_rawNews),writtenAs,const DeepCollectionEquality().hash(_rawIdea),structureName,textOnly,posterStyle]);

@override
String toString() {
  return 'PlanSlot(day: $day, type: $type, format: $format, previewImageUrl: $previewImageUrl, fullImageUrl: $fullImageUrl, angle: $angle, title: $title, titleEditedByUser: $titleEditedByUser, hashtags: $hashtags, status: $status, postId: $postId, rawKind: $rawKind, restDay: $restDay, artifact: $artifact, posterTag: $posterTag, rawRole: $rawRole, formatId: $formatId, rawImageKind: $rawImageKind, formatFellBack: $formatFellBack, rawReview: $rawReview, cardText: $cardText, rawReferencePhoto: $rawReferencePhoto, rawNews: $rawNews, writtenAs: $writtenAs, rawIdea: $rawIdea, structureName: $structureName, textOnly: $textOnly, posterStyle: $posterStyle)';
}


}

/// @nodoc
abstract mixin class _$PlanSlotCopyWith<$Res> implements $PlanSlotCopyWith<$Res> {
  factory _$PlanSlotCopyWith(_PlanSlot value, $Res Function(_PlanSlot) _then) = __$PlanSlotCopyWithImpl;
@override @useResult
$Res call({
 String day, String type, String format, String? previewImageUrl, String? fullImageUrl, String angle, String title, bool titleEditedByUser, List<String> hashtags,@JsonKey(unknownEnumValue: SlotStatus.planned) SlotStatus status, String? postId,@JsonKey(name: 'kind') String? rawKind, bool restDay, String? artifact, String? posterTag,@JsonKey(name: 'role', fromJson: _stringOrNull) String? rawRole,@JsonKey(fromJson: _stringOrNull) String? formatId,@JsonKey(name: 'imageKind', fromJson: _stringOrNull) String? rawImageKind,@JsonKey(fromJson: _boolOrFalse) bool formatFellBack,@JsonKey(name: 'review', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawReview,@JsonKey(fromJson: _stringOrNull) String? cardText,@JsonKey(name: 'referencePhoto', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawReferencePhoto,@JsonKey(name: 'news', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawNews,@JsonKey(fromJson: _stringOrNull) String? writtenAs,@JsonKey(name: 'idea', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawIdea,@JsonKey(fromJson: _stringOrNull) String? structureName,@JsonKey(fromJson: _boolOrFalse) bool textOnly,@JsonKey(fromJson: _stringOrNull) String? posterStyle
});




}
/// @nodoc
class __$PlanSlotCopyWithImpl<$Res>
    implements _$PlanSlotCopyWith<$Res> {
  __$PlanSlotCopyWithImpl(this._self, this._then);

  final _PlanSlot _self;
  final $Res Function(_PlanSlot) _then;

/// Create a copy of PlanSlot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? day = null,Object? type = null,Object? format = null,Object? previewImageUrl = freezed,Object? fullImageUrl = freezed,Object? angle = null,Object? title = null,Object? titleEditedByUser = null,Object? hashtags = null,Object? status = null,Object? postId = freezed,Object? rawKind = freezed,Object? restDay = null,Object? artifact = freezed,Object? posterTag = freezed,Object? rawRole = freezed,Object? formatId = freezed,Object? rawImageKind = freezed,Object? formatFellBack = null,Object? rawReview = freezed,Object? cardText = freezed,Object? rawReferencePhoto = freezed,Object? rawNews = freezed,Object? writtenAs = freezed,Object? rawIdea = freezed,Object? structureName = freezed,Object? textOnly = null,Object? posterStyle = freezed,}) {
  return _then(_PlanSlot(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,format: null == format ? _self.format : format // ignore: cast_nullable_to_non_nullable
as String,previewImageUrl: freezed == previewImageUrl ? _self.previewImageUrl : previewImageUrl // ignore: cast_nullable_to_non_nullable
as String?,fullImageUrl: freezed == fullImageUrl ? _self.fullImageUrl : fullImageUrl // ignore: cast_nullable_to_non_nullable
as String?,angle: null == angle ? _self.angle : angle // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,titleEditedByUser: null == titleEditedByUser ? _self.titleEditedByUser : titleEditedByUser // ignore: cast_nullable_to_non_nullable
as bool,hashtags: null == hashtags ? _self._hashtags : hashtags // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SlotStatus,postId: freezed == postId ? _self.postId : postId // ignore: cast_nullable_to_non_nullable
as String?,rawKind: freezed == rawKind ? _self.rawKind : rawKind // ignore: cast_nullable_to_non_nullable
as String?,restDay: null == restDay ? _self.restDay : restDay // ignore: cast_nullable_to_non_nullable
as bool,artifact: freezed == artifact ? _self.artifact : artifact // ignore: cast_nullable_to_non_nullable
as String?,posterTag: freezed == posterTag ? _self.posterTag : posterTag // ignore: cast_nullable_to_non_nullable
as String?,rawRole: freezed == rawRole ? _self.rawRole : rawRole // ignore: cast_nullable_to_non_nullable
as String?,formatId: freezed == formatId ? _self.formatId : formatId // ignore: cast_nullable_to_non_nullable
as String?,rawImageKind: freezed == rawImageKind ? _self.rawImageKind : rawImageKind // ignore: cast_nullable_to_non_nullable
as String?,formatFellBack: null == formatFellBack ? _self.formatFellBack : formatFellBack // ignore: cast_nullable_to_non_nullable
as bool,rawReview: freezed == rawReview ? _self._rawReview : rawReview // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,cardText: freezed == cardText ? _self.cardText : cardText // ignore: cast_nullable_to_non_nullable
as String?,rawReferencePhoto: freezed == rawReferencePhoto ? _self._rawReferencePhoto : rawReferencePhoto // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,rawNews: freezed == rawNews ? _self._rawNews : rawNews // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,writtenAs: freezed == writtenAs ? _self.writtenAs : writtenAs // ignore: cast_nullable_to_non_nullable
as String?,rawIdea: freezed == rawIdea ? _self._rawIdea : rawIdea // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,structureName: freezed == structureName ? _self.structureName : structureName // ignore: cast_nullable_to_non_nullable
as String?,textOnly: null == textOnly ? _self.textOnly : textOnly // ignore: cast_nullable_to_non_nullable
as bool,posterStyle: freezed == posterStyle ? _self.posterStyle : posterStyle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$WeekPlan {

 String get id; int get weekNumber; int get season; String? get phase; String? get topic; List<PlanSlot> get posts; String? get generatedAt;
/// Create a copy of WeekPlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WeekPlanCopyWith<WeekPlan> get copyWith => _$WeekPlanCopyWithImpl<WeekPlan>(this as WeekPlan, _$identity);

  /// Serializes this WeekPlan to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WeekPlan&&(identical(other.id, id) || other.id == id)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.topic, topic) || other.topic == topic)&&const DeepCollectionEquality().equals(other.posts, posts)&&(identical(other.generatedAt, generatedAt) || other.generatedAt == generatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,weekNumber,season,phase,topic,const DeepCollectionEquality().hash(posts),generatedAt);

@override
String toString() {
  return 'WeekPlan(id: $id, weekNumber: $weekNumber, season: $season, phase: $phase, topic: $topic, posts: $posts, generatedAt: $generatedAt)';
}


}

/// @nodoc
abstract mixin class $WeekPlanCopyWith<$Res>  {
  factory $WeekPlanCopyWith(WeekPlan value, $Res Function(WeekPlan) _then) = _$WeekPlanCopyWithImpl;
@useResult
$Res call({
 String id, int weekNumber, int season, String? phase, String? topic, List<PlanSlot> posts, String? generatedAt
});




}
/// @nodoc
class _$WeekPlanCopyWithImpl<$Res>
    implements $WeekPlanCopyWith<$Res> {
  _$WeekPlanCopyWithImpl(this._self, this._then);

  final WeekPlan _self;
  final $Res Function(WeekPlan) _then;

/// Create a copy of WeekPlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? weekNumber = null,Object? season = null,Object? phase = freezed,Object? topic = freezed,Object? posts = null,Object? generatedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,phase: freezed == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as String?,topic: freezed == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as String?,posts: null == posts ? _self.posts : posts // ignore: cast_nullable_to_non_nullable
as List<PlanSlot>,generatedAt: freezed == generatedAt ? _self.generatedAt : generatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WeekPlan].
extension WeekPlanPatterns on WeekPlan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WeekPlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WeekPlan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WeekPlan value)  $default,){
final _that = this;
switch (_that) {
case _WeekPlan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WeekPlan value)?  $default,){
final _that = this;
switch (_that) {
case _WeekPlan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int weekNumber,  int season,  String? phase,  String? topic,  List<PlanSlot> posts,  String? generatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WeekPlan() when $default != null:
return $default(_that.id,_that.weekNumber,_that.season,_that.phase,_that.topic,_that.posts,_that.generatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int weekNumber,  int season,  String? phase,  String? topic,  List<PlanSlot> posts,  String? generatedAt)  $default,) {final _that = this;
switch (_that) {
case _WeekPlan():
return $default(_that.id,_that.weekNumber,_that.season,_that.phase,_that.topic,_that.posts,_that.generatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int weekNumber,  int season,  String? phase,  String? topic,  List<PlanSlot> posts,  String? generatedAt)?  $default,) {final _that = this;
switch (_that) {
case _WeekPlan() when $default != null:
return $default(_that.id,_that.weekNumber,_that.season,_that.phase,_that.topic,_that.posts,_that.generatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WeekPlan extends WeekPlan {
  const _WeekPlan({required this.id, required this.weekNumber, required this.season, this.phase, this.topic, final  List<PlanSlot> posts = const <PlanSlot>[], this.generatedAt}): _posts = posts,super._();
  factory _WeekPlan.fromJson(Map<String, dynamic> json) => _$WeekPlanFromJson(json);

@override final  String id;
@override final  int weekNumber;
@override final  int season;
@override final  String? phase;
@override final  String? topic;
 final  List<PlanSlot> _posts;
@override@JsonKey() List<PlanSlot> get posts {
  if (_posts is EqualUnmodifiableListView) return _posts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_posts);
}

@override final  String? generatedAt;

/// Create a copy of WeekPlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WeekPlanCopyWith<_WeekPlan> get copyWith => __$WeekPlanCopyWithImpl<_WeekPlan>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WeekPlanToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WeekPlan&&(identical(other.id, id) || other.id == id)&&(identical(other.weekNumber, weekNumber) || other.weekNumber == weekNumber)&&(identical(other.season, season) || other.season == season)&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.topic, topic) || other.topic == topic)&&const DeepCollectionEquality().equals(other._posts, _posts)&&(identical(other.generatedAt, generatedAt) || other.generatedAt == generatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,weekNumber,season,phase,topic,const DeepCollectionEquality().hash(_posts),generatedAt);

@override
String toString() {
  return 'WeekPlan(id: $id, weekNumber: $weekNumber, season: $season, phase: $phase, topic: $topic, posts: $posts, generatedAt: $generatedAt)';
}


}

/// @nodoc
abstract mixin class _$WeekPlanCopyWith<$Res> implements $WeekPlanCopyWith<$Res> {
  factory _$WeekPlanCopyWith(_WeekPlan value, $Res Function(_WeekPlan) _then) = __$WeekPlanCopyWithImpl;
@override @useResult
$Res call({
 String id, int weekNumber, int season, String? phase, String? topic, List<PlanSlot> posts, String? generatedAt
});




}
/// @nodoc
class __$WeekPlanCopyWithImpl<$Res>
    implements _$WeekPlanCopyWith<$Res> {
  __$WeekPlanCopyWithImpl(this._self, this._then);

  final _WeekPlan _self;
  final $Res Function(_WeekPlan) _then;

/// Create a copy of WeekPlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? weekNumber = null,Object? season = null,Object? phase = freezed,Object? topic = freezed,Object? posts = null,Object? generatedAt = freezed,}) {
  return _then(_WeekPlan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,weekNumber: null == weekNumber ? _self.weekNumber : weekNumber // ignore: cast_nullable_to_non_nullable
as int,season: null == season ? _self.season : season // ignore: cast_nullable_to_non_nullable
as int,phase: freezed == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as String?,topic: freezed == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as String?,posts: null == posts ? _self._posts : posts // ignore: cast_nullable_to_non_nullable
as List<PlanSlot>,generatedAt: freezed == generatedAt ? _self.generatedAt : generatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$PlannerState {

 WeekPlan? get plan; int get currentWeekNumber; int get currentSeason; String? get upcomingTopic; String? get upcomingPhase; String? get upcomingTitle;/// The image step's defaults (additive, 21 Dec 2026): who gets an AI
/// poster and in which style. Go through [imageDefaults].
@JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawImageDefaults;
/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlannerStateCopyWith<PlannerState> get copyWith => _$PlannerStateCopyWithImpl<PlannerState>(this as PlannerState, _$identity);

  /// Serializes this PlannerState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlannerState&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.currentWeekNumber, currentWeekNumber) || other.currentWeekNumber == currentWeekNumber)&&(identical(other.currentSeason, currentSeason) || other.currentSeason == currentSeason)&&(identical(other.upcomingTopic, upcomingTopic) || other.upcomingTopic == upcomingTopic)&&(identical(other.upcomingPhase, upcomingPhase) || other.upcomingPhase == upcomingPhase)&&(identical(other.upcomingTitle, upcomingTitle) || other.upcomingTitle == upcomingTitle)&&const DeepCollectionEquality().equals(other.rawImageDefaults, rawImageDefaults));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,plan,currentWeekNumber,currentSeason,upcomingTopic,upcomingPhase,upcomingTitle,const DeepCollectionEquality().hash(rawImageDefaults));

@override
String toString() {
  return 'PlannerState(plan: $plan, currentWeekNumber: $currentWeekNumber, currentSeason: $currentSeason, upcomingTopic: $upcomingTopic, upcomingPhase: $upcomingPhase, upcomingTitle: $upcomingTitle, rawImageDefaults: $rawImageDefaults)';
}


}

/// @nodoc
abstract mixin class $PlannerStateCopyWith<$Res>  {
  factory $PlannerStateCopyWith(PlannerState value, $Res Function(PlannerState) _then) = _$PlannerStateCopyWithImpl;
@useResult
$Res call({
 WeekPlan? plan, int currentWeekNumber, int currentSeason, String? upcomingTopic, String? upcomingPhase, String? upcomingTitle,@JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawImageDefaults
});


$WeekPlanCopyWith<$Res>? get plan;

}
/// @nodoc
class _$PlannerStateCopyWithImpl<$Res>
    implements $PlannerStateCopyWith<$Res> {
  _$PlannerStateCopyWithImpl(this._self, this._then);

  final PlannerState _self;
  final $Res Function(PlannerState) _then;

/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = freezed,Object? currentWeekNumber = null,Object? currentSeason = null,Object? upcomingTopic = freezed,Object? upcomingPhase = freezed,Object? upcomingTitle = freezed,Object? rawImageDefaults = freezed,}) {
  return _then(_self.copyWith(
plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as WeekPlan?,currentWeekNumber: null == currentWeekNumber ? _self.currentWeekNumber : currentWeekNumber // ignore: cast_nullable_to_non_nullable
as int,currentSeason: null == currentSeason ? _self.currentSeason : currentSeason // ignore: cast_nullable_to_non_nullable
as int,upcomingTopic: freezed == upcomingTopic ? _self.upcomingTopic : upcomingTopic // ignore: cast_nullable_to_non_nullable
as String?,upcomingPhase: freezed == upcomingPhase ? _self.upcomingPhase : upcomingPhase // ignore: cast_nullable_to_non_nullable
as String?,upcomingTitle: freezed == upcomingTitle ? _self.upcomingTitle : upcomingTitle // ignore: cast_nullable_to_non_nullable
as String?,rawImageDefaults: freezed == rawImageDefaults ? _self.rawImageDefaults : rawImageDefaults // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}
/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WeekPlanCopyWith<$Res>? get plan {
    if (_self.plan == null) {
    return null;
  }

  return $WeekPlanCopyWith<$Res>(_self.plan!, (value) {
    return _then(_self.copyWith(plan: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlannerState].
extension PlannerStatePatterns on PlannerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlannerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlannerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlannerState value)  $default,){
final _that = this;
switch (_that) {
case _PlannerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlannerState value)?  $default,){
final _that = this;
switch (_that) {
case _PlannerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WeekPlan? plan,  int currentWeekNumber,  int currentSeason,  String? upcomingTopic,  String? upcomingPhase,  String? upcomingTitle, @JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawImageDefaults)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlannerState() when $default != null:
return $default(_that.plan,_that.currentWeekNumber,_that.currentSeason,_that.upcomingTopic,_that.upcomingPhase,_that.upcomingTitle,_that.rawImageDefaults);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WeekPlan? plan,  int currentWeekNumber,  int currentSeason,  String? upcomingTopic,  String? upcomingPhase,  String? upcomingTitle, @JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawImageDefaults)  $default,) {final _that = this;
switch (_that) {
case _PlannerState():
return $default(_that.plan,_that.currentWeekNumber,_that.currentSeason,_that.upcomingTopic,_that.upcomingPhase,_that.upcomingTitle,_that.rawImageDefaults);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WeekPlan? plan,  int currentWeekNumber,  int currentSeason,  String? upcomingTopic,  String? upcomingPhase,  String? upcomingTitle, @JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough)  Map<String, dynamic>? rawImageDefaults)?  $default,) {final _that = this;
switch (_that) {
case _PlannerState() when $default != null:
return $default(_that.plan,_that.currentWeekNumber,_that.currentSeason,_that.upcomingTopic,_that.upcomingPhase,_that.upcomingTitle,_that.rawImageDefaults);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlannerState extends PlannerState {
  const _PlannerState({this.plan, this.currentWeekNumber = 1, this.currentSeason = 1, this.upcomingTopic, this.upcomingPhase, this.upcomingTitle, @JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough) final  Map<String, dynamic>? rawImageDefaults}): _rawImageDefaults = rawImageDefaults,super._();
  factory _PlannerState.fromJson(Map<String, dynamic> json) => _$PlannerStateFromJson(json);

@override final  WeekPlan? plan;
@override@JsonKey() final  int currentWeekNumber;
@override@JsonKey() final  int currentSeason;
@override final  String? upcomingTopic;
@override final  String? upcomingPhase;
@override final  String? upcomingTitle;
/// The image step's defaults (additive, 21 Dec 2026): who gets an AI
/// poster and in which style. Go through [imageDefaults].
 final  Map<String, dynamic>? _rawImageDefaults;
/// The image step's defaults (additive, 21 Dec 2026): who gets an AI
/// poster and in which style. Go through [imageDefaults].
@override@JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? get rawImageDefaults {
  final value = _rawImageDefaults;
  if (value == null) return null;
  if (_rawImageDefaults is EqualUnmodifiableMapView) return _rawImageDefaults;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlannerStateCopyWith<_PlannerState> get copyWith => __$PlannerStateCopyWithImpl<_PlannerState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlannerStateToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlannerState&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.currentWeekNumber, currentWeekNumber) || other.currentWeekNumber == currentWeekNumber)&&(identical(other.currentSeason, currentSeason) || other.currentSeason == currentSeason)&&(identical(other.upcomingTopic, upcomingTopic) || other.upcomingTopic == upcomingTopic)&&(identical(other.upcomingPhase, upcomingPhase) || other.upcomingPhase == upcomingPhase)&&(identical(other.upcomingTitle, upcomingTitle) || other.upcomingTitle == upcomingTitle)&&const DeepCollectionEquality().equals(other._rawImageDefaults, _rawImageDefaults));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,plan,currentWeekNumber,currentSeason,upcomingTopic,upcomingPhase,upcomingTitle,const DeepCollectionEquality().hash(_rawImageDefaults));

@override
String toString() {
  return 'PlannerState(plan: $plan, currentWeekNumber: $currentWeekNumber, currentSeason: $currentSeason, upcomingTopic: $upcomingTopic, upcomingPhase: $upcomingPhase, upcomingTitle: $upcomingTitle, rawImageDefaults: $rawImageDefaults)';
}


}

/// @nodoc
abstract mixin class _$PlannerStateCopyWith<$Res> implements $PlannerStateCopyWith<$Res> {
  factory _$PlannerStateCopyWith(_PlannerState value, $Res Function(_PlannerState) _then) = __$PlannerStateCopyWithImpl;
@override @useResult
$Res call({
 WeekPlan? plan, int currentWeekNumber, int currentSeason, String? upcomingTopic, String? upcomingPhase, String? upcomingTitle,@JsonKey(name: 'imageDefaults', fromJson: _mapOrNull, toJson: _passThrough) Map<String, dynamic>? rawImageDefaults
});


@override $WeekPlanCopyWith<$Res>? get plan;

}
/// @nodoc
class __$PlannerStateCopyWithImpl<$Res>
    implements _$PlannerStateCopyWith<$Res> {
  __$PlannerStateCopyWithImpl(this._self, this._then);

  final _PlannerState _self;
  final $Res Function(_PlannerState) _then;

/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = freezed,Object? currentWeekNumber = null,Object? currentSeason = null,Object? upcomingTopic = freezed,Object? upcomingPhase = freezed,Object? upcomingTitle = freezed,Object? rawImageDefaults = freezed,}) {
  return _then(_PlannerState(
plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as WeekPlan?,currentWeekNumber: null == currentWeekNumber ? _self.currentWeekNumber : currentWeekNumber // ignore: cast_nullable_to_non_nullable
as int,currentSeason: null == currentSeason ? _self.currentSeason : currentSeason // ignore: cast_nullable_to_non_nullable
as int,upcomingTopic: freezed == upcomingTopic ? _self.upcomingTopic : upcomingTopic // ignore: cast_nullable_to_non_nullable
as String?,upcomingPhase: freezed == upcomingPhase ? _self.upcomingPhase : upcomingPhase // ignore: cast_nullable_to_non_nullable
as String?,upcomingTitle: freezed == upcomingTitle ? _self.upcomingTitle : upcomingTitle // ignore: cast_nullable_to_non_nullable
as String?,rawImageDefaults: freezed == rawImageDefaults ? _self._rawImageDefaults : rawImageDefaults // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

/// Create a copy of PlannerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WeekPlanCopyWith<$Res>? get plan {
    if (_self.plan == null) {
    return null;
  }

  return $WeekPlanCopyWith<$Res>(_self.plan!, (value) {
    return _then(_self.copyWith(plan: value));
  });
}
}

// dart format on
