import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/platform/image_picking.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../../core/week/week_shape.dart' show PostRole;
import '../../../posts/application/post_library_controllers.dart'
    show postDetailProvider;
import '../../../posts/domain/library_post.dart';
import '../../application/planner_controller.dart';
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/post_formats.dart';
import '../../domain/poster_styles.dart';

/// The playbook week's parts of a day's sheet (PLANNER_REDESIGN.md §3):
/// what the day is FOR, the review with "Fix with AI", the image step by the
/// format's image kind, and the week's news picker. The web's `FormatInfo`,
/// `ReviewStatus`, `SlotImageStep` and `NewsPicker` — drawn in the Landing
/// kit (LandingPlannerImage, LandingPlannerEditing, LandingPlannerNews).
///
/// Each reads its day from [plannerControllerProvider] by index, as the
/// sheet does, so a refine or a new image lands here without a reopen.

/// Runs a playbook action. Its outcome (or failure) is written by the
/// controller to [plannerNotesProvider]; the only thing left to the widget is
/// the plan sheet for a plan refusal, which needs a context.
Future<void> _runAction(
  BuildContext context,
  Future<Object?> Function() action,
) async {
  try {
    await action();
  } on PlannerActionFailure catch (e) {
    final refusal = e.refusal;
    if (refusal != null && context.mounted) {
      await PlanLimitSheet.show(context, refusal);
    }
  } on Object {
    // The controller already wrote the note.
  }
}

/// A role's accent — the web's `ROLE_ACCENT` (components/planner/
/// slot-format.ts): teach #7B6CFF, story #3DD68C, opinion #F2B441.
Color roleAccent(PostRole role) => switch (role) {
  PostRole.teach => const Color(0xFF7B6CFF),
  PostRole.story => const Color(0xFF3DD68C),
  PostRole.opinion => const Color(0xFFF2B441),
};

TextStyle get _label => LandingType.mono(13, color: LandingColors.ink62);
TextStyle get _body =>
    LandingType.body(15, height: 1.5, color: LandingColors.ink88);
TextStyle get _quiet =>
    LandingType.body(13, height: 1.45, color: LandingColors.ink55);

/// The day's latest note for [work], drawn under the action that wrote it.
class _Note extends ConsumerWidget {
  const _Note({required this.slotIndex, required this.work});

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
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          note.text,
          style: LandingType.body(
            13,
            weight: FontWeight.w600,
            height: 1.45,
            color: note.isError ? LandingColors.error : LandingColors.live,
          ),
        ),
      ),
    );
  }
}

/// A small outlined pill: the role, the format, the image kind.
class _Tag extends StatelessWidget {
  const _Tag(this.label, {this.dot});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      border: Border.all(color: LandingColors.glassLine),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (dot != null) ...<Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: LandingType.body(
            13,
            weight: FontWeight.w600,
            color: LandingColors.ink88,
          ),
        ),
      ],
    ),
  );
}

/// "Teach · Numbered steps · Text card", and the format's one line. Shown on
/// a playbook day only.
/// "Written from: the headline" (or "News: …" before it is written) — only
/// while the day is, or was written as, the news post: a stale pick makes the
/// server write the day in its usual format and rewrite `formatId`, but it
/// leaves the headlines on the slot.
String? slotNewsLine(PlanSlot slot) {
  final SlotNews? news = slot.news;
  final NewsCandidate? headline = news != null && slot.formatId == news.formatId
      ? news.chosen
      : null;
  if (headline == null) return null;
  return '${slot.hasPost ? 'Written from' : 'News'}: ${headline.title}';
}

class SlotFormatBlock extends StatelessWidget {
  const SlotFormatBlock({
    required this.slot,
    this.posterDay = false,
    super.key,
  });

  final PlanSlot slot;

  /// An `ai_poster` day reads "AI poster" only for a company page whose
  /// poster is the default, and "Designed card" for every other account
  /// (the web's `imageKindLabel`, as PreviewPanel passes `companyPage`).
  final bool posterDay;

