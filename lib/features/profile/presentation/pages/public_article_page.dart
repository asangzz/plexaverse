import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/public_page_controllers.dart';
import '../../domain/public_profile.dart';
import '../widgets/public_page_sections.dart';

/// One newsletter article on a public page — the web's
/// `/<handle>/newsletter/<id>`. The text is the one Plexaverse prepared;
/// LinkedIn's own copy may differ, which is why "Read it on LinkedIn" is
/// offered when the owner saved the link.
class PublicArticlePage extends ConsumerWidget {
  const PublicArticlePage({required this.handle, required this.id, super.key});

  final String handle;
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PublicArticle> async = ref.watch(
      publicArticleProvider(handle, id),
    );
    return LandingScaffold(
      header: const LandingBackHeader(backLabel: 'Back to the page'),
      body: switch (async) {
        AsyncValue<PublicArticle>(:final PublicArticle value) => _Article(
          article: value,
        ),
        AsyncValue<PublicArticle>(:final Object error) => _Missing(
          notFound: error is ProfileNotFound,
          onRetry: () => ref.invalidate(publicArticleProvider(handle, id)),
        ),
        _ => const Padding(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: LandingSkeletonGroup(
            label: 'Loading the article',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LandingSkeleton(height: 72),
                SizedBox(height: 16),
                LandingSkeleton(height: 320, radius: 26),
              ],
            ),
          ),
        ),
      },
    );
  }
}

class _Article extends ConsumerWidget {
  const _Article({required this.article});

  final PublicArticle article;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
    children: <Widget>[
      Row(
        children: <Widget>[
          AvatarFace(size: 40, url: article.image, name: article.name),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  article.name,
                  style: LandingType.body(15, weight: FontWeight.w700),
                ),
                if (article.headline != null)
                  Text(
                    article.headline!,
                    style: LandingType.body(13, color: LandingColors.ink62),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Semantics(
        header: true,
        child: Text(
          article.title,
          style: LandingType.display(32, em: -0.045, height: 1.06),
        ),
      ),
      if (article.subtitle != null) ...<Widget>[
        const SizedBox(height: 8),
        Text(
          article.subtitle!,
          style: LandingType.body(18, height: 1.45, color: LandingColors.ink62),
        ),
      ],
      if (article.publishedAt != null) ...<Widget>[
        const SizedBox(height: 10),
        Text(
          pageDate(article.publishedAt!),
          style: LandingType.mono(13, color: LandingColors.ink62),
        ),
      ],
      const SizedBox(height: 24),
      SelectableText(
        article.body,
        style: LandingType.body(17, height: 1.7, color: LandingColors.ink88),
      ),
      if (article.linkedinUrl != null) ...<Widget>[
        const SizedBox(height: 28),
        GhostButton(
          label: 'Read it on LinkedIn',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () async {
            final String? said = await openLinkOrCopy(
              ref,
              article.linkedinUrl!,
            );
            if (said != null && context.mounted) {
              showLandingToast(context, said);
            }
          },
        ),
      ],
    ],
  );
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
        Text(
          notFound
              ? 'This article is not on a public page.'
              : 'Couldn’t load this article.',
          style: LandingType.body(16, height: 1.6, color: LandingColors.ink88),
        ),
        if (!notFound) ...<Widget>[
          const SizedBox(height: 16),
          GhostButton(label: 'Try again', onPressed: onRetry),
        ],
      ],
    ),
  );
}
