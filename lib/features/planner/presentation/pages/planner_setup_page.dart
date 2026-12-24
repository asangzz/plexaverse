import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/platform/image_picking.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../posts/application/post_library_controllers.dart'
    show postDetailProvider;
import '../../../posts/domain/library_post.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../pricing/application/pricing_controller.dart'
    show planAllowancesProvider;
import '../../../pricing/domain/allowance.dart';
import '../../application/planner_controller.dart';
import '../../application/planner_setup.dart';
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/post_formats.dart';
import '../month/month_model.dart'
    show ideaSourceChip, isStoryDay, slotImageKindOf, timeLabel;
import '../../domain/poster_styles.dart' show resolvePosterStyle;
import '../widgets/playbook_panels.dart' show PosterStyleChoice, TickBox;

/// `/planner/setup?week=&day=&step=` — "Set up your week", one step at a
/// time (the web's `DaySetup`, board LandingPlannerSetup): each post day's
/// "Write Monday’s post", then "Add Monday’s image", then that day's done
/// card.
///
/// The levels' "Write Monday’s post" / "Add Monday’s image" open it on their
/// own week, day and step; the Planner's "Set up your week" opens it on the
/// first step not done. Every action is the Planner's own
/// ([plannerControllerProvider]) — its in-flight marks and notes live there,
/// so leaving mid-call loses nothing.
class PlannerSetupPage extends ConsumerStatefulWidget {
  const PlannerSetupPage({
    this.week,
    this.day,
    this.step,
    this.fromLevels = false,
    super.key,
  });

  /// The planner week; null = the week the Planner is on.
  final int? week;
  final int? day;
  final SetupStepKind? step;

  /// Opened from a level: the way back says "Back to Levels".
  final bool fromLevels;

  @override
  ConsumerState<PlannerSetupPage> createState() => _PlannerSetupPageState();
}

/// The image step's choices (the web's `ImageChoice`).
enum SetupImageChoice { card, poster, photo, none }

class _PlannerSetupPageState extends ConsumerState<PlannerSetupPage> {
  /// The post day on screen; null until the week has loaded (then the
  /// asked-for day, else the first with a step open).
  int? _day;

  /// The step of that day on screen — chosen once when the day opens and
  /// moved on by the user's own actions, never by a refetch (the web's
  /// `view`). Null = not chosen yet.
  SetupView? _view;

  /// The step the link asked for, read once (the web's `firstAsk`).
  late SetupStepKind? _ask = widget.step;

  /// The image step's pick and the photo tick — never sent unasked.
  SetupImageChoice? _choice;
  bool _consent = false;

  /// "Try another design": the card last drawn here.
  int _designNo = 0;

  /// A card was drawn by "Try another design": it is the day's image already.
  bool _redrawn = false;

  /// A company page's poster style picked on the image step (null: the
  /// day's, else the company's default — and none is sent).
  String? _pickedStyle;

