import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../../core/ui/zave/zave_image.dart';
import '../../application/public_page_controllers.dart';
import '../../domain/public_profile.dart';
import '../pages/public_article_page.dart';
import 'profile_kit.dart';

/// The parts of a public page that come from `GET /profile/<handle>/full` —
/// the results strip, the best posts, the free guide, the posts LinkedIn
/// confirmed, the newsletter and the page's last line. Shared by the
/// visitor's page and the owner's "What visitors see" (the web's
/// `PublicProfileView` and `OwnerPagePhone`, LandingPublicProfile /
/// LandingProfilePage).
class PublicPageSections extends ConsumerWidget {
  const PublicPageSections({required this.handle, super.key});

  final String handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PublicPageState> async = ref.watch(
      publicPageControllerProvider(handle),
    );
    final PublicPageState? s = async.value;
    if (s == null) {
      if (async.hasError) {
        return Text(
          'Couldn’t load your posts and articles.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        );
      }
      return const LandingSkeletonGroup(
        label: 'Loading the page',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LandingSkeleton(height: 120, radius: 26),
            SizedBox(height: 12),
            LandingSkeleton(height: 120, radius: 26),
          ],
        ),
      );
    }
    final PublicPageController ctl = ref.read(
      publicPageControllerProvider(handle).notifier,
    );
    final PublicPage page = s.page;
    final PageExtras? extras = page.extras;
    final String whose = page.isOwner ? 'your' : 'their';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (extras != null && extras.results.isNotEmpty) ...<Widget>[
          _Results(results: extras.results),
          const SizedBox(height: 28),
        ],
        if (extras != null && extras.bestPosts.isNotEmpty) ...<Widget>[
          _SectionTitle('Best posts'),
          const SizedBox(height: 10),
          for (final PagePost p in extras.bestPosts) _BestPost(post: p),
          Text(
            'Reactions and comments as ${page.isOwner ? 'you' : 'they'} '
            'logged them.',
            style: LandingType.body(
              12,
              height: 1.5,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 28),
        ],
        if (page.guide != null) ...<Widget>[
          _Guide(guide: page.guide!),
          const SizedBox(height: 28),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(child: _SectionTitle('Posts')),
            Text(
              'Published on LinkedIn',
              style: LandingType.body(13, color: LandingColors.ink62),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (s.posts.isEmpty)
          Text(
            'No posts yet. A post appears here once LinkedIn confirms it on '
            '$whose own profile.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          )
        else
          for (final PagePost p in s.posts) _PostCard(post: p),
        if (s.postsHasMore || s.postsFailed) ...<Widget>[
          const SizedBox(height: 4),
          if (s.postsFailed)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Couldn’t load older posts.',
                  style: LandingType.body(13, color: LandingColors.error),
                ),
              ),
            ),
          GhostButton(
            label: s.loadingPosts
                ? 'Loading older posts…'
                : s.postsFailed
                ? 'Try again'
                : 'Show older posts',
            expand: true,
            onPressed: s.loadingPosts ? null : ctl.morePosts,
          ),
        ],
        const SizedBox(height: 28),
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ProfileMonoLabel(
                s.articleCount != null && s.articleCount! > 0
                    ? 'Newsletter · ${s.articleCount} '
                          '${s.articleCount == 1 ? 'article' : 'articles'}'
                    : 'Newsletter',
                header: true,
              ),
              const SizedBox(height: 10),
              if (s.articles.isEmpty)
                Text(
                  'No newsletter articles yet.',
                  style: LandingType.body(14, color: LandingColors.ink62),
                )
              else
                for (final PageArticle a in s.articles)
                  _ArticleRow(handle: page.handle, article: a),
              if (s.articlesHasMore || s.articlesFailed) ...<Widget>[
                const SizedBox(height: 8),
                if (s.articlesFailed)
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Couldn’t load older articles.',
                        style: LandingType.body(13, color: LandingColors.error),
                      ),
                    ),
                  ),
                GhostButton(
                  label: s.loadingArticles
                      ? 'Loading older articles…'
                      : s.articlesFailed
                      ? 'Try again'
                      : 'Show older articles',
                  expand: true,
                  onPressed: s.loadingArticles ? null : ctl.moreArticles,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          transparencyNote(
            page.name,
            guide: page.guide != null,
            extras: extras != null,
          ),
          style: LandingType.body(12, height: 1.6, color: LandingColors.ink55),
        ),
      ],
    );
  }
}

/// `Mon 23 Nov` on India time, with the year when it is not this year's —
/// the web's `postDate`.
String pageDate(DateTime when, {DateTime? now}) {
  const List<String> days = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  const List<String> months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  DateTime ist(DateTime d) =>
      d.toUtc().add(const Duration(hours: 5, minutes: 30));
  final DateTime d = ist(when);
  final DateTime n = ist(now ?? DateTime.now());
  final String base = '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
  return d.year == n.year ? base : '$base ${d.year}';
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: LandingType.display(26, em: -0.04, height: 1.08)),
  );
}

