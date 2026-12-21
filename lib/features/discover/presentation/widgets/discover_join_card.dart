import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/discover_controllers.dart';

/// The join card (LandingDiscoverJoin; the web's JoinCard wins on words):
/// what Discover is, exactly what members see, the `discover` consent in the
/// server's own words, un-ticked, and the 18+ box when none is on record.
/// Ticking only the 18+ box reads and comments as "a learner".
class DiscoverJoinCard extends ConsumerStatefulWidget {
  const DiscoverJoinCard({required this.membership, this.onDone, super.key});

  final DiscoverMembership membership;
  final VoidCallback? onDone;

  @override
  ConsumerState<DiscoverJoinCard> createState() => _DiscoverJoinCardState();
}

class _DiscoverJoinCardState extends ConsumerState<DiscoverJoinCard> {
  bool _agree = false;
  bool _adult = false;
  final TextEditingController _link = TextEditingController();

  static const List<(String, String)> _steps = <(String, String)>[
    (
      'See members’ posts',
      'Posts members published to LinkedIn through Plexaverse — people in '
          'your field first.',
    ),
    (
      'Comment in one tap',
      'Plexa drafts a specific comment. You copy it, post it on LinkedIn '
          'yourself, and say so here.',
    ),
    (
      'Grow both ways',
      'The author is told and can reply. Your comment counts toward today’s '
          'valuable comments.',
    ),
  ];

  static const List<String> _see = <String>[
    'Your name, photo, headline and field',
    'Posts you publish to your own LinkedIn profile through Plexaverse',
    'Your name, to an author you say you commented on',
    'Never your XP, level, streak or anything you have not posted',
  ];

  @override
  void initState() {
    super.initState();
    _link.text = widget.membership.linkedinUrl ?? '';
  }

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  bool get _needAdult => !widget.membership.adultDeclared;
  bool get _commentOnly => _needAdult && !_agree;
  bool get _canSubmit => _needAdult ? _adult : _agree;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final DiscoverMembershipActions a = ref.read(
      discoverMembershipActionsProvider.notifier,
    );
    final bool ok = _commentOnly
        ? await a.commentOnly()
        : await a.join(adult: _needAdult && _adult, linkedinUrl: _link.text);
    if (ok && mounted) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final DiscoverMembership m = widget.membership;
    final DiscoverSave save = ref.watch(discoverMembershipActionsProvider);
    return LandingPanel(
      tone: PanelTone.nightCorner,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const LandingChip(
            label: 'New · Discover',
            dot: LandingColors.lavender,
          ),
          const SizedBox(height: 14),
          Text(
            'Build an active LinkedIn network with people who post.',
            style: LandingType.h3,
          ),
          const SizedBox(height: 8),
          Text(
            'Discover shows you other Plexaverse members who post regularly, '
            'and their posts — so you can follow them, comment where you have '
            'something to add, and get comments back.',
            style: LandingType.bodyText,
          ),
          if (m.staleConsent) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'What Discover shows has changed since you joined, so you are not '
              'shown to members until you agree again.',
              style: LandingType.body(14, color: LandingColors.xp),
            ),
          ],
          const SizedBox(height: 16),
          for (int i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}',
                      style: LandingType.mono(14, color: LandingColors.ink55),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _steps[i].$1,
                          style: LandingType.body(15, weight: FontWeight.w700),
                        ),
                        Text(_steps[i].$2, style: LandingType.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Text(kDiscoverCountsLine, style: LandingType.small),
          const SizedBox(height: 10),
          if (!m.hasLinkedin) ...<Widget>[
            Text(
              'Your posts appear here once you publish through a connected '
              'LinkedIn account.',
              style: LandingType.small,
            ),
            QuietButton(
              label: 'Connect LinkedIn',
              onPressed: () => context.push(ZaveRoutes.accounts),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'What members will see',
            style: LandingType.body(15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (final String line in _see)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('· $line', style: LandingType.small),
            ),
          const SizedBox(height: 14),
          LandingField(
            label: 'Your LinkedIn profile link',
            controller: _link,
            tag: LandingFieldTag.optional,
            keyboardType: TextInputType.url,
            hint:
                'For the Connect button on your card. linkedin.com/in/your-name',
          ),
          const SizedBox(height: 12),
          LandingCheckRow(
            label: m.consentText,
            value: _agree,
            onChanged: (bool v) => setState(() => _agree = v),
          ),
          if (_needAdult)
            LandingCheckRow(
              label: kAdultDeclarationLabel,
              value: _adult,
              onChanged: (bool v) => setState(() => _adult = v),
            ),
          if (_needAdult)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Showing yourself is optional. Tick only the 18+ box to read '
                'and comment as “a learner”.',
                style: LandingType.small,
              ),
            ),
          if (save.error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              save.error!,
              style: LandingType.body(14, color: LandingColors.error),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: _commentOnly ? 'Start commenting' : 'Join Discover',
            expand: true,
            busy: save.saving,
            onPressed: _canSubmit && !save.saving ? _submit : null,
          ),
          const SizedBox(height: 10),
          Text(kDiscoverWithdrawLine, style: LandingType.small),
        ],
      ),
    );
  }
}
