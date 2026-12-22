import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/zave/zave_image_sheet.dart' show showPosterSheet;
import '../../../posts/application/post_library_controllers.dart'
    show postDetailProvider;
import '../../../posts/domain/library_post.dart';
import '../../application/planner_controller.dart';
import '../../domain/planner_extras.dart' show FirstCommentTarget;
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/post_formats.dart' show ImageKind, SlotImageMode;
import '../../domain/poster_styles.dart' show resolvePosterStyle;
import '../../domain/video_script.dart';
import '../month/month_model.dart' show dayMonth, slotImageKindOf;
import '../widgets/planner_extras_panels.dart';
import '../widgets/playbook_panels.dart';
import '../widgets/slot_signal.dart';
import 'planner_sheet_frame.dart';

/// A day's details (the web's `PreviewPanel` in its sheet): the day's title,
/// its post, the playbook review and the image step, the news pick, a video
/// day's script — and Write / Write it again / Save.
///
/// The sheet works on the planner controller's week, so the page points
/// [plannerWeekProvider] at the day's week before opening it; until that week
/// has loaded, the sheet says so.
class DaySheet extends ConsumerStatefulWidget {
  const DaySheet({
    required this.weekNumber,
    required this.season,
    required this.slotIndex,
    required this.date,
    this.pendingGenerate,
    super.key,
  });

  final int weekNumber;
  final int season;
  final int slotIndex;
  final DateTime date;

  /// Write (false) or rewrite (true) the post as the sheet opens — "Write
  /// the post" / "Rewrite" on the day's card, already confirmed there.
  final bool? pendingGenerate;

  @override
  ConsumerState<DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends ConsumerState<DaySheet> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _body = TextEditingController();

  /// The post id whose body is in [_body] — so it is filled once per post,
  /// not on every rebuild, and a typed edit is never overwritten.
  String? _bodyLoadedFor;

  /// The server's text when [_body] was last filled from it.
  String? _bodyLoadedText;

  /// The server's title when [_title] was last filled from it.
  String? _titleLoadedFrom;

  final ValueNotifier<bool> _titleDirty = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _bodyDirty = ValueNotifier<bool>(false);

  late final Listenable _dirty = Listenable.merge(<Listenable>[
    _titleDirty,
    _bodyDirty,
  ]);

  /// Whether the card's Write / Rewrite has been started here.
  bool _pendingStarted = false;

