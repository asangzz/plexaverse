import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/business_english/domain/coach_state.dart';

void main() {
  CoachStep apply(CoachState s, Map<String, dynamic> e) =>
      applyRealtimeEvent(s, e);

  test('speaking flags follow the buffer events', () {
    CoachState s = const CoachState();
    s = apply(s, <String, dynamic>{
      'type': 'input_audio_buffer.speech_started',
    }).state;
    expect(s.userSpeaking, isTrue);
    s = apply(s, <String, dynamic>{
      'type': 'output_audio_buffer.started',
    }).state;
    expect(s.coachSpeaking, isTrue);
    s = apply(s, <String, dynamic>{
      'type': 'output_audio_buffer.cleared',
    }).state;
    expect(s.coachSpeaking, isFalse);
  });

  test('a committed turn keeps its place while its words arrive later', () {
    CoachState s = const CoachState();
    s = apply(s, <String, dynamic>{
      'type': 'input_audio_buffer.committed',
      'item_id': 'u1',
    }).state;
    s = apply(s, <String, dynamic>{
      'type': 'response.output_audio_transcript.delta',
      'item_id': 'p1',
      'delta': 'Hi',
    }).state;
    s = apply(s, <String, dynamic>{
      'type': 'conversation.item.input_audio_transcription.completed',
      'item_id': 'u1',
      'transcript': ' Hello there ',
    }).state;
    expect(s.turns.map((CoachTurn t) => t.id), <String>['u1', 'p1']);
    expect(s.turns.first.text, 'Hello there');
    expect(s.turns.first.finalText, isTrue);
  });

  test('an empty transcription removes its bubble', () {
    CoachState s = const CoachState();
    s = apply(s, <String, dynamic>{
      'type': 'input_audio_buffer.committed',
      'item_id': 'u1',
    }).state;
    s = apply(s, <String, dynamic>{
      'type': 'conversation.item.input_audio_transcription.completed',
      'item_id': 'u1',
      'transcript': '  ',
    }).state;
    expect(s.turns, isEmpty);
  });

  test('note_upgrade files the upgrade once and always answers the call', () {
    final Map<String, dynamic> call = <String, dynamic>{
      'type': 'response.function_call_arguments.done',
      'name': 'note_upgrade',
      'call_id': 'c1',
      'arguments': jsonEncode(<String, String>{
        'said': 'I have did it',
        'better': 'I did it',
        'why': 'Simple past.',
        'kind': 'nonsense',
      }),
    };
    final CoachStep first = apply(const CoachState(), call);
    expect(first.state.upgrades, hasLength(1));
    expect(first.state.upgrades.single.kind, 'phrasing');
    expect(first.send.single['type'], 'conversation.item.create');
    final CoachStep again = apply(first.state, call);
    expect(again.state.upgrades, hasLength(1));
    expect(again.send, hasLength(1));
  });

  test('an upgrade that changes nothing is refused but still answered', () {
    final CoachStep step = apply(const CoachState(), <String, dynamic>{
      'type': 'response.function_call_arguments.done',
      'name': 'note_upgrade',
      'call_id': 'c1',
      'arguments': jsonEncode(<String, String>{
        'said': 'Same',
        'better': 'same',
      }),
    });
    expect(step.state.upgrades, isEmpty);
    final Map<String, dynamic> item =
        step.send.single['item'] as Map<String, dynamic>;
    expect(item['output'], jsonEncode(<String, bool>{'ok': false}));
  });

  test('a tool-only response asks Plexa to carry on and adds the usage', () {
    final CoachStep step = apply(const CoachState(), <String, dynamic>{
      'type': 'response.done',
      'response': <String, dynamic>{
        'status': 'completed',
        'output': <Map<String, String>>[
          <String, String>{'type': 'function_call'},
        ],
        'usage': <String, dynamic>{
          'input_token_details': <String, dynamic>{
            'audio_tokens': 100,
            'text_tokens': 20,
            'cached_tokens_details': <String, int>{'audio_tokens': 40},
          },
          'output_token_details': <String, int>{'audio_tokens': 50},
        },
      },
    });
    expect(step.send.single['type'], 'response.create');
    expect(step.state.usage.toJson(), <String, int>{
      'audioIn': 100,
      'cachedAudioIn': 40,
      'textIn': 20,
      'cachedTextIn': 0,
      'audioOut': 50,
      'textOut': 0,
    });
  });

  test('quiet errors say nothing; others are shown', () {
    final CoachState quiet = apply(const CoachState(), <String, dynamic>{
      'type': 'error',
      'error': <String, String>{'code': 'response_cancel_not_active'},
    }).state;
    expect(quiet.lastError, isNull);
    final CoachState loud = apply(const CoachState(), <String, dynamic>{
      'type': 'error',
      'error': <String, String>{'message': 'Rate limited'},
    }).state;
    expect(loud.lastError, 'Rate limited');
  });
}
