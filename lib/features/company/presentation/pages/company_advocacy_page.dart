import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/company_controllers.dart';
import '../../domain/advocacy_post.dart';
import '../../domain/company_repository.dart';
import '../widgets/advocacy_card.dart';
import '../widgets/company_states.dart';

/// **Advocacy** — the web's `/company-advocacy`, "Employee Amplification".
///
/// A feed of company posts flagged for advocacy; resharing one to your own
/// LinkedIn feed widens the company's reach. It used to earn 50 wallet XP;
/// wallet XP is retired (the plan pays for AI now), so a reshare pays nothing
/// and the copy no longer promises it. The feed holds only the posts THIS
/// user featured (web 857b2b3): it was meant as a team surface, but with no
/// team in the schema a global feed was every company's posts.
///
/// Nav visibility is `admin`, so this is hidden from every end user in v1 and
/// reachable only by deep link. The screen is built anyway: the gate is a nav
/// decision the product can reverse without a release, and a screen that does
/// not exist cannot be un-hidden.
///
/// One thing to hold onto: the connection this screen needs is the PERSONAL
/// one. Everything else under `features/company` runs on the company account;
/// a reshare publishes to the user's own feed and fails with a different
/// precondition, which is why its error says which account is missing.
class CompanyAdvocacyPage extends ConsumerWidget {
  const CompanyAdvocacyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AdvocacyState> feed = ref.watch(
      advocacyControllerProvider,
    );

    _announceAward(context, ref);

    return LandingScaffold(
      header: LandingBackHeader(
        trailing: LandingIconButton(
          glyph: LandingIcons.retry,
          label: 'Refresh',
          onPressed: () => ref.invalidate(advocacyControllerProvider),
        ),
      ),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.black,
        onRefresh: () async {
          ref.invalidate(advocacyControllerProvider);
          await ref.read(advocacyControllerProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: <Widget>[
            const LandingPageTitle('Advocacy'),
            const SizedBox(height: 12),
            Text(
              "Support your company's growth. Reshare featured posts to your "
              'personal LinkedIn network to boost their organic reach.',
              style: LandingType.body(
                16,
                height: 1.55,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 24),
            ...feed.when(
              loading: () => <Widget>[
                const CompanySkeletonList(count: 3, height: 280),
              ],
              error: (Object e, StackTrace _) => <Widget>[
                if (e is CompanyUnavailable)
                  CompanyUnavailableCard(
                    failure: e,
                    onRetry: () => ref.invalidate(advocacyControllerProvider),
                    onOpenSettings: () => context.push(ZaveRoutes.settings),
                  )
                else
                  CompanyErrorCard(
                    title: "The advocacy feed didn't load.",
                    onRetry: () => ref.invalidate(advocacyControllerProvider),
                  ),
              ],
              data: (AdvocacyState state) => _feed(ref, state),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _feed(WidgetRef ref, AdvocacyState state) {
    final AdvocacyController notifier = ref.read(
      advocacyControllerProvider.notifier,
    );

    return <Widget>[
      if (state.error != null) ...<Widget>[
        LandingPanel(
          tone: PanelTone.glass,
          radius: 20,
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: LandingColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    state.error!,
                    style: LandingType.body(
                      14,
                      height: 1.45,
                      color: LandingColors.error,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              LandingIconButton(
                glyph: LandingIcons.close,
                label: 'Dismiss',
                tone: LandingIconButtonTone.ghost,
                onPressed: notifier.clearError,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (state.posts.isEmpty)
        const CompanyEmptyCard(
          title: 'Advocacy Queue Empty',
          body:
              'No company posts have been featured for advocacy yet. Check '
              'back later.',
        )
      else
        ..._cards(state, notifier),
    ];
  }

  List<Widget> _cards(AdvocacyState state, AdvocacyController notifier) {
    final List<Widget> cards = <Widget>[];
    for (int i = 0; i < state.posts.length; i++) {
      final AdvocacyPost post = state.posts[i];
      cards.add(
        AdvocacyCard(
          post: post,
          resharing: state.isResharing(post.id),
          reshared: state.isReshared(post.id),
          onReshare: () => notifier.reshare(post),
        ),
      );
      if (i != state.posts.length - 1) {
        cards.add(const SizedBox(height: 12));
      }
    }
    return cards;
  }

  /// The reshare toast.
  ///
  /// It keys off [AdvocacyState.lastXpAward] only because that is the field the
  /// controller sets on every successful reshare; the number itself is ignored,
  /// since wallet XP is retired and the server now awards nothing. The kit's
  /// toast announces it, and the state is cleared so it fires once.
  void _announceAward(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<AdvocacyState>>(advocacyControllerProvider, (
      AsyncValue<AdvocacyState>? previous,
      AsyncValue<AdvocacyState> next,
    ) {
      final int? award = next.value?.lastXpAward;
      if (award == null || award == previous?.value?.lastXpAward) return;
      showLandingToast(context, 'Amplified — shared to your feed.');
      ref.read(advocacyControllerProvider.notifier).clearAward();
    });
  }
}
