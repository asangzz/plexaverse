import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/business_english_controllers.dart';
import '../../domain/business_english_repository.dart';
import '../../domain/practice.dart';
import '../widgets/practice_widgets.dart';

/// Business English voice practice — the web's /business-english, drawn in
/// the Landing kit (no board draws this screen; the menu board draws its row).
///
/// A live spoken call with Plexa over WebRTC. The voice_practice consent is
/// asked here, on first use; 3 calls a day; 5 minutes a call; the server hangs
/// up at the limit whatever the app does.
class BusinessEnglishPage extends ConsumerWidget {
  const BusinessEnglishPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PracticeOverview> overview = ref.watch(
      practiceOverviewControllerProvider,
    );
    final VoiceCallState call = ref.watch(voiceCallControllerProvider);

    return LandingScaffold(
      header: LandingBackHeader(
        backLabel: 'Back',
        onBack: () async {
          // Leaving ends the call; say so first.
          if (call.onCall) {
            final bool leave = await showLandingConfirm(
              context,
              title: 'End the call?',
              description: 'Leaving this page ends your call with Plexa.',
              confirmLabel: 'End call',
            );
            if (!leave || !context.mounted) return;
            await ref.read(voiceCallControllerProvider.notifier).end();
          }
          if (context.mounted) Navigator.of(context).maybePop();
        },
      ),
      body: switch (overview) {
        AsyncData<PracticeOverview>(:final PracticeOverview value) => _Loaded(
          overview: value,
          call: call,
        ),
        AsyncError<PracticeOverview>() when !overview.isLoading => _LoadFailed(
          onRetry: () => ref.invalidate(practiceOverviewControllerProvider),
        ),
        _ => const _Loading(),
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      const LandingPageTitle('Business English', size: 32),
      const SizedBox(height: 10),
      Text(
        'Talk with Plexa like you would with a friend. It answers in polished '
        'business English and flags one upgrade at a time.',
        style: LandingType.body(15, height: 1.5, color: LandingColors.ink62),
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const LandingSkeletonGroup(
    label: 'Loading Business English',
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LandingSkeleton(width: 220, height: 32),
          SizedBox(height: 20),
          LandingSkeleton(height: 280, radius: 28),
        ],
      ),
    ),
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
    children: <Widget>[
      const _Heading(),
      const SizedBox(height: 24),
      LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'We couldn’t load Business English.',
              style: LandingType.body(16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            GhostButton(label: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    ],
  );
}

class _Loaded extends ConsumerWidget {
  const _Loaded({required this.overview, required this.call});

  final PracticeOverview overview;
  final VoiceCallState call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Widget> body = <Widget>[
      const _Heading(),
      const SizedBox(height: 20),
      Row(
        children: <Widget>[
          Expanded(
            child: PracticeStat(
              label: 'Today',
              value: '${overview.usedToday} / ${overview.dailyLimit}',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PracticeStat(
              label: 'Per call',
              value: '${(overview.sessionMaxSeconds / 60).round()} min',
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
    ];

    if (!overview.configured) {
      body.add(
        LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Voice practice isn’t switched on yet.',
                style: LandingType.body(16, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Check back soon.',
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
            ],
          ),
        ),
      );
    } else if (!overview.consented) {
      body.add(const _ConsentCard());
    } else if (call.onCall) {
      body.add(_OnCall(call: call, overview: overview));
    } else {
      body.add(_Ready(call: call, overview: overview));
    }

    if (overview.configured && overview.consented && !call.onCall) {
      body
        ..add(const SizedBox(height: 28))
        ..add(Phrasebook(sessions: overview.recent));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: body,
    );
  }
}

/// Asked here, on first use: the user agrees to streaming their voice while
/// looking at the thing that streams it. Word for word the web's card.
class _ConsentCard extends ConsumerWidget {
  const _ConsentCard();

  static const List<String> _points = <String>[
    'While a call is on, your voice streams live to OpenAI in the United '
        'States so Plexa can hear and answer you.',
    'We never record or store the audio. The live transcript on screen is '
        'not saved.',
    'We keep the phrases Plexa suggests you improve, so you can review them '
        'later. They are deleted with your account.',
    'Plexa knows your first name, profession, headline, industry and target '
        'role, so the conversation fits your work.',
    'You can withdraw this at any time in Settings → Privacy.',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<void> consent = ref.watch(voiceConsentControllerProvider);
    return LandingPanel(
      tone: PanelTone.night,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const LandingIcon(LandingIcons.lock, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text('Before you talk', style: LandingType.cardTitle),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final String p in _points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, right: 10),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: LandingColors.ink62,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      p,
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: consent.isLoading ? 'Saving…' : 'I agree — let’s talk',
            busy: consent.isLoading,
            expand: true,
            onPressed: consent.isLoading
                ? null
                : () =>
                      ref.read(voiceConsentControllerProvider.notifier).agree(),
          ),
          const SizedBox(height: 6),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: QuietButton(
                label: 'Read the privacy policy',
                onPressed: () =>
                    openLinkAndReport(context, ref, plexaversePrivacyUrl),
              ),
            ),
          ),
          if (consent.hasError)
            Semantics(
              liveRegion: true,
              child: Text(
                'That didn’t save. Try again.',
                style: LandingType.body(13, color: LandingColors.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _Ready extends ConsumerWidget {
  const _Ready({required this.call, required this.overview});

  final VoiceCallState call;
  final PracticeOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String selected = ref.watch(practiceScenarioSelectionProvider);
    final bool noPlan = !overview.entitled;
    final bool atLimit = overview.atLimit;
    final BusinessEnglishFailure? error = call.status == CallStatus.error
        ? call.error
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (call.status == CallStatus.ended &&
            call.summary != null) ...<Widget>[
          SessionSummaryCard(summary: call.summary!),
          const SizedBox(height: 24),
        ],
        Semantics(
          header: true,
          child: Text(
            'What do you want to practise?',
            style: LandingType.body(20, weight: FontWeight.w800, em: -0.02),
          ),
        ),
        const SizedBox(height: 12),
        for (final PracticeScenario s in practiceScenarios)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ScenarioTile(
              scenario: s,
              selected: s.id == selected,
              onTap: () => ref
                  .read(practiceScenarioSelectionProvider.notifier)
                  .select(s.id),
            ),
          ),
        const SizedBox(height: 12),
        LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PrimaryButton(
                label: call.status == CallStatus.ended
                    ? 'Talk again'
                    : 'Start talking',
                icon: LandingIcons.mic,
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: noPlan || atLimit
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(voiceCallControllerProvider.notifier)
                            .start(selected);
                      },
              ),
              const SizedBox(height: 12),
              if (noPlan)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Voice practice needs a plan. ',
                      style: LandingType.body(14, color: LandingColors.xp),
                    ),
                    QuietButton(
                      label: 'See plans',
                      onPressed: () => context.push(ZaveRoutes.pricing),
                    ),
                  ],
                )
              else if (atLimit)
                Text(
                  'That’s today’s ${overview.dailyLimit} calls.'
                  '${_nextSlot(context, overview.nextSlotAt)}',
                  style: LandingType.body(14, color: LandingColors.xp),
                )
              else
                Text(
                  'Use headphones if you can. Plexa opens the conversation — '
                  'just answer naturally.',
                  style: LandingType.body(
                    14,
                    height: 1.5,
                    color: LandingColors.ink62,
                  ),
                ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error.message,
                    style: LandingType.body(14, color: LandingColors.error),
                  ),
                ),
                if (error.refusal != null && error.refusal!.needsPlan)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QuietButton(
                      label: 'See plans',
                      onPressed: () => context.push(ZaveRoutes.pricing),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _nextSlot(BuildContext context, String? iso) {
    final DateTime? at = iso == null ? null : DateTime.tryParse(iso);
    if (at == null) return '';
    final String time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(at.toLocal()));
    return ' Your next one opens at $time.';
  }
}

class _OnCall extends ConsumerWidget {
  const _OnCall({required this.call, required this.overview});

