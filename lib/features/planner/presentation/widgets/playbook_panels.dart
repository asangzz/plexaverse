import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/platform/image_picking.dart';
import '../../../../core/router/zave_routes.dart';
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
import '../../../settings/application/settings_controllers.dart'
    show consentControllerProvider;
import '../../../settings/domain/settings_repository.dart'
    show ConsentLedger, ConsentPurposeState;
import '../month/month_model.dart' show slotFormatOf, slotImageKindOf;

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

/// "Teach · Numbered steps · Designed card", then what the role is for and
/// the format's one line, and — when the story day fell back for want of a
/// real story — the box that says so with the way to add one. The web's
/// `FormatInfo` (components/planner/FormatInfo.tsx). Shown on a playbook day
/// only.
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
    final PostFormatInfo? format = slotFormatOf(slot);
    final PostRole? role = slot.role;
    if (format == null || !slot.isNewShape) return const SizedBox.shrink();
    final ImageKind? kind = slotImageKindOf(slot);
    final TextStyle quiet = LandingType.body(
      15,
      height: 1.5,
      color: LandingColors.ink55,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text.rich(
          TextSpan(
            style: LandingType.body(
              15,
              height: 1.5,
              color: LandingColors.white,
            ),
            children: <InlineSpan>[
              if (role != null) ...<InlineSpan>[
                TextSpan(
                  text: role.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' · ', style: quiet),
              ],
              TextSpan(
                text: format.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (kind != null)
                TextSpan(
                  text:
                      ' · ${kind == ImageKind.aiPoster && !posterDay ? 'Designed card' : kind.label}',
                  style: quiet,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: LandingType.body(
              14,
              height: 1.65,
              color: LandingColors.ink62,
            ),
            children: <InlineSpan>[
              if (role != null)
                TextSpan(
                  text: '${rolePurpose(role)}. ',
                  style: TextStyle(
                    color: LandingColors.white.withValues(alpha: 0.8),
                  ),
                ),
              TextSpan(text: format.oneLine),
            ],
          ),
        ),
        if (slot.formatFellBack) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            decoration: BoxDecoration(
              color: LandingColors.white.withValues(alpha: 0.06),
              border: Border.all(
                color: LandingColors.white.withValues(alpha: 0.1),
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'No real story on file yet, so this day uses a '
                  '${format.name.toLowerCase()} post instead. We never '
                  'invent one.',
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.white.withValues(alpha: 0.8),
                  ),
                ),
                LandingTextLink(
                  label: 'Add a real story to unlock story posts',
                  size: 14,
                  weight: FontWeight.w700,
                  color: LandingColors.white,
                  padding: EdgeInsets.zero,
                  onPressed: () =>
                      GoRouter.of(context).push(ZaveRoutes.persona),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// "Written from `headline` Source · 3 Dec" under a written news post — the
/// web's `NewsSourceLine`. Only on the week's news day, while the post is
/// still in the news format its pick was written in.
class NewsSourceLine extends ConsumerWidget {
  const NewsSourceLine({
    required this.slot,
    required this.weekNumber,
    required this.dayIndex,
    super.key,
  });

  final PlanSlot slot;
  final int weekNumber;
  final int dayIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SlotNews? news = slot.news;
    final NewsCandidate? chosen = news?.chosen;
    if (!NewsPicker.isNewsDay(slot, weekNumber, dayIndex) ||
        news == null ||
        chosen == null ||
        slot.formatId != news.formatId) {
      return const SizedBox.shrink();
    }
    final String meta = <String?>[
      chosen.source.isEmpty ? null : chosen.source,
      _newsDay(chosen.publishedAt),
    ].whereType<String>().join(' · ');
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: <Widget>[
        Text(
          'Written from',
          style: LandingType.body(13, height: 1.6, color: LandingColors.ink62),
        ),
        LandingTextLink(
          label: chosen.title,
          size: 13,
          weight: FontWeight.w600,
          color: LandingColors.white,
          padding: EdgeInsets.zero,
          onPressed: () => openLinkAndReport(context, ref, chosen.url),
        ),
        if (meta.isNotEmpty)
          Text(meta, style: LandingType.mono(12, color: LandingColors.ink62)),
      ],
    );
  }
}

/// "3 Dec" from an ISO day (the web's `formatDay`), or null.
String? _newsDay(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  final DateTime? d = DateTime.tryParse(
    iso.length == 10 ? '${iso}T00:00:00Z' : iso,
  );
  if (d == null) return null;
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
  final DateTime u = d.toUtc();
  return '${u.day} ${months[u.month - 1]}';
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

/// The day's image, by the format's image kind — the web's `SlotImageStep`
/// (components/planner/SlotImageStep.tsx):
///
///   photo                the format's photo ask → upload a photo → either
///                        OpenAI makes an image from it (needs the tick:
///                        `photo_reference` consent) or it is used as it is
///   quote_card/text_card a card printed from the post — no model
///   ai_poster            a company page: its AI poster, in the style picked
///                        here (with the admin switch `company_auto_ai_poster`
///                        off the designed card leads and the poster is the
///                        second button). Anyone else: the free designed
///                        card, with no poster in sight.
///
/// Any kind may use a photo as it is instead; only the photo kind asks for
/// one. A day with no format — a SLAY day, or one planned before the playbook
/// week, with an image — gets the web's `FormatlessImageStep`: one button
/// through the same planner image route.
///
/// The photo is kept privately on the server; this widget only ever holds
/// the 10-minute preview link of a photo uploaded this session. The image
/// itself is drawn above, in the day's sheet.
class SlotImageStep extends ConsumerStatefulWidget {
  const SlotImageStep({required this.slotIndex, this.onCreated, super.key});

  final int slotIndex;

  /// Called once an image was made here.
  final VoidCallback? onCreated;

  @override
  ConsumerState<SlotImageStep> createState() => _SlotImageStepState();
}

class _SlotImageStepState extends ConsumerState<SlotImageStep> {
  /// The user's tick on "send this photo to OpenAI". Never sent unasked.
  bool _consentTicked = false;

  /// The server (or a press without the tick) asked for the box: it shows
  /// even when a consent is on file.
  bool _consentAsked = false;

  /// "Use a photo of mine instead" on a poster or card day.
  bool _usePhotoInstead = false;

  /// A company page's poster style picked on this step (null: the day's,
  /// else the company's default — and none is sent).
  String? _pickedStyle;

  Future<void> _pick() async {
    final PlannerNotes notes = ref.read(plannerNotesProvider.notifier);
    notes.clear(widget.slotIndex, SlotWork.photo);
    final ImagePickResult picked = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    switch (picked) {
      case ImagePickCancelled():
        return;
      case ImagePickFailure(:final String? message):
        notes.say(
          widget.slotIndex,
          SlotWork.photo,
          message ?? 'Could not upload the photo.',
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

  Future<void> _make(SlotImageMode mode, {required bool consentOnFile}) async {
    if (mode == SlotImageMode.reference && !consentOnFile && !_consentTicked) {
      setState(() => _consentAsked = true);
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
    try {
      await ref
          .read(plannerControllerProvider.notifier)
          .makeImage(
            widget.slotIndex,
            mode,
            consent: mode == SlotImageMode.reference && _consentTicked,
            posterStyle: mode == SlotImageMode.poster ? _pickedStyle : null,
          );
      widget.onCreated?.call();
    } on PlannerActionFailure catch (e) {
      final refusal = e.refusal;
      if (refusal != null && mounted) {
        await PlanLimitSheet.show(context, refusal);
      } else if (e.code == 'CONSENT_REQUIRED' && mounted) {
        setState(() {
          _consentAsked = true;
          _consentTicked = false;
        });
      }
    } on Object {
      // The controller already wrote the note.
    }
  }

  @override
  Widget build(BuildContext context) {
    final PlannerState? state = ref.watch(plannerControllerProvider).value;
    final PlanSlot? slot = state?.plan?.posts.elementAtOrNull(widget.slotIndex);
    if (slot == null) return const SizedBox.shrink();
    final PlannerImageDefaults defaults =
        state?.imageDefaults ?? const PlannerImageDefaults();
    final Set<SlotWork> working =
        ref.watch(plannerBusyProvider)[widget.slotIndex] ?? const <SlotWork>{};
    final SlotImageMode? pending = ref.watch(
      plannerImageAskedProvider.select(
        (Map<int, SlotImageMode> m) => m[widget.slotIndex],
      ),
    );
    final bool uploading = working.contains(SlotWork.photo);
    final bool busy = uploading || working.contains(SlotWork.image);
    final bool noPost = !slot.hasPost;
    final bool hasImage =
        (slot.fullImageUrl ?? slot.previewImageUrl ?? '').isNotEmpty;
    final String style = resolvePosterStyle(
      _pickedStyle,
      slot.posterStyle,
      defaults.defaultPosterStyle,
    );
    final bool consentOnFile = _consentOnFile();

    Widget button(
      SlotImageMode mode,
      String label, {
      required bool primary,
      required bool disabled,
      String pendingLabel = 'Creating…',
    }) {
      final bool asking = pending == mode;
      final VoidCallback? onPressed = disabled
          ? null
          : () => _make(mode, consentOnFile: consentOnFile);
      return primary
          ? PrimaryButton(
              label: asking ? pendingLabel : label,
              icon: LandingIcons.sparkle,
              expand: true,
              busy: asking,
              onPressed: onPressed,
            )
          : GhostButton(
              label: asking ? pendingLabel : label,
              icon: mode == SlotImageMode.asIs ? null : LandingIcons.sparkle,
              expand: true,
              busy: asking,
              onPressed: onPressed,
            );
    }

    final List<Widget> notes = <Widget>[
      if (noPost) ...<Widget>[
        const SizedBox(height: 8),
        Text('Generate the post first — then make its image.', style: _quiet),
      ],
      _Note(slotIndex: widget.slotIndex, work: SlotWork.photo),
      _Note(slotIndex: widget.slotIndex, work: SlotWork.image),
    ];

    // ── A day with no format: one button through the planner route ──────
    if (!slot.isNewShape) {
      final bool posterFirst =
          defaults.companyPage && defaults.aiPosterByDefault;
      final SlotImageMode mode = posterFirst
          ? SlotImageMode.poster
          : SlotImageMode.card;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            posterFirst
                ? 'A portrait poster drawn from this post, in your page’s style.'
                : defaults.companyPage
                ? 'A card designed from this post. Free, not counted. Or an AI '
                      'poster in your page’s style, counted as one image.'
                : 'A card designed from this post. Free, not counted.',
            style: _small,
          ),
          if (defaults.companyPage) ...<Widget>[
            const SizedBox(height: 12),
            PosterStyleChoice(
              value: style,
              enabled: !busy,
              onChanged: (String id) => setState(() => _pickedStyle = id),
            ),
          ],
          const SizedBox(height: 12),
          button(
            mode,
            posterFirst
                ? (hasImage ? 'Create a new poster' : 'Create poster')
                : (hasImage ? 'Create the card again' : 'Create card'),
            primary: true,
            disabled: busy || noPost,
          ),
          if (defaults.companyPage && !posterFirst) ...<Widget>[
            const SizedBox(height: 8),
            button(
              SlotImageMode.poster,
              'Create an AI poster',
              primary: false,
              disabled: busy || noPost,
            ),
          ],
          ...notes,
        ],
      );
    }

    // ── A playbook day ───────────────────────────────────────────────────
    final ImageKind kind = slotImageKindOf(slot) ?? ImageKind.textCard;
    final bool posterOffered =
        kind == ImageKind.aiPoster && defaults.companyPage;
    final bool poster = posterOffered && defaults.aiPosterByDefault;
    final bool designedCard = kind == ImageKind.aiPoster && !poster;
    final bool showPhoto = kind == ImageKind.photo || _usePhotoInstead;
    final String? previewUrl = ref.watch(
      plannerPhotoPreviewsProvider.select(
        (Map<int, String> m) => m[widget.slotIndex],
      ),
    );
    final bool hasPhoto = previewUrl != null || slot.hasReferencePhoto;
    final SlotImageMode primaryMode = poster
        ? SlotImageMode.poster
        : kind == ImageKind.photo
        ? SlotImageMode.reference
        : SlotImageMode.card;
    final String primaryLabel = poster
        ? (hasImage ? 'Create a new poster' : 'Create poster')
        : kind == ImageKind.photo
        ? 'Create image from my photo'
        : hasImage
        ? 'Create the card again'
        : 'Create card';
    final String? uploadedOn = _photoDay(slot.rawReferencePhoto?['uploadedAt']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const LandingIcon(
              LandingIcons.image,
              size: 13,
              color: LandingColors.lavender,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'IMAGE · ${(kind == ImageKind.aiPoster && !poster ? 'Designed card' : kind.label).toUpperCase()}',
                  style: LandingType.mono(
                    12,
                    weight: FontWeight.w600,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (kind == ImageKind.photo)
          Text(
            photoAsk(slot.formatSpec?.photoGuide),
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        if (poster)
          Text(
            'A portrait poster drawn from this post, in your page’s style.',
            style: _small,
          ),
        if (designedCard)
          Text(
            'A card designed from this post. Free, not counted.'
            '${posterOffered ? ' Or an AI poster in your page’s style, counted as one image.' : ''}',
            style: _small,
          ),
        if (kind == ImageKind.quoteCard || kind == ImageKind.textCard)
          Text(
            '${kind == ImageKind.quoteCard ? 'The post’s quote, printed on a clean card.' : 'The post’s key line, printed on a clean card.'} '
            'No AI image involved.',
            style: _small,
          ),
        if (showPhoto) ...<Widget>[
          if (previewUrl != null && !hasImage)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Semantics(
                        image: true,
                        label: 'Your photo',
                        child: CachedNetworkImage(
                          imageUrl: previewUrl,
                          fit: BoxFit.cover,
                          errorWidget: (BuildContext _, String _, Object _) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (previewUrl == null && slot.hasReferencePhoto)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: <Widget>[
                  const LandingIcon(
                    LandingIcons.check,
                    size: 11,
                    color: LandingColors.live,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Your photo is added${uploadedOn == null ? '' : ' ($uploadedOn)'}',
                      style: LandingType.mono(12, color: LandingColors.live),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          GhostButton(
            label: uploading
                ? 'Uploading…'
                : hasPhoto
                ? 'Change photo'
                : 'Upload a photo',
            icon: LandingIcons.image,
            expand: true,
            busy: uploading,
            onPressed: busy ? null : _pick,
          ),
        ],
        // Only once the post exists: before it, the only image made is the
        // automatic one, which carries no tick.
        if (kind == ImageKind.photo &&
            !noPost &&
            (_consentAsked || !consentOnFile)) ...<Widget>[
          const SizedBox(height: 12),
          TickBox(
            checked: _consentTicked,
            label: photoConsentText,
            onChanged: (bool v) {
              setState(() => _consentTicked = v);
              ref
                  .read(plannerNotesProvider.notifier)
                  .clear(widget.slotIndex, SlotWork.image);
            },
          ),
        ],
        if (kind == ImageKind.photo &&
            consentOnFile &&
            !_consentAsked) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Your photo is sent to OpenAI to create the image. We keep the '
            'original for 30 days.',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
        ],
        if (kind == ImageKind.photo && noPost && !consentOnFile) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Your photo is used as it is. Once the post is written you can '
            'have an image made from it.',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
        ],
        if (posterOffered && !_usePhotoInstead) ...<Widget>[
          const SizedBox(height: 12),
          PosterStyleChoice(
            value: style,
            enabled: !busy,
            onChanged: (String id) => setState(() => _pickedStyle = id),
          ),
        ],
        const SizedBox(height: 12),
        button(
          primaryMode,
          primaryLabel,
          primary: true,
          disabled: busy || noPost || (kind == ImageKind.photo && !hasPhoto),
        ),
        if (posterOffered && !poster && !_usePhotoInstead) ...<Widget>[
          const SizedBox(height: 8),
          button(
            SlotImageMode.poster,
            'Create an AI poster',
            primary: false,
            disabled: busy || noPost,
          ),
        ],
        if (showPhoto) ...<Widget>[
          const SizedBox(height: 8),
          button(
            SlotImageMode.asIs,
            'Use my photo as it is',
            primary: false,
            disabled: busy || noPost || !hasPhoto,
            pendingLabel: 'Saving…',
          ),
        ],
        if (kind != ImageKind.photo && !_usePhotoInstead)
          Center(
            child: LandingTextLink(
              label: 'Use a photo of mine instead',
              size: 12,
              color: LandingColors.lavender,
              onPressed: () => setState(() => _usePhotoInstead = true),
            ),
          ),
        ...notes,
      ],
    );
  }

  /// A current `photo_reference` yes on file — the web's `consentOnFile`.
  /// Unknown (still loading, or the read failed) reads as none: the box is
  /// asked, never skipped.
  bool _consentOnFile() {
    if (_consentAsked) return false;
    final ConsentLedger? ledger = ref.watch(consentControllerProvider).value;
    final ConsentPurposeState? row = ledger?.purposes
        .where((ConsentPurposeState p) => p.purpose == 'photo_reference')
        .firstOrNull;
    return row != null && row.granted && !row.stale;
  }
}

/// "3 Dec" from the photo's `uploadedAt`, or null.
String? _photoDay(Object? iso) {
  if (iso is! String) return null;
  final DateTime? d = DateTime.tryParse(iso);
  if (d == null) return null;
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
  final DateTime l = d.toLocal();
  return '${l.day} ${months[l.month - 1]}';
}

TextStyle get _small =>
    LandingType.body(12.5, height: 1.6, color: LandingColors.ink62);

/// "Poster style" and a company page's nine looks — the web's `StyleChoice`
/// (PosterStylePicker, compact). Untouched, it shows the day's own style,
/// else the company's default.
class PosterStyleChoice extends StatelessWidget {
  const PosterStyleChoice({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.label = 'Poster style',
    this.showHeading = true,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  /// What the group is called for a screen reader.
  final String label;

  /// "Poster style" above the chips; off where the caller says it itself.
  final bool showHeading;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      if (showHeading) ...<Widget>[
        Text(
          'Poster style',
          style: LandingType.mono(12, color: LandingColors.ink62),
        ),
        const SizedBox(height: 8),
      ],
      Semantics(
        label: label,
        container: true,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final PosterStyleOption o in kPosterStyles)
              LandingPressable(
                onTap: enabled ? () => onChanged(o.id) : null,
                enabled: enabled,
                semanticLabel:
                    '${o.label}. ${o.blurb}${o.id == value ? '. Selected' : ''}',
                builder: (BuildContext context, bool pressed) => Container(
                  constraints: const BoxConstraints(minHeight: LandingSize.hit),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: o.id == value
                        ? LandingColors.white
                        : pressed
                        ? LandingColors.ghostHover
                        : LandingColors.glass,
                    border: Border.all(
                      color: o.id == value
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
                        color: o.id == value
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
        kPosterStyles.firstWhere((PosterStyleOption o) => o.id == value).blurb,
        style: _quiet,
      ),
    ],
  );
}

/// A consent box in its tile, the whole tile its tap target — the kit's
/// check row on glass. [label] is the consent's own words.
class TickBox extends StatelessWidget {
  const TickBox({
    required this.checked,
    required this.label,
    required this.onChanged,
    super.key,
  });

  final bool checked;
  final String label;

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
    child: LandingCheckRow(label: label, value: checked, onChanged: onChanged),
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
