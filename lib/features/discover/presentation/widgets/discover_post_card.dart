import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/zave/zave_image.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/discover_controllers.dart';
import 'discover_comment_sheet.dart';
import 'discover_parts.dart';
import 'discover_post_menu.dart';

/// One member's post (LandingDiscover): who, why it is here, the text
/// clamped to four lines with "Read more", Comment + Open on LinkedIn, and
/// how many members commented.
class DiscoverPostCard extends ConsumerStatefulWidget {
  const DiscoverPostCard({
    required this.post,
    this.onOpenMember,
    this.showMenu = true,
    super.key,
  });

  final DiscoverPost post;
  final ValueChanged<String>? onOpenMember;
  final bool showMenu;

  @override
  ConsumerState<DiscoverPostCard> createState() => _DiscoverPostCardState();
}

class _DiscoverPostCardState extends ConsumerState<DiscoverPostCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final DiscoverPost post = widget.post;
    final DiscoverPersonCard a = post.author;
    final String first = a.firstName;
    final String? tag = post.tag.label;
    final String when = discoverTimeAgo(post.publishedAt);
    final DiscoverMyComment? mine = post.myComment;
    return Semantics(
      container: true,
      label: 'Post by ${a.name}',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: LandingColors.glassLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: LandingPressable(
                    onTap: widget.onOpenMember == null
                        ? null
                        : () => widget.onOpenMember!(a.key),
                    semanticLabel: 'Open ${a.name}',
                    builder: (BuildContext context, bool pressed) => Row(
                      children: <Widget>[
                        AvatarFace(size: 40, url: a.image, name: a.name),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    a.name,
                                    style: LandingType.body(
                                      15,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  if (tag != null) DiscoverTag(tag),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                <String>[?a.headline, when].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LandingType.body(
                                  13,
                                  color: LandingColors.ink62,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.showMenu)
                  LandingIconButton(
                    glyph: LandingIcons.dots,
                    label: 'More for $first’s post',
                    onPressed: () => DiscoverPostMenu.show(context, post),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              post.text,
              maxLines: _expanded ? null : 4,
              overflow: _expanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: LandingType.body(
                15,
                height: 1.55,
                color: LandingColors.ink88,
              ),
            ),
            if (post.text.length > 220)
              Semantics(
                button: true,
                label: _expanded
                    ? 'Show less of $first’s post'
                    : 'Read all of $first’s post',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text(
                        _expanded ? 'See less' : 'Read more',
                        style: LandingType.body(
                          14,
                          weight: FontWeight.w600,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                ),
              ),
            // Our own Storage image only (the server sends no other host).
            if (post.imageUrl != null) ...<Widget>[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: ZaveImage(
                    source: post.imageUrl,
                    tone: ZaveImageTone.quiet,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (mine != null)
              _Commented(mine: mine, url: post.linkedinUrl)
            else
              Row(
                children: <Widget>[
                  Expanded(
                    child: PrimaryButton(
                      label: 'Comment',
                      icon: LandingIcons.commentPlus,
                      semanticLabel:
                          'Comment on $first’s post. Plexa drafts it for you',
                      onPressed: () => DiscoverCommentSheet.show(context, post),
                    ),
                  ),
                  const SizedBox(width: 8),
                  LandingIconButton(
                    glyph: LandingIcons.linkedin,
                    label: 'Open $first’s post on LinkedIn',
                    onPressed: () =>
                        openLinkAndReport(context, ref, post.linkedinUrl),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            Text(switch (post.memberComments) {
              0 => 'No member comments yet — be the first',
              1 => '1 member commented',
              final int n => '$n members commented',
            }, style: LandingType.mono(12, color: LandingColors.ink55)),
          ],
        ),
      ),
    );
  }
}

class _Commented extends ConsumerWidget {
  const _Commented({required this.mine, required this.url});

  final DiscoverMyComment mine;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: <Widget>[
      const LandingIcon(
        LandingIcons.check,
        size: 18,
        color: LandingColors.live,
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          mine.counted && mine.points > 0
              ? 'You commented · +${mine.points} XP'
              : 'You commented',
          style: LandingType.body(14, weight: FontWeight.w600),
        ),
      ),
      LandingIconButton(
        glyph: LandingIcons.linkedin,
        label: 'Open on LinkedIn',
        onPressed: () => openLinkAndReport(context, ref, url),
      ),
    ],
  );
}
