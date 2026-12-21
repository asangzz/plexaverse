import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/topics_controller.dart';
import '../../domain/topics_repository.dart';
import '../widgets/create_topic_sheet.dart';
import '../widgets/suggested_topic_card.dart';
import '../widgets/topic_card.dart';
import '../widgets/topics_states.dart';

/// **Topics** — the web's `/topics`.
///
/// ## What a topic is for
///
/// Topics are the prompt seeds a **schedule** resolves when it fires. They are
/// not posts and not a plan: nothing here goes to LinkedIn. That is why the
/// screen is reached contextually (from a roadmap task or from scheduling)
/// rather than from the nav — on the web it has no sidebar entry either.
///
/// ## Two things the web does that are easy to miss
///
///  * **Every press counts against the plan's daily topic-suggestion limit**,
///    whether or not the user keeps any of the three results. It used to cost
///    50 wallet XP and say so in the label; wallet XP is retired, and the
///    server's refusal (no plan, or the day's limit used) is what tells the
///    user, so the label no longer carries a price.
///  * **Reaching three topics completes a roadmap step** (Level 5, Step 1).
///    The goal card above the list is the visible half of that; the POST is
///    fired by `TopicsController`, not from here, because it is a consequence
///    of the data rather than of anything being on screen.
///
/// ## The one white button
///
/// "Add Topic" is the screen's single primary action. "Suggest Topics", every
/// suggestion's "Add to My Topics", and the empty state's "Create Topic" are
/// all ghosts — the web fills all of them with indigo, which on a phone would
/// be up to five solid buttons competing at once.
class TopicsPage extends ConsumerStatefulWidget {
  const TopicsPage({super.key});

  @override
  ConsumerState<TopicsPage> createState() => _TopicsPageState();
}

