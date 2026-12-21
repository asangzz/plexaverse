// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_levels.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HabitLevelView _$HabitLevelViewFromJson(Map<String, dynamic> json) =>
    _HabitLevelView(
      kind: json['kind'] as String? ?? '',
      status:
          $enumDecodeNullable(
            _$HabitStatusEnumMap,
            json['status'],
            unknownValue: HabitStatus.unavailable,
          ) ??
          HabitStatus.unavailable,
      reason: $enumDecodeNullable(
        _$HabitReasonEnumMap,
        json['reason'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      dayKey: json['dayKey'] as String?,
      points: (json['points'] as num?)?.toInt() ?? 0,
      pointsApplied: (json['pointsApplied'] as num?)?.toInt(),
      progress: json['progress'] == null
          ? const NodeProgress()
          : NodeProgress.fromJson(json['progress'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$HabitLevelViewToJson(_HabitLevelView instance) =>
    <String, dynamic>{
      'kind': instance.kind,
      'status': _$HabitStatusEnumMap[instance.status]!,
      'reason': _$HabitReasonEnumMap[instance.reason],
      'dayKey': instance.dayKey,
      'points': instance.points,
      'pointsApplied': instance.pointsApplied,
      'progress': instance.progress.toJson(),
    };

const _$HabitStatusEnumMap = {
  HabitStatus.unavailable: 'unavailable',
  HabitStatus.open: 'open',
  HabitStatus.done: 'done',
};

const _$HabitReasonEnumMap = {
  HabitReason.notRunning: 'not_running',
  HabitReason.notJoined: 'not_joined',
  HabitReason.notThisWeek: 'not_this_week',
  HabitReason.wrongDay: 'wrong_day',
};

_HabitSettleResult _$HabitSettleResultFromJson(Map<String, dynamic> json) =>
    _HabitSettleResult(
      view: json['view'] == null
          ? const HabitLevelView()
          : HabitLevelView.fromJson(json['view'] as Map<String, dynamic>),
      pointsApplied: (json['pointsApplied'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$HabitSettleResultToJson(_HabitSettleResult instance) =>
    <String, dynamic>{
      'view': instance.view.toJson(),
      'pointsApplied': instance.pointsApplied,
    };

_FirstCommentView _$FirstCommentViewFromJson(Map<String, dynamic> json) =>
    _FirstCommentView(
      status:
          $enumDecodeNullable(
            _$HabitStatusEnumMap,
            json['status'],
            unknownValue: HabitStatus.unavailable,
          ) ??
          HabitStatus.unavailable,
      reason: $enumDecodeNullable(
        _$FirstCommentReasonEnumMap,
        json['reason'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      target: json['target'] as String? ?? 'post',
      occurrence: json['occurrence'] as String? ?? '',
      postId: json['postId'] as String?,
      article: json['article'] as String?,
      title: json['title'] as String?,
      comment: json['comment'] as String?,
      openUrl: json['openUrl'] as String?,
      opensAt: json['opensAt'] as String?,
    );

Map<String, dynamic> _$FirstCommentViewToJson(_FirstCommentView instance) =>
    <String, dynamic>{
      'status': _$HabitStatusEnumMap[instance.status]!,
      'reason': _$FirstCommentReasonEnumMap[instance.reason],
      'target': instance.target,
      'occurrence': instance.occurrence,
      'postId': instance.postId,
      'article': instance.article,
      'title': instance.title,
      'comment': instance.comment,
      'openUrl': instance.openUrl,
      'opensAt': instance.opensAt,
    };

const _$FirstCommentReasonEnumMap = {
  FirstCommentReason.notRunning: 'not_running',
  FirstCommentReason.notJoined: 'not_joined',
  FirstCommentReason.notFound: 'not_found',
  FirstCommentReason.notLive: 'not_live',
  FirstCommentReason.notClaimed: 'not_claimed',
};

_FirstCommentResult _$FirstCommentResultFromJson(Map<String, dynamic> json) =>
    _FirstCommentResult(
      view: json['view'] == null
          ? const FirstCommentView()
          : FirstCommentView.fromJson(json['view'] as Map<String, dynamic>),
      alreadyDone: json['alreadyDone'] as bool? ?? false,
    );

Map<String, dynamic> _$FirstCommentResultToJson(_FirstCommentResult instance) =>
    <String, dynamic>{
      'view': instance.view.toJson(),
      'alreadyDone': instance.alreadyDone,
    };

_StructureStep _$StructureStepFromJson(Map<String, dynamic> json) =>
    _StructureStep(
      kind: json['kind'] as String? ?? '',
      label: json['label'] as String? ?? '',
      guide: json['guide'] as String? ?? '',
    );

Map<String, dynamic> _$StructureStepToJson(_StructureStep instance) =>
    <String, dynamic>{
      'kind': instance.kind,
      'label': instance.label,
      'guide': instance.guide,
    };

_StolenStructure _$StolenStructureFromJson(Map<String, dynamic> json) =>
    _StolenStructure(
      name: json['name'] as String? ?? '',
      hookType: json['hookType'] as String? ?? '',
      hookLine: json['hookLine'] as String? ?? '',
      hookLabel: json['hookLabel'] as String? ?? '',
      steps:
          (json['steps'] as List<dynamic>?)
              ?.map((e) => StructureStep.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <StructureStep>[],
      lengthLine: json['lengthLine'] as String? ?? '',
      whyItWorked: json['whyItWorked'] as String? ?? '',
    );

Map<String, dynamic> _$StolenStructureToJson(_StolenStructure instance) =>
    <String, dynamic>{
      'name': instance.name,
      'hookType': instance.hookType,
      'hookLine': instance.hookLine,
      'hookLabel': instance.hookLabel,
      'steps': instance.steps.map((e) => e.toJson()).toList(),
      'lengthLine': instance.lengthLine,
      'whyItWorked': instance.whyItWorked,
    };

_StructureMatch _$StructureMatchFromJson(Map<String, dynamic> json) =>
    _StructureMatch(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      sourceLine: json['sourceLine'] as String? ?? '',
      savedLine: json['savedLine'] as String?,
    );

Map<String, dynamic> _$StructureMatchToJson(_StructureMatch instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'sourceLine': instance.sourceLine,
      'savedLine': instance.savedLine,
    };

_BestPost _$BestPostFromJson(Map<String, dynamic> json) => _BestPost(
  postId: json['postId'] as String? ?? '',
  title: json['title'] as String?,
  excerpt: json['excerpt'] as String? ?? '',
  publishedAt: json['publishedAt'] as String?,
  impressions: (json['impressions'] as num?)?.toInt(),
  reactions: (json['reactions'] as num?)?.toInt(),
  comments: (json['comments'] as num?)?.toInt(),
  reposts: (json['reposts'] as num?)?.toInt(),
);

Map<String, dynamic> _$BestPostToJson(_BestPost instance) => <String, dynamic>{
  'postId': instance.postId,
  'title': instance.title,
  'excerpt': instance.excerpt,
  'publishedAt': instance.publishedAt,
  'impressions': instance.impressions,
  'reactions': instance.reactions,
  'comments': instance.comments,
  'reposts': instance.reposts,
};

_LastReachImport _$LastReachImportFromJson(Map<String, dynamic> json) =>
    _LastReachImport(
      at: json['at'] as String? ?? '',
      source: json['source'] as String? ?? 'linkedin_export',
      matched: (json['matched'] as num?)?.toInt() ?? 0,
      followers: (json['followers'] as num?)?.toInt(),
    );

Map<String, dynamic> _$LastReachImportToJson(_LastReachImport instance) =>
    <String, dynamic>{
      'at': instance.at,
      'source': instance.source,
      'matched': instance.matched,
      'followers': instance.followers,
    };

_ReachImportStatus _$ReachImportStatusFromJson(Map<String, dynamic> json) =>
    _ReachImportStatus(
      lastImport: json['lastImport'] == null
          ? null
          : LastReachImport.fromJson(
              json['lastImport'] as Map<String, dynamic>,
            ),
      best: json['best'] == null
          ? null
          : BestPost.fromJson(json['best'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$ReachImportStatusToJson(_ReachImportStatus instance) =>
    <String, dynamic>{
      'lastImport': instance.lastImport?.toJson(),
      'best': instance.best?.toJson(),
    };

_ReachImportResult _$ReachImportResultFromJson(Map<String, dynamic> json) =>
    _ReachImportResult(
      source: json['source'] as String? ?? 'linkedin_export',
      matched: (json['matched'] as num?)?.toInt() ?? 0,
      unmatched: (json['unmatched'] as num?)?.toInt() ?? 0,
      followers: (json['followers'] as num?)?.toInt(),
      best: json['best'] == null
          ? null
          : BestPost.fromJson(json['best'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$ReachImportResultToJson(_ReachImportResult instance) =>
    <String, dynamic>{
      'source': instance.source,
      'matched': instance.matched,
      'unmatched': instance.unmatched,
      'followers': instance.followers,
      'best': instance.best?.toJson(),
    };

_AppealRecord _$AppealRecordFromJson(Map<String, dynamic> json) =>
    _AppealRecord(
      message: json['message'] as String? ?? '',
      at: json['at'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      respondBy: json['respondBy'] as String? ?? '',
      decidedAt: json['decidedAt'] as String?,
      note: json['note'] as String?,
      restored: (json['restored'] as num?)?.toInt(),
    );

Map<String, dynamic> _$AppealRecordToJson(_AppealRecord instance) =>
    <String, dynamic>{
      'message': instance.message,
      'at': instance.at,
      'status': instance.status,
      'respondBy': instance.respondBy,
      'decidedAt': instance.decidedAt,
      'note': instance.note,
      'restored': instance.restored,
    };

_RevokedClaim _$RevokedClaimFromJson(Map<String, dynamic> json) =>
    _RevokedClaim(
      taskId: json['taskId'] as String? ?? '',
      kind: json['kind'] as String? ?? '',
      kindLabel: json['kindLabel'] as String? ?? '',
      occurrence: json['occurrence'] as String? ?? '',
      state: json['state'] as String? ?? 'revoked',
      reason: json['reason'] as String?,
      pointsDeducted: (json['pointsDeducted'] as num?)?.toInt() ?? 0,
      revokedAt: json['revokedAt'] as String? ?? '',
      appealBy: json['appealBy'] as String? ?? '',
      canAppeal: json['canAppeal'] as bool? ?? false,
      appeal: json['appeal'] == null
          ? null
          : AppealRecord.fromJson(json['appeal'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$RevokedClaimToJson(_RevokedClaim instance) =>
    <String, dynamic>{
      'taskId': instance.taskId,
      'kind': instance.kind,
      'kindLabel': instance.kindLabel,
      'occurrence': instance.occurrence,
      'state': instance.state,
      'reason': instance.reason,
      'pointsDeducted': instance.pointsDeducted,
      'revokedAt': instance.revokedAt,
      'appealBy': instance.appealBy,
      'canAppeal': instance.canAppeal,
      'appeal': instance.appeal?.toJson(),
    };

_MyRevokedClaims _$MyRevokedClaimsFromJson(Map<String, dynamic> json) =>
    _MyRevokedClaims(
      claims:
          (json['claims'] as List<dynamic>?)
              ?.map((e) => RevokedClaim.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <RevokedClaim>[],
      windowDays: (json['windowDays'] as num?)?.toInt() ?? 15,
      decisionDays: (json['decisionDays'] as num?)?.toInt() ?? 15,
      authorityDays: (json['authorityDays'] as num?)?.toInt() ?? 30,
    );

Map<String, dynamic> _$MyRevokedClaimsToJson(_MyRevokedClaims instance) =>
    <String, dynamic>{
      'claims': instance.claims.map((e) => e.toJson()).toList(),
      'windowDays': instance.windowDays,
      'decisionDays': instance.decisionDays,
      'authorityDays': instance.authorityDays,
    };
