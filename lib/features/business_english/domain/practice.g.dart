// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'practice.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PracticeUpgrade _$PracticeUpgradeFromJson(Map<String, dynamic> json) =>
    _PracticeUpgrade(
      said: json['said'] as String,
      better: json['better'] as String,
      why: json['why'] as String? ?? '',
      kind: json['kind'] as String? ?? 'phrasing',
    );

Map<String, dynamic> _$PracticeUpgradeToJson(_PracticeUpgrade instance) =>
    <String, dynamic>{
      'said': instance.said,
      'better': instance.better,
      'why': instance.why,
      'kind': instance.kind,
    };

_PracticeSession _$PracticeSessionFromJson(Map<String, dynamic> json) =>
    _PracticeSession(
      id: json['id'] as String,
      scenario: json['scenario'] as String,
      status: json['status'] as String,
      startedAt: json['startedAt'] as String,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      upgrades:
          (json['upgrades'] as List<dynamic>?)
              ?.map((e) => PracticeUpgrade.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <PracticeUpgrade>[],
    );

Map<String, dynamic> _$PracticeSessionToJson(_PracticeSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'scenario': instance.scenario,
      'status': instance.status,
      'startedAt': instance.startedAt,
      'durationSeconds': instance.durationSeconds,
      'upgrades': instance.upgrades.map((e) => e.toJson()).toList(),
    };

_PracticeOverview _$PracticeOverviewFromJson(Map<String, dynamic> json) =>
    _PracticeOverview(
      configured: json['configured'] as bool? ?? false,
      consented: json['consented'] as bool? ?? false,
      entitled: json['entitled'] as bool? ?? true,
      upgradeUrl: json['upgradeUrl'] as String?,
      sessionMaxSeconds: (json['sessionMaxSeconds'] as num?)?.toInt() ?? 300,
      dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 3,
      usedToday: (json['usedToday'] as num?)?.toInt() ?? 0,
      nextSlotAt: json['nextSlotAt'] as String?,
      recent:
          (json['recent'] as List<dynamic>?)
              ?.map((e) => PracticeSession.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <PracticeSession>[],
    );

Map<String, dynamic> _$PracticeOverviewToJson(_PracticeOverview instance) =>
    <String, dynamic>{
      'configured': instance.configured,
      'consented': instance.consented,
      'entitled': instance.entitled,
      'upgradeUrl': instance.upgradeUrl,
      'sessionMaxSeconds': instance.sessionMaxSeconds,
      'dailyLimit': instance.dailyLimit,
      'usedToday': instance.usedToday,
      'nextSlotAt': instance.nextSlotAt,
      'recent': instance.recent.map((e) => e.toJson()).toList(),
    };

_StartedCall _$StartedCallFromJson(Map<String, dynamic> json) => _StartedCall(
  sessionId: json['sessionId'] as String,
  sdp: json['sdp'] as String,
  endsAt: json['endsAt'] as String,
  maxSeconds: (json['maxSeconds'] as num?)?.toInt() ?? 300,
);

Map<String, dynamic> _$StartedCallToJson(_StartedCall instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'sdp': instance.sdp,
      'endsAt': instance.endsAt,
      'maxSeconds': instance.maxSeconds,
    };
