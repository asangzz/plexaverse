import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/public_page_controllers.dart';
import '../../domain/public_profile.dart';
import '../profile_format.dart';
import '../widgets/public_page_sections.dart';

/// Someone's public page, in the app — the web's `/<handle>`
/// (LandingPublicProfile): the face, name, headline and address, Follow on
/// Plexaverse with the follower COUNT (never who), their LinkedIn link when
/// they chose to show it, About, Experience, Education, Skills, then the
/// page's posts, guide and newsletter ([PublicPageSections]).
///
/// Opened by its handle from anywhere in the app (`/u/<handle>`). The owner
/// reading their own page sees it as visitors do, with Follow drawn off.
class PublicProfileViewPage extends ConsumerWidget {
  const PublicProfileViewPage({required this.handle, super.key});

  final String handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PublicPageState> async = ref.watch(
      publicPageControllerProvider(handle),
    );
    return LandingScaffold(
      header: const LandingBackHeader(),
      body: switch (async) {
        AsyncValue<PublicPageState>(:final PublicPageState value) => _Page(
          state: value,
          handle: handle,
        ),
        AsyncValue<PublicPageState>(:final Object error) => _Missing(
          notFound: error is ProfileNotFound,
          onRetry: () => ref.invalidate(publicPageControllerProvider(handle)),
        ),
        _ => const Padding(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: LandingSkeletonGroup(
            label: 'Loading the page',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LandingSkeleton(height: 92, width: 92, radius: 999),
                SizedBox(height: 16),
                LandingSkeleton(height: 40, width: 240),
                SizedBox(height: 16),
                LandingSkeleton(height: 52, radius: 999),
                SizedBox(height: 16),
                LandingSkeleton(height: 220, radius: 26),
              ],
            ),
          ),
        ),
      },
    );
  }
}

class _Page extends ConsumerWidget {
  const _Page({required this.state, required this.handle});

  final PublicPageState state;
  final String handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PublicPage page = state.page;
    final String url = page.url ?? 'https://www.plexaverse.com/${page.handle}';
    final String? linkedin = page.extras?.linkedinUrl;
    final TextStyle label = LandingType.mono(
      13,
      weight: FontWeight.w500,
      color: LandingColors.ink62,
    );

    Future<void> open(String link) async {
      final String? said = await openLinkOrCopy(ref, link);
      if (said != null && context.mounted) showLandingToast(context, said);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
      children: <Widget>[
        Row(
          children: <Widget>[
            AvatarFace(
              size: 92,
              url: page.image,
              name: page.name,
              ring: LandingColors.lavender,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      page.name,
                      style: LandingType.display(30, em: -0.045, height: 1.02),
                    ),
                  ),
                  if (page.headline != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      page.headline!,
                      style: LandingType.body(
                        15,
                        height: 1.45,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    displayUrl(url),
                    style: LandingType.body(12, color: LandingColors.ink62),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        if (page.isOwner)
          GhostButton(
            label: 'Copy my link',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () async {
              await ClipboardPolicy.copyNonSensitive(url);
              if (context.mounted) showLandingToast(context, 'Link copied');
            },
          )
        else
          Semantics(
            liveRegion: true,
            child: page.viewerFollows
                ? GhostButton(
                    label: 'Following on Plexaverse',
                    size: LandingButtonSize.lg,
                    expand: true,
                    busy: state.followBusy,
                    onPressed: () => ref
                        .read(publicPageControllerProvider(handle).notifier)
                        .toggleFollow(),
                  )
                : PrimaryButton(
                    label: 'Follow on Plexaverse',
                    size: LandingButtonSize.lg,
                    expand: true,
                    busy: state.followBusy,
                    onPressed: () => ref
                        .read(publicPageControllerProvider(handle).notifier)
                        .toggleFollow(),
                  ),
          ),
        if (linkedin != null) ...<Widget>[
          const SizedBox(height: 10),
          GhostButton(
            label: 'Follow on LinkedIn',
            size: LandingButtonSize.lg,
            expand: true,
            icon: LandingIcons.external,
            onPressed: () => open(linkedin),
          ),
        ],
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(
            '${followersLine(page.followers)} on Plexaverse',
            textAlign: TextAlign.center,
            style: LandingType.body(14, color: LandingColors.ink88),
          ),
        ),
        if (state.followError != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            state.followError!,
            textAlign: TextAlign.center,
            style: LandingType.body(13, color: LandingColors.error),
          ),
        ],
        if (page.about != null) ...<Widget>[
          const SizedBox(height: 28),
          Semantics(header: true, child: Text('About', style: label)),
          const SizedBox(height: 8),
          Text(
            page.about!,
            style: LandingType.body(
              16,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        ],
        if (page.experience.isNotEmpty) ...<Widget>[
          const SizedBox(height: 28),
          Semantics(header: true, child: Text('Experience', style: label)),
          const SizedBox(height: 8),
          for (final PageExperience job in page.experience)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      job.title.isNotEmpty ? job.title : job.company,
                      style: LandingType.body(16, weight: FontWeight.w700),
                    ),
                    if (job.title.isNotEmpty && job.company.isNotEmpty)
                      Text(
                        job.company,
                        style: LandingType.body(14, color: LandingColors.ink88),
                      ),
                    if (job.duration != null)
                      Text(
                        job.duration!,
                        style: LandingType.body(13, color: LandingColors.ink62),
                      ),
                  ],
                ),
              ),
            ),
        ],
        if (page.education.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Semantics(header: true, child: Text('Education', style: label)),
          const SizedBox(height: 8),
          for (final PageEducation school in page.education)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      school.school,
                      style: LandingType.body(16, weight: FontWeight.w700),
                    ),
                    if (school.degree != null || school.field != null)
                      Text(
                        <String?>[
                          school.degree,
                          school.field,
                        ].whereType<String>().join(', '),
                        style: LandingType.body(14, color: LandingColors.ink62),
                      ),
                  ],
                ),
              ),
            ),
        ],
        if (page.skills.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Semantics(header: true, child: Text('Skills', style: label)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String s in page.skills) LandingChip(label: s),
            ],
          ),
        ],
        const SizedBox(height: 32),
        PublicPageSections(handle: handle),
      ],
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.notFound, required this.onRetry});

  final bool notFound;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            notFound ? 'No public page here' : 'Couldn’t load this page',
            style: LandingType.display(26, em: -0.04, height: 1.1),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          notFound
              ? 'Nobody has published a page at this address, or its owner '
                    'took it offline.'
              : 'Check your connection and try again.',
          style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
        ),
        if (!notFound) ...<Widget>[
          const SizedBox(height: 16),
          GhostButton(label: 'Try again', onPressed: onRetry),
        ],
      ],
    ),
  );
}