class _TopicsPageState extends ConsumerState<TopicsPage> {
  /// The inline banner the web keeps at the top of the page, and the timer
  /// that clears it after three seconds (its `setTimeout(..., 3000)`).
  String? _banner;
  bool _bannerIsError = false;
  Timer? _bannerTimer;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _say(String message, {bool isError = false}) {
    if (!mounted) return;
    _bannerTimer?.cancel();
    setState(() {
      _banner = message;
      _bannerIsError = isError;
    });
    _bannerTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _banner = null);
    });
  }

  Future<void> _create() async {
    final NewTopicDraft? draft = await showCreateTopicSheet(context);
    if (draft == null) return;
    try {
      await ref
          .read(topicsControllerProvider.notifier)
          .create(
            name: draft.name,
            keywords: draft.keywords,
            description: draft.description,
          );
      _say('Topic created.');
    } on Object {
      _say('Failed to create topic.', isError: true);
    }
  }

  /// The counted press. The guard and the in-flight flag are on
  /// [TopicSuggestions], not here — see its doc: a flag on this widget stopped
  /// guarding the moment the widget went away, and the thing it guards is
  /// a press against the plan's limit.
  Future<void> _suggest() async {
    final ({bool ran, Object? error}) result = await ref
        .read(topicSuggestionsProvider.notifier)
        .suggest();
    final Object? problem = result.error;
    if (!result.ran || problem == null) return;
    // The server's own sentence is more specific than anything we could
    // compose — a thin profile, a missing plan, a used-up daily limit and a
    // model failure each come back with their own message and remedy.
    _say(
      problem is TopicsUnavailable
          ? (problem.message ?? 'Failed to suggest topics')
          : 'An unexpected error occurred.',
      isError: true,
    );
  }

  Future<void> _addSuggested(SuggestedTopic topic) async {
    final ({bool ran, Object? error}) result = await ref
        .read(topicSuggestionsProvider.notifier)
        .add(topic);
    if (!result.ran) return;
    _say(
      result.error == null
          ? 'Topic "${topic.name}" added.'
          : 'Failed to add topic.',
      isError: result.error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Topic>> topics = ref.watch(topicsControllerProvider);
    final TopicSuggestionsState suggestions = ref.watch(
      topicSuggestionsProvider,
    );

    return LandingScaffold(
      // This screen has no nav entry on either platform — it is opened from a
      // roadmap task or from scheduling — so it needs the way back that a
      // tab would otherwise provide. Guarded, so it is absent if the
      // orchestrator ever parents this route inside the shell instead.
      header: context.canPop()
          ? LandingBackHeader(onBack: () => context.pop())
          : null,
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.black,
        onRefresh: () async {
          ref.invalidate(topicsControllerProvider);
          await ref.read(topicsControllerProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: _body(topics, suggestions),
        ),
      ),
    );
  }

  /// The Level 5 target, owned by the controller so the card and the roadmap
  /// tick can never disagree about what "enough topics" means.
  static const int _goal = TopicsController.foundationTarget;

  List<Widget> _body(
    AsyncValue<List<Topic>> topics,
    TopicSuggestionsState suggestions,
  ) {
    final int count = topics.value?.length ?? 0;

    return <Widget>[
      const LandingPageTitle('Topics'),
      const SizedBox(height: 10),
      Text(
        'Topics for AI-generated content',
        style: LandingType.body(15, color: LandingColors.ink62),
      ),
      const SizedBox(height: 24),
      // Stacked, not side by side. The web's own header is `flex flex-wrap`,
      // so this IS its narrow-width rendering — and two pills sharing a phone's
      // width would ellipsize the longer label to the point of saying nothing.
      PrimaryButton(
        label: 'Add Topic',
        icon: LandingIcons.plus,
        expand: true,
        onPressed: _create,
      ),
      const SizedBox(height: 10),
      GhostButton(
        label: 'Suggest Topics',
        icon: LandingIcons.sparkle,
        expand: true,
        busy: suggestions.suggesting,
        onPressed: suggestions.suggesting ? null : _suggest,
      ),

      if (_banner != null) ...<Widget>[
        const SizedBox(height: 16),
        TopicsBanner(message: _banner!, isError: _bannerIsError),
      ],

      // The goal card only exists while the goal is unmet, and it disappears
      // at the same count that fires the roadmap step. Gated on `hasValue` so
      // it does not flash "0/3" over a list that is still loading.
      if (topics.hasValue && count < _goal) ...<Widget>[
        const SizedBox(height: 24),
        TopicsGoalCard(count: count, target: _goal),
      ],

      if (suggestions.items.isNotEmpty) ...<Widget>[
        const SizedBox(height: 32),
        Row(
          children: <Widget>[
            const Expanded(child: LandingLabel('AI SUGGESTIONS', size: 12)),
            // A dismiss control the web does not have, and the one addition
            // on this screen. On the web the panel is a three-column grid you
            // can scroll past in a flick; stacked on a phone it is three
            // full-width cards between the user and their actual topics, and
            // the web's only way out of it — leaving the page — costs a
            // refetch here.
            LandingIconButton(
              glyph: LandingIcons.close,
              label: 'Dismiss suggestions',
              onPressed: () =>
                  ref.read(topicSuggestionsProvider.notifier).clear(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final SuggestedTopic suggestion in suggestions.items) ...<Widget>[
          SuggestedTopicCard(
            topic: suggestion,
            busy: suggestions.isAdding(suggestion.name),
            onAdd: () => _addSuggested(suggestion),
          ),
          const SizedBox(height: 12),
        ],
      ],

      const SizedBox(height: 32),
      ...topics.when(
        loading: () => <Widget>[const TopicsSkeleton()],
        error: (Object error, StackTrace _) => <Widget>[
          TopicsError(
            detail: error is TopicsUnavailable ? error.message : null,
            onRetry: () => ref.invalidate(topicsControllerProvider),
          ),
        ],
        data: (List<Topic> list) => list.isEmpty
            ? <Widget>[TopicsEmpty(onCreate: _create)]
            : <Widget>[
                const LandingLabel('YOUR TOPICS', size: 12),
                const SizedBox(height: 16),
                for (final Topic topic in list) ...<Widget>[
                  TopicCard(topic: topic),
                  const SizedBox(height: 12),
                ],
              ],
      ),
    ];
  }
}
