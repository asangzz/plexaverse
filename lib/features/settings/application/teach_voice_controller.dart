import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/platform/image_picking.dart';
import '../../onboarding/data/onboarding_repositories.dart';
import '../../plexa/domain/chat_bubble.dart';
import '../data/account_extras_repository.dart';
import '../domain/account_extras.dart';
import 'account_extras_controller.dart';

part 'teach_voice_controller.g.dart';

/// Where the "Teach my voice" conversation stands — the web's `VoiceStep`
/// (components/automate/TeachVoiceChat.tsx).
enum TeachVoiceStep { greeting, choice, screenshots, write, done }

/// Shorter than this is too little signal to store — onboarding's threshold.
const int kMinVoiceSample = 20;

class TeachVoiceState {
  const TeachVoiceState({
    this.bubbles = const <ChatBubble>[],
    this.typing = false,
    this.step = TeachVoiceStep.greeting,
    this.count,
    this.countFailed = false,
    this.sending = false,
  });

  final List<ChatBubble> bubbles;

  /// Plexa is typing.
  final bool typing;
  final TeachVoiceStep step;

  /// The samples already learnt, once the summary has answered.
  final int? count;

  /// The summary could not be read — the greeting then says nothing about
  /// what is (or is not) stored.
  final bool countFailed;

  /// A sample or screenshots are on their way to the server.
  final bool sending;

  /// The header's line: "Your voice · 3 samples learnt".
  String get headerLine {
    final int? n = count;
    if (n == null || countFailed) return 'Learning your voice';
    if (n == 0) return 'Your voice · no samples yet';
    return 'Your voice · $n sample${n == 1 ? '' : 's'} learnt';
  }

  /// "Not now" is offered only once there is something to fall back on.
  bool get canDecline => (count ?? 0) > 0 || countFailed;

  TeachVoiceState copyWith({
    List<ChatBubble>? bubbles,
    bool? typing,
    TeachVoiceStep? step,
    int? count,
    bool? countFailed,
    bool? sending,
  }) => TeachVoiceState(
    bubbles: bubbles ?? this.bubbles,
    typing: typing ?? this.typing,
    step: step ?? this.step,
    count: count ?? this.count,
    countFailed: countFailed ?? this.countFailed,
    sending: sending ?? this.sending,
  );
}

/// "Teach my voice" — the Settings-side conversation with Plexa, the web's
/// TeachVoiceChat. It writes through the same two routes onboarding uses
/// (screenshots, a written sample), so a sample added here is the same as
/// one captured at sign-up. Lives as long as the chat is open.
@riverpod
class TeachVoiceController extends _$TeachVoiceController {
  bool _started = false;

  @override
  TeachVoiceState build() => const TeachVoiceState();

