import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart';
import 'settings_section.dart';

/// The shortest sample worth keeping — the onboarding step's rule.
const int _minSample = 40;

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
            onPressed: () => LandingSheet.show<void>(
              context,
              builder: (BuildContext _) => const _TeachSheet(),
            ),
          ),
        ),
      ],
    );
  }
}

/// A writing sample in the user's own words, saved to the style memory.
class _TeachSheet extends ConsumerStatefulWidget {
  const _TeachSheet();

  @override
  ConsumerState<_TeachSheet> createState() => _TeachSheetState();
}

class _TeachSheetState extends ConsumerState<_TeachSheet> {
  final TextEditingController _text = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String typed = _text.text.trim();
    if (typed.length < _minSample) {
      setState(
        () => _problem =
            'A bit more would help — aim for 2 short sentences in your real '
            'voice.',
      );
      return;
    }
    setState(() => _problem = null);
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .addVoiceSample(typed);
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop();
      showLandingToast(context, r.message!);
    } else {
      setState(() => _problem = r.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool saving = ref.watch(
      accountExtrasWriteProvider.select(
        (Set<String> open) => open.contains(AccountExtrasKey.voice),
      ),
    );
    return LandingSheet(
      title: 'Teach my voice',
      description:
          'Paste or write a post in your real voice. Recent writing counts '
          'too.',
      footer: <Widget>[
        PrimaryButton(
          label: 'Save sample',
          busy: saving,
          onPressed: saving ? null : _save,
        ),
      ],
      child: LandingField(
        label: 'Your writing',
        controller: _text,
        multiline: true,
        minLines: 6,
        maxLength: 3000,
        error: _problem,
        textCapitalization: TextCapitalization.sentences,
      ),
    );
  }
}