  @override
  void initState() {
    super.initState();
    final int? week = widget.week;
    if (week != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ({int? week, int? season}) now = ref.read(plannerWeekProvider);
        if (now.week != week) {
          ref.read(plannerWeekProvider.notifier).showWeek(week);
        }
      });
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.fromLevels ? ZaveRoutes.contest : ZaveRoutes.planner);
    }
  }

  void _reset() {
    _choice = null;
    _consent = false;
    _designNo = 0;
    _redrawn = false;
    _pickedStyle = null;
  }

  /// Another post day, on the step its state says.
  void _openDay(int day, {SetupView? view}) => setState(() {
    _day = day;
    _view = view;
    _reset();
  });

  void _show(SetupView view) => setState(() {
    _view = view;
    _reset();
  });

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PlannerState> read = ref.watch(plannerControllerProvider);
    final PlannerState? data = read.value;
    final WeekPlan? plan = data?.plan;
    // The asked-for week until it is the one loaded: the shared week moves
    // to it after the first frame, and its read keeps the old week's data
    // while it reloads.
    final bool wrongWeek =
        widget.week != null &&
        (ref.watch(plannerWeekProvider).week != widget.week ||
            (read.isReloading && plan?.weekNumber != widget.week));

    Widget body;
    if (read.isLoading && data == null || wrongWeek) {
      body = _Centered(text: 'Loading the week…');
    } else if (read.hasError && data == null) {
      body = _Centered(
        text: 'Couldn’t load the week.',
        action: GhostButton(
          label: 'Try again',
          onPressed: () => ref.invalidate(plannerControllerProvider),
        ),
      );
    } else if (plan == null) {
      final int week = widget.week ?? data?.currentWeekNumber ?? 1;
      body = _Centered(
        text: 'Week $week isn’t planned yet. Plan it in the Planner first.',
        action: PrimaryButton(
          label: 'Open the Planner',
          onPressed: () => context.go('${ZaveRoutes.planner}?week=$week'),
        ),
      );
    } else {
      body = _steps(plan, data!);
    }

    return LandingScaffold(
      bottomSafe: true,
      header: LandingBackHeader(
        onBack: _back,
        close: true,
        backLabel: widget.fromLevels
            ? 'Close and go back to Levels'
            : 'Close and go back to the Planner',
      ),
      body: body,
    );
  }

  Widget _steps(WeekPlan plan, PlannerState state) {
    final List<SetupStep> steps = setupSteps(plan.posts);
    if (steps.isEmpty) {
      return _Centered(
        text: 'This week has no posts to set up.',
        action: GhostButton(label: 'Back to the Planner', onPressed: _back),
      );
    }
    final List<bool> done = <bool>[
      for (final SetupStep s in steps)
        isSetupStepDone(s, plan.posts.elementAtOrNull(s.dayIndex)),
    ];
    final int day =
        _day ??
        initialSetupDay(steps, done, day: widget.day) ??
        steps.first.dayIndex;
    final List<SetupStep> daySteps = <SetupStep>[
      for (final SetupStep s in steps)
        if (s.dayIndex == day) s,
    ];
    final List<bool> dayDone = <bool>[
      for (int i = 0; i < steps.length; i++)
        if (steps[i].dayIndex == day) done[i],
    ];
    final PlanSlot slot = plan.posts[day];
    final SetupView view =
        _view ??
        setupViewFor(
          daySteps,
          dayDone,
          ask: _ask,
          textOnly: slot.textOnly && !_hasImage(slot),
        );
    // Chosen once: a refetch never moves the step on.
    _view = view;
    _ask = null;
    _day = day;

    final String weekday = setupWeekday(slot, day);
    final String time = timeLabel(
      ref.watch(preferencesControllerProvider).value?.preferredTime,
    );
    final String eyebrow =
        '$weekday · ${slot.isSlay && !slot.isForReaders ? 'SLAY post' : 'Post'} · $time';
    final bool hasImageStep = daySteps.any(
      (SetupStep s) => s.kind == SetupStepKind.image,
    );

    final Widget content = switch (view) {
      SetupView.post => _postStep(plan, day, weekday, eyebrow, hasImageStep),
      SetupView.image => _imageStep(plan, state, day, weekday, eyebrow, slot),
      SetupView.done => _DoneCard(
        slot: slot,
        dayIndex: day,
        weekday: weekday,
        time: time,
        hasImageStep: hasImageStep,
        fromLevels: widget.fromLevels,
        next: _nextOpenDay(steps, done, day),
        onNext: (SetupStep next) => _openDay(next.dayIndex),
        onChangeImage: hasImageStep ? () => _show(SetupView.image) : null,
        onBack: _back,
      ),
    };
    final int stepNumber = view == SetupView.post ? 1 : 2;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        // One short line for screen readers when the step or day changes.
        Semantics(
          liveRegion: true,
          child: SizedBox(
            width: 0,
            height: 0,
            child: Text(
              view == SetupView.done
                  ? '$weekday is set up'
                  : 'Step $stepNumber of ${daySteps.length}: '
                        '${view == SetupView.post ? 'Write $weekday’s post' : 'Add $weekday’s image'}',
              style: const TextStyle(fontSize: 0.1),
            ),
          ),
        ),
        if (view != SetupView.done) ...<Widget>[
          _Progress(step: stepNumber, count: daySteps.length),
          const SizedBox(height: 16),
        ],
        content,
        const SizedBox(height: 24),
        _StepList(
          weekNumber: plan.weekNumber,
          steps: steps,
          done: done,
          day: day,
          view: view,
          onTap: (SetupStep s) {
            final int i = steps.indexOf(s);
            final bool postDone = steps.indexed.any(
              ((int, SetupStep) e) =>
                  e.$2.dayIndex == s.dayIndex &&
                  e.$2.kind == SetupStepKind.post &&
                  done[e.$1],
            );
            _openDay(
              s.dayIndex,
              view: s.kind == SetupStepKind.post
                  ? (done[i] ? null : SetupView.post)
                  : (postDone ? SetupView.image : SetupView.post),
            );
          },
        ),
      ],
    );
  }

  /// The next post day after [day] with a step still open.
  SetupStep? _nextOpenDay(List<SetupStep> steps, List<bool> done, int day) {
    for (int i = 0; i < steps.length; i++) {
      if (steps[i].dayIndex > day && !done[i]) return steps[i];
    }
    return null;
  }

  static bool _hasImage(PlanSlot slot) =>
      (slot.fullImageUrl ?? '').isNotEmpty ||
      (slot.previewImageUrl ?? '').isNotEmpty;

  // ─── Step 1: write the post ───────────────────────────────────────────────

  Widget _postStep(
    WeekPlan plan,
    int day,
    String weekday,
    String eyebrow,
    bool hasImageStep,
  ) {
    final PlanSlot slot = plan.posts[day];
    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[day] ?? const <SlotWork>{};
    final bool writing =
        working.contains(SlotWork.writing) ||
        slot.status == SlotStatus.generating;
    final AllowanceTable? table = ref.watch(planAllowancesProvider).value;
    final Allowance? posts = _row(table, 'ai_generate_post');
    final Allowance? images = _row(table, 'ai_generate_image');
    final int? left = posts != null && posts.enabled
        ? math.max(0, posts.remaining ?? posts.limit)
        : null;
    final bool noneLeft = left == 0 && posts!.period != AllowancePeriod.month;
    final String? question = ref.watch(
      plannerSetupQuestionsProvider.select((Map<int, String> m) => m[day]),
    );
    // A SLAY day with no story yet (the web's `needsStory`).
    final bool noStory =
        question == null &&
        slot.isSlay &&
        !slot.hasPost &&
        slot.ideaSource == null;
    final String? chip = ideaSourceChip[slot.ideaSource];
    final String? shape = (slot.structureName ?? '').isEmpty
        ? null
        : slot.structureName;
    final TextStyle label = LandingType.mono(13, color: LandingColors.ink62);
    final TextStyle head = LandingType.body(
      18,
      weight: FontWeight.w700,
      height: 1.35,
    );
    final TextStyle sub = LandingType.body(
      13,
      height: 1.45,
      color: LandingColors.ink55,
    );

    final Widget source;
    if (question != null) {
      source = Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Plexa needs a story first', style: label),
            const SizedBox(height: 6),
            Text(question, style: head),
            const SizedBox(height: 6),
            Text(
              'Answer it in Write and Plexa writes $weekday’s post from what '
              'you say. Nothing is made up.',
              style: sub,
            ),
          ],
        ),
      );
    } else if (noStory) {
      source = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            isStoryDay(slot, day) ? 'No story this week' : 'From your field',
            style: label,
          ),
          const SizedBox(height: 6),
          Text(
            'Plexa writes $weekday’s post from your field and experience',
            style: head,
          ),
          const SizedBox(height: 6),
          Text(
            'Something useful to your readers, in a proven '
            'structure${shape == null ? '' : ' ($shape)'}. Nothing is made '
            'up. Have something from this week? Tell Plexa in Write for a '
            'stronger post.',
            style: sub,
          ),
        ],
      );
    } else {
      source = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            slot.hasPost ? 'Written from' : 'Will be written from',
            style: label,
          ),
          const SizedBox(height: 6),
          Text(
            slot.title.isNotEmpty
                ? slot.title
                : slot.ideaLabel ?? '$weekday’s plan',
            style: head,
          ),
          const SizedBox(height: 6),
          Text(
            slot.isSlay
                ? '${chip ?? 'Your own material'}'
                      '${shape == null ? '' : ' · shape: $shape'}'
                      ' · ${slot.isForReaders ? 'their problem, what helps, one step to take, a question' : 'written in SLAY: your story, its lesson, one step to take, a question for your readers'}'
                : slot.isNewShape
                ? 'This week’s plan · written in your voice from your own '
                      'experience'
                : slot.angle.isNotEmpty
                ? slot.angle
                : 'This week’s plan',
            style: sub,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Heading(
          eyebrow: eyebrow,
          title: 'Write $weekday’s post',
          lead: 'It goes out on its day once you approve it.',
        ),
        const SizedBox(height: 14),
        LandingPanel(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: source,
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _Tile(label: 'Posts', row: posts),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Tile(label: 'Images', row: images),
            ),
          ],
        ),
        if (left == 1 && posts!.period != AllowancePeriod.month) ...<Widget>[
          const SizedBox(height: 10),
          _Dashed(
            posts.period == AllowancePeriod.week
                ? 'This uses your last post this week. A rewrite after it '
                      'waits until Sunday, 12:00 am IST.'
                : 'This uses your last post today. A rewrite after it waits '
                      'until 12:00 am IST.',
          ),
        ],
        if (noneLeft) ...<Widget>[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: _Dashed(
              'You’ve written ${posts.limit} of ${posts.limit} posts '
              '${_periodPhrase(posts.period)}. Writing comes back '
              '${_comesBack(posts.period)}.',
            ),
          ),
        ],
        const SizedBox(height: 16),
        _NoteLine(slotIndex: day, work: SlotWork.writing),
        if (slot.hasPost) ...<Widget>[
          Text(
            '$weekday’s post is written.',
            style: LandingType.body(15, color: LandingColors.ink88),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: hasImageStep ? 'Next: Add $weekday’s image' : 'Next',
            expand: true,
            onPressed: () =>
                _show(hasImageStep ? SetupView.image : SetupView.done),
          ),
        ] else if (question != null) ...<Widget>[
          PrimaryButton(
            label: 'Answer in Write',
            expand: true,
            onPressed: () => _writeInChat(plan, day),
          ),
        ] else ...<Widget>[
          PrimaryButton(
            label: 'Write it with Plexa',
            expand: true,
            onPressed: writing ? null : () => _writeInChat(plan, day),
          ),
          const SizedBox(height: 8),
          GhostButton(
            label: writing ? 'Writing $weekday’s post…' : 'Write it for me',
            expand: true,
            busy: writing,
            onPressed: writing || noneLeft
                ? null
                : () => _writeForMe(day, hasImageStep),
          ),
        ],
      ],
    );
  }

  /// The chat Write on this planner day; back here, the step the day's
  /// state now says.
  Future<void> _writeInChat(WeekPlan plan, int day) async {
    await context.push<void>(
      ZaveRoutes.createForDay(plan.weekNumber, day, season: plan.season),
    );
    if (!mounted) return;
    ref.invalidate(plannerControllerProvider);
    try {
      await ref.read(plannerControllerProvider.future);
    } on Object {
      // The page shows the failed read itself.
    }
    if (!mounted) return;
    ref.read(plannerSetupQuestionsProvider.notifier).clear(day);
    setState(() {
      _view = null;
      _reset();
    });
  }

  Future<void> _writeForMe(int day, bool hasImageStep) async {
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    final PlannerSetupQuestions questions = ref.read(
      plannerSetupQuestionsProvider.notifier,
    );
    notes.clear(day, SlotWork.writing);
    questions.clear(day);
    try {
      final GeneratedSlot? r = await ref
          .read(plannerControllerProvider.notifier)
          .generate(day);
      ref.invalidate(planAllowancesProvider);
      if (r == null) {
        notes.say(
          day,
          SlotWork.writing,
          'That didn’t go through. Try again.',
          isError: true,
        );
        return;
      }
      if (mounted) _show(hasImageStep ? SetupView.image : SetupView.done);
    } on PlannerGenerateFailure catch (e) {
      final PlanRefusal? refusal = e.refusal;
      if (refusal != null) {
        if (mounted) await PlanLimitSheet.show(context, refusal);
        return;
      }
      if (e.isNoIdea && (e.message ?? '').isNotEmpty) {
        questions.ask(day, e.message!);
        return;
      }
      notes.say(day, SlotWork.writing, switch (e.kind) {
        PlannerGenerateFailureKind.needsPlan =>
          e.message ?? 'Writing posts needs a Plexaverse plan.',
        PlannerGenerateFailureKind.limitReached =>
          e.message ?? 'You’ve used this limit for now.',
        PlannerGenerateFailureKind.noLinkedinAccount =>
          'Connect a LinkedIn account first, in Settings.',
        PlannerGenerateFailureKind.notAPostDay =>
          e.message ?? 'This day is not a post. There is nothing to write.',
        PlannerGenerateFailureKind.failed =>
          e.message ?? 'Couldn’t write the post. Try again.',
      }, isError: true);
    }
  }

  // ─── Step 2: add the image ────────────────────────────────────────────────

  /// The choice the step opens on — the web's `defaultChoice`: text only
  /// while the post really has no image, the photo on a photo day, a company
  /// page's poster on a poster day while the admin switch is on and an image
  /// is left, else the designed card.
  SetupImageChoice _defaultChoice(
    PlanSlot slot,
    PlannerImageDefaults d,
    int? left,
  ) {
    final bool hasImage =
        (slot.fullImageUrl ?? slot.previewImageUrl ?? '').isNotEmpty;
    if (slot.textOnly && !hasImage) return SetupImageChoice.none;
    final ImageKind? kind = slot.isNewShape ? slotImageKindOf(slot) : null;
    if (kind == ImageKind.photo) return SetupImageChoice.photo;
    final bool posterDay =
        kind == ImageKind.aiPoster ||
        (!slot.isNewShape && slot.isPublishable && slot.format == 'text_image');
    if (d.companyPage && d.aiPosterByDefault && posterDay && left != 0) {
      return SetupImageChoice.poster;
    }
    return SetupImageChoice.card;
  }

  Widget _imageStep(
    WeekPlan plan,
    PlannerState state,
    int day,
    String weekday,
    String eyebrow,
    PlanSlot slot,
  ) {
    final PlannerImageDefaults defaults = state.imageDefaults;
    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[day] ?? const <SlotWork>{};
    final bool busy =
        working.contains(SlotWork.image) || working.contains(SlotWork.photo);
    final String? preview = ref.watch(
      plannerPhotoPreviewsProvider.select((Map<int, String> m) => m[day]),
    );
    final bool hasPhoto = slot.hasReferencePhoto || preview != null;
    final String? current = (slot.fullImageUrl ?? '').isNotEmpty
        ? slot.fullImageUrl
        : slot.previewImageUrl;
    final Allowance? images = _row(
      ref.watch(planAllowancesProvider).value,
      'ai_generate_image',
    );
    final int? left = images != null && images.enabled
        ? math.max(0, images.remaining ?? images.limit)
        : null;
    final String period = _periodPhrase(images?.period);
    final SetupImageChoice choice =
        _choice ?? _defaultChoice(slot, defaults, left);
    final ImageKind? kind = slot.imageKind;
    final String cardTitle = switch (kind) {
      ImageKind.quoteCard => 'Card with a quote from the post',
      ImageKind.textCard => 'Card with a line from the post',
      _ => 'Designed card from the post',
    };

    void pick(SetupImageChoice c) {
      if (c == SetupImageChoice.poster && left == 0) return;
      setState(() => _choice = c);
      ref.read(plannerNotesProvider.notifier).clear(day, SlotWork.image);
      if (c == SetupImageChoice.photo && !hasPhoto) {
        _pickPhoto(day, ImageSourceKind.gallery);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Heading(eyebrow: eyebrow, title: 'Add $weekday’s image'),
        const SizedBox(height: 14),
        LandingPanel(
          tone: PanelTone.glass,
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LandingColors.live,
                  shape: BoxShape.circle,
                ),
                child: const LandingIcon(
                  LandingIcons.check,
                  size: 14,
                  color: LandingColors.black,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  slot.hasPost
                      ? 'Post written${slot.title.isEmpty ? '' : ' from the plan “${slot.title}”'}'
                      : 'Write $weekday’s post first. The image is made from it.',
                  style: LandingType.body(14, color: LandingColors.ink88),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          label: '$weekday’s image',
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Choice(
                title: cardTitle,
                sub: 'Free · not counted',
                on: choice == SetupImageChoice.card,
                onTap: busy ? null : () => pick(SetupImageChoice.card),
                extra:
                    kind != ImageKind.quoteCard &&
                        kind != ImageKind.textCard &&
                        slot.hasPost
                    ? QuietButton(
                        label: busy && working.contains(SlotWork.image)
                            ? 'Designing another card…'
                            : 'Try another design',
                        onPressed: busy
                            ? null
                            : () => _anotherDesign(
                                day,
                                hasImage: (current ?? '').isNotEmpty,
                              ),
                      )
                    : null,
              ),
              if (defaults.companyPage)
                _Choice(
                  title: 'AI poster made from the post',
                  sub: left == null
                      ? 'Counted as one image'
                      : left > 0
                      ? 'Uses 1 of $left image${left == 1 ? '' : 's'} left $period'
                      : 'No images left $period',
                  on: choice == SetupImageChoice.poster,
                  enabled: left != 0,
                  onTap: busy ? null : () => pick(SetupImageChoice.poster),
                ),
              _Choice(
                title: 'My own photo',
                sub: 'Used as it is unless you tick the box below',
                on: choice == SetupImageChoice.photo,
                onTap: busy ? null : () => pick(SetupImageChoice.photo),
                extra: Row(
                  children: <Widget>[
                    if (preview != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 48,
                            height: 60,
                            child: Semantics(
                              image: true,
                              label: 'Your photo',
                              child: CachedNetworkImage(
                                imageUrl: preview,
                                fit: BoxFit.cover,
                                errorWidget:
                                    (BuildContext _, String _, Object _) =>
                                        const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    QuietButton(
                      label: working.contains(SlotWork.photo)
                          ? 'Adding the photo…'
                          : hasPhoto
                          ? 'Choose another'
                          : 'Choose a photo',
                      onPressed: busy
                          ? null
                          : () => _pickPhoto(day, ImageSourceKind.gallery),
                    ),
                  ],
                ),
              ),
              _Choice(
                title: 'No image',
                sub: 'Text only',
                on: choice == SetupImageChoice.none,
                onTap: busy ? null : () => pick(SetupImageChoice.none),
              ),
            ],
          ),
        ),
        // A company page's poster: its look, picked here.
        if (defaults.companyPage &&
            choice == SetupImageChoice.poster) ...<Widget>[
          const SizedBox(height: 10),
          PosterStyleChoice(
            label: '$weekday’s poster style',
            value: resolvePosterStyle(
              _pickedStyle,
              slot.posterStyle,
              defaults.defaultPosterStyle,
            ),
            enabled: !busy,
            onChanged: (String id) => setState(() => _pickedStyle = id),
          ),
        ],
        if (choice == SetupImageChoice.photo) ...<Widget>[
          const SizedBox(height: 6),
          TickBox(
            checked: _consent,
            label: left == null
                ? photoConsentText
                : '$photoConsentText Uses 1 of $left image${left == 1 ? '' : 's'} left $period.',
            onChanged: busy ? null : (bool v) => setState(() => _consent = v),
          ),
          const SizedBox(height: 4),
          Text(
            'Left unticked, your photo is used as it is and goes nowhere else.',
            style: LandingType.body(
              13,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
        ],
        if (current != null && current.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            choice == SetupImageChoice.none
                ? 'This post already has an image. Text only removes it.'
                : 'This post already has an image. A new one replaces it.',
            style: LandingType.body(
              13,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _NoteLine(slotIndex: day, work: SlotWork.photo),
        _NoteLine(slotIndex: day, work: SlotWork.image),
        PrimaryButton(
          label: busy && working.contains(SlotWork.image)
              ? 'Making the image…'
              : choice == SetupImageChoice.none
              ? 'Use text only'
              : 'Use this image',
          expand: true,
          busy: busy && working.contains(SlotWork.image),
          onPressed:
              busy ||
                  !slot.hasPost ||
                  (choice == SetupImageChoice.poster && left == 0)
              ? null
              : () => _use(day, choice, hasPhoto),
        ),
        const SizedBox(height: 8),
        // As on the web: the image can wait; the set-up closes.
        GhostButton(label: 'Not now', expand: true, onPressed: _back),
      ],
    );
  }

  Future<void> _pickPhoto(int day, ImageSourceKind source) async {
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    notes.clear(day, SlotWork.photo);
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(source);
    switch (picked) {
      case ImagePickCancelled():
        return;
      case ImagePickFailure(:final String? message):
        notes.say(
          day,
          SlotWork.photo,
          message ?? 'Could not open your photos.',
          isError: true,
        );
        return;
      case PickedImage():
        if (!mounted) return;
        await _action(
          () => ref
              .read(plannerControllerProvider.notifier)
              .uploadPhoto(day, picked),
        );
    }
  }

  Future<void> _anotherDesign(int day, {required bool hasImage}) async {
    // The post's current image is taken as its own card (design 0), so the
    // first tap is the next one; with no image yet, design 0 (the web's).
    final int next = _redrawn
        ? _designNo + 1
        : hasImage
        ? 1
        : 0;
    final bool ok = await _action(
      () => ref
          .read(plannerControllerProvider.notifier)
          .makeImage(day, SlotImageMode.card, variant: next),
    );
    if (ok && mounted) {
      setState(() {
        _designNo = next;
        _redrawn = true;
        _choice = SetupImageChoice.card;
      });
    }
  }

  Future<void> _use(int day, SetupImageChoice choice, bool hasPhoto) async {
    final PlannerController planner = ref.read(
      plannerControllerProvider.notifier,
    );
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    final bool ok;
    switch (choice) {
      case SetupImageChoice.none:
        ok = await _action(() => planner.setTextOnly(day, true));
      case SetupImageChoice.card when _redrawn:
        // The card drawn by "Try another design" is already the day's image.
        ok = true;
      case SetupImageChoice.card:
        ok = await _action(() => planner.makeImage(day, SlotImageMode.card));
      case SetupImageChoice.poster:
        ok = await _action(
          () => planner.makeImage(
            day,
            SlotImageMode.poster,
            posterStyle: _pickedStyle,
          ),
        );
      case SetupImageChoice.photo:
        if (!hasPhoto) {
          notes.say(
            day,
            SlotWork.image,
            'Choose a photo first.',
            isError: true,
          );
          return;
        }
        ok = await _action(
          () => planner.makeImage(
            day,
            _consent ? SlotImageMode.reference : SlotImageMode.asIs,
            consent: _consent,
          ),
        );
    }
    if (!mounted) return;
    ref.invalidate(planAllowancesProvider);
    if (ok) _show(SetupView.done);
  }

  /// Runs a planner action; its note is the controller's. True on success.
  Future<bool> _action(Future<Object?> Function() action) async {
    try {
      await action();
      return true;
    } on PlannerActionFailure catch (e) {
      final PlanRefusal? refusal = e.refusal;
      if (refusal != null && mounted) {
        await PlanLimitSheet.show(context, refusal);
      }
      return false;
    } on Object {
      return false;
    }
  }
}

Allowance? _row(AllowanceTable? table, String key) =>
    table?.rows.where((Allowance a) => a.key == key).firstOrNull;

String _periodPhrase(AllowancePeriod? p) => switch (p) {
  AllowancePeriod.week => 'this week',
  AllowancePeriod.month => 'this month',
  _ => 'today',
};

String _comesBack(AllowancePeriod p) => switch (p) {
  AllowancePeriod.week => 'on Sunday, 12:00 am IST',
  AllowancePeriod.month => 'next month',
  AllowancePeriod.day => 'at 12:00 am IST',
};

// ─── The day is set up ──────────────────────────────────────────────────────

class _DoneCard extends ConsumerWidget {
  const _DoneCard({
    required this.slot,
    required this.dayIndex,
    required this.weekday,
    required this.time,
    required this.hasImageStep,
    required this.fromLevels,
    required this.next,
    required this.onNext,
    required this.onChangeImage,
    required this.onBack,
  });

  final PlanSlot slot;
  final int dayIndex;
  final String weekday;

  /// "9:00" — the user's posting time.
  final String time;
  final bool hasImageStep;
  final bool fromLevels;

  /// The next post day with a step still open, if any.
  final SetupStep? next;
  final ValueChanged<SetupStep> onNext;
  final VoidCallback? onChangeImage;
  final VoidCallback onBack;

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final ApproveResult? r = await ref
        .read(plannerBusyProvider.notifier)
        .run(
          dayIndex,
          SlotWork.saving,
          () => ref.read(plannerControllerProvider.notifier).approve(dayIndex),
        );
    if (!context.mounted) return;
    showLandingToast(
      context,
      r == null
          ? 'That didn’t go through. Try again.'
          : r.held
          ? 'It still breaks a writing rule. Fix it on its card first.'
          : 'Approved. It goes out on $weekday at $time.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? postId = slot.postId;
    final LibraryPost? post = postId == null
        ? null
        : ref.watch(postDetailProvider(postId)).value;
    final String? image = (slot.fullImageUrl ?? '').isNotEmpty
        ? slot.fullImageUrl
        : slot.previewImageUrl;
    final bool approving =
        ref.watch(plannerBusyProvider)[dayIndex]?.contains(SlotWork.saving) ??
        false;
    final String lines = (post?.content ?? '')
        .split('\n')
        .where((String l) => l.trim().isNotEmpty)
        .take(4)
        .join('\n');
    final bool held = slot.review != null && !slot.review!.ok;
    final bool canApprove = slot.needsApproval && !held;
    final String steps = hasImageStep
        ? '“Write $weekday’s post” and “Add $weekday’s image” are'
        : '“Write $weekday’s post” is';
    final String? status = switch (slot.status) {
      SlotStatus.approved => 'Approved. It goes out on $weekday at $time.',
      SlotStatus.published => 'Posted on LinkedIn.',
      _ when held =>
        'It still breaks a writing rule. Fix it on its card first.',
      _ when canApprove =>
        'Approve the post and it goes out on $weekday at $time.',
      _ => null,
    };
    const Color ink = LandingColors.lavenderInk;
    final bool textOnly = slot.textOnly && (image ?? '').isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LandingPanel(
          tone: PanelTone.lavender,
          radius: 32,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: ink,
                  shape: BoxShape.circle,
                ),
                child: const LandingIcon(
                  LandingIcons.check,
                  size: 20,
                  color: LandingColors.white,
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  '$weekday is set up',
                  style: LandingType.display(
                    28,
                    em: -0.04,
                    height: 1.1,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$steps done on Levels.${status == null ? '' : ' $status'}',
                style: LandingType.body(
                  15,
                  height: 1.45,
                  color: ink.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (lines.isNotEmpty || (image != null && image.isNotEmpty))
          LandingPanel(
            tone: PanelTone.glass,
            radius: 24,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'As it reads on LinkedIn',
                  style: LandingType.mono(12, color: LandingColors.ink55),
                ),
                if (lines.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    lines,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: LandingType.body(
                      14,
                      height: 1.5,
                      color: LandingColors.ink88,
                    ),
                  ),
                ],
                if (image != null && image.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Semantics(
                        image: true,
                        label: '$weekday’s image',
                        child: CachedNetworkImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                          errorWidget: (BuildContext _, String _, Object _) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        if (canApprove) ...<Widget>[
          PrimaryButton(
            label: approving ? 'Approving…' : 'Approve for $time',
            icon: LandingIcons.check,
            expand: true,
            busy: approving,
            onPressed: approving ? null : () => _approve(context, ref),
          ),
          const SizedBox(height: 8),
        ],
        if (onChangeImage != null &&
            slot.status != SlotStatus.published) ...<Widget>[
          GhostButton(
            label: textOnly ? 'Add an image' : 'Change image',
            expand: true,
            onPressed: onChangeImage,
          ),
          const SizedBox(height: 8),
        ],
        if (next case final SetupStep n) ...<Widget>[
          GhostButton(
            label: 'Next: ${n.label}',
            expand: true,
            onPressed: () => onNext(n),
          ),
          const SizedBox(height: 8),
        ],
        QuietButton(
          label: fromLevels ? 'Back to Levels' : 'Back to the Planner',
          icon: _flag,
          onPressed: onBack,
        ),
      ],
    );
  }
}

// ─── Pieces ─────────────────────────────────────────────────────────────────

/// The boards' flag ("Back to Levels").
const LandingGlyph _flag = LandingGlyph(
  '<path d="M5 21V4h11l-2 3.5L16 11H5" />',
);

/// "Set up · step 1 of 2" and its segmented bar: done white, this step
/// lavender, the rest dark — the web's phone header.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Set-up step $step of $count',
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            'Set up · step $step of $count',
            style: LandingType.mono(14, color: LandingColors.ink62),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (int i = 1; i <= count; i++) ...<Widget>[
                if (i > 1) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: i == step
                          ? LandingColors.lavender
                          : i < step
                          ? LandingColors.white
                          : LandingColors.dockTile,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading({required this.eyebrow, required this.title, this.lead});

  final String eyebrow;
  final String title;
  final String? lead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(eyebrow, style: LandingType.mono(13, color: LandingColors.ink62)),
      const SizedBox(height: 6),
      Semantics(
        header: true,
        child: Text(
          title,
          style: LandingType.display(30, em: -0.04, height: 1.06),
        ),
      ),
      if (lead case final String l) ...<Widget>[
        const SizedBox(height: 8),
        Text(
          l,
          style: LandingType.body(15, height: 1.45, color: LandingColors.ink62),
        ),
      ],
    ],
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.row});

  final String label;
  final Allowance? row;

  @override
  Widget build(BuildContext context) {
    final Allowance? r = row;
    final String value = r == null
        ? '…'
        : !r.enabled
        ? 'Unlimited'
        : '${r.remaining ?? r.limit} of ${r.limit}';
    return LandingPanel(
      tone: PanelTone.glass,
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$label left ${_periodPhrase(r?.period)}',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
          const SizedBox(height: 4),
          Text(value, style: LandingType.body(17, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Dashed extends StatelessWidget {
  const _Dashed(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      border: Border.all(color: LandingColors.ghostLine),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      text,
      style: LandingType.body(13.5, height: 1.45, color: LandingColors.ink62),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.sub,
    required this.on,
    required this.onTap,
    this.extra,
    this.enabled = true,
  });

  final String title;
  final String sub;
  final bool on;
  final VoidCallback? onTap;
  final Widget? extra;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Color ink = on ? LandingColors.lavenderInk : LandingColors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          decoration: BoxDecoration(
            gradient: on
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      LandingColors.lavenderTabTop,
                      LandingColors.lavenderTabBottom,
                    ],
                  )
                : null,
            color: on ? null : LandingColors.glass,
            border: on ? null : Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.fromLTRB(18, 4, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingPressable(
                onTap: enabled ? onTap : null,
                enabled: enabled && onTap != null,
                selected: on,
                semanticLabel: '$title. $sub${on ? '. Selected' : ''}',
                builder: (BuildContext context, bool pressed) => Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                title,
                                style: LandingType.body(
                                  16,
                                  weight: on
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  height: 1.35,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sub,
                                style: LandingType.body(
                                  13,
                                  height: 1.4,
                                  color: on
                                      ? LandingColors.lavenderInk.withValues(
                                          alpha: 0.72,
                                        )
                                      : LandingColors.ink55,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (on)
                        const LandingIcon(
                          LandingIcons.check,
                          size: 20,
                          color: LandingColors.lavenderInk,
                        )
                      else
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: LandingColors.ghostLine,
                              width: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (on && extra != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: extra,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteLine extends ConsumerWidget {
  const _NoteLine({required this.slotIndex, required this.work});

  final int slotIndex;
  final SlotWork work;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlannerNote? note = ref.watch(
      plannerNotesProvider.select(
        (Map<String, PlannerNote> m) => m[PlannerNotes.keyOf(slotIndex, work)],
      ),
    );
    if (note == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        liveRegion: true,
        child: Text(
          note.text,
          style: LandingType.body(
            14,
            weight: FontWeight.w600,
            height: 1.45,
            color: note.isError ? LandingColors.error : LandingColors.live,
          ),
        ),
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({
    required this.weekNumber,
    required this.steps,
    required this.done,
    required this.day,
    required this.view,
    required this.onTap,
  });

  final int weekNumber;
  final List<SetupStep> steps;
  final List<bool> done;

  /// The day and step on screen.
  final int day;
  final SetupView view;
  final ValueChanged<SetupStep> onTap;

  bool _onScreen(SetupStep s) =>
      s.dayIndex == day &&
      ((s.kind == SetupStepKind.post && view == SetupView.post) ||
          (s.kind == SetupStepKind.image && view == SetupView.image));

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 20,
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Week $weekNumber’s set-up',
          style: LandingType.mono(12, color: LandingColors.ink55),
        ),
        const SizedBox(height: 6),
        for (int i = 0; i < steps.length; i++)
          LandingPressable(
            onTap: _onScreen(steps[i]) ? null : () => onTap(steps[i]),
            enabled: !_onScreen(steps[i]),
            selected: _onScreen(steps[i]),
            semanticLabel:
                '${steps[i].label}. ${done[i] ? 'Done' : 'To do'}'
                '${_onScreen(steps[i]) ? '. On screen' : ''}',
            builder: (BuildContext context, bool pressed) => Container(
              constraints: const BoxConstraints(minHeight: 44),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: LandingColors.hairline)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      steps[i].label,
                      style: LandingType.body(
                        14,
                        weight: _onScreen(steps[i])
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _onScreen(steps[i])
                            ? LandingColors.white
                            : LandingColors.ink88,
                      ),
                    ),
                  ),
                  if (done[i])
                    const LandingIcon(
                      LandingIcons.check,
                      size: 16,
                      color: LandingColors.live,
                    )
                  else
                    Text(
                      'To do',
                      style: LandingType.body(13, color: LandingColors.ink55),
                    ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _Centered extends StatelessWidget {
  const _Centered({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            text,
            textAlign: TextAlign.center,
            style: LandingType.body(
              15,
              height: 1.45,
              color: LandingColors.ink62,
            ),
          ),
          if (action != null) ...<Widget>[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}