  /// Greets once the sample count is known — greeting first would tell
  /// someone with a trained voice that nothing is stored.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    int? count;
    bool failed = false;
    try {
      count = (await ref.read(voiceSummaryProvider.future)).count;
    } on Object {
      failed = true;
    }
    if (!ref.mounted) return;
    state = state.copyWith(count: count, countFailed: failed);
    final List<String> lines = failed
        ? const <String>[
            'Hey — I want to learn how you write.',
            "Show me a few posts you've published, or type a short sample. "
                'Either one works.',
          ]
        : count == 0
        ? const <String>[
            'Hey — I want to learn how you write.',
            'Right now I have no samples of your writing, so everything I '
                "generate for you is in a generic voice. Let's fix that.",
            "Show me a few posts you've published, or type a short sample. "
                'Either one works.',
          ]
        : <String>[
            "I've already learnt from $count sample${count == 1 ? '' : 's'} "
                'of your writing.',
            'Want to top that up? The more recent writing I see, the closer I '
                'get to how you actually sound today.',
          ];
    if (await _sequence(lines)) _go(TeachVoiceStep.choice);
  }

  void chooseScreenshots() => _go(TeachVoiceStep.screenshots);

  void chooseWrite() => _go(TeachVoiceStep.write);

  /// Up to five screenshots of the user's own posts.
  Future<void> pickScreenshots() async {
    if (state.step != TeachVoiceStep.screenshots || state.sending) return;
    final List<PickedImage> images = await ref
        .read(imagePickingProvider)
        .pickMany(limit: 5);
    if (images.isEmpty || !ref.mounted) return;
    _user(
      '${images.length} screenshot${images.length > 1 ? 's' : ''}',
      badge: 'Uploaded',
    );
    state = state.copyWith(typing: true, sending: true);
    String? failed;
    try {
      failed = await ref
          .read(onboardingRepositoryProvider)
          .analyzeStyleScreenshots(images);
    } on Object {
      failed = 'Analysis failed';
    }
    if (!ref.mounted) return;
    ref.invalidate(voiceSummaryProvider);
    state = state.copyWith(typing: false, sending: false);
    if (failed != null) {
      // The server's own reason, as the web says it (TeachVoiceChat.tsx).
      if (await _bot(
        "Hmm, I couldn't read those — $failed. Want to type a quick sample "
        'instead?',
      )) {
        _go(TeachVoiceStep.write);
      }
      return;
    }
    if (await _bot(
      "Got it — I've picked up your tone, vocabulary and how you structure a "
      "post. I'll write like that from your next post on.",
    )) {
      _go(TeachVoiceStep.done);
    }
  }

  /// A written sample. True when it saved, so the composer can clear; on a
  /// failure the draft stays for another send.
  Future<bool> submitSample(String text) async {
    final String trimmed = text.trim();
    if (state.sending) return false;
    if (trimmed.length < kMinVoiceSample) {
      await _bot(
        'A bit more would help — aim for 2 short sentences in your real voice.',
      );
      return false;
    }
    _user(trimmed);
    state = state.copyWith(typing: true, sending: true);
    String? problem;
    try {
      await ref.read(accountExtrasRepositoryProvider).addVoiceSample(trimmed);
    } on AccountExtrasRefusal catch (e) {
      problem = e.message;
    } on Object {
      problem = 'Something went wrong';
    }
    if (!ref.mounted) return problem == null;
    state = state.copyWith(typing: false, sending: false);
    if (problem != null) {
      await _bot(
        "That didn't save — ${_clause(problem)}. Your draft is still here, so "
        'you can send it again.',
      );
      return false;
    }
    ref.invalidate(voiceSummaryProvider);
    if (await _bot(
      "Saved. I'll match this voice in everything I generate for you.",
    )) {
      _go(TeachVoiceStep.done);
    }
    return true;
  }

  Future<void> teachMore() async {
    _user('Let me add more');
    if (await _bot(
      'Go ahead — screenshots or a written sample, whichever is easier.',
    )) {
      _go(TeachVoiceStep.choice);
    }
  }

  /// A server message ends in a full stop; inside the sentence it must not.
  static String _clause(String message) {
    final String m = message.trim();
    return m.endsWith('.') ? m.substring(0, m.length - 1) : m;
  }

  void _go(TeachVoiceStep step) {
    if (ref.mounted) state = state.copyWith(step: step);
  }

  void _user(String text, {String? badge}) {
    state = state.copyWith(
      bubbles: <ChatBubble>[
        ...state.bubbles,
        ChatBubble(role: ChatRole.user, text: text, badge: badge),
      ],
    );
  }

  Future<bool> _bot(String text) => _sequence(<String>[text], single: true);

  /// Plexa's lines, one after another, with the typing pause before each.
  /// False when the chat closed on the way.
  Future<bool> _sequence(List<String> lines, {bool single = false}) async {
    for (int i = 0; i < lines.length; i++) {
      state = state.copyWith(typing: true);
      await Future<void>.delayed(
        single
            ? ChatTiming.bot
            : i == 0
            ? ChatTiming.sequenceFirst
            : ChatTiming.sequenceNext,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        typing: false,
        bubbles: <ChatBubble>[
          ...state.bubbles,
          ChatBubble(role: ChatRole.bot, text: lines[i]),
        ],
      );
    }
    return true;
  }
}