  @override
  Widget build(BuildContext context) {
    final PostFormatInfo? format = slot.formatSpec;
    final PostRole? role = slot.role;
    if (format == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            if (role != null) _Tag(role.label, dot: roleAccent(role)),
            _Tag(format.name),
            if (slot.imageKind case final ImageKind k)
              _Tag(
                k == ImageKind.aiPoster && !posterDay
                    ? 'Designed card'
                    : k.label,
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          role == null
              ? format.oneLine
              : '${rolePurpose(role)}. ${format.oneLine}',
          style: _body,
        ),
        if (slotNewsLine(slot) case final String line) ...<Widget>[
          const SizedBox(height: 8),
          Text(line, style: _body.copyWith(color: LandingColors.periwinkle)),
        ],
        if (slot.formatFellBack && role == PostRole.story) ...<Widget>[
          const SizedBox(height: 8),
          Text('Add a real story to unlock story posts.', style: _quiet),
        ],
      ],
    );
  }
}

/// The playbook review the server stored, and "Fix with AI".
///
/// The app does not run the review itself (it is the server's pure
/// `reviewPost`); it shows the stored verdict, which the server rewrites on
/// every generation, refine and edit. A post that still breaks a rule is
/// held, never auto-published — said here so a held post is not a surprise.
class SlotReviewPanel extends ConsumerWidget {
  const SlotReviewPanel({required this.slotIndex, super.key});

  final int slotIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlanSlot? slot = ref
        .watch(plannerControllerProvider)
        .value
        ?.plan
        ?.posts
        .elementAtOrNull(slotIndex);
    final String? postId = slot?.postId;
    if (slot == null || postId == null || postId.isEmpty) {
      return const SizedBox.shrink();
    }
    final SlotReview? review = slot.review;
    if (review == null) return const SizedBox.shrink();

    // The user edited the post by hand: what is listed is advice, and the
    // post publishes as they wrote it (the server's rule).
    final bool edited = ref.watch(
      postDetailProvider(
        postId,
      ).select((AsyncValue<LibraryPost> p) => p.value?.contentEdited == true),
    );
    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[slotIndex] ?? const <SlotWork>{};
    final bool fixing = working.contains(SlotWork.refine);
    final bool rewriting =
        working.contains(SlotWork.writing) ||
        slot.status == SlotStatus.generating;
    final bool canFix = slot.status != SlotStatus.published && !rewriting;
    final int n = review.errors.length;
    final bool ok = review.ok && n == 0;
    final Color tone = ok
        ? LandingColors.live
        : edited
        ? LandingColors.ink62
        : LandingColors.xp;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LandingColors.ghostLine),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                LandingIcon(
                  ok ? LandingIcons.check : LandingIcons.alert,
                  size: 18,
                  color: tone,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ok
                        ? 'Passes the playbook review'
                              '${review.refined ? ' — tidied up by Plexa' : ''}'
                        : edited
                        ? '$n suggestion${n == 1 ? '' : 's'}'
                        : '$n fix${n == 1 ? '' : 'es'} before this can publish',
                    style: LandingType.body(
                      14,
                      weight: FontWeight.w700,
                      color: LandingColors.white,
                    ),
                  ),
                ),
              ],
            ),
            if (!ok) ...<Widget>[
              const SizedBox(height: 8),
              for (final String e in review.errors)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $e', style: _body),
                ),
              Text(
                edited
                    ? 'You edited this post, so it publishes as you wrote it.'
                    : 'A post that still breaks a rule is held, not published.',
                style: _quiet,
              ),
            ],
            if (ok && review.warnings.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '${review.warnings.length} suggestion'
                '${review.warnings.length == 1 ? '' : 's'}',
                style: _label,
              ),
              const SizedBox(height: 4),
              for (final String w in review.warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $w', style: _quiet),
                ),
            ],
            if (!ok && canFix) ...<Widget>[
              const SizedBox(height: 12),
              GhostButton(
                label: fixing ? 'Fixing…' : 'Fix with AI',
                busy: fixing,
                onPressed: fixing
                    ? null
                    : () => _runAction(
                        context,
                        () => ref
                            .read(plannerControllerProvider.notifier)
                            .refine(slotIndex),
                      ),
              ),
              if (edited)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Fix with AI rewrites the whole post, your edits too.',
                    style: _quiet,
                  ),
                ),
            ],
            _Note(slotIndex: slotIndex, work: SlotWork.refine),
          ],
        ),
      ),
    );
  }
}

