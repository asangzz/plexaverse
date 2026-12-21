import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/discover_controllers.dart';
import '../widgets/discover_join_card.dart';
import '../widgets/discover_parts.dart';
import '../widgets/discover_post_card.dart';

enum DiscoverTab { feed, people, activity }

/// Discover (LandingDiscover): Feed, People and Activity under one header,
/// with Settings behind the gear. Until the 18+ declaration is on record the
/// join card is the page.
class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({this.initialTab = DiscoverTab.feed, super.key});

  final DiscoverTab initialTab;

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  late DiscoverTab _tab = widget.initialTab;

  void _openMember(String key) =>
      context.push(ZaveRoutes.discoverMemberOf(key));

  @override
  Widget build(BuildContext context) {
    final AsyncValue<DiscoverMembership> m = ref.watch(
      discoverMembershipControllerProvider,
    );
    final DiscoverMembership? membership = m.value;
    return LandingScaffold(
      header: LandingBackHeader(
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (membership?.member ?? false)
              LandingIconButton(
                glyph: LandingIcons.settings,
                label: 'Discover settings',
                onPressed: () => context.push(ZaveRoutes.discoverSettings),
              ),
            const SizedBox(width: 8),
            LandingIconButton(
              glyph: LandingIcons.bell,
              label: 'Notifications',
              onPressed: () => context.push(ZaveRoutes.notifications),
            ),
          ],
        ),
      ),
      body: m.when(
        loading: () => const _Loading(label: 'Loading Discover'),
        error: (Object e, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: DiscoverLoadFailed(
            onRetry: () => ref.invalidate(discoverMembershipControllerProvider),
          ),
        ),
        data: (DiscoverMembership mm) => RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(discoverMembershipControllerProvider)
              ..invalidate(discoverFeedControllerProvider)
              ..invalidate(discoverPeopleProvider)
              ..invalidate(discoverActivityProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: <Widget>[
              const LandingPageTitle('Discover', size: 32),
              const SizedBox(height: 16),
              if (!mm.canComment)
                DiscoverJoinCard(membership: mm)
              else ...<Widget>[
                LandingPillTabs<DiscoverTab>(
                  label: 'Discover',
                  tabs: <LandingTab<DiscoverTab>>[
                    const LandingTab<DiscoverTab>(DiscoverTab.feed, 'Feed'),
                    const LandingTab<DiscoverTab>(DiscoverTab.people, 'People'),
                    LandingTab<DiscoverTab>(
                      DiscoverTab.activity,
                      activityTabLabel(
                        ref.watch(discoverActivityProvider).value?.unread ?? 0,
                      ),
                    ),
                  ],
                  selected: _tab,
                  onSelect: (DiscoverTab t) => setState(() => _tab = t),
                ),
                const SizedBox(height: 16),
                if (mm.viewerOnly) ...<Widget>[
                  DiscoverNotShownLine(
                    onShowMe: () => context.push(ZaveRoutes.discoverSettings),
                  ),
                  const SizedBox(height: 16),
                ],
                switch (_tab) {
                  DiscoverTab.feed => _FeedBody(
                    onOpenMember: _openMember,
                    onFindPeople: () =>
                        setState(() => _tab = DiscoverTab.people),
                  ),
                  DiscoverTab.people => _PeopleBody(onOpenMember: _openMember),
                  DiscoverTab.activity => _ActivityBody(
                    onOpenMember: _openMember,
                  ),
                },
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: LandingSkeletonGroup(
      label: label,
      child: const Column(
        children: <Widget>[
          LandingSkeleton(height: 72),
          SizedBox(height: 12),
          LandingSkeleton(height: 180, radius: 26),
          SizedBox(height: 12),
          LandingSkeleton(height: 180, radius: 26),
        ],
      ),
    ),
  );
}

// ── Feed ────────────────────────────────────────────────────────────────────

class _FeedBody extends ConsumerWidget {
  const _FeedBody({required this.onOpenMember, required this.onFindPeople});

  final ValueChanged<String> onOpenMember;
  final VoidCallback onFindPeople;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<DiscoverFeedState> feed = ref.watch(
      discoverFeedControllerProvider,
    );
    return feed.when(
      loading: () => const _Loading(label: 'Loading posts'),
      error: (Object e, _) => DiscoverLoadFailed(
        message: e is DiscoverFailure ? e.message : null,
        onRetry: () => ref.invalidate(discoverFeedControllerProvider),
      ),
      data: (DiscoverFeedState f) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DiscoverTodayStrip(
            today: f.today,
            onOpenLevel: () => context.push(ZaveRoutes.contestFeedComments),
          ),
          const SizedBox(height: 20),
          Text('Your network’s posts', style: LandingType.h3),
          const SizedBox(height: 4),
          Text(
            'Posts members published to LinkedIn this week. Comment where '
            'you have something to add.',
            style: LandingType.small,
          ),
          const SizedBox(height: 14),
          if (f.posts.isEmpty) ...<Widget>[
            LandingPanel(
              tone: PanelTone.glass,
              radius: 26,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  Text(
                    'No member posts this week yet',
                    style: LandingType.body(16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'As members publish to LinkedIn through Plexaverse, their '
                    'posts show up here. Follow people in your field so '
                    'theirs come first.',
                    textAlign: TextAlign.center,
                    style: LandingType.small,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(label: 'Find people', onPressed: onFindPeople),
                ],
              ),
            ),
          ] else
            for (final DiscoverPost p in f.posts) ...<Widget>[
              DiscoverPostCard(post: p, onOpenMember: onOpenMember),
              const SizedBox(height: 12),
            ],
          if (f.hasMore)
            GhostButton(
              label: 'Show older posts',
              busy: f.loadingMore,
              onPressed: f.loadingMore
                  ? null
                  : ref.read(discoverFeedControllerProvider.notifier).loadMore,
            ),
          if (f.moreError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                f.moreError!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            ),
          const SizedBox(height: 20),
          const DiscoverHowItWorks(),
        ],
      ),
    );
  }
}

