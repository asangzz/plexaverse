import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/discover_controllers.dart';

/// A post's ••• menu: hide its author, or report it (which also hides them).
class DiscoverPostMenu extends ConsumerStatefulWidget {
  const DiscoverPostMenu({required this.post, super.key});

  final DiscoverPost post;

  static Future<void> show(BuildContext context, DiscoverPost post) =>
      LandingSheet.show<void>(
        context,
        builder: (BuildContext _) => DiscoverPostMenu(post: post),
      );

  @override
  ConsumerState<DiscoverPostMenu> createState() => _DiscoverPostMenuState();
}

class _DiscoverPostMenuState extends ConsumerState<DiscoverPostMenu> {
  bool _reporting = false;
  String? _reason;

  Future<void> _hide() async {
    final bool ok = await ref
        .read(discoverSocialActionsProvider.notifier)
        .hide(widget.post.author.key, hide: true);
    if (!mounted) return;
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _report() async {
    final String? reason = _reason;
    if (reason == null) return;
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    final bool ok = await ref
        .read(discoverSocialActionsProvider.notifier)
        .report(widget.post, reason);
    if (!mounted || !ok) return;
    nav.pop();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'You won’t see ${widget.post.author.firstName} in Discover any '
          'more. An admin reads every report.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DiscoverPending p = ref.watch(discoverSocialActionsProvider);
    final String first = widget.post.author.firstName;
    final bool busy =
        p.busy.contains(widget.post.id) ||
        p.busy.contains(widget.post.author.key);
    if (!_reporting) {
      return LandingSheet(
        title: 'More for $first’s post',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            GhostButton(
              label: 'Don’t show me $first',
              icon: LandingIcons.eye,
              busy: busy,
              onPressed: busy ? null : _hide,
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Report this post',
              icon: LandingIcons.alert,
              onPressed: busy ? null : () => setState(() => _reporting = true),
            ),
            if (p.error != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                p.error!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            ],
          ],
        ),
      );
    }
    return LandingSheet(
      title: 'Report this post',
      description: 'Why? Reporting also hides $first for you.',
      footer: <Widget>[
        PrimaryButton(
          label: 'Report',
          busy: busy,
          onPressed: _reason == null || busy ? null : _report,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (String id, String label) in kDiscoverReportReasons)
            LandingCheckRow(
              label: label,
              value: _reason == id,
              onChanged: (bool v) => setState(() => _reason = v ? id : null),
            ),
          if (p.error != null)
            Text(
              p.error!,
              style: LandingType.body(14, color: LandingColors.error),
            ),
        ],
      ),
    );
  }
}