/// The day's image, made the way its format wants (`imageKind`):
///
///   photo                the format's photo guide → upload a photo → either
///                        OpenAI makes a portrait from it (needs the tick:
///                        `photo_reference` consent) or it is used as it is
///   quote_card/text_card a card printed from the post — no model
///   ai_poster            the AI poster
///
/// The photo is kept privately on the server; this widget only ever holds
/// the 10-minute preview link of a photo uploaded this session.
class SlotImageStep extends ConsumerStatefulWidget {
  const SlotImageStep({required this.slotIndex, super.key});

  final int slotIndex;

  @override
  ConsumerState<SlotImageStep> createState() => _SlotImageStepState();
}

class _SlotImageStepState extends ConsumerState<SlotImageStep> {
  /// The user's tick on "send this photo to OpenAI". Never sent unasked.
  bool _consent = false;

  /// "Try another design": the number of the card last drawn here.
  int _designNo = 0;

  /// A company page's poster style picked on this step (null: the day's,
  /// else the company's default).
  String? _pickedStyle;

  Future<void> _textOnly(bool on) => _runAction(
    context,
    () => ref
        .read(plannerControllerProvider.notifier)
        .setTextOnly(widget.slotIndex, on),
  );

  /// Draws the next design of the card; the server picks the look by number.
  Future<void> _anotherDesign() async {
    final int next = _designNo + 1;
    await _runAction(
      context,
      () => ref
          .read(plannerControllerProvider.notifier)
          .makeImage(widget.slotIndex, SlotImageMode.card, variant: next),
    );
    if (mounted) setState(() => _designNo = next);
  }

  Future<void> _pick(ImageSourceKind source) async {
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    notes.clear(widget.slotIndex, SlotWork.photo);
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(source);
    switch (picked) {
      case ImagePickCancelled():
        return;
      case ImagePickFailure(:final String? message):
        notes.say(
          widget.slotIndex,
          SlotWork.photo,
          message ?? 'Could not open your photos.',
          isError: true,
        );
        return;
      case PickedImage():
        if (!mounted) return;
        await _runAction(
          context,
          () => ref
              .read(plannerControllerProvider.notifier)
              .uploadPhoto(widget.slotIndex, picked),
        );
    }
  }