  /// The image step under a post that already has its image — opened by
  /// "Change the image" (or the redo on a photo day), as the web's panel.
  bool _showImageStep = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _titleDirty.dispose();
    _bodyDirty.dispose();
    super.dispose();
  }

  void _say(String message) => showLandingToast(context, message);

  // ── Video scripts ─────────────────────────────────────────────────────────

  Future<void> _generateScript() async {
    final String? failure = await ref
        .read(videoScriptsControllerProvider.notifier)
        .generate(widget.slotIndex);
    if (!mounted || failure == null) return;
    _say(failure);
  }

  Future<void> _markScriptPosted() async {
    final bool saved = await ref
        .read(videoScriptsControllerProvider.notifier)
        .markPosted(widget.slotIndex);
    if (!mounted) return;
    if (!saved) _say('That did not save. Try again.');
  }

  Future<void> _copyCaption(VideoScript script) async {
    await Clipboard.setData(ClipboardData(text: script.caption));
    if (mounted) _say('Caption copied.');
  }

  // ── Edits ─────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final String? sentTitle = _titleDirty.value ? _title.text : null;
    final String? sentBody = _bodyDirty.value ? _body.text : null;
    final String? failure = await ref
        .read(plannerControllerProvider.notifier)
        .saveSlotEdits(widget.slotIndex, title: sentTitle, body: sentBody);
    if (!mounted) return;
    if (failure != null) {
      _say(failure);
      return;
    }
    if (sentTitle == null || _title.text == sentTitle) {
      _titleDirty.value = false;
    }
    if (sentBody != null) {
      _bodyLoadedText = sentBody;
      if (_body.text == sentBody) _bodyDirty.value = false;
    }
    _say('Saved.');
  }

  Future<void> _rewriteTitle() async {
    final String? failure = await ref
        .read(plannerControllerProvider.notifier)
        .regenerateTitle(widget.slotIndex);
    if (!mounted) return;
    if (failure != null) {
      _say(failure);
      return;
    }
    _titleDirty.value = false;
    setState(() => _titleLoadedFrom = null);
  }

  // ── Generate ──────────────────────────────────────────────────────────────

  bool _canGenerate(PlanSlot slot) =>
      slot.isPublishable &&
      slot.postId == null &&
      slot.status != SlotStatus.generating;

  bool _canRegenerate(PlanSlot slot) =>
      slot.isPublishable &&
      slot.postId != null &&
      slot.status != SlotStatus.generating &&
      slot.status != SlotStatus.published;

  String _replaceWords(PlanSlot slot) =>
      slot.imageKind == ImageKind.photo && !slot.hasReferencePhoto
      ? (_bodyDirty.value
            ? 'This replaces the current draft with a new one. Your unsaved '
                  'edits to this post will be lost. The image stays; add a '
                  'photo to make a new one.'
            : 'This replaces the current draft with a new one. The old draft '
                  'is deleted. The image stays; add a photo to make a new one.')
      : slot.isNewShape
      ? (_bodyDirty.value
            ? 'This replaces the current draft with a new one and makes its '
                  'image again. Your unsaved edits to this post will be lost.'
            : 'This replaces the current draft with a new one and makes its '
                  'image again. The old draft is deleted.')
      : _bodyDirty.value
      ? 'This replaces the current draft with a new one. Your unsaved edits '
            'to this post will be lost. The poster is kept.'
      : 'This replaces the current draft with a new one. The old draft is '
            'deleted. The poster is kept — use "New image" to change that.';

  Future<void> _run(
    PlanSlot slot, {
    required bool force,
    bool confirmed = false,
  }) async {
    if (force && !confirmed) {
      final bool ok = await showLandingConfirm(
        context,
        title: 'Write it again?',
        description: _replaceWords(slot),
        confirmLabel: 'Replace',
        cancelLabel: 'Cancel',
      );
      if (!ok) return;
    }

    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    final PlannerSetupQuestions questions = ref.read(
      plannerSetupQuestionsProvider.notifier,
    );
    notes.clear(widget.slotIndex, SlotWork.writing);
    questions.clear(widget.slotIndex);
    String? failed;
    try {
      final GeneratedSlot? result = await ref
          .read(plannerControllerProvider.notifier)
          .generate(widget.slotIndex, force: force);
      if (result == null) failed = 'Something went wrong';
      if (result != null && !result.alreadyGenerated && mounted) {
        _bodyDirty.value = false;
        setState(() => _bodyLoadedFor = null);
      }
    } on PlannerGenerateFailure catch (e) {
      final PlanRefusal? refusal = e.refusal;
      if (refusal != null) {
        if (mounted) await PlanLimitSheet.show(context, refusal);
        return;
      }
      if (e.isNoIdea && (e.message ?? '').isNotEmpty) {
        questions.ask(widget.slotIndex, e.message!);
        return;
      }
      failed = switch (e.kind) {
        PlannerGenerateFailureKind.needsPlan =>
          e.message ?? 'Writing posts needs a Plexaverse plan.',
        PlannerGenerateFailureKind.limitReached =>
          e.message ?? "You've used this limit for now.",
        PlannerGenerateFailureKind.noLinkedinAccount =>
          'Connect a LinkedIn account first — Settings › Connected Accounts.',
        PlannerGenerateFailureKind.notAPostDay =>
          e.message ?? 'This day is not a post — there is nothing to write.',
        PlannerGenerateFailureKind.failed =>
          e.message ?? 'Something went wrong',
      };
    }
    if (failed == null) return;
    // A rewrite started from the card keeps the post on screen: its failure
    // is a line, not the panel's "Generation failed".
    if (force) {
      if (mounted) _say(failed);
      return;
    }
    notes.say(widget.slotIndex, SlotWork.writing, failed, isError: true);
  }

  Future<void> _setDayStyle(String? style) async {
    final String? failure = await ref
        .read(plannerControllerProvider.notifier)
        .setPosterStyle(widget.slotIndex, style);
    if (failure != null && mounted) _say(failure);
  }

  /// The day's redo of its image (the web's `handleRedoPoster`): a poster
  /// day is a company page's AI poster while the admin switch is on, the
  /// designed card for anyone else; a card day a card. A photo day goes back
  /// to the image step instead. Asked first, with what it replaces.
  Future<void> _redoImage(PlanSlot slot, PlannerImageDefaults d) async {
    final bool posterByDefault = d.companyPage && d.aiPosterByDefault;
    final ImageKind? kind = slotImageKindOf(slot);
    final bool posterDay = kind == ImageKind.aiPoster || _formatlessImage(slot);
    final bool redoesPoster = posterDay && posterByDefault;
    final SlotImageMode? mode = slot.isNewShape
        ? switch (kind) {
            ImageKind.aiPoster =>
              posterByDefault ? SlotImageMode.poster : SlotImageMode.card,
            ImageKind.textCard || ImageKind.quoteCard => SlotImageMode.card,
            _ => null,
          }
        : posterByDefault
        ? SlotImageMode.poster
        : SlotImageMode.card;
    if (mode == null) {
      setState(() => _showImageStep = true);
      return;
    }
    final bool ok = await showLandingConfirm(
      context,
      title: redoesPoster ? 'Regenerate poster?' : 'Redo the card?',
      description: redoesPoster
          ? 'A new poster will be generated from this post\'s current text, '
                'in your page\'s style. The existing one is replaced and '
                'cannot be recovered — the post copy is untouched.'
          : posterDay
          ? 'A new card will be designed from this post\'s current text. The '
                'existing image is replaced — the post copy is untouched.'
          : 'A new card will be drawn from this post\'s card text. The '
                'existing image is replaced — the post copy is untouched.',
      confirmLabel: 'Regenerate',
      cancelLabel: 'Cancel',
    );
    if (!ok || !mounted) return;
    try {
      await ref
          .read(plannerControllerProvider.notifier)
          .makeImage(widget.slotIndex, mode);
    } on PlannerActionFailure catch (e) {
      final PlanRefusal? refusal = e.refusal;
      if (refusal != null && mounted) {
        await PlanLimitSheet.show(context, refusal);
      } else if (mounted) {
        _say(
          e.message ??
              'Could not make a new ${redoesPoster ? 'poster' : 'card'}',
        );
      }
    } on Object {
      if (mounted) {
        _say('Could not make a new ${redoesPoster ? 'poster' : 'card'}');
      }
    }
  }

  /// The card's Write / Rewrite, once the day's week is in.
  void _startPending(PlanSlot slot) {
    final bool? force = widget.pendingGenerate;
    if (force == null || _pendingStarted) return;
    _pendingStarted = true;
    final bool can = force ? _canRegenerate(slot) : _canGenerate(slot);
    if (!can) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run(slot, force: force, confirmed: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final String day = dayMonth(widget.date);
    final AsyncValue<PlannerState> planner = ref.watch(
      plannerControllerProvider,
    );
    final WeekPlan? plan = planner.value?.plan;
    final bool ours =
        plan != null &&
        plan.weekNumber == widget.weekNumber &&
        plan.season == widget.season;

    if (!ours) {
      final bool failed = planner.hasError && !planner.isLoading;
      return PlannerSheetFrame(
        title: day,
        closeLabel: 'Close the day',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: failed
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        "This week's plan didn't load.",
                        style: LandingType.h3,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GhostButton(
                      label: 'Try again',
                      icon: LandingIcons.retry,
                      onPressed: () =>
                          ref.invalidate(plannerControllerProvider),
                    ),
                  ],
                )
              : const LandingSkeletonGroup(
                  label: 'Loading the day',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      LandingSkeleton(width: 120, height: 28),
                      SizedBox(height: 16),
                      LandingSkeleton(height: 54),
                      SizedBox(height: 16),
                      LandingSkeleton(height: 220),
                    ],
                  ),
                ),
        ),
      );
    }

    final List<PlanSlot> posts = plan.posts;
    if (widget.slotIndex >= posts.length) {
      return PlannerSheetFrame(
        title: day,
        closeLabel: 'Close the day',
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('That day is no longer in this week.', style: _body15),
        ),
      );
    }
    final PlanSlot slot = posts[widget.slotIndex];
    _startPending(slot);

    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[widget.slotIndex] ?? const <SlotWork>{};
    final bool busy = working.contains(SlotWork.writing);
    final bool titleBusy = working.contains(SlotWork.title);
    final bool imageBusy = working.contains(SlotWork.image);
    final String? question = ref.watch(
      plannerSetupQuestionsProvider.select(
        (Map<int, String> m) => m[widget.slotIndex],
      ),
    );
    final PlannerNote? failure = switch (ref.watch(
      plannerNotesProvider.select(
        (Map<String, PlannerNote> m) =>
            m[PlannerNotes.keyOf(widget.slotIndex, SlotWork.writing)],
      ),
    )) {
      final PlannerNote n when n.isError => n,
      _ => null,
    };
    final bool saving = working.contains(SlotWork.saving);
    final bool scriptBusy = working.contains(SlotWork.script);

    if (!_titleDirty.value && _titleLoadedFrom != slot.title) {
      _titleLoadedFrom = slot.title;
      _title.text = slot.title;
    }

    final AsyncValue<List<VideoScript>> scripts = ref.watch(
      videoScriptsControllerProvider,
    );
    final VideoScript? script = slot.kind == DayKind.videoScript
        ? <VideoScript?>[...?scripts.value]
              .where((VideoScript? v) => v?.dayIndex == widget.slotIndex)
              .firstOrNull
        : null;

    final ({Color color, String label}) signal = slotSignal(
      slot,
      handoff: slot.kind != DayKind.videoScript
          ? null
          : scripts.value == null
          ? null
          : script == null
          ? HandoffState.notWritten
          : script.isPosted
          ? HandoffState.posted
          : HandoffState.ready,
    );

    final String? postId = slot.postId;
    final AsyncValue<LibraryPost>? post = postId == null
        ? null
        : ref.watch(postDetailProvider(postId));
    if (post?.value case final LibraryPost p
        when _bodyLoadedFor != p.id ||
            (!_bodyDirty.value && _bodyLoadedText != p.content)) {
      _bodyLoadedFor = p.id;
      _bodyLoadedText = p.content;
      _body.text = p.content;
      _bodyDirty.value = false;
    }

    final String? poster =
        slot.fullImageUrl ?? post?.value?.imageUrl ?? slot.previewImageUrl;
    final PlannerImageDefaults defaults =
        ref.watch(plannerControllerProvider).value?.imageDefaults ??
        const PlannerImageDefaults();
    final List<String> slides = post?.value?.imageUrls ?? const <String>[];
    final bool editable = slot.status != SlotStatus.published;

    return PlannerSheetFrame(
      title: '$day · ${signal.label}',
      closeLabel: 'Close the day',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: LandingChip(label: signal.label, dot: signal.color),
            ),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                '$day’s details',
                style: LandingType.display(28, em: -0.04, height: 1.06),
              ),
            ),
            const SizedBox(height: 16),

            // ── What the day is (a playbook day) ─────────────────────────
            if (slot.isNewShape) ...<Widget>[
              SlotFormatBlock(
                slot: slot,
                posterDay: defaults.companyPage && defaults.aiPosterByDefault,
              ),
              // The headline a written news post was written from.
              if (slot.hasPost)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: NewsSourceLine(
                    slot: slot,
                    weekNumber: plan.weekNumber,
                    dayIndex: widget.slotIndex,
                  ),
                ),
              const SizedBox(height: 20),
            ],

            // ── Title ────────────────────────────────────────────────────
            if (editable)
              LandingField(
                label: 'Title',
                controller: _title,
                multiline: true,
                minLines: 1,
                maxLines: 3,
                onChanged: (_) => _titleDirty.value = true,
              )
            else
              Text(slot.title, style: LandingType.h3),
            // A SLAY day keeps its idea's title: no model-written one.
            if (editable && !slot.isSlay) ...<Widget>[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                // Free, so no confirm — and it clears the server's
                // `titleEditedByUser`, which is what stops a later
                // regenerate from quietly overwriting a typed title.
                child: QuietButton(
                  label: 'Write a new title',
                  icon: LandingIcons.pencil,
                  semanticLabel: 'Write a new title for $day',
                  busy: titleBusy,
                  onPressed: titleBusy || slot.status == SlotStatus.generating
                      ? null
                      : _rewriteTitle,
                ),
              ),
            ],
            // A company page's poster day picks the day's look (the web's
            // DayPlanControls); everyone else has no AI poster to style.
            if (editable &&
                defaults.companyPage &&
                (slotImageKindOf(slot) == ImageKind.aiPoster ||
                    _formatlessImage(slot))) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                'Poster style${slot.posterStyle == null ? ' · your page’s default' : ''}',
                style: LandingType.mono(13, color: LandingColors.ink62),
              ),
              const SizedBox(height: 8),
              PosterStyleChoice(
                label: '$day’s poster style',
                showHeading: false,
                value: resolvePosterStyle(
                  null,
                  slot.posterStyle,
                  defaults.defaultPosterStyle,
                ),
                enabled: !busy,
                onChanged: (String id) => _setDayStyle(id),
              ),
              if (slot.posterStyle != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: LandingTextLink(
                    label: 'Use your page’s default',
                    size: 14,
                    color: LandingColors.white,
                    padding: EdgeInsets.zero,
                    onPressed: busy ? null : () => _setDayStyle(null),
                  ),
                ),
            ],

            if (slot.angle.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text('Angle', style: _label),
              const SizedBox(height: 8),
              Text(slot.angle, style: _muted),
            ],
            // Legacy weeks only: playbook posts carry no hashtags.
            if (slot.hashtags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String tag in slot.hashtags)
                    LandingChip(label: '#$tag'),
                ],
              ),
            ],

            // ── The image: a carousel's slides, else the one image ───────
            if (slides.length > 1) ...<Widget>[
              const SizedBox(height: 24),
              Text('Carousel · ${slides.length} slides', style: _label),
              const SizedBox(height: 8),
              SizedBox(
                height: 300,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: slides.length,
                  separatorBuilder: (BuildContext _, int _) =>
                      const SizedBox(width: 10),
                  itemBuilder: (BuildContext context, int i) =>
                      LandingPressable(
                        onTap: () => showPosterSheet(
                          context,
                          imageUrl: slides[i],
                          title: 'Slide ${i + 1} of ${slides.length}',
                        ),
                        semanticLabel:
                            'Slide ${i + 1} of ${slides.length}. Open it whole',
                        builder: (BuildContext context, bool pressed) =>
                            ExcludeSemantics(
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: LandingColors.glassLine,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: AspectRatio(
                                  aspectRatio: 4 / 5,
                                  child: CachedNetworkImage(
                                    imageUrl: slides[i],
                                    fit: BoxFit.cover,
                                    errorWidget:
                                        (
                                          BuildContext _,
                                          String _,
                                          Object _,
                                        ) => Center(
                                          child: Text(
                                            'That slide could not be loaded.',
                                            style: _muted,
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                            ),
                      ),
                ),
              ),
            ] else if (post?.value?.poll case final PostPoll poll) ...<Widget>[
              // A poll replaces the image, as the web's preview draws it.
              const SizedBox(height: 24),
              _PollCard(poll: poll),
            ] else if (poster case final String src
                when src.isNotEmpty) ...<Widget>[
              const SizedBox(height: 24),
              LandingPressable(
                onTap: () =>
                    showPosterSheet(context, imageUrl: src, title: slot.title),
                semanticLabel: 'The post’s image for $day. Open it whole',
                builder: (BuildContext context, bool pressed) =>
                    ExcludeSemantics(
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          border: Border.all(color: LandingColors.glassLine),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: AspectRatio(
                          // Playbook images are portrait 4:5; a legacy
                          // poster keeps the crop it always had.
                          aspectRatio: slot.isNewShape ? 4 / 5 : 16 / 9,
                          child: CachedNetworkImage(
                            imageUrl: src,
                            fit: BoxFit.cover,
                            errorWidget: (BuildContext _, String _, Object _) =>
                                Center(
                                  child: Text(
                                    'That image could not be loaded.',
                                    style: _muted,
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ),
              ),
              // Redo the image — only where there IS one to redo, on a day
              // whose image the planner makes (the web's header button).
              if (editable &&
                  slot.hasPost &&
                  (slot.isNewShape || _formatlessImage(slot))) ...<Widget>[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: imageBusy ? 'Redoing…' : _redoLabel(slot, defaults),
                    icon: LandingIcons.retry,
                    busy: imageBusy,
                    onPressed: imageBusy
                        ? null
                        : () => _redoImage(slot, defaults),
                  ),
                ),
              ],
            ],

            // Nothing written yet (the web's idle hint).
            if (slot.isPublishable &&
                !slot.hasPost &&
                slot.status != SlotStatus.generating &&
                !busy) ...<Widget>[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: LandingColors.lavender.withValues(alpha: 0.05),
                  border: Border.all(
                    color: LandingColors.lavender.withValues(alpha: 0.18),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: <Widget>[
                    LandingIcon(
                      LandingIcons.sparkle,
                      size: 16,
                      color: LandingColors.lavender.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Post not yet generated',
                      textAlign: TextAlign.center,
                      style: LandingType.mono(12, color: LandingColors.ink55),
                    ),
                  ],
                ),
              ),
            ],

            // ── The post ─────────────────────────────────────────────────
            if (post != null) ...<Widget>[
              const SizedBox(height: 24),
              switch (post) {
                AsyncValue<LibraryPost>(hasValue: true) =>
                  editable
                      ? LandingField(
                          label: 'Post',
                          controller: _body,
                          multiline: true,
                          minLines: 6,
                          maxLines: 14,
                          onChanged: (_) => _bodyDirty.value = true,
                        )
                      : Text(post.value!.content, style: _body15),
                AsyncValue<LibraryPost>(hasError: true) => Text(
                  'The post could not be loaded.',
                  style: _muted,
                ),
                _ => Text('Loading the post…', style: _muted),
              },
              // Five other openings (a post still to go out), then the first
              // comment the user posts under it by hand.
              if (editable &&
                  post.hasValue &&
                  slot.format != 'carousel' &&
                  postId != null) ...<Widget>[
                const SizedBox(height: 12),
                HookPickerPanel(
                  postId: postId,
                  currentContent: _body.text,
                  onApplied: (String content) {
                    _body.text = content;
                    _bodyLoadedText = content;
                    _bodyDirty.value = false;
                  },
                ),
              ],
              if (postId != null) ...<Widget>[
                const SizedBox(height: 12),
                FirstCommentFold(
                  kind: FirstCommentTarget.post,
                  id: postId,
                  canDraft: editable,
                ),
              ],
            ],

            // ── The review (a playbook day) ──────────────────────────────
            if (slot.isNewShape && slot.hasPost) ...<Widget>[
              const SizedBox(height: 20),
              SlotReviewPanel(slotIndex: widget.slotIndex),
            ],

            // ── The image step (the web's panel) ─────────────────────────
            // No post yet: a photo day can take its photo first — the image
            // is made once the post is written. A written post (not yet out)
            // on a day whose image the planner makes: the step by itself
            // while it has no image, behind "Change the image" once it has.
            if (!slot.hasPost &&
                slot.isNewShape &&
                slotImageKindOf(slot) == ImageKind.photo) ...<Widget>[
              const SizedBox(height: 24),
              _StepBox(child: SlotImageStep(slotIndex: widget.slotIndex)),
            ],
            if (slot.hasPost &&
                editable &&
                (slot.isNewShape || _formatlessImage(slot))) ...<Widget>[
              const SizedBox(height: 20),
              if (poster == null || poster.isEmpty || _showImageStep)
                _StepBox(child: SlotImageStep(slotIndex: widget.slotIndex))
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: 'Change the image',
                    icon: LandingIcons.image,
                    onPressed: () => setState(() => _showImageStep = true),
                  ),
                ),
            ],

            // A video day: its script, or the way to write it.
            if (slot.kind == DayKind.videoScript) ...<Widget>[
              const SizedBox(height: 24),
              if (scripts.isLoading && scripts.value == null)
                Text('Loading the script…', style: _muted)
              else if (script == null)
                _ScriptMissing(busy: scriptBusy, onGenerate: _generateScript)
              else
                _ScriptBody(
                  script: script,
                  busy: scriptBusy,
                  onCopyCaption: () => _copyCaption(script),
                  onPosted: script.isPosted ? null : _markScriptPosted,
                ),
            ],

            // ── Actions ──────────────────────────────────────────────────
            if (editable)
              ListenableBuilder(
                listenable: _dirty,
                builder: (BuildContext context, Widget? _) {
                  if (!_titleDirty.value && !_bodyDirty.value) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: PrimaryButton(
                      label: 'Save changes',
                      expand: true,
                      busy: saving,
                      onPressed: saving ? null : _save,
                    ),
                  );
                },
              ),
            // ── Generate (no post yet) — the web panel's footer ───────────
            // A failed write says so here; a day with no real story gets
            // Plexa's question and the way to answer it in Write. Rewriting a
            // written post is the day card's "Rewrite", as on the web.
            if (_canGenerate(slot)) ...<Widget>[
              if (question != null) ...<Widget>[
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Plexa needs a story for this day first',
                    style: LandingType.body(15, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$question Answer it in Write and the post is written from '
                  'what you say.',
                  style: LandingType.body(
                    14,
                    height: 1.65,
                    color: LandingColors.ink62,
                  ),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Answer in Write',
                  expand: true,
                  onPressed: () {
                    final GoRouter router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(
                      ZaveRoutes.createForDay(
                        widget.weekNumber,
                        widget.slotIndex,
                        season: widget.season,
                      ),
                    );
                  },
                ),
              ] else if (failure != null) ...<Widget>[
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Generation failed',
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w700,
                      color: const Color(0xFFFFB3B5),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  failure.text,
                  style: LandingType.body(
                    14,
                    height: 1.65,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              GhostButton(
                label: busy
                    ? 'Writing…'
                    : question != null || failure != null
                    ? 'Try again'
                    : 'Generate post',
                icon: LandingIcons.sparkle,
                expand: true,
                busy: busy,
                onPressed: busy ? null : () => _run(slot, force: false),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A SLAY day, or one planned before the playbook week, with an image — the
/// web's `isFormatlessImageDay`.
bool _formatlessImage(PlanSlot slot) =>
    !slot.isNewShape && slot.isPublishable && slot.format == 'text_image';

/// The redo's words (the web's `redoLabel`).
String _redoLabel(PlanSlot slot, PlannerImageDefaults d) {
  final ImageKind? kind = slotImageKindOf(slot);
  final bool posterDay = kind == ImageKind.aiPoster || _formatlessImage(slot);
  if (posterDay && d.companyPage && d.aiPosterByDefault) return 'Redo poster';
  if (slot.isNewShape && kind == ImageKind.photo) return 'Change image';
  return 'Redo card';
}

/// The image step's box under the post (the web's bordered panel).
class _StepBox extends StatelessWidget {
  const _StepBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: LandingColors.white.withValues(alpha: 0.03),
      border: Border.all(color: LandingColors.white.withValues(alpha: 0.08)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

TextStyle get _label => LandingType.mono(13, color: LandingColors.ink62);

/// A poll-format post's LinkedIn poll — the web preview's `PollCard`: the
/// question, each option in its own row, and how long it runs.
class _PollCard extends StatelessWidget {
  const _PollCard({required this.poll});

  final PostPoll poll;

  @override
  Widget build(BuildContext context) {
    final String runs = poll.duration > 0
        ? '${poll.duration} ${poll.duration == 1 ? 'day' : 'days'} · 0 votes'
        : '0 votes';
    return Semantics(
      container: true,
      label: 'LinkedIn poll',
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: LandingColors.glass,
          border: Border.all(color: LandingColors.glassLine),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                poll.question,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w600,
                  height: 1.4,
                  color: LandingColors.ink88,
                ),
              ),
            ),
            for (final String option in poll.options)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: LandingColors.dockTile,
                    border: Border.all(color: LandingColors.glassLine),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(option, style: _muted),
                ),
              ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: LandingColors.glassLine)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(runs, style: _label)),
                  const LandingChip(label: 'LinkedIn poll'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle get _body15 =>
    LandingType.body(15, height: 1.6, color: LandingColors.ink88);
TextStyle get _muted =>
    LandingType.body(14, height: 1.55, color: LandingColors.ink62);

class _ScriptMissing extends StatelessWidget {
  const _ScriptMissing({required this.busy, required this.onGenerate});

  final bool busy;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Semantics(header: true, child: Text('Script', style: _label)),
      const SizedBox(height: 8),
      Text(
        'Scripts are written on Sunday with the rest of the week. You can '
        'have this one now.',
        style: _muted,
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        label: busy ? 'Writing the script…' : 'Write this script',
        expand: true,
        busy: busy,
        onPressed: busy ? null : onGenerate,
      ),
    ],
  );
}

/// The script, beat by beat: the first line, the shot list, the caption, and
/// "I posted this" — we write it, the user films and posts it.
class _ScriptBody extends StatelessWidget {
  const _ScriptBody({
    required this.script,
    required this.busy,
    required this.onCopyCaption,
    required this.onPosted,
  });

  final VideoScript script;
  final bool busy;
  final VoidCallback onCopyCaption;

  /// Null once posted.
  final VoidCallback? onPosted;

  @override
  Widget build(BuildContext context) {
    final int runtime = script.runtimeSeconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(header: true, child: Text('First line', style: _label)),
        const SizedBox(height: 8),
        LandingPanel(
          tone: PanelTone.glass,
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: Text(
            script.hook,
            style: LandingType.body(17, weight: FontWeight.w600, height: 1.45),
          ),
        ),
        if (script.hasBeats) ...<Widget>[
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Shot list', style: _label),
                ),
              ),
              if (runtime > 0)
                Text(
                  'about ${runtime}s',
                  style: LandingType.mono(12, color: LandingColors.ink55),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final VideoBeat beat in script.beats) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 46,
                  child: Text(
                    beat.timecode,
                    style: LandingType.mono(
                      13,
                      height: 1.6,
                      color: LandingColors.lavender,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(beat.say, style: _body15),
                      if (beat.show.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          beat.show,
                          style: LandingType.body(
                            13,
                            height: 1.45,
                            color: LandingColors.ink55,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ],
        if (script.caption.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Caption', style: _label),
                ),
              ),
              QuietButton(
                label: 'Copy',
                icon: LandingIcons.copy,
                onPressed: onCopyCaption,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(script.caption, style: _muted),
        ],
        const SizedBox(height: 24),
        Text(
          'LinkedIn’s video upload is a different API from a text post and we '
          'cannot put this up for you. Film it, post it, then mark it here.',
          style: LandingType.body(13, height: 1.5, color: LandingColors.ink55),
        ),
        const SizedBox(height: 12),
        if (onPosted == null)
          const Align(
            alignment: Alignment.centerLeft,
            child: LandingChip(label: 'Posted', dot: LandingColors.live),
          )
        else
          PrimaryButton(
            label: 'I posted this',
            expand: true,
            busy: busy,
            onPressed: busy ? null : onPosted,
          ),
      ],
    );
  }
}
