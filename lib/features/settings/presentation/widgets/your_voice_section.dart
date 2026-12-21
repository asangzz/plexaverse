import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import 'settings_section.dart';
import 'teach_voice_chat.dart';

/// LandingSettingsProfile's "Your voice": how many writing samples Plexa
/// holds, when it last learnt, and a way to teach it more — the web's
/// TeachVoicePanel through `GET/POST /mobile/v1/ai/style-memory`.
class YourVoiceSection extends ConsumerWidget {
  const YourVoiceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<VoiceSummary> summary = ref.watch(voiceSummaryProvider);
    return SettingsSection(
      title: 'Your voice',
      lead: 'Plexa matches how you write from posts you’ve written yourself.',
      child: switch (summary) {
        AsyncData<VoiceSummary>(:final VoiceSummary value) => _VoiceBody(
          summary: value,
        ),
        AsyncError<VoiceSummary>() => SectionError(
          message: "We couldn't load your voice.",
          onRetry: () => ref.invalidate(voiceSummaryProvider),
        ),
        _ => const SectionSkeleton(lines: 2),
      },
    );
  }
}

/// "3 writing samples · last taught 2 Dec".
String voiceCountLine(VoiceSummary s) {
  if (s.count == 0) return 'No writing samples yet';
  final String n = '${s.count} writing sample${s.count == 1 ? '' : 's'}';
  final DateTime? last = s.lastUpdatedAt;
  return last == null
      ? n
      : '$n · last taught ${DateFormat('d MMM').format(last)}';
}

class _VoiceBody extends ConsumerWidget {
  const _VoiceBody({required this.summary});

  final VoiceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<String> sources = <String>[
      if (summary.screenshots > 0) '${summary.screenshots} from screenshots',
      if (summary.written > 0) '${summary.written} written',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          voiceCountLine(summary),
          style: LandingType.body(16, weight: FontWeight.w700, lineHeight: 22),
        ),
        const SizedBox(height: 4),
        SettingsNote(
          summary.count == 0
              ? 'I have no samples of your writing yet, so posts are being '
                    'written in a generic voice. Two minutes with Plexa fixes '
                    'that.'
              : sources.join(' · '),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: summary.count == 0
                ? 'Teach my voice'
                : 'Teach my voice again',
            onPressed: () => TeachVoiceChat.open(context),
          ),
        ),
      ],
    );
  }
}