  Future<void> _make(SlotImageMode mode) async {
    if (mode == SlotImageMode.reference && !_consent) {
      ref
          .read(plannerNotesProvider.notifier)
          .say(
            widget.slotIndex,
            SlotWork.image,
            'Tick the box to send your photo to OpenAI first.',
            isError: true,
          );
      return;
    }
    await _runAction(
      context,
      () => ref
          .read(plannerControllerProvider.notifier)
          .makeImage(
            widget.slotIndex,
            mode,
            consent: mode == SlotImageMode.reference && _consent,
            posterStyle: mode == SlotImageMode.poster ? _pickedStyle : null,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PlanSlot? slot = ref
        .watch(plannerControllerProvider)
        .value
        ?.plan
        ?.posts
        .elementAtOrNull(widget.slotIndex);
    final ImageKind? kind = slot?.imageKind;
    if (slot == null || kind == null) return const SizedBox.shrink();

    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[widget.slotIndex] ?? const <SlotWork>{};
    final bool uploading = working.contains(SlotWork.photo);
    final bool making = working.contains(SlotWork.image);
    final bool busy =
        uploading ||
        making ||
        working.contains(SlotWork.writing) ||
        slot.status == SlotStatus.generating;
    final bool hasImage =
        (slot.fullImageUrl ?? slot.previewImageUrl ?? '').isNotEmpty;
    final String? previewUrl = ref.watch(
      plannerPhotoPreviewsProvider.select(
        (Map<int, String> m) => m[widget.slotIndex],
      ),
    );
    final bool published = slot.status == SlotStatus.published;

    final List<Widget> body = <Widget>[];
    switch (kind) {
      case ImageKind.photo:
        final bool hasPhoto = slot.hasReferencePhoto || previewUrl != null;
        body.addAll(<Widget>[
          Text(photoAsk(slot.formatSpec?.photoGuide), style: _body),
          const SizedBox(height: 12),
          if (previewUrl case final String url)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 160,
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: Semantics(
                      image: true,
                      label: 'Your photo',
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        errorWidget: (BuildContext _, String _, Object _) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (slot.hasReferencePhoto)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Your photo is added. We keep the original for 30 days.',
                style: _quiet,
              ),
            ),
          if (!published)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                GhostButton(
                  label: uploading
                      ? 'Uploading…'
                      : hasPhoto
                      ? 'Change photo'
                      : 'Upload a photo',
                  icon: LandingIcons.image,
                  busy: uploading,
                  onPressed: busy ? null : () => _pick(ImageSourceKind.gallery),
                ),
                GhostButton(
                  label: 'Camera',
                  onPressed: busy ? null : () => _pick(ImageSourceKind.camera),
                ),
              ],
            ),
          if (hasPhoto && slot.hasPost && !published) ...<Widget>[
            const SizedBox(height: 12),
            TickBox(
              checked: _consent,
              title: 'Send my photo to OpenAI',
              body: photoConsentText,
              onChanged: busy ? null : (bool v) => setState(() => _consent = v),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Create image from my photo',
              expand: true,
              busy: making,
              onPressed: busy ? null : () => _make(SlotImageMode.reference),
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Use my photo as it is',
              expand: true,
              onPressed: busy ? null : () => _make(SlotImageMode.asIs),
            ),
          ],
        ]);
      case ImageKind.textCard:
      case ImageKind.quoteCard:
        body.addAll(<Widget>[
          Text(
            '${kind == ImageKind.quoteCard ? 'The post’s quote' : 'The post’s key line'}, '
            'printed on a clean card. No AI image involved.',
            style: _body,
          ),
          if (slot.hasPost && !published) ...<Widget>[
            const SizedBox(height: 12),
            GhostButton(
              label: hasImage ? 'Create the card again' : 'Create card',
              expand: true,
              busy: making,
              onPressed: busy ? null : () => _make(SlotImageMode.card),
            ),
            if (hasImage) ...<Widget>[
              const SizedBox(height: 8),
              QuietButton(
                label: making
                    ? 'Designing another card…'
                    : 'Try another design',
                icon: LandingIcons.retry,
                onPressed: busy ? null : _anotherDesign,
              ),
            ],
          ],
        ]);
      case ImageKind.aiPoster:
        final PlannerImageDefaults defaults =
            ref.watch(plannerControllerProvider).value?.imageDefaults ??
            const PlannerImageDefaults();
        final String style = resolvePosterStyle(
          _pickedStyle,
          slot.posterStyle,
          defaults.defaultPosterStyle,
        );
        body.addAll(<Widget>[
          Text('An AI poster made from the post.', style: _body),
          // A company page picks its poster's look; everyone else gets the
          // designed card from the same button (the server decides).
          if (defaults.companyPage && !published) ...<Widget>[
            const SizedBox(height: 12),
            Text('Poster style', style: _label),
            const SizedBox(height: 8),
            Semantics(
              label: 'Poster style',
              container: true,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final PosterStyleOption o in kPosterStyles)
                    LandingPressable(
                      onTap: busy
                          ? null
                          : () => setState(() => _pickedStyle = o.id),
                      enabled: !busy,
                      semanticLabel:
                          '${o.label}. ${o.blurb}${o.id == style ? '. Selected' : ''}',
                      builder: (BuildContext context, bool pressed) =>
                          Container(
                            constraints: const BoxConstraints(
                              minHeight: LandingSize.hit,
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: o.id == style
                                  ? LandingColors.white
                                  : pressed
                                  ? LandingColors.ghostHover
                                  : LandingColors.glass,
                              border: Border.all(
                                color: o.id == style
                                    ? LandingColors.white
                                    : LandingColors.ghostLine,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                o.label,
                                style: LandingType.body(
                                  13.5,
                                  weight: FontWeight.w700,
                                  color: o.id == style
                                      ? LandingColors.black
                                      : LandingColors.white,
                                ),
                              ),
                            ),
                          ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              kPosterStyles
                  .firstWhere((PosterStyleOption o) => o.id == style)
                  .blurb,
              style: _quiet,
            ),
          ],
          if (slot.hasPost && !published) ...<Widget>[
            const SizedBox(height: 12),
            GhostButton(
              label: hasImage ? 'Create a new poster' : 'Create poster',
              expand: true,
              busy: making,
              onPressed: busy ? null : () => _make(SlotImageMode.poster),
            ),
          ],
        ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text('Image · ${kind.label}', style: _label),
        ),
        const SizedBox(height: 8),
        if (slot.textOnly) ...<Widget>[
          Text(
            'No image · Text only. This post goes out as text.',
            style: _body,
          ),
          if (!published) ...<Widget>[
            const SizedBox(height: 12),
            GhostButton(
              label: making ? 'Saving…' : 'Add an image',
              icon: LandingIcons.image,
              busy: making,
              onPressed: busy ? null : () => _textOnly(false),
            ),
          ],
        ] else ...<Widget>[
          ...body,
          if (slot.hasPost && !published) ...<Widget>[
            const SizedBox(height: 8),
            QuietButton(
              label: 'No image · Text only',
              onPressed: busy ? null : () => _textOnly(true),
            ),
            if (hasImage)
              Text(
                'This post already has an image. Text only removes it.',
                style: _quiet,
              ),
          ],
        ],
        if (!slot.hasPost && kind != ImageKind.photo) ...<Widget>[
          const SizedBox(height: 8),
          Text('Write the post first — then make its image.', style: _quiet),
        ],
        if (!slot.hasPost && kind == ImageKind.photo) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            'Add your photo now and the image is made when the post is '
            'written.',
            style: _quiet,
          ),
        ],
        _Note(slotIndex: widget.slotIndex, work: SlotWork.photo),
        _Note(slotIndex: widget.slotIndex, work: SlotWork.image),
      ],
    );
  }
}