  final VoiceCallState call;
  final PracticeOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final VoiceCallController controller = ref.read(
      voiceCallControllerProvider.notifier,
    );
    final String status = switch (call.status) {
      CallStatus.connecting => 'Calling Plexa…',
      CallStatus.ending => 'Wrapping up…',
      _ when call.coach.coachSpeaking => 'Plexa is talking',
      _ when call.coach.userSpeaking => 'Listening…',
      _ => 'Your turn',
    };
    final int secondsLeft = call.secondsLeft ?? overview.sessionMaxSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            children: <Widget>[
              PlexaOrb(
                coachSpeaking: call.coach.coachSpeaking,
                userSpeaking: call.coach.userSpeaking,
                connecting: call.status == CallStatus.connecting,
              ),
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  style: LandingType.body(18, weight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${scenarioOf(call.scenario).label} · '
                '${clockLabel(secondsLeft)} left',
                style: LandingType.mono(13, color: LandingColors.ink62),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GhostButton(
                      label: call.muted ? 'Unmute' : 'Mute',
                      semanticLabel: call.muted
                          ? 'Unmute your microphone'
                          : 'Mute your microphone',
                      icon: call.muted ? micOffGlyph : LandingIcons.mic,
                      expand: true,
                      onPressed: call.status == CallStatus.live
                          ? controller.toggleMute
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: HangUpButton(
                      onPressed: call.status == CallStatus.ending
                          ? null
                          : controller.end,
                    ),
                  ),
                ],
              ),
              if (call.coach.lastError != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  call.coach.lastError!,
                  textAlign: TextAlign.center,
                  style: LandingType.body(13, color: LandingColors.xp),
                ),
              ],
              const SizedBox(height: 18),
              LiveTranscript(turns: call.coach.turns),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LandingLabel(
          'Upgrades this call · ${call.coach.upgrades.length}',
          size: 13,
        ),
        const SizedBox(height: 10),
        if (call.coach.upgrades.isEmpty)
          Text(
            'When Plexa hears something worth polishing, it lands here.',
            style: LandingType.body(14, color: LandingColors.ink50),
          )
        else
          for (final PracticeUpgrade u in call.coach.upgrades.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: UpgradeCard(upgrade: u),
            ),
      ],
    );
  }
}
