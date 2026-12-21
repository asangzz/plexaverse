import 'dart:async';
import 'dart:convert';

import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../domain/business_english_repository.dart';

/// The real call: flutter_webrtc, the port of the web's useRealtimeCoach
/// (hooks/useRealtimeCoach.ts). The remote audio track plays on its own on a
/// phone; the speaker is chosen with Bluetooth / headset preferred.
class WebRtcVoiceCallEngine implements VoiceCallEngine {
  WebRtcVoiceCallEngine();

  MediaStream? _mic;
  RTCPeerConnection? _pc;
  RTCDataChannel? _dc;
  bool _closed = false;

  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<VoiceLink> _link =
      StreamController<VoiceLink>.broadcast();
  final StreamController<void> _open = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<VoiceLink> get link => _link.stream;
  @override
  Stream<void> get channelOpen => _open.stream;

  static String _micMessage(Object e) {
    final String s = e.toString();
    if (s.contains('NotAllowed') ||
        s.contains('Permission') ||
        s.contains('denied')) {
      return 'Microphone access is blocked. Allow it for Plexaverse in your '
          'phone’s settings, then try again.';
    }
    if (s.contains('NotFound')) {
      return 'No microphone found. Check your audio settings.';
    }
    return 'Could not start the call. Check your connection and try again.';
  }

  @override
  Future<String> open() async {
    try {
      _mic = await navigator.mediaDevices.getUserMedia(<String, dynamic>{
        'audio': <String, dynamic>{
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
    } on Object catch (e) {
      throw VoiceEngineException(_micMessage(e));
    }

    try {
      final RTCPeerConnection pc = await createPeerConnection(<String, dynamic>{
        'sdpSemantics': 'unified-plan',
      });
      _pc = pc;
      for (final MediaStreamTrack t in _mic!.getTracks()) {
        await pc.addTrack(t, _mic!);
      }
      pc.onConnectionState = (RTCPeerConnectionState s) {
        if (_closed) return;
        switch (s) {
          case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
            _link.add(VoiceLink.connected);
            unawaited(_routeAudio());
          case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
            _link.add(VoiceLink.failed);
          case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
            _link.add(VoiceLink.closed);
          // 'disconnected' can recover on its own; 'failed' cannot.
          default:
            break;
        }
      };

      final RTCDataChannel dc = await pc.createDataChannel(
        'oai-events',
        RTCDataChannelInit(),
      );
      _dc = dc;
      dc.onDataChannelState = (RTCDataChannelState s) {
        if (s == RTCDataChannelState.RTCDataChannelOpen && !_closed) {
          _open.add(null);
        }
      };
      dc.onMessage = (RTCDataChannelMessage m) {
        if (_closed || m.isBinary) return;
        try {
          final Object? decoded = jsonDecode(m.text);
          if (decoded is Map<String, dynamic>) _events.add(decoded);
        } on FormatException {
          // Not an event; ignore.
        }
      };

      final RTCSessionDescription offer = await pc.createOffer(
        <String, dynamic>{},
      );
      await pc.setLocalDescription(offer);
      final String? sdp = offer.sdp;
      if (sdp == null || sdp.isEmpty) {
        throw const VoiceEngineException(
          'Could not start the call. Try again.',
        );
      }
      return sdp;
    } on VoiceEngineException {
      await close();
      rethrow;
    } on Object {
      await close();
      throw const VoiceEngineException(
        'Could not start the call. Check your connection and try again.',
      );
    }
  }

  Future<void> _routeAudio() async {
    try {
      await Helper.setSpeakerphoneOnButPreferBluetooth();
    } on Object {
      // Audio routing is a nicety; the call still works on the earpiece.
    }
  }

  @override
  Future<void> accept(String sdpAnswer) async {
    final RTCPeerConnection? pc = _pc;
    if (pc == null) return;
    await pc.setRemoteDescription(RTCSessionDescription(sdpAnswer, 'answer'));
  }

  @override
  void send(Map<String, dynamic> event) {
    final RTCDataChannel? dc = _dc;
    if (dc == null || dc.state != RTCDataChannelState.RTCDataChannelOpen) {
      return;
    }
    unawaited(dc.send(RTCDataChannelMessage(jsonEncode(event))));
  }

  @override
  void setMuted(bool muted) {
    for (final MediaStreamTrack t
        in _mic?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !muted;
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _dc?.close();
    } on Object {
      // Already gone.
    }
    try {
      await _pc?.close();
    } on Object {
      // Already gone.
    }
    for (final MediaStreamTrack t
        in _mic?.getTracks() ?? const <MediaStreamTrack>[]) {
      try {
        await t.stop();
      } on Object {
        // Already stopped.
      }
    }
    try {
      await _mic?.dispose();
    } on Object {
      // Already disposed.
    }
    _dc = null;
    _pc = null;
    _mic = null;
    await _events.close();
    await _link.close();
    await _open.close();
  }
}

/// The mock flavor's call: no microphone and no network. It connects, has
/// Plexa say one line, hears one sample line from "you", and files one sample
/// upgrade, so every state of the page can be seen without a backend.
class ScriptedVoiceCallEngine implements VoiceCallEngine {
  ScriptedVoiceCallEngine();

  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<VoiceLink> _link =
      StreamController<VoiceLink>.broadcast();
  final StreamController<void> _open = StreamController<void>.broadcast();
  final List<Timer> _timers = <Timer>[];
  bool _closed = false;

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<VoiceLink> get link => _link.stream;
  @override
  Stream<void> get channelOpen => _open.stream;

  void _at(int ms, void Function() run) {
    _timers.add(
      Timer(Duration(milliseconds: ms), () {
        if (!_closed) run();
      }),
    );
  }

  void _emit(Map<String, dynamic> e) => _events.add(e);

  @override
  Future<String> open() async => 'v=0 mock-offer';

  @override
  Future<void> accept(String sdpAnswer) async {
    _at(600, () => _link.add(VoiceLink.connected));
    _at(700, () => _open.add(null));
    _at(
      900,
      () => _emit(<String, dynamic>{'type': 'output_audio_buffer.started'}),
    );
    _at(1000, () {
      _emit(<String, dynamic>{
        'type': 'response.output_audio_transcript.done',
        'item_id': 'p1',
        'transcript':
            'Hi, good to hear from you. How has your week been so far?',
      });
    });
    _at(
      2600,
      () => _emit(<String, dynamic>{'type': 'output_audio_buffer.stopped'}),
    );
    _at(
      3000,
      () =>
          _emit(<String, dynamic>{'type': 'input_audio_buffer.speech_started'}),
    );
    _at(4200, () {
      _emit(<String, dynamic>{'type': 'input_audio_buffer.speech_stopped'});
      _emit(<String, dynamic>{
        'type': 'conversation.item.input_audio_transcription.completed',
        'item_id': 'u1',
        'transcript': 'It was good, I have did a big launch on Monday.',
      });
      _emit(<String, dynamic>{
        'type': 'response.function_call_arguments.done',
        'name': 'note_upgrade',
        'call_id': 'c1',
        'arguments': jsonEncode(<String, String>{
          'said': 'I have did a big launch on Monday.',
          'better': 'We shipped a big launch on Monday.',
          'why': 'A finished time takes the simple past.',
          'kind': 'grammar',
        }),
      });
    });
  }

  @override
  void send(Map<String, dynamic> event) {}

  @override
  void setMuted(bool muted) {}

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final Timer t in _timers) {
      t.cancel();
    }
    await _events.close();
    await _link.close();
    await _open.close();
  }
}
