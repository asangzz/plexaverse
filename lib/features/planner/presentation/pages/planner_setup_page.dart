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
import '../../../pricing/application/pricing_controller.dart'
    show planAllowancesProvider;
import '../../../pricing/domain/allowance.dart';
import '../../application/planner_controller.dart';
import '../../application/planner_setup.dart';
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/post_formats.dart';
import '../widgets/playbook_panels.dart' show TickBox;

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
  /// The step on screen; null until the week has loaded (then the asked-for
  /// step, else the first not done).
  int? _at;

  /// The day whose done card is showing, after its image step.
  int? _doneDay;

  /// The image step's pick and the photo tick — never sent unasked.
  SetupImageChoice? _choice;
  bool _consent = false;

  /// "Try another design": the card last drawn here.
  int _designNo = 0;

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

  void _goTo(int index) => setState(() {
    _at = index;
    _doneDay = null;
    _choice = null;
    _consent = false;
    _designNo = 0;
  });

  /// The next step not done after [from], else the next step at all.
  int? _nextOpen(List<SetupStep> steps, List<bool> done, int from) {
    for (int i = from + 1; i < steps.length; i++) {
      if (!done[i]) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PlannerState> read = ref.watch(plannerControllerProvider);
    final PlannerState? data = read.value;
    final WeekPlan? plan = data?.plan;
    final bool wrongWeek =
        widget.week != null &&
        data != null &&
        (plan?.weekNumber ?? data.currentWeekNumber) != widget.week &&
        ref.watch(plannerWeekProvider).week != widget.week;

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
        backLabel: widget.fromLevels ? 'Back to Levels' : 'Back to the Planner',
      ),
      body: body,
    );
  }

  Widget _steps(WeekPlan plan, PlannerState state) {
    final List<SetupStep> steps = setupSteps(plan.posts);
    if (steps.isEmpty) {
      return const _Centered(text: 'This week has no post days to set up.');
    }
    final List<bool> done = <bool>[
      for (final SetupStep s in steps)
        isSetupStepDone(s, plan.posts.elementAtOrNull(s.dayIndex)),
    ];
    final int at =
        (_at ??
                initialSetupIndex(
                  steps,
                  done,
                  day: widget.day,
                  kind: widget.step,
                ))
            .clamp(0, steps.length - 1);
    final SetupStep step = steps[at];
    final PlanSlot slot = plan.posts[step.dayIndex];
    final int? next = _nextOpen(steps, done, at);

    final Widget content;
    if (_doneDay == step.dayIndex) {
      content = _DoneCard(
        plan: plan,
        slot: slot,
        dayIndex: step.dayIndex,
        weekday: step.weekday,
        fromLevels: widget.fromLevels,
        next: next == null ? null : steps[next],
        onNext: next == null ? null : () => _goTo(next),
        onBack: _back,
      );
    } else if (step.kind == SetupStepKind.post) {
      content = _postStep(plan, state, steps, done, at, step, slot);
    } else {
      content = _imageStep(plan, state, steps, at, step, slot, next);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        _Progress(at: at, count: steps.length),
        const SizedBox(height: 16),
        content,
        const SizedBox(height: 24),
        _StepList(
          weekNumber: plan.weekNumber,
          steps: steps,
          done: done,
          at: at,
          onTap: _goTo,
        ),
      ],
    );
  }

  // ─── Step 1: write the post ───────────────────────────────────────────────

  Widget _postStep(
    WeekPlan plan,
    PlannerState state,
    List<SetupStep> steps,
    List<bool> done,
    int at,
    SetupStep step,
    PlanSlot slot,
  ) {
    final int day = step.dayIndex;
    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[day] ?? const <SlotWork>{};
    final bool writing =
        working.contains(SlotWork.writing) ||
        slot.status == SlotStatus.generating;
    final AllowanceTable? table = ref.watch(planAllowancesProvider).value;
    final Allowance? posts = _row(table, 'ai_generate_post');
    final Allowance? images = _row(table, 'ai_generate_image');
    final bool noneLeft =
        posts != null && posts.enabled && (posts.remaining ?? 1) <= 0;
    final String? from = slot.ideaLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Heading(
          eyebrow: '${step.weekday} · ${slot.isSlay ? 'SLAY post' : 'Post'}',
          title: step.label,
          lead: 'It goes out on its day once you approve it.',
        ),
        const SizedBox(height: 14),
        LandingPanel(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                slot.hasPost ? 'Written from' : 'Will be written from',
                style: LandingType.mono(13, color: LandingColors.ink62),
              ),
              const SizedBox(height: 6),
              Text(
                slot.title.isNotEmpty ? slot.title : '${step.weekday}’s plan',
                style: LandingType.body(
                  18,
                  weight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                slot.isSlay
                    ? '${from ?? 'Your own material'}'
                          '${(slot.structureName ?? '').isEmpty ? '' : ' · shape: ${slot.structureName}'}'
                          ' · written in SLAY: your story, its lesson, one '
                          'step to take, a question for your readers'
                    : slot.angle.isNotEmpty
                    ? slot.angle
                    : 'This week’s plan · written in your voice from your '
                          'own experience',
                style: LandingType.body(
                  13,
                  height: 1.45,
                  color: LandingColors.ink55,
                ),
              ),
            ],
          ),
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
        if (noneLeft) ...<Widget>[
          const SizedBox(height: 10),
          _Dashed(
            'You’ve written ${posts.limit} of ${posts.limit} posts '
            '${_periodPhrase(posts.period)}. Writing comes back '
            '${_comesBack(posts.period)}.',
          ),
        ] else if (posts != null &&
            posts.enabled &&
            posts.remaining == 1 &&
            posts.period != AllowancePeriod.month &&
            !slot.hasPost) ...<Widget>[
          const SizedBox(height: 10),
          _Dashed(
            posts.period == AllowancePeriod.week
                ? 'This uses your last post this week. A rewrite after it '
                      'waits until Sunday, 12:00 am IST.'
                : 'This uses your last post today. A rewrite after it waits '
                      'until 12:00 am IST.',
          ),
        ],
        const SizedBox(height: 16),
        _NoteLine(slotIndex: day, work: SlotWork.writing),
        if (slot.hasPost) ...<Widget>[
          Text(
            '${step.weekday}’s post is written.',
            style: LandingType.body(15, color: LandingColors.ink88),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Next',
            expand: true,
            onPressed: () {
              final int? next = _nextOpen(steps, done, at);
              _goTo(next ?? (at + 1).clamp(0, steps.length - 1));
            },
          ),
        ] else ...<Widget>[
          PrimaryButton(
            label: 'Write it with Plexa',
            expand: true,
            onPressed: writing ? null : () => _writeInChat(plan, day),
          ),
          const SizedBox(height: 8),
          GhostButton(
            label: writing
                ? 'Writing ${step.weekday}’s post…'
                : 'Write it for me',
            expand: true,
            busy: writing,
            onPressed: writing || noneLeft ? null : () => _writeForMe(day),
          ),
        ],
      ],
    );
  }

  Future<void> _writeInChat(WeekPlan plan, int day) async {
    await context.push<void>(
      ZaveRoutes.createForDay(plan.weekNumber, day, season: plan.season),
    );
    if (mounted) ref.invalidate(plannerControllerProvider);
  }

  Future<void> _writeForMe(int day) async {
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    notes.clear(day, SlotWork.writing);
    try {
      final GeneratedSlot? r = await ref
          .read(plannerControllerProvider.notifier)
          .generate(day);
      if (r == null) {
        notes.say(
          day,
          SlotWork.writing,
          'That didn’t go through. Try again.',
          isError: true,
        );
      }
      ref.invalidate(planAllowancesProvider);
    } on PlannerGenerateFailure catch (e) {
      final PlanRefusal? refusal = e.refusal;
      if (refusal != null) {
        if (mounted) await PlanLimitSheet.show(context, refusal);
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
          e.message ?? 'That didn’t go through. Try again.',
      }, isError: true);
    }
  }

  // ─── Step 2: add the image ────────────────────────────────────────────────

  SetupImageChoice _defaultChoice(PlanSlot slot, PlannerImageDefaults d) {
    final bool hasImage =
        (slot.fullImageUrl ?? slot.previewImageUrl ?? '').isNotEmpty;
    if (slot.textOnly && !hasImage) return SetupImageChoice.none;
    final ImageKind? kind = slot.imageKind;
    if (kind == ImageKind.photo) return SetupImageChoice.photo;
    final bool posterDay =
        kind == ImageKind.aiPoster || (!slot.isNewShape && slot.wantsImage);
    if (d.companyPage && d.aiPosterByDefault && posterDay) {
      return SetupImageChoice.poster;
    }
    return SetupImageChoice.card;
  }

  Widget _imageStep(
    WeekPlan plan,
    PlannerState state,
    List<SetupStep> steps,
    int at,
    SetupStep step,
    PlanSlot slot,
    int? next,
  ) {
    final int day = step.dayIndex;
    final PlannerImageDefaults defaults = state.imageDefaults;
    final SetupImageChoice choice = _choice ?? _defaultChoice(slot, defaults);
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
        ? (images.remaining ?? images.limit).clamp(0, 1 << 30)
        : null;
    final String period = _periodPhrase(images?.period);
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
        _Heading(
          eyebrow: '${step.weekday} · ${slot.isSlay ? 'SLAY post' : 'Post'}',
          title: step.label,
        ),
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
                      : 'Write ${step.weekday}’s post first. The image is made from it.',
                  style: LandingType.body(14, color: LandingColors.ink88),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          label: '${step.weekday}’s image',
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
                        onPressed: busy ? null : () => _anotherDesign(day),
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
        if (choice == SetupImageChoice.photo) ...<Widget>[
          const SizedBox(height: 6),
          TickBox(
            checked: _consent,
            title: 'Send my photo to OpenAI',
            body: left == null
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
        GhostButton(
          label: 'Not now',
          expand: true,
          onPressed: () =>
              next == null ? setState(() => _doneDay = day) : _goTo(next),
        ),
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

  Future<void> _anotherDesign(int day) async {
    final int next = _designNo + 1;
    final bool ok = await _action(
      () => ref
          .read(plannerControllerProvider.notifier)
          .makeImage(day, SlotImageMode.card, variant: next),
    );
    if (ok && mounted) {
      setState(() {
        _designNo = next;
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
      case SetupImageChoice.card when _designNo > 0:
        // The card drawn by "Try another design" is already the day's image.
        ok = true;
      case SetupImageChoice.card:
        ok = await _action(() => planner.makeImage(day, SlotImageMode.card));
      case SetupImageChoice.poster:
        ok = await _action(() => planner.makeImage(day, SlotImageMode.poster));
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
    if (ok) setState(() => _doneDay = day);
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
    required this.plan,
    required this.slot,
    required this.dayIndex,
    required this.weekday,
    required this.fromLevels,
    required this.next,
    required this.onNext,
    required this.onBack,
  });

  final WeekPlan plan;
  final PlanSlot slot;
  final int dayIndex;
  final String weekday;
  final bool fromLevels;
  final SetupStep? next;
  final VoidCallback? onNext;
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
          ? 'Not queued yet. Open the day in the Planner to see why.'
          : 'Approved. It goes out on its day.',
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Heading(
          eyebrow: '$weekday · set up',
          title: '$weekday is set up',
          lead: slot.wantsImage
              ? '“Write $weekday’s post” and “Add $weekday’s image” are done '
                    'on Levels. Approve the post and it goes out on its day.'
              : '“Write $weekday’s post” is done on Levels. Approve the post '
                    'and it goes out on its day.',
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
                  '$weekday’s post',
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
        if (slot.needsApproval) ...<Widget>[
          PrimaryButton(
            label: 'Approve it',
            expand: true,
            busy: approving,
            onPressed: approving ? null : () => _approve(context, ref),
          ),
          const SizedBox(height: 8),
        ],
        if (onNext != null && next != null) ...<Widget>[
          GhostButton(
            label: 'Next: ${next!.label}',
            expand: true,
            onPressed: onNext,
          ),
          const SizedBox(height: 8),
        ],
        QuietButton(
          label: fromLevels ? 'Back to Levels' : 'Back to the Planner',
          onPressed: onBack,
        ),
      ],
    );
  }
}

// ─── Pieces ─────────────────────────────────────────────────────────────────

class _Progress extends StatelessWidget {
  const _Progress({required this.at, required this.count});

  final int at;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Set up, step ${at + 1} of $count',
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Set up · step ${at + 1} of $count',
            style: LandingType.mono(13, color: LandingColors.ink62),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 4,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  const ColoredBox(color: LandingColors.glass),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: count == 0 ? 0 : (at + 1) / count,
                    child: const ColoredBox(color: LandingColors.white),
                  ),
                ],
              ),
            ),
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
          style: LandingType.body(26, weight: FontWeight.w800, height: 1.15),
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
    required this.at,
    required this.onTap,
  });

  final int weekNumber;
  final List<SetupStep> steps;
  final List<bool> done;
  final int at;
  final ValueChanged<int> onTap;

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
            onTap: i == at ? null : () => onTap(i),
            enabled: i != at,
            selected: i == at,
            semanticLabel:
                '${steps[i].label}. ${done[i] ? 'Done' : 'Not done'}'
                '${i == at ? '. On screen' : ''}',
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
                        weight: i == at ? FontWeight.w700 : FontWeight.w500,
                        color: i == at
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
