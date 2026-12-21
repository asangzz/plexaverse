import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/discover_controllers.dart';
import '../widgets/discover_parts.dart';
import '../widgets/discover_post_card.dart';

/// One member (LandingDiscoverMember): who they are, Follow, Connect on
/// LinkedIn, hide / show again, and their posts of the last 30 days.
class DiscoverMemberScreen extends ConsumerWidget {
  const DiscoverMemberScreen({required this.memberKey, super.key});

  final String memberKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<DiscoverMemberPage> q = ref.watch(
      discoverMemberProvider(memberKey),
    );
    return LandingScaffold(
      header: const LandingBackHeader(backLabel: 'Back to Discover'),
      body: q.when(
        loading: () => Padding(
          padding: const EdgeInsets.all(20),
          child: LandingSkeletonGroup(
            label: 'Loading member',
            child: const Column(
              children: <Widget>[
                LandingSkeleton(height: 88, width: 88, radius: 44),
                SizedBox(height: 16),
                LandingSkeleton(height: 120),
              ],
            ),
          ),
        ),
        error: (Object e, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: e is DiscoverNotFound
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'This member is not in Discover any more.',
                      style: LandingType.bodyText,
                    ),
                    const SizedBox(height: 8),
                    QuietButton(
                      label: 'Back to the feed',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                )
              : DiscoverLoadFailed(
                  onRetry: () =>
                      ref.invalidate(discoverMemberProvider(memberKey)),
                ),
        ),
        data: (DiscoverMemberPage page) => _Body(page: page),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.page});

  final DiscoverMemberPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoverPerson p = page.person;
    final DiscoverPending pending = ref.watch(discoverSocialActionsProvider);
    final bool busy = pending.busy.contains(p.key);
    final DiscoverSocialActions act = ref.read(
      discoverSocialActionsProvider.notifier,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: <Widget>[
        Center(
          child: AvatarFace(size: 88, url: p.image, name: p.name),
        ),
        const SizedBox(height: 14),
        Text(
          p.name,
          textAlign: TextAlign.center,
          style: LandingType.body(24, weight: FontWeight.w800, em: -0.02),
        ),
        if (p.headline != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            p.headline!,
            textAlign: TextAlign.center,
            style: LandingType.bodyText,
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[for (final String t in p.tags) DiscoverTag(t)],
        ),
        const SizedBox(height: 8),
        Text(
          '${page.followers == 1 ? '1 follower' : '${page.followers} followers'}'
          ' in Discover${p.field == null ? '' : ' · ${p.field}'}',
          textAlign: TextAlign.center,
          style: LandingType.body(14, color: LandingColors.ink55),
        ),
        const SizedBox(height: 16),
        if (!page.hidden)
          Row(
            children: <Widget>[
              Expanded(
                child: p.following
                    ? GhostButton(
                        label: 'Following',
                        expand: true,
                        busy: busy,
                        semanticLabel: 'Unfollow ${p.name}',
                        onPressed: busy
                            ? null
                            : () => act.follow(p.key, follow: false),
                      )
                    : PrimaryButton(
                        label: 'Follow',
                        icon: LandingIcons.userPlus,
                        expand: true,
                        busy: busy,
                        semanticLabel: 'Follow ${p.name}',
                        onPressed: busy
                            ? null
                            : () => act.follow(p.key, follow: true),
                      ),
              ),
              if (page.linkedinUrl != null) ...<Widget>[
                const SizedBox(width: 8),
                Expanded(
                  child: GhostButton(
                    label: 'Connect on LinkedIn',
                    icon: LandingIcons.external,
                    expand: true,
                    onPressed: () =>
                        openLinkAndReport(context, ref, page.linkedinUrl!),
                  ),
                ),
              ],
            ],
          ),
        const SizedBox(height: 8),
        Center(
          child: QuietButton(
            label: page.hidden
                ? 'Show me this member again'
                : 'Don’t show me this member',
            busy: busy,
            onPressed: busy
                ? null
                : () async {
                    final bool hide = !page.hidden;
                    final NavigatorState nav = Navigator.of(context);
                    final bool ok = await act.hide(p.key, hide: hide);
                    // Hidden: back to the feed, as the web does.
                    if (ok && hide && nav.mounted) nav.maybePop();
                  },
          ),
        ),
        if (pending.error != null)
          Text(
            pending.error!,
            textAlign: TextAlign.center,
            style: LandingType.body(14, color: LandingColors.error),
          ),
        const SizedBox(height: 20),
        const LandingCardTitle(
          title: 'Recent posts',
          subtitle: 'The last 30 days',
        ),
        const SizedBox(height: 12),
        if (page.posts.isEmpty)
          Text('No posts in the last 30 days.', style: LandingType.bodyText)
        else
          for (final DiscoverPost post in page.posts) ...<Widget>[
            DiscoverPostCard(post: post, showMenu: false),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