/// A consent box in its tile, the whole tile its tap target — the kit's
/// check row on glass.
class TickBox extends StatelessWidget {
  const TickBox({
    required this.checked,
    required this.title,
    required this.body,
    required this.onChanged,
    super.key,
  });

  final bool checked;
  final String title;
  final String body;

  /// Null while an action is in flight.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: LandingColors.glass,
      border: Border.all(color: LandingColors.glassLine),
      borderRadius: BorderRadius.circular(18),
    ),
    child: LandingCheckRow(
      label: title,
      description: body,
      value: checked,
      onChanged: onChanged,
    ),
  );
}

/// The week's news post: up to three headlines from the user's field, a pick,
/// and "Find this week's news" / "Refresh". The web's `NewsPicker`.
///
/// Shown only on the week's news day (Friday on odd weeks, Monday on even
/// ones) and only when the day's role is the news role. Hidden when the
/// search is off and the day holds no headlines — there is no button that
/// could only answer "not switched on". Headlines can be picked only while
/// the day is open (no post yet). Each links to its article in the user's
/// browser; the app never fetches it.
class NewsPicker extends ConsumerWidget {
  const NewsPicker({required this.slotIndex, super.key});

  final int slotIndex;

  /// Whether [slot] at [dayIndex] is its week's news day. `isNewsDaySlot`.
  static bool isNewsDay(PlanSlot slot, int weekNumber, int dayIndex) {
    final ({int dayIndex, String formatId, PostRole role}) day = newsDayFor(
      weekNumber,
    );
    return day.dayIndex == dayIndex &&
        slot.isPublishable &&
        slot.role == day.role;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WeekPlan? plan = ref.watch(plannerControllerProvider).value?.plan;
    final PlanSlot? slot = plan?.posts.elementAtOrNull(slotIndex);
    if (plan == null ||
        slot == null ||
        !NewsPicker.isNewsDay(slot, plan.weekNumber, slotIndex)) {
      return const SizedBox.shrink();
    }

    final SlotNews? news = slot.news;
    final NewsStatus status =
        ref.watch(plannerNewsStatusProvider).value ?? NewsStatus.off;
    if (news == null && !status.enabled) return const SizedBox.shrink();

    final ({int dayIndex, String formatId, PostRole role}) day = newsDayFor(
      plan.weekNumber,
    );
    final String formatName =
        formatInfo(day.formatId)?.name.toLowerCase() ?? 'post';
    final bool open = slot.isOpen;
    final bool canSearch = open && status.enabled;
    final bool busy =
        ref.watch(plannerBusyProvider)[slotIndex]?.contains(SlotWork.news) ??
        false;
    final PlannerController planner = ref.read(
      plannerControllerProvider.notifier,
    );
    final int? chosen = news?.chosenIndex;
    final NewsCandidate? chosenItem = news?.chosen;
    final bool stale =
        chosenItem != null && !chosenItem.isUsable(news!.fetchedAt);
    final String when = status.entitled
        ? (day.dayIndex == 4
              ? ' — we look on Wednesday'
              : ' — we look with Saturday’s plan')
        : '';

    return Semantics(
      container: true,
      label: "This week's news post",
      child: LandingPanel(
        tone: PanelTone.ink,
        radius: 22,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'This week’s news post',
              style: LandingType.display(17, em: -0.02, height: 1.3),
            ),
            const SizedBox(height: 4),
            Text(
              day.dayIndex == 4
                  ? 'An $formatName on fresh news from your field: the news, '
                        'your position, one reason from your work.'
                  : 'A news-led $formatName: the news, what it means for your '
                        'readers, three takeaways to save.',
              style: LandingType.body(
                14,
                height: 1.45,
                color: LandingColors.ink62,
              ),
            ),
            if (news == null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'We find up to three headlines from your field, from the last '
                '$newsRecencyDays days${canSearch ? when : ''}. Pick one and '
                'the post is written around it. With none, this day keeps its '
                'usual format.',
                style: _quiet,
              ),
            ] else if (news.candidates.isEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'No fresh headline from your field this week, so this day '
                'keeps its usual format.',
                style: _quiet,
              ),
            ] else ...<Widget>[
              if (open) ...<Widget>[
                const SizedBox(height: 8),
                Text('No pick means the first one.', style: _quiet),
              ],
              const SizedBox(height: 12),
              for (int i = 0; i < news.candidates.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _Headline(
                    item: news.candidates[i],
                    selected: chosen == i,
                    onSelect: open && !busy && i != chosen
                        ? () => _runAction(context, () => planner.pickNews(i))
                        : null,
                    onOpen: () =>
                        openLinkAndReport(context, ref, news.candidates[i].url),
                  ),
                ),
              Text(
                'The post says only what the article says, names the '
                'publisher, and carries no link.',
                style: _quiet,
              ),
            ],
            if (stale) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'This headline is over $newsUsableDays days old, so the post '
                'will use its usual format.${canSearch ? ' Refresh for fresh news.' : ''}',
                style: LandingType.body(
                  13,
                  height: 1.45,
                  color: LandingColors.xp,
                ),
              ),
            ],
            if (canSearch) ...<Widget>[
              const SizedBox(height: 12),
              GhostButton(
                label: busy
                    ? 'Looking for this week’s news…'
                    : news == null
                    ? 'Find this week’s news'
                    : news.candidates.isEmpty
                    ? 'Look again'
                    : 'Find newer news',
                icon: LandingIcons.search,
                expand: true,
                busy: busy,
                onPressed: busy
                    ? null
                    : () => _runAction(context, planner.findNews),
              ),
            ],
            _Note(slotIndex: slotIndex, work: SlotWork.news),
          ],
        ),
      ),
    );
  }
}

/// One headline: a radio (the whole tile), its title, source and date, its
/// summary, and "Read the article".
class _Headline extends StatelessWidget {
  const _Headline({
    required this.item,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
  });

  final NewsCandidate item;
  final bool selected;

  /// Null once the day is written, or while a pick is saving.
  final VoidCallback? onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    enabled: onSelect != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelect,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0x1AB8B0FF) : LandingColors.glass,
          border: Border.all(
            color: selected ? LandingColors.lavender : LandingColors.glassLine,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? LandingColors.lavender
                      : LandingColors.fieldLine,
                  width: 2,
                ),
              ),
              child: selected
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: LandingColors.lavender,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  if (item.meta.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      item.meta,
                      style: LandingType.mono(12, color: LandingColors.ink55),
                    ),
                  ],
                  if (item.summary.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      item.summary,
                      style: LandingType.body(
                        14,
                        height: 1.45,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ],
                  Semantics(
                    link: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onOpen,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: LandingSize.hit,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: 1,
                          child: Text(
                            'Read the article',
                            style: LandingType.body(14, weight: FontWeight.w700)
                                .copyWith(
                                  decoration: TextDecoration.underline,
                                  decorationColor: LandingColors.white,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
