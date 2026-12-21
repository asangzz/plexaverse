// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_post.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PostMetrics _$PostMetricsFromJson(Map<String, dynamic> json) => _PostMetrics(
  impressions: (json['impressions'] as num?)?.toInt() ?? 0,
  comments: (json['comments'] as num?)?.toInt() ?? 0,
  shares: (json['shares'] as num?)?.toInt() ?? 0,
  reactions: (json['reactions'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$PostMetricsToJson(_PostMetrics instance) =>
    <String, dynamic>{
      'impressions': instance.impressions,
      'comments': instance.comments,
      'shares': instance.shares,
      'reactions': instance.reactions,
    };

_PostAuthor _$PostAuthorFromJson(Map<String, dynamic> json) => _PostAuthor(
  id: json['id'] as String,
  profileName: json['profileName'] as String?,
);

Map<String, dynamic> _$PostAuthorToJson(_PostAuthor instance) =>
    <String, dynamic>{'id': instance.id, 'profileName': instance.profileName};

_PostFailure _$PostFailureFromJson(Map<String, dynamic> json) => _PostFailure(
  kind: json['kind'] as String? ?? 'other',
  at: json['at'] == null ? null : DateTime.parse(json['at'] as String),
  notes:
      (json['notes'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  noAccount: json['noAccount'] == null ? false : _trueOnly(json['noAccount']),
);

Map<String, dynamic> _$PostFailureToJson(_PostFailure instance) =>
    <String, dynamic>{
      'kind': instance.kind,
      'at': instance.at?.toIso8601String(),
      'notes': instance.notes,
      'noAccount': instance.noAccount,
    };

_PostMaterial _$PostMaterialFromJson(Map<String, dynamic> json) =>
    _PostMaterial(
      text: json['text'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      addedAt: json['addedAt'] == null
          ? null
          : DateTime.parse(json['addedAt'] as String),
    );

Map<String, dynamic> _$PostMaterialToJson(_PostMaterial instance) =>
    <String, dynamic>{
      'text': instance.text,
      'kind': instance.kind,
      'addedAt': instance.addedAt?.toIso8601String(),
    };

_PostReview _$PostReviewFromJson(Map<String, dynamic> json) => _PostReview(
  ok: json['ok'] as bool? ?? false,
  errors:
      (json['errors'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  warnings:
      (json['warnings'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  refined: json['refined'] == null ? false : _trueOnly(json['refined']),
);

Map<String, dynamic> _$PostReviewToJson(_PostReview instance) =>
    <String, dynamic>{
      'ok': instance.ok,
      'errors': instance.errors,
      'warnings': instance.warnings,
      'refined': instance.refined,
    };

_PostPlannedSlot _$PostPlannedSlotFromJson(Map<String, dynamic> json) =>
    _PostPlannedSlot(
      weekNumber: (json['weekNumber'] as num).toInt(),
      dayIndex: (json['dayIndex'] as num).toInt(),
    );

Map<String, dynamic> _$PostPlannedSlotToJson(_PostPlannedSlot instance) =>
    <String, dynamic>{
      'weekNumber': instance.weekNumber,
      'dayIndex': instance.dayIndex,
    };

_PostReach _$PostReachFromJson(Map<String, dynamic> json) => _PostReach(
  impressions: (json['impressions'] as num?)?.toInt(),
  reactions: (json['reactions'] as num?)?.toInt(),
  comments: (json['comments'] as num?)?.toInt(),
  reposts: (json['reposts'] as num?)?.toInt(),
);

Map<String, dynamic> _$PostReachToJson(_PostReach instance) =>
    <String, dynamic>{
      'impressions': instance.impressions,
      'reactions': instance.reactions,
      'comments': instance.comments,
      'reposts': instance.reposts,
    };

_LibraryPost _$LibraryPostFromJson(Map<String, dynamic> json) => _LibraryPost(
  id: json['id'] as String,
  title: json['title'] as String?,
  content: json['content'] as String? ?? '',
  imageUrl: json['imageUrl'] as String?,
  imageThumbUrl: json['imageThumbUrl'] as String?,
  imageUrls:
      (json['imageUrls'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  status:
      $enumDecodeNullable(
        _$PostLibraryStatusEnumMap,
        json['status'],
        unknownValue: PostLibraryStatus.draft,
      ) ??
      PostLibraryStatus.draft,
  linkedinUrl: json['linkedinUrl'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
  publishedAt: json['publishedAt'] == null
      ? null
      : DateTime.parse(json['publishedAt'] as String),
  scheduledFor: json['scheduledFor'] == null
      ? null
      : DateTime.parse(json['scheduledFor'] as String),
  metrics: json['metrics'] == null
      ? null
      : PostMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
  account: json['account'] == null
      ? null
      : PostAuthor.fromJson(json['account'] as Map<String, dynamic>),
  contentEdited: json['contentEdited'] == null
      ? false
      : _trueOnly(json['contentEdited']),
  aiWritten: json['aiWritten'] == null ? false : _trueOnly(json['aiWritten']),
  failure: json['failure'] == null
      ? null
      : PostFailure.fromJson(json['failure'] as Map<String, dynamic>),
  writtenFrom:
      (json['writtenFrom'] as List<dynamic>?)
          ?.map((e) => PostMaterial.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PostMaterial>[],
  review: json['review'] == null
      ? null
      : PostReview.fromJson(json['review'] as Map<String, dynamic>),
  plannedSlot: json['plannedSlot'] == null
      ? null
      : PostPlannedSlot.fromJson(json['plannedSlot'] as Map<String, dynamic>),
  reach: json['reach'] == null
      ? null
      : PostReach.fromJson(json['reach'] as Map<String, dynamic>),
  reachMeasuredAt: json['reachMeasuredAt'] == null
      ? null
      : DateTime.parse(json['reachMeasuredAt'] as String),
  poll: _pollOf(json['pollData']),
);

Map<String, dynamic> _$LibraryPostToJson(_LibraryPost instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'content': instance.content,
      'imageUrl': instance.imageUrl,
      'imageThumbUrl': instance.imageThumbUrl,
      'imageUrls': instance.imageUrls,
      'status': _$PostLibraryStatusEnumMap[instance.status]!,
      'linkedinUrl': instance.linkedinUrl,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'publishedAt': instance.publishedAt?.toIso8601String(),
      'scheduledFor': instance.scheduledFor?.toIso8601String(),
      'metrics': instance.metrics?.toJson(),
      'account': instance.account?.toJson(),
      'contentEdited': instance.contentEdited,
      'aiWritten': instance.aiWritten,
      'failure': instance.failure?.toJson(),
      'writtenFrom': instance.writtenFrom.map((e) => e.toJson()).toList(),
      'review': instance.review?.toJson(),
      'plannedSlot': instance.plannedSlot?.toJson(),
      'reach': instance.reach?.toJson(),
      'reachMeasuredAt': instance.reachMeasuredAt?.toIso8601String(),
      'pollData': _pollToJson(instance.poll),
    };

const _$PostLibraryStatusEnumMap = {
  PostLibraryStatus.draft: 'draft',
  PostLibraryStatus.pendingApproval: 'pending_approval',
  PostLibraryStatus.approved: 'approved',
  PostLibraryStatus.scheduled: 'scheduled',
  PostLibraryStatus.published: 'published',
  PostLibraryStatus.rejected: 'rejected',
  PostLibraryStatus.failed: 'failed',
};