/// "What I’ve done": the figure, the line, the label.
class _Results extends StatelessWidget {
  const _Results({required this.results});

  final List<PageResult> results;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const _SectionTitle('Results'),
      const SizedBox(height: 4),
      for (int i = 0; i < results.length; i++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: i == results.length - 1
                ? null
                : const Border(
                    bottom: BorderSide(color: LandingColors.glassLine),
                  ),
          ),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        results[i].figure,
                        style: LandingType.display(40, em: -0.055, height: 1),
                      ),
                    ),
                    if (results[i].label.isNotEmpty)
                      Text(
                        results[i].label,
                        style: LandingType.body(12, color: LandingColors.ink62),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  results[i].line,
                  style: LandingType.body(
                    16,
                    height: 1.5,
                    color: LandingColors.ink88,
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _BestPost extends StatelessWidget {
  const _BestPost({required this.post});

  final PagePost post;

  @override
  Widget build(BuildContext context) {
    final String meta = <String?>[
      if (post.publishedAt != null) pageDate(post.publishedAt!),
      reachLine(post.reach),
    ].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                post.text,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: LandingType.body(15, height: 1.55),
              ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  meta,
                  style: LandingType.body(13, color: LandingColors.ink62),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PostCard extends ConsumerWidget {
  const _PostCard({required this.post});

  final PagePost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String meta = <String?>[
      if (post.publishedAt != null) pageDate(post.publishedAt!),
      reachLine(post.reach),
    ].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LandingPanel(
        tone: PanelTone.glass,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (meta.isNotEmpty)
              Text(
                meta,
                style: LandingType.body(12, color: LandingColors.ink62),
              ),
            const SizedBox(height: 8),
            Text(post.text, style: LandingType.body(15, height: 1.6)),
            if (post.imageUrl != null) ...<Widget>[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ZaveImage(
                    source: post.imageUrl,
                    label: 'The post’s image, as published',
                  ),
                ),
              ),
            ],
            if (post.linkedinUrl != null)
              Align(
                alignment: Alignment.centerLeft,
                child: UnderlinedAction(
                  label: 'View on LinkedIn',
                  onPressed: () async {
                    final String? said = await openLinkOrCopy(
                      ref,
                      post.linkedinUrl!,
                    );
                    if (said != null && context.mounted) {
                      showLandingToast(context, said);
                    }
                  },
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Guide extends ConsumerWidget {
  const _Guide({required this.guide});

  final PageGuide guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LandingPanel(
    tone: PanelTone.night,
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            height: 96,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  LandingColors.lavenderTabTop,
                  LandingColors.lavenderTabBottom,
                ],
              ),
            ),
            alignment: Alignment.topLeft,
            child: Text(
              'Free guide',
              style: LandingType.body(
                12,
                weight: FontWeight.w600,
                color: LandingColors.lavenderInk,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Free guide',
                style: LandingType.body(13, color: LandingColors.ink62),
              ),
              const SizedBox(height: 8),
              Semantics(
                header: true,
                child: Text(
                  guide.title,
                  style: LandingType.display(24, em: -0.04, height: 1.08),
                ),
              ),
              if (guide.promise != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  guide.promise!,
                  style: LandingType.body(
                    15,
                    height: 1.55,
                    color: LandingColors.ink88,
                  ),
                ),
              ],
              if (guide.contents != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  guide.contents!,
                  style: LandingType.body(
                    14,
                    height: 1.55,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
              if (guide.url != null) ...<Widget>[
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Read the guide',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: () async {
                    final String? said = await openLinkOrCopy(ref, guide.url!);
                    if (said != null && context.mounted) {
                      showLandingToast(context, said);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Free. No sign-up, no email.',
                  textAlign: TextAlign.center,
                  style: LandingType.body(13, color: LandingColors.ink62),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _ArticleRow extends StatelessWidget {
  const _ArticleRow({required this.handle, required this.article});

  final String handle;
  final PageArticle article;

  @override
  Widget build(BuildContext context) => LandingPressable(
    semanticLabel: <String>[
      article.title,
      if (article.subtitle != null) article.subtitle!,
      if (article.publishedAt != null) pageDate(article.publishedAt!),
    ].join(', '),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicArticlePage(handle: handle, id: article.id),
      ),
    ),
    builder: (BuildContext context, bool pressed) => Opacity(
      opacity: pressed ? 0.75 : 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LandingColors.glassLine)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    article.title,
                    style: LandingType.body(16, weight: FontWeight.w700),
                  ),
                  if (article.subtitle != null)
                    Text(
                      article.subtitle!,
                      style: LandingType.body(
                        14,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                  if (article.publishedAt != null)
                    Text(
                      pageDate(article.publishedAt!),
                      style: LandingType.body(12, color: LandingColors.ink55),
                    ),
                ],
              ),
            ),
            const LandingIcon(
              LandingIcons.arrowRight,
              size: 18,
              color: LandingColors.ink62,
            ),
          ],
        ),
      ),
    ),
  );
}
