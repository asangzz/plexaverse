import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../onboarding/presentation/widgets/onboarding_chrome.dart';
import '../../application/discover_controllers.dart';
import 'discover_parts.dart';

/// Onboarding's Discover step (the web's DiscoverStep): what members see and
/// what is never shown, one un-ticked "Show me in Discover" box, and
/// Continue either way. Ticked, Continue joins (with the 18+ tick when none
/// is on record — the app's sign-up does not ask it); left off, nothing
/// changes and the learner still comments from Discover as "a learner".
class DiscoverOnboardingPanel extends ConsumerStatefulWidget {
  const DiscoverOnboardingPanel({required this.onDone, super.key});

  final ValueChanged<bool> onDone;

  @override
  ConsumerState<DiscoverOnboardingPanel> createState() =>
      _DiscoverOnboardingPanelState();
}

class _DiscoverOnboardingPanelState
    extends ConsumerState<DiscoverOnboardingPanel> {
  bool _ticked = false;
  bool _adult = false;

  Future<void> _continue(bool needAdult) async {
    if (!_ticked) {
      widget.onDone(false);
      return;
    }
    if (needAdult && !_adult) return;
    final bool ok = await ref
        .read(discoverMembershipActionsProvider.notifier)
        .join(adult: needAdult);
    if (ok && mounted) widget.onDone(true);
  }

  @override
  Widget build(BuildContext context) {
    final DiscoverMembership? m = ref
        .watch(discoverMembershipControllerProvider)
        .value;
    final DiscoverSave save = ref.watch(discoverMembershipActionsProvider);
    final bool needAdult = !(m?.adultDeclared ?? false);
    final bool blocked = _ticked && needAdult && !_adult;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        OnboardingPanel(
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LandingSurfaces.lavender,
                  ),
                  child: const LandingIcon(
                    kDiscoverGlyph,
                    size: 22,
                    color: LandingColors.lavenderInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Discover',
                        style: LandingType.body(16, weight: FontWeight.w700),
                      ),
                      Text(
                        'Members comment on each other’s posts',
                        style: LandingType.small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            _List(title: 'Members see', items: kDiscoverSee, on: true),
            _List(title: 'Never shown', items: kDiscoverNever, on: false),
            LandingCheckRow(
              label: 'Show me in Discover',
              value: _ticked,
              onChanged: save.saving
                  ? null
                  : (bool v) => setState(() => _ticked = v),
            ),
            if (_ticked && needAdult)
              LandingCheckRow(
                label: kAdultDeclarationLabel,
                value: _adult,
                onChanged: save.saving
                    ? null
                    : (bool v) => setState(() => _adult = v),
              ),
            Text(
              'Optional. Leave it off and nothing changes — you can still '
              'comment from Discover, shown as “a learner”. Turn it on or off '
              'any time in Discover’s settings.',
              style: LandingType.small,
            ),
            if (save.error != null)
              Text(
                save.error!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: PrimaryButton(
            label: save.saving ? 'Saving…' : 'Continue',
            expand: true,
            busy: save.saving,
            onPressed: save.saving || blocked
                ? null
                : () => _continue(needAdult),
          ),
        ),
      ],
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.title, required this.items, required this.on});

  final String title;
  final List<String> items;
  final bool on;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      OnboardingPanelLabel(title),
      for (final String t in items)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: LandingIcon(
                  on ? LandingIcons.check : LandingIcons.close,
                  size: 16,
                  color: on ? LandingColors.lavender : LandingColors.ink50,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(t, style: LandingType.body(15))),
            ],
          ),
        ),
    ],
  );
}
