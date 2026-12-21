import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/discover_controllers.dart';
import '../widgets/discover_join_card.dart';
import '../widgets/discover_parts.dart';

/// Discover settings (LandingDiscoverSettings; the web's words win):
/// comment notices, the LinkedIn link, hidden members, Leave. A viewer who
/// is not shown gets the join card here instead.
class DiscoverSettingsPage extends ConsumerStatefulWidget {
  const DiscoverSettingsPage({super.key});

  @override
  ConsumerState<DiscoverSettingsPage> createState() =>
      _DiscoverSettingsPageState();
}

class _DiscoverSettingsPageState extends ConsumerState<DiscoverSettingsPage> {
  final TextEditingController _link = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final bool yes = await showLandingConfirm(
      context,
      title: 'Leave Discover?',
      description:
          'You disappear from Discover at once. Your follows, hidden members '
          'and comment records here are deleted. XP you already earned stays.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
    );
    if (!yes || !mounted) return;
    final bool ok = await ref
        .read(discoverMembershipActionsProvider.notifier)
        .leave();
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<DiscoverMembership> q = ref.watch(
      discoverMembershipControllerProvider,
    );
    final DiscoverSave save = ref.watch(discoverMembershipActionsProvider);
    final DiscoverPending pending = ref.watch(discoverSocialActionsProvider);
    final DiscoverMembershipActions act = ref.read(
      discoverMembershipActionsProvider.notifier,
    );
    return LandingScaffold(
      header: const LandingBackHeader(backLabel: 'Back to Discover'),
      body: q.when(
        loading: () => const Center(child: LandingSkeleton(height: 120)),
        error: (Object e, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: DiscoverLoadFailed(
            onRetry: () => ref.invalidate(discoverMembershipControllerProvider),
          ),
        ),
        data: (DiscoverMembership m) {
          if (!_seeded) {
            _seeded = true;
            _link.text = m.linkedinUrl ?? '';
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: <Widget>[
              const LandingPageTitle(
                'Discover settings',
                eyebrow: 'Discover',
                size: 32,
              ),
              const SizedBox(height: 20),
              if (!m.member)
                DiscoverJoinCard(
                  membership: m,
                  onDone: () => Navigator.of(context).maybePop(),
                )
              else ...<Widget>[
                const LandingCardTitle(title: 'Notifications'),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          'Tell me when a member says they commented on my '
                          'post',
                          style: LandingType.body(15, height: 1.4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    LandingSwitch(
                      value: m.notifyComments,
                      label:
                          'Tell me when a member says they commented on my '
                          'post',
                      onChanged: save.saving
                          ? null
                          : (bool v) => act.setNotify(v),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const LandingCardTitle(
                  title: 'Your LinkedIn link',
                  subtitle: 'For the Connect button on your card',
                ),
                const SizedBox(height: 8),
                LandingField(
                  label: 'Your LinkedIn profile link',
                  hideLabel: true,
                  controller: _link,
                  keyboardType: TextInputType.url,
                  placeholder: 'linkedin.com/in/your-name',
                  error: save.error,
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    GhostButton(
                      label: 'Save',
                      busy: save.saving,
                      onPressed: save.saving
                          ? null
                          : () => act.saveLinkedin(_link.text),
                    ),
                    if (save.saved != null) ...<Widget>[
                      const SizedBox(width: 12),
                      Text(
                        save.saved!,
                        style: LandingType.body(14, color: LandingColors.ink62),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                LandingCardTitle(
                  title: 'Hidden members',
                  subtitle: m.hidden.isEmpty ? 'Nobody hidden' : null,
                ),
                const SizedBox(height: 8),
                for (final DiscoverHiddenMember h in m.hidden)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: <Widget>[
                        AvatarFace(size: 36, name: h.name),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(h.name, style: LandingType.body(15)),
                        ),
                        QuietButton(
                          label: 'Show again',
                          semanticLabel: 'Show ${h.name}’s posts again',
                          busy: pending.busy.contains(h.key),
                          onPressed: pending.busy.contains(h.key)
                              ? null
                              : () => ref
                                    .read(
                                      discoverSocialActionsProvider.notifier,
                                    )
                                    .hide(h.key, hide: false),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 28),
                GhostButton(
                  label: 'Leave Discover',
                  expand: true,
                  onPressed: save.saving ? null : _leave,
                ),
                const SizedBox(height: 10),
                Text(kDiscoverWithdrawLine, style: LandingType.small),
              ],
            ],
          );
        },
      ),
    );
  }
}
