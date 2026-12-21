// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'roadmap_days.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RoadmapDayFigure _$RoadmapDayFigureFromJson(Map<String, dynamic> json) =>
    _RoadmapDayFigure(
      done: (json['done'] as num?)?.toInt() ?? 0,
      offered: (json['offered'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$RoadmapDayFigureToJson(_RoadmapDayFigure instance) =>
    <String, dynamic>{
      'done': instance.done,
      'offered': instance.offered,
      'percent': instance.percent,
    };

_RoadmapDayRecord _$RoadmapDayRecordFromJson(Map<String, dynamic> json) =>
    _RoadmapDayRecord(
      day: (json['day'] as num).toInt(),
      dayKey: json['dayKey'] as String? ?? '',
      figure: json['figure'] == null
          ? null
          : RoadmapDayFigure.fromJson(json['figure'] as Map<String, dynamic>),
      notes:
          (json['notes'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const <String>[],
    );

Map<String, dynamic> _$RoadmapDayRecordToJson(_RoadmapDayRecord instance) =>
    <String, dynamic>{
      'day': instance.day,
      'dayKey': instance.dayKey,
      'figure': instance.figure?.toJson(),
      'notes': instance.notes,
    };

_RoadmapDays _$RoadmapDaysFromJson(Map<String, dynamic> json) => _RoadmapDays(
  today: (json['today'] as num).toInt(),
  todayKey: json['todayKey'] as String? ?? '',
  days:
      (json['days'] as List<dynamic>?)
          ?.map((e) => RoadmapDayRecord.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <RoadmapDayRecord>[],
);

Map<String, dynamic> _$RoadmapDaysToJson(_RoadmapDays instance) =>
    <String, dynamic>{
      'today': instance.today,
      'todayKey': instance.todayKey,
      'days': instance.days.map((e) => e.toJson()).toList(),
    };
