import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/advocacy_post.dart';
import 'company_formats.dart';

/// One post on the advocacy feed, as a glass card in the Landing kit.
///
/// The web card carries a purple avatar chip, a hover lift, a sweeping sheen
/// across the button and a shadow-2xl. A phone has no hover and the sheen is a
/// pointer-only affordance. What survives is the structure — who posted it,
/// what it says, how it performed, and the one action.
class AdvocacyCard extends StatelessWidget {
  const AdvocacyCard({
    required this.post,
    required this.resharing,
    required this.reshared,
    required this.onReshare,
    super.key,
  });

  final AdvocacyPost post;
  final bool resharing;
  final bool reshared;
  final VoidCallback onReshare;

  @override
  Widget build(BuildContext context) {
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 24,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _Avatar(post: post),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      post.companyName,
                      style: LandingType.body(16, weight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    const LandingLabel('Featured content', size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            post.content,
            style: LandingType.body(
              15,
              height: 1.55,
              color: LandingColors.ink88,
            ),
            maxLines: 6,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: LandingColors.hairline),
          const SizedBox(height: 16),
          // Wrap, not Row with a Spacer: two stats and the badge are wider
          // than a narrow phone leaves, so the badge drops to its own line.
          Wrap(
            spacing: 24,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _Stat(label: 'Reach', value: post.reach),
              _Stat(label: 'Inquiries', value: post.inquiries),
              // Live green: a featured post IS live on the page.
              const LandingChip(label: 'Hot Topic', dot: LandingColors.live),
            ],
          ),
          const SizedBox(height: 18),
          if (!post.canReshare)
            // A stub advocacy row has no LinkedIn URN yet, so there is nothing
            // to reshare. Saying so beats a button that always 400s.
            Text(
              'This post has not reached LinkedIn yet, so it cannot be '
              'amplified.',
              style: LandingType.body(
                13,
                height: 1.45,
                color: LandingColors.ink50,
              ),
            )
          else if (reshared)
            GhostButton(
              label: 'Successfully Shared',
              icon: LandingIcons.check,
              expand: true,
              onPressed: null,
            )
          else
            PrimaryButton(
              label: 'Reshare to my feed',
              busy: resharing,
              expand: true,
              onPressed: resharing ? null : onReshare,
            ),
        ],
      ),
    );
  }
}

/// The company's avatar, or its initials on a glass square.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.post});

  final AdvocacyPost post;

  @override
  Widget build(BuildContext context) {
    final String? image = post.account?.profileImage;
    const double size = 44;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: size,
        width: size,
        child: image == null || image.isEmpty
            ? _initials(size)
            : CachedNetworkImage(
                imageUrl: image,
                fit: BoxFit.cover,
                placeholder: (BuildContext _, String _) => _initials(size),
                errorWidget: (BuildContext _, String _, Object _) =>
                    _initials(size),
              ),
      ),
    );
  }

  Widget _initials(double size) => DecoratedBox(
    decoration: const BoxDecoration(color: LandingColors.dockTile),
    child: Center(
      child: Text(
        // The web prints a literal 'CO' when there is no image. The company's
        // own initial is at least true of this company.
        post.companyName.trim().isEmpty
            ? 'CO'
            : post.companyName.trim()[0].toUpperCase(),
        style: LandingType.body(16, weight: FontWeight.w700),
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(
        companyNumber.format(value),
        style: LandingType.display(18, weight: FontWeight.w700),
      ),
      const SizedBox(height: 2),
      LandingLabel(label, size: 12),
    ],
  );
}
