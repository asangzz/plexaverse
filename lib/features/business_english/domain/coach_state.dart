import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'practice.dart';

/// The Realtime data channel, folded into what the practice page shows — a
/// line-for-line port of the web's lib/business-english-events.ts.
///
/// Pure: event in, next state plus any messages to send back out. The call
/// controller does the sending, so a reducer re-run can never double a
/// `function_call_output` (a doubled reply from Plexa).

/// One bubble of the live transcript. Not saved anywhere.
@immutable
class CoachTurn {
  const CoachTurn({
    required this.id,
    required this.who,
    this.text = '',
    this.finalText = false,
  });

  /// The conversation item id, so deltas land on the right bubble.
  final String id;

  /// 'you' | 'plexa'.
  final String who;
  final String text;
  final bool finalText;

  bool get isYou => who == 'you';

  CoachTurn copyWith({String? text, bool? finalText}) => CoachTurn(
    id: id,
    who: who,
    text: text ?? this.text,
    finalText: finalText ?? this.finalText,
  );
}

/// Token totals for one call, summed from each `response.done`. Reported to
/// the server, which prices the call for the admin's cost page.
@immutable
class RealtimeUsage {
  const RealtimeUsage({
    this.audioIn = 0,
    this.cachedAudioIn = 0,
    this.textIn = 0,
    this.cachedTextIn = 0,
    this.audioOut = 0,
    this.textOut = 0,
  });

  final int audioIn;
  final int cachedAudioIn;
  final int textIn;
  final int cachedTextIn;
  final int audioOut;
  final int textOut;

  Map<String, int> toJson() => <String, int>{
    'audioIn': audioIn,
    'cachedAudioIn': cachedAudioIn,
    'textIn': textIn,
    'cachedTextIn': cachedTextIn,
    'audioOut': audioOut,
    'textOut': textOut,
  };

  RealtimeUsage add(Object? usage) {
    if (usage is! Map) return this;
    Map<dynamic, dynamic> sub(Object? v) =>
        v is Map ? v : const <String, dynamic>{};
    int n(Object? v) => v is num && v.isFinite && v > 0 ? v.toInt() : 0;
    final Map<dynamic, dynamic> input = sub(usage['input_token_details']);
    final Map<dynamic, dynamic> cached = sub(input['cached_tokens_details']);
    final Map<dynamic, dynamic> output = sub(usage['output_token_details']);
    return RealtimeUsage(
      audioIn: audioIn + n(input['audio_tokens']),
      cachedAudioIn: cachedAudioIn + n(cached['audio_tokens']),
      textIn: textIn + n(input['text_tokens']),
      cachedTextIn: cachedTextIn + n(cached['text_tokens']),
      audioOut: audioOut + n(output['audio_tokens']),
      textOut: textOut + n(output['text_tokens']),
    );
  }
}

@immutable
class CoachState {
  const CoachState({
    this.turns = const <CoachTurn>[],
    this.upgrades = const <PracticeUpgrade>[],
    this.usage = const RealtimeUsage(),
    this.userSpeaking = false,
    this.coachSpeaking = false,
    this.lastError,
  });

  final List<CoachTurn> turns;
  final List<PracticeUpgrade> upgrades;
  final RealtimeUsage usage;
  final bool userSpeaking;
  final bool coachSpeaking;
  final String? lastError;

  CoachState copyWith({
    List<CoachTurn>? turns,
    List<PracticeUpgrade>? upgrades,
    RealtimeUsage? usage,
    bool? userSpeaking,
    bool? coachSpeaking,
    String? lastError,
  }) => CoachState(
    turns: turns ?? this.turns,
    upgrades: upgrades ?? this.upgrades,
    usage: usage ?? this.usage,
    userSpeaking: userSpeaking ?? this.userSpeaking,
    coachSpeaking: coachSpeaking ?? this.coachSpeaking,
    lastError: lastError ?? this.lastError,
  );
}

/// The reducer's result: the next state and the client events to send.
typedef CoachStep = ({CoachState state, List<Map<String, dynamic>> send});

/// Turns kept on screen. The phrasebook is what lasts.
const int _maxTurns = 60;

/// The web's `MAX_UPGRADES_PER_SESSION`.
const int _maxUpgrades = 40;

const Set<String> _upgradeKinds = <String>{
  'grammar',
  'phrasing',
  'vocabulary',
  'tone',
  'clarity',
};

/// Errors that are expected in normal use and say nothing worth showing.
const Set<String> _quietErrors = <String>{
  'conversation_already_has_active_response',
  'response_cancel_not_active',
};

String _str(Object? v) => v is String ? v : '';

String _clean(Object? v, int max) {
  if (v is! String) return '';
  final String t = v.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length > max ? t.substring(0, max) : t;
}

/// The web's `sanitizeUpgrades` for one item: bounded strings, a known kind,
/// and an "upgrade" that changes nothing is not one.
PracticeUpgrade? sanitizeUpgrade(Object? raw) {
  if (raw is! Map) return null;
  final String said = _clean(raw['said'], 300);
  final String better = _clean(raw['better'], 300);
  if (said.isEmpty ||
      better.isEmpty ||
      said.toLowerCase() == better.toLowerCase()) {
    return null;
  }
  final String kind = _upgradeKinds.contains(raw['kind'])
      ? raw['kind'] as String
      : 'phrasing';
  return PracticeUpgrade(
    said: said,
    better: better,
    why: _clean(raw['why'], 200),
    kind: kind,
  );
}