// ── People ──────────────────────────────────────────────────────────────────

class _PeopleBody extends ConsumerWidget {
  const _PeopleBody({required this.onOpenMember});

  final ValueChanged<String> onOpenMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<DiscoverPerson>> people = ref.watch(
      discoverPeopleProvider,
    );
    return people.when(
      loading: () => const _Loading(label: 'Loading people'),
      error: (Object e, _) => DiscoverLoadFailed(
        onRetry: () => ref.invalidate(discoverPeopleProvider),
      ),
      data: (List<DiscoverPerson> list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('People who post', style: LandingType.h3),
          const SizedBox(height: 4),
          Text(
            'Members active in the last two weeks — your field first. '
            'Following puts their posts first in your feed.',
            style: LandingType.small,
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            LandingPanel(
              tone: PanelTone.glass,
              radius: 26,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'You’re following everyone active right now',
                    style: LandingType.body(16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'New members who post will show up here.',
                    style: LandingType.small,
                  ),
                ],
              ),
            )
          else
            for (final DiscoverPerson p in list) ...<Widget>[
              DiscoverPersonRow(person: p, onOpen: () => onOpenMember(p.key)),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// One member on People: face, name, headline, tags, Follow / Following.
class DiscoverPersonRow extends ConsumerWidget {
  const DiscoverPersonRow({required this.person, this.onOpen, super.key});

  final DiscoverPerson person;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoverPending pending = ref.watch(discoverSocialActionsProvider);
    final bool busy = pending.busy.contains(person.key);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: LandingPressable(
              onTap: onOpen,
              semanticLabel: 'Open ${person.name}',
              builder: (BuildContext context, bool pressed) => Row(
                children: <Widget>[
                  AvatarFace(size: 52, url: person.image, name: person.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          person.name,
                          style: LandingType.body(15, weight: FontWeight.w700),
                        ),
                        if (person.headline != null)
                          Text(
                            person.headline!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LandingType.body(
                              13,
                              color: LandingColors.ink62,
                            ),
                          ),
                        if (person.tags.isNotEmpty)
                          Text(
                            person.tags.join(' · '),
                            style: LandingType.mono(
                              12,
                              color: LandingColors.ink55,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          person.following
              ? GhostButton(
                  label: 'Following',
                  busy: busy,
                  semanticLabel: 'Unfollow ${person.name}',
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(discoverSocialActionsProvider.notifier)
                            .follow(person.key, follow: false),
                )
              : PrimaryButton(
                  label: 'Follow',
                  icon: LandingIcons.userPlus,
                  busy: busy,
                  semanticLabel: 'Follow ${person.name}',
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(discoverSocialActionsProvider.notifier)
                            .follow(person.key, follow: true),
                ),
        ],
      ),
    );
  }
}

// ── Activity ────────────────────────────────────────────────────────────────

enum _ActivityTab { theirs, mine }

class _ActivityBody extends ConsumerStatefulWidget {
  const _ActivityBody({required this.onOpenMember});

  final ValueChanged<String> onOpenMember;

  @override
  ConsumerState<_ActivityBody> createState() => _ActivityBodyState();
}

class _ActivityBodyState extends ConsumerState<_ActivityBody> {
  _ActivityTab _tab = _ActivityTab.theirs;

  /// The notices already sent to be marked read, so a re-read that still
  /// carries one (a failed mark) is not marked again in a loop.
  final Set<String> _marked = <String>{};

  @override
  void initState() {
    super.initState();
    // Being on Activity is reading it: its unread notices are marked read.
    ref.listenManual<AsyncValue<DiscoverActivity>>(discoverActivityProvider, (
      AsyncValue<DiscoverActivity>? _,
      AsyncValue<DiscoverActivity> next,
    ) {
      final List<String> fresh = <String>[
        for (final String id in next.value?.unreadNoticeIds ?? const <String>[])
          if (_marked.add(id)) id,
      ];
      if (fresh.isEmpty) return;
      unawaited(
        ref.read(discoverActivitySeenProvider.notifier).markSeen(fresh),
      );
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<DiscoverActivity> q = ref.watch(discoverActivityProvider);
    final DiscoverPending pending = ref.watch(discoverSocialActionsProvider);
    return q.when(
      loading: () => const _Loading(label: 'Loading activity'),
      error: (Object e, _) => DiscoverLoadFailed(
        onRetry: () => ref.invalidate(discoverActivityProvider),
      ),
      data: (DiscoverActivity a) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Activity', style: LandingType.h3),
          const SizedBox(height: 4),
          Text(
            'Who commented on your posts, and how your comments counted. '
            'Names show only while that member is in Discover.',
            style: LandingType.small,
          ),
          const SizedBox(height: 14),
          LandingPillTabs<_ActivityTab>(
            tabs: <LandingTab<_ActivityTab>>[
              LandingTab<_ActivityTab>(
                _ActivityTab.theirs,
                'On your posts · ${a.onMyPosts.length}',
              ),
              LandingTab<_ActivityTab>(
                _ActivityTab.mine,
                'Your comments · ${a.mine.length}',
              ),
            ],
            selected: _tab,
            onSelect: (_ActivityTab t) => setState(() => _tab = t),
          ),
          const SizedBox(height: 8),
          Text(
            a.followers == 1
                ? '1 follower in Discover'
                : '${a.followers} followers in Discover',
            style: LandingType.body(14, color: LandingColors.ink55),
          ),
          const SizedBox(height: 14),
          if (_tab == _ActivityTab.theirs)
            if (a.onMyPosts.isEmpty)
              Text(
                'When members say they commented on your posts, they show up '
                'here — so you can reply on LinkedIn.',
                style: LandingType.small,
              )
            else
              for (final DiscoverCommentOnMine c in a.onMyPosts) ...<Widget>[
                _OnMine(
                  c: c,
                  busy: pending.busy.contains(c.id),
                  onOpenMember: widget.onOpenMember,
                ),
                const SizedBox(height: 10),
              ]
          else if (a.mine.isEmpty)
            Text(
              'Comments you post from Discover are listed here with whether '
              'they counted.',
              style: LandingType.small,
            )
          else
            for (final DiscoverMyActivity c in a.mine) ...<Widget>[
              _Mine(c: c),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _OnMine extends ConsumerWidget {
  const _OnMine({
    required this.c,
    required this.busy,
    required this.onOpenMember,
  });

  final DiscoverCommentOnMine c;
  final bool busy;
  final ValueChanged<String> onOpenMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DiscoverPersonCard? who = c.commenter;
    final String name = who?.name ?? 'A learner';
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AvatarFace(size: 44, url: who?.image, name: who?.name ?? '?'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    LandingPressable(
                      onTap: who == null ? null : () => onOpenMember(who.key),
                      isButton: who != null,
                      builder: (BuildContext context, bool pressed) => Text(
                        '$name says they commented on “${c.postTitle}”',
                        style: LandingType.body(15, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      discoverAgo(c.createdAt),
                      style: LandingType.mono(12, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (c.linkedinUrl != null)
                QuietButton(
                  label: 'Reply on LinkedIn',
                  icon: LandingIcons.external,
                  onPressed: () =>
                      openLinkAndReport(context, ref, c.linkedinUrl!),
                ),
              if (c.missingReported)
                Text(
                  'You said you can’t find it',
                  style: LandingType.body(14, color: LandingColors.ink55),
                )
              else
                QuietButton(
                  label: 'I can’t find it',
                  busy: busy,
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(discoverSocialActionsProvider.notifier)
                            .reportMissing(c.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Mine extends StatelessWidget {
  const _Mine({required this.c});

  final DiscoverMyActivity c;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 22,
    padding: const EdgeInsets.all(14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AvatarFace(size: 44, url: c.author?.image, name: c.author?.name ?? '?'),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'On ${c.author?.name ?? 'a member'}’s “${c.postTitle}”',
                style: LandingType.body(15, height: 1.4),
              ),
              if (c.reasonText != null)
                Text(c.reasonText!, style: LandingType.small),
              Text(
                discoverAgo(c.createdAt),
                style: LandingType.mono(12, color: LandingColors.ink55),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        LandingChip(label: discoverOutcomeLabel(c.outcome, c.points)),
      ],
    ),
  );
}

/// The Activity tab's label: its unread count, when there is one.
@visibleForTesting
String activityTabLabel(int unread) =>
    unread > 0 ? 'Activity · $unread' : 'Activity';
