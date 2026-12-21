import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/motion/app_haptics.dart';
import '../../../contest/application/contest_controllers.dart';
import '../../../contest/application/feed_comments_controllers.dart';
import '../../application/discover_controllers.dart';
import '../../application/discover_setup_controller.dart';

/// The comments level's first-time Discover setup, as a short chat with
/// Plexa (the web's DiscoverSetupChat). Shown only on a ten-comment day
/// whose Discover half has room, to someone not shown in Discover, until
/// this device answers: "Not now" keeps the level open and asks again the
/// next day. Showing yourself is optional and un-ticked.
class DiscoverSetupChat extends ConsumerStatefulWidget {
  const DiscoverSetupChat({super.key});

  @override
  ConsumerState<DiscoverSetupChat> createState() => _DiscoverSetupChatState();
}

class _DiscoverSetupChatState extends ConsumerState<DiscoverSetupChat> {
  int _step = 1;
  bool _adult = false;
  bool _showMe = false;

  void _close({required bool done}) =>
      ref.read(discoverSetupAnsweredProvider.notifier).close(done: done);

  Future<void> _save(bool needAdult) async {
    if (needAdult && !_adult) return;
    final DiscoverMembershipActions act = ref.read(
      discoverMembershipActionsProvider.notifier,
    );
    final bool ok = _showMe
        ? await act.join(adult: needAdult)
        : needAdult
        ? await act.commentOnly()
        : true;
    if (!ok || !mounted) return;
    ref.invalidate(feedCommentsProvider);
    refreshContestStanding(ref.invalidate);
    setState(() => _step = 3);
  }

  @override
  Widget build(BuildContext context) {
    final DiscoverMembership? m = ref
        .watch(discoverMembershipControllerProvider)
        .value;
    final DiscoverSave save = ref.watch(discoverMembershipActionsProvider);
    final bool needAdult = !(m?.adultDeclared ?? false);
    return Semantics(
      container: true,
      label: 'Set up Discover',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _Plexa(
            'Today’s comments changed: 5 on members’ posts from Discover and '
            '5 of your own, anywhere on LinkedIn. Discover is the quicker '
            'half — I draft each comment for you.',
          ),
          if (_step >= 2) ...const <Widget>[
            _You('Set up Discover'),
            _Plexa(
              'Here is what Discover shows, and what it never does. Showing '
              'yourself is up to you — you can comment either way.',
            ),
          ],
          if (_step == 3) ...<Widget>[
            _You(_showMe ? 'Show me in Discover' : 'Just let me comment'),
            _Plexa(
              'You’re set. Open Discover, tap Comment on a post, and I draft '
              'one. Post it on LinkedIn, come back and tap “I’ve posted it” — '
              'it counts here. ${_showMe ? 'Members can now find your posts too.' : 'Your comments reach their authors as “a learner”.'}',
            ),
          ],
          const SizedBox(height: 12),
          if (_step == 1) ...<Widget>[
            PrimaryButton(
              label: 'Set up Discover',
              expand: true,
              onPressed: () => setState(() => _step = 2),
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Not now',
              expand: true,
              onPressed: () => _close(done: false),
            ),
            const SizedBox(height: 8),
            Text(
              '“Not now” keeps the level open — today all 10 can be your own. '
              'I’ll ask again tomorrow.',
              style: LandingType.small,
            ),
          ],
          if (_step == 2) ...<Widget>[
            LandingPanel(
              tone: PanelTone.glass,
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Members see', style: LandingType.monoLabel),
                  for (final String t in kDiscoverSee)
                    _Line(t, glyph: LandingIcons.check),
                  const SizedBox(height: 10),
                  Text('Never shown', style: LandingType.monoLabel),
                  for (final String t in kDiscoverNever)
                    _Line(t, glyph: LandingIcons.close),
                ],
              ),
            ),
            LandingCheckRow(
              label: 'Show me in Discover',
              description:
                  'Optional. Leave it off to comment as “a learner”. Change '
                  'it any time in Discover’s settings.',
              value: _showMe,
              onChanged: (bool v) => setState(() => _showMe = v),
            ),
            if (needAdult)
              LandingCheckRow(
                label: kAdultDeclarationLabel,
                value: _adult,
                onChanged: (bool v) => setState(() => _adult = v),
              ),
            if (save.error != null)
              Text(
                save.error!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Continue',
              expand: true,
              busy: save.saving,
              onPressed: save.saving || (needAdult && !_adult)
                  ? null
                  : () => _save(needAdult),
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Not now',
              expand: true,
              onPressed: () => _close(done: false),
            ),
            if (needAdult) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Discover is for people aged 18 or older.',
                style: LandingType.small,
              ),
            ],
          ],
          if (_step == 3) ...<Widget>[
            PrimaryButton(
              label: 'Start with Discover',
              expand: true,
              onPressed: () {
                _close(done: true);
                context.push(ZaveRoutes.discover);
              },
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Go to my own five',
              expand: true,
              onPressed: () => _close(done: true),
            ),
          ],
        ],
      ),
    );
  }
}

class _Plexa extends StatelessWidget {
  const _Plexa(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => _ReplyTick(child: _body());

  Widget _body() => Padding(
    padding: const EdgeInsets.only(bottom: 10, right: 32),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Plexa', style: LandingType.mono(12, color: LandingColors.ink55)),
        const SizedBox(height: 4),
        LandingPanel(
          tone: PanelTone.glass,
          radius: 20,
          padding: const EdgeInsets.all(14),
          child: Text(text, style: LandingType.body(15, height: 1.5)),
        ),
      ],
    ),
  );
}

class _You extends StatelessWidget {
  const _You(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 64),
    child: Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LandingSurfaces.lavender,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          semanticsLabel: 'You: $text',
          style: LandingType.body(
            15,
            weight: FontWeight.w600,
            color: LandingColors.lavenderInk,
          ),
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text, {required this.glyph});
  final String text;
  final LandingGlyph glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: LandingIcon(glyph, size: 16, color: LandingColors.ink62),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: LandingType.small)),
      ],
    ),
  );
}

/// Plexa replied: one tick, only soon after the learner's own tap and once
/// per run of bubbles (the web's `usePlexaReplyHaptic`).
class _ReplyTick extends StatefulWidget {
  const _ReplyTick({required this.child});

  final Widget child;

  @override
  State<_ReplyTick> createState() => _ReplyTickState();
}

class _ReplyTickState extends State<_ReplyTick> {
  @override
  void initState() {
    super.initState();
    AppHaptics.reply();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
