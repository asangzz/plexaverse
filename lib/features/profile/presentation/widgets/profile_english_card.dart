import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../business_english/application/business_english_controllers.dart';
import '../../../business_english/domain/practice.dart';

const List<String> _numberWords = <String>[
  'zero',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
];

/// The web's `callLengthWord`: "Five-minute".
String callLengthWord(int seconds) {
  final int minutes = (seconds / 60).round().clamp(1, 1 << 30);
  final String word = minutes < _numberWords.length
      ? _numberWords[minutes]
      : '$minutes';
  return '$word-minute';
}

/// The web's `latestUpgrade`: the newest call's first upgrade with both
/// halves, or null.
PracticeUpgrade? latestUpgrade(List<PracticeSession> recent) {
  final List<PracticeSession> sessions = <PracticeSession>[...recent]
    ..sort(
      (PracticeSession a, PracticeSession b) =>
          (DateTime.tryParse(b.startedAt) ?? DateTime(0)).compareTo(
            DateTime.tryParse(a.startedAt) ?? DateTime(0),
          ),
    );
  for (final PracticeSession s in sessions) {
    for (final PracticeUpgrade u in s.upgrades) {
      if (u.said.isNotEmpty && u.better.isNotEmpty) return u;
    }
  }
  return null;
}

/// "Business English practice" — the web profile's blue-glow EnglishCard
/// (components/profile/account/EnglishCard.tsx), drawn on phones too: what a
/// call is, how many are left today, the latest upgrade in the phrasebook and
/// the way in. Read from the practice page's own overview.
class ProfileEnglishCard extends ConsumerWidget {
  const ProfileEnglishCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PracticeOverview> read = ref.watch(
      practiceOverviewControllerProvider,
    );
    final PracticeOverview? data = read.value;
    String? status;
    if (data != null) {
      if (!data.configured) {
        status = 'Voice practice is not switched on yet.';
      } else if (!data.entitled) {
        status = 'Calls are part of your plan.';
      } else {
        status = '${callsLeftLabel(data)}.';
      }
    }
    final PracticeUpgrade? upgrade = data == null
        ? null
        : latestUpgrade(data.recent);

    return LandingPanel(
      tone: PanelTone.blueGlow,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0x17FFFFFF),
                shape: BoxShape.circle,
              ),
              child: const LandingIcon(
                LandingIcons.mic,
                size: 22,
                color: LandingColors.sky,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    'Business English practice',
                    style: LandingType.mono(
                      20,
                      weight: FontWeight.w500,
                      em: -0.01,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: data == null
                            ? 'Calls with Plexa about your work.'
                            : '${callLengthWord(data.sessionMaxSeconds)} '
                                  'calls with Plexa about your work.',
                      ),
                      if (status != null)
                        TextSpan(
                          text: ' $status',
                          style: LandingType.body(
                            15,
                            height: 1.6,
                            weight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
                if (read.hasError && data == null)
                  Text(
                    'We could not load your calls just now.',
                    style: LandingType.body(
                      15,
                      height: 1.6,
                      color: LandingColors.ink62,
                    ),
                  ),
                if (data == null && !read.hasError) ...<Widget>[
                  const SizedBox(height: 6),
                  const LandingSkeleton(width: 160, height: 16),
                ],
                if (upgrade != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: LandingColors.glass,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: LandingColors.glassLine),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Latest upgrade in your phrasebook',
                          style: LandingType.mono(
                            12,
                            height: 1.5,
                            color: LandingColors.ink62,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You said “${upgrade.said}”',
                          style: LandingType.body(
                            15,
                            height: 1.5,
                            color: LandingColors.ink62,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Better: “${upgrade.better}”',
                          style: LandingType.body(
                            15,
                            height: 1.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 8,
                  children: <Widget>[
                    GhostButton(
                      label: 'Practise with Plexa',
                      onPressed: () => context.push(ZaveRoutes.businessEnglish),
                    ),
                    Text(
                      'We never record or store the audio.',
                      style: LandingType.body(
                        13,
                        height: 1.6,
                        color: LandingColors.ink55,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