List<CoachTurn> _upsert(
  List<CoachTurn> turns,
  String id,
  String who,
  CoachTurn Function(CoachTurn) update,
) {
  if (id.isEmpty) return turns;
  final int i = turns.indexWhere((CoachTurn t) => t.id == id);
  if (i == -1) {
    final List<CoachTurn> next = <CoachTurn>[
      ...turns,
      update(CoachTurn(id: id, who: who)),
    ];
    return next.length > _maxTurns
        ? next.sublist(next.length - _maxTurns)
        : next;
  }
  final List<CoachTurn> next = List<CoachTurn>.of(turns);
  next[i] = update(next[i]);
  return next;
}

CoachStep applyRealtimeEvent(CoachState state, Map<String, dynamic> event) {
  final List<Map<String, dynamic>> send = <Map<String, dynamic>>[];
  final String itemId = _str(event['item_id']);
  CoachStep same() => (state: state, send: send);
  CoachStep next(CoachState s) => (state: s, send: send);

  switch (event['type']) {
    case 'input_audio_buffer.speech_started':
      return next(state.copyWith(userSpeaking: true));
    case 'input_audio_buffer.speech_stopped':
      return next(state.copyWith(userSpeaking: false));

    // The user's turn is placed when their audio is committed, so bubbles stay
    // in speaking order even though the transcript arrives later.
    case 'input_audio_buffer.committed':
      return next(
        state.copyWith(
          turns: _upsert(state.turns, itemId, 'you', (CoachTurn t) => t),
        ),
      );

    case 'conversation.item.input_audio_transcription.delta':
      return next(
        state.copyWith(
          turns: _upsert(
            state.turns,
            itemId,
            'you',
            (CoachTurn t) => t.copyWith(text: t.text + _str(event['delta'])),
          ),
        ),
      );
    case 'conversation.item.input_audio_transcription.completed':
      final String text = _str(event['transcript']).trim();
      return next(
        state.copyWith(
          turns: text.isNotEmpty
              ? _upsert(
                  state.turns,
                  itemId,
                  'you',
                  (CoachTurn t) => t.copyWith(text: text, finalText: true),
                )
              : state.turns
                    .where((CoachTurn t) => t.id != itemId)
                    .toList(growable: false),
        ),
      );
    case 'conversation.item.input_audio_transcription.failed':
      return next(
        state.copyWith(
          turns: state.turns
              .where((CoachTurn t) => t.id != itemId)
              .toList(growable: false),
        ),
      );

    case 'response.output_audio_transcript.delta':
    case 'response.audio_transcript.delta':
      return next(
        state.copyWith(
          turns: _upsert(
            state.turns,
            itemId,
            'plexa',
            (CoachTurn t) => t.copyWith(text: t.text + _str(event['delta'])),
          ),
        ),
      );
    case 'response.output_audio_transcript.done':
    case 'response.audio_transcript.done':
      final String text = _str(event['transcript']).trim();
      return next(
        state.copyWith(
          turns: _upsert(
            state.turns,
            itemId,
            'plexa',
            (CoachTurn t) => t.copyWith(
              text: text.isNotEmpty ? text : t.text,
              finalText: true,
            ),
          ),
        ),
      );

    // WebRTC-only: when Plexa's audio actually starts and stops playing.
    case 'output_audio_buffer.started':
      return next(state.copyWith(coachSpeaking: true));
    case 'output_audio_buffer.stopped':
    case 'output_audio_buffer.cleared':
      return next(state.copyWith(coachSpeaking: false));

    case 'response.function_call_arguments.done':
      final String callId = _str(event['call_id']);
      if (event['name'] != 'note_upgrade' || callId.isEmpty) return same();
      Object? args;
      try {
        args = jsonDecode(_str(event['arguments']));
      } on FormatException {
        // A malformed call still needs an answer, or the model waits on it.
      }
      final PracticeUpgrade? upgrade = sanitizeUpgrade(args);
      final bool isNew =
          upgrade != null &&
          state.upgrades.length < _maxUpgrades &&
          !state.upgrades.any(
            (PracticeUpgrade u) =>
                u.said == upgrade.said && u.better == upgrade.better,
          );
      send.add(<String, dynamic>{
        'type': 'conversation.item.create',
        'item': <String, dynamic>{
          'type': 'function_call_output',
          'call_id': callId,
          'output': jsonEncode(<String, bool>{'ok': upgrade != null}),
        },
      });
      return next(
        isNew
            ? state.copyWith(
                upgrades: <PracticeUpgrade>[...state.upgrades, upgrade],
              )
            : state,
      );

    case 'response.done':
      final Object? rawResponse = event['response'];
      final Map<dynamic, dynamic> response = rawResponse is Map
          ? rawResponse
          : const <String, dynamic>{};
      final Object? rawOutput = response['output'];
      final List<Object?> output = rawOutput is List
          ? rawOutput
          : const <Object?>[];
      bool has(String type) =>
          output.any((Object? o) => o is Map && o['type'] == type);
      // A response that was ONLY a tool call leaves Plexa silent until the
      // user speaks again — ask it to carry on, but not after an interruption.
      if (response['status'] == 'completed' &&
          has('function_call') &&
          !has('message')) {
        send.add(<String, dynamic>{'type': 'response.create'});
      }
      return next(state.copyWith(usage: state.usage.add(response['usage'])));

    case 'error':
      final Object? rawErr = event['error'];
      final Map<dynamic, dynamic> err = rawErr is Map
          ? rawErr
          : const <String, dynamic>{};
      if (_quietErrors.contains(_str(err['code']))) return same();
      final String message = _str(err['message']);
      return next(
        state.copyWith(
          lastError: message.isNotEmpty
              ? message
              : 'Something went wrong on the call.',
        ),
      );

    default:
      return same();
  }
}
