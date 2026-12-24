import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../pricing/application/pricing_controller.dart'
    show planAllowancesProvider;
import '../../../pricing/domain/allowance.dart';
import '../../../posts/application/post_library_controllers.dart'
    show postDetailProvider;
import '../../../posts/domain/library_post.dart';
import '../../application/planner_extras_controllers.dart';
import '../../domain/plan_slot.dart';
import '../../domain/planner_repository.dart';
import '../../domain/post_formats.dart';
import '../../domain/weekly_article.dart';
import 'month_model.dart';
import 'month_parts.dart';

/// The month's cards (LandingPlanner; the web's `MonthCards.tsx`): one
/// 326 × 584 panel per working day — a post, the week's newsletter, or a
/// video day of an older week.

/// "3 of 14 posts left this week" — the web's PlannerClient `allowanceLine`.
/// Null without a live, metered post row.
String? postAllowanceLine(AllowanceTable? table) {
  if (table == null || !table.live) return null;
  final Allowance? a = table.rows
      .where((Allowance r) => r.key == 'ai_generate_post' && r.enabled)
      .firstOrNull;
  final int? left = a?.remaining;
  if (a == null || left == null) return null;
  return '${left < 0 ? 0 : left} of ${a.limit} ${a.label.toLowerCase()} '
      '${a.period.leftSuffix}';
}

/// A card's chip: its words, its dot and the card's tone.
class MonthChip {
  const MonthChip(this.dot, this.tone);

  final Color dot;
  final PanelTone tone;
}

/// The web's `MONTH_CHIP`.
const Map<MonthState, MonthChip> monthChips = <MonthState, MonthChip>{
  MonthState.unplanned: MonthChip(LandingColors.sky, PanelTone.glass),
  MonthState.noplan: MonthChip(LandingColors.tickOff, PanelTone.ink),
  MonthState.planned: MonthChip(LandingColors.tickOff, PanelTone.glass),
  MonthState.writing: MonthChip(LandingColors.periwinkle, PanelTone.night),
  MonthState.imaging: MonthChip(LandingColors.tickOff, PanelTone.night),
  MonthState.ready: MonthChip(LandingColors.white, PanelTone.night),
  MonthState.held: MonthChip(LandingColors.red, PanelTone.night),
  MonthState.late: MonthChip(LandingColors.xp, PanelTone.night),
  MonthState.approved: MonthChip(LandingColors.live, PanelTone.ink),
  MonthState.posted: MonthChip(LandingColors.live, PanelTone.ink),
  MonthState.missed: MonthChip(LandingColors.tickOff, PanelTone.ink),
  MonthState.failed: MonthChip(LandingColors.red, PanelTone.ink),
};

/// The card's width: 326, or the phone's width less 64.
double monthCardWidth(BuildContext context) =>
    math.min(326, MediaQuery.sizeOf(context).width - 64);

const double monthCardHeight = 584;

/// Where a card sits in the month, and its way to the next one.
class CardPlace {
  const CardPlace({
    required this.ordinal,
    required this.total,
    required this.weekCount,
    required this.prevLabel,
    required this.nextLabel,
    required this.onStep,
  });

  final int ordinal;
  final int total;
  final int weekCount;
  final String? prevLabel;
  final String? nextLabel;
  final ValueChanged<int> onStep;
}

/// Whoever the post goes out as, for the LinkedIn preview.
class PostAuthor {
  const PostAuthor({required this.name, this.imageUrl, this.line});

  final String name;
  final String? imageUrl;

  /// Profession or headline.
  final String? line;
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.day,
    required this.place,
    required this.tone,
    required this.stateLabel,
    required this.children,
  });

  final MonthDay day;
  final CardPlace place;
  final PanelTone tone;
  final String stateLabel;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label:
        '${place.ordinal} of ${place.total}: ${dayMonth(day.date)}, '
        '$stateLabel',
    child: SizedBox(
      width: monthCardWidth(context),
      height: monthCardHeight,
      child: LandingPanel(
        tone: tone,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}

String _weekLine(MonthDay day, CardPlace place) =>
    'Week ${day.week.position + 1} of ${place.weekCount} · '
    '${rangeLabel(day.week.sunday, day.week.saturday)}';

// ─── A post day ──────────────────────────────────────────────────────────────

class MonthPostCard extends ConsumerWidget {
  const MonthPostCard({
    required this.day,
    required this.result,
    required this.place,
    required this.author,
    required this.preferredTime,
    required this.now,
    required this.onOpenDetails,
    required this.onWrite,
    required this.onRewrite,
    required this.onApprove,
    required this.onPublish,
    required this.onBackToDraft,
    required this.onEdit,
    this.onAddImage,
    this.heldMessage,
    this.approving = false,
    this.publishing = false,
    this.unapproving = false,
    this.companyPage = false,
    super.key,
  });

  final MonthDay day;
  final MonthStateResult result;
  final CardPlace place;
  final PostAuthor author;
  final String? preferredTime;
  final DateTime now;
  final String? heldMessage;
  final bool approving;
  final bool publishing;
  final bool unapproving;

  /// A company page with AI posters: a poster day's image is its poster;
  /// anyone else's is the designed card.
  final bool companyPage;

  final VoidCallback onOpenDetails;
  final VoidCallback onWrite;
  final VoidCallback onRewrite;
  final VoidCallback onApprove;
  final VoidCallback onPublish;
  final VoidCallback onBackToDraft;
  final ValueChanged<String> onEdit;
  final VoidCallback? onAddImage;

  static const Set<MonthState> _writtenStates = <MonthState>{
    MonthState.ready,
    MonthState.held,
    MonthState.late,
    MonthState.approved,
    MonthState.posted,
    MonthState.failed,
    MonthState.imaging,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlanSlot? slot = day.slot;
    final MonthState state = result.state;
    final String? postId = slot?.postId;
    final bool written =
        postId != null && postId.isNotEmpty && _writtenStates.contains(state);
    final AsyncValue<LibraryPost>? read = written
        ? ref.watch(postDetailProvider(postId))
        : null;
    final LibraryPost? post = read?.value;

    final MonthChip chip = monthChips[state]!;
    final int fixes = reviewFixes(day, state);
    final String chipLabel = fixes > 0
        ? 'Ready · $fixes to fix'
        : monthChipLabel(state);
    final Color chipDot = fixes > 0 ? LandingColors.xp : chip.dot;

    // "N of 14 posts left this week" on a card still to be written (the
    // web's allowanceLine): only from the live table, never the fallback.
    final String? allowanceLine = state == MonthState.planned
        ? postAllowanceLine(ref.watch(planAllowancesProvider).value)
        : null;

    final bool slay = slot?.isSlay ?? false;
    final bool askStory =
        state == MonthState.planned &&
        slay &&
        !(slot?.hasPost ?? false) &&
        slot?.ideaSource == null;
    final String? imageUrl = cardImageUrl(slot, post?.imageUrl);
    final bool textOnly = (slot?.textOnly ?? false) && imageUrl == null;

    final String? when = switch (state) {
      MonthState.posted =>
        post?.publishedAt == null
            ? 'posted'
            : 'posted ${dayMonth(post!.publishedAt!.toLocal())}',
      MonthState.approved => goesOutPhrase(day.date, now),
      MonthState.ready ||
      MonthState.held => writtenPhrase(post?.createdAt, now),
      MonthState.late => 'its time has passed',
      MonthState.planned => 'not written yet',
      MonthState.imaging =>
        written ? writtenPhrase(post?.createdAt, now) : 'writing now',
      MonthState.writing => 'writing now',
      MonthState.unplanned => 'planned ${dayMonth(planDay(day.week))}',
      _ => null,
    };
    final String meta = <String?>[
      roleAndFormat(day),
      if (textOnly) 'Text only',
      when,
    ].where((String? s) => s != null && s.isNotEmpty).join(' · ');
    final String? ideaChip = slay ? ideaSourceChip[slot?.ideaSource] : null;
    final String? shapeName = slay
        ? (slot?.structureName?.trim().isEmpty ?? true
              ? null
              : slot!.structureName!.trim())
        : null;
    final String? second =
        heldMessage != null || state == MonthState.noplan || slay
        ? null
        : partOfNewsletter(day);
    final ImageKind? imageKind = slot == null
        ? null
        : slot.imageKind ??
              (slay
                  ? (ImageKind.parse(slot.rawImageKind) ?? ImageKind.aiPoster)
                  : null);
    final bool lived =
        state == MonthState.posted ||
        state == MonthState.failed ||
        state == MonthState.missed;
    final String poster = imageKind == ImageKind.aiPoster
        ? (companyPage ? 'poster' : 'card')
        : 'image';

    final Widget body;
    if (written) {
      body = _LinkedInPreview(
        day: day,
        author: author,
        text: post?.content,
        loading: read!.isLoading && post == null,
        imageUrl: imageUrl,
        wantsImage:
            slot != null &&
            !textOnly &&
            (slot.isNewShape || slay) &&
            imageKind != null &&
            !lived,
        textOnly: textOnly && !lived,
        imageKind: imageKind,
        imageOnItsWay: state == MonthState.imaging,
        posterWord: poster,
        onOpen: onOpenDetails,
        onAddImage: onAddImage,
      );
    } else {
      final Widget? note = switch (state) {
        MonthState.writing || MonthState.imaging => DashedNote(
          glyph: MonthGlyphs.imageWait,
          title: state == MonthState.imaging
              ? 'Image on its way'
              : 'Writing it now',
          body: state == MonthState.imaging
              ? 'Plexa is making the $poster. You can approve the post once '
                    'it is in.'
              : 'Plexa is writing this post. It shows here, as it reads on '
                    'LinkedIn, when it is done.',
        ),
        MonthState.noplan => const DashedNote(
          glyph: MonthGlyphs.calendar,
          title: 'No plan this week',
          body: 'This week had no content plan.',
        ),
        MonthState.unplanned => DashedNote(
          glyph: MonthGlyphs.calendar,
          title: 'Planned with its week',
          body:
              'Plexa plans this week on ${dayMonth(planDay(day.week))}, from '
              'topics that help your readers and the stories you add that '
              'week. Its posts are written once it is planned.',
        ),
        MonthState.planned when askStory =>
          isStoryDay(slot, day.slotIndex)
              ? const DashedNote(
                  glyph: MonthGlyphs.spark,
                  title: 'No story this week',
                  body:
                      'Plexa writes it from your field and experience. Nothing '
                      'is made up. Add a story in Write for a stronger post.',
                )
              : const DashedNote(
                  glyph: MonthGlyphs.spark,
                  title: 'From your field',
                  body:
                      'Plexa writes something useful to your readers from your '
                      'field and experience. Nothing is made up.',
                ),
        MonthState.planned when slot != null => DashedNote(
          glyph: MonthGlyphs.spark,
          title: slot.title.isEmpty ? 'Not written yet' : slot.title,
          body: slay && slot.isForReaders
              ? 'Written for your readers: their problem, what helps, one '
                    'step to take, and a question.'
              : slay
              ? 'Written in SLAY: your story, its lesson, one step to take, '
                    'and a question for your readers.'
                    '${slot.ideaLabel == null ? '' : ' From: ${slot.ideaLabel}'}'
              : slotFormatOf(slot)?.oneLine ??
                    (slot.angle.isNotEmpty
                        ? slot.angle.substring(
                            0,
                            math.min(160, slot.angle.length),
                          )
                        : 'Plexa writes it from the week’s plan, in your '
                              'voice.'),
        ),
        MonthState.missed || MonthState.failed when slot != null => DashedNote(
          glyph: MonthGlyphs.spark,
          title: slot.title.isEmpty ? 'Not written' : slot.title,
          body: state == MonthState.missed
              ? 'This day passed without a post.'
              : 'This post did not go out.',
        ),
        _ => null,
      };
      body = note == null
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: note,
            );
    }

    return _CardShell(
      day: day,
      place: place,
      tone: chip.tone,
      stateLabel: stateWords(state),
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Row(
            children: <Widget>[
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LandingChip(label: chipLabel, dot: chipDot),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CardNavButtons(
                prevLabel: place.prevLabel,
                nextLabel: place.nextLabel,
                onStep: place.onStep,
              ),
            ],
          ),
        ),
        CardHeading(
          weekLine: _weekLine(day, place),
          title: dayTime(day.date, preferredTime),
          ordinal: '${place.ordinal} of ${place.total}',
          children: <Widget>[
            const SizedBox(height: 2),
            if (meta.isNotEmpty) _metaText(meta),
            if (second != null) _metaText(second),
            if (ideaChip != null || shapeName != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: <Widget>[
                    if (ideaChip != null)
                      Semantics(
                        label: 'Idea: $ideaChip',
                        excludeSemantics: true,
                        child: _Pill(label: ideaChip, filled: true),
                      ),
                    if (ideaChip != null && shapeName != null)
                      const SizedBox(width: 6),
                    if (shapeName != null)
                      Flexible(
                        child: _Pill(label: 'Shape: $shapeName', filled: false),
                      ),
                  ],
                ),
              ),
            if (heldMessage != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  heldMessage!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(
                    14,
                    weight: FontWeight.w600,
                    lineHeight: 19,
                    color: const Color(0xFFFFB3B5),
                  ),
                ),
              ),
          ],
        ),
        Expanded(
          child: Align(alignment: Alignment.topCenter, child: body),
        ),
        if (allowanceLine != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              allowanceLine,
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ),
        _PostActions(
          day: day,
          result: result,
          approving: approving,
          publishing: publishing,
          unapproving: unapproving,
          onApprove: onApprove,
          onPublish: onPublish,
          onWrite: onWrite,
          onRewrite: onRewrite,
          onBackToDraft: onBackToDraft,
          onOpenDetails: onOpenDetails,
          onEdit: onEdit,
        ),
      ],
    );
  }

  static Widget _metaText(String text) => Text(
    text,
    style: LandingType.body(14, lineHeight: 19, color: LandingColors.ink62),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.filled});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(
      color: filled ? LandingColors.glass : null,
      border: Border.all(color: LandingColors.glassLine),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: LandingType.body(
        12.5,
        weight: filled ? FontWeight.w600 : FontWeight.w400,
        lineHeight: 17,
        color: filled ? LandingColors.white : LandingColors.ink62,
      ),
    ),
  );
}

class _LinkedInPreview extends StatelessWidget {
  const _LinkedInPreview({
    required this.day,
    required this.author,
    required this.text,
    required this.loading,
    required this.imageUrl,
    required this.wantsImage,
    required this.textOnly,
    required this.imageKind,
    required this.imageOnItsWay,
    required this.posterWord,
    required this.onOpen,
    required this.onAddImage,
  });

  final MonthDay day;
  final PostAuthor author;
  final String? text;
  final bool loading;
  final String? imageUrl;
  final bool wantsImage;
  final bool textOnly;
  final ImageKind? imageKind;
  final bool imageOnItsWay;
  final String posterWord;
  final VoidCallback onOpen;
  final VoidCallback? onAddImage;

  static const double _imageHeight = 196;

  Widget _imageBox({required Widget child, bool dashed = false}) => Flexible(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _imageHeight),
      child: SizedBox(
        height: _imageHeight,
        width: double.infinity,
        child: dashed
            ? DashedBox(radius: 14, child: child)
            : Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  border: Border.all(color: LandingColors.glassLine),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: child,
              ),
      ),
    ),
  );

  Widget _waitNote(String words) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const LandingIcon(
          MonthGlyphs.imageWait,
          size: 22,
          color: LandingColors.ink62,
        ),
        const SizedBox(height: 8),
        Flexible(
          child: Text(
            words,
            textAlign: TextAlign.center,
            overflow: TextOverflow.fade,
            style: LandingType.body(
              13.5,
              height: 1.4,
              color: LandingColors.ink62,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ({String text, bool truncated}) preview = previewLines(text ?? '');
    final Widget? image = imageOnItsWay
        ? _imageBox(
            dashed: true,
            child: _waitNote(
              'Plexa is making the $posterWord. You can approve the post '
              'once it is in.',
            ),
          )
        : imageUrl != null
        ? _imageBox(
            child: Semantics(
              image: true,
              label: 'The post’s image for ${dayMonth(day.date)}',
              child: CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorWidget: (BuildContext _, String _, Object _) =>
                    const SizedBox.shrink(),
              ),
            ),
          )
        : wantsImage && onAddImage == null
        ? _imageBox(
            dashed: true,
            child: _waitNote(
              imageKind == ImageKind.photo
                  ? 'It needs your photo. Add it in the post’s details.'
                  : 'No image yet. Make it in the post’s details.',
            ),
          )
        : null;

    final Widget card = LandingPressable(
      onTap: onOpen,
      semanticLabel:
          'Open ${dayMonth(day.date)}’s post: its full text, image and checks',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            border: Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AvatarFace(size: 30, url: author.imageUrl, name: author.name),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          author.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LandingType.body(
                            13.5,
                            weight: FontWeight.w700,
                            lineHeight: 17,
                          ),
                        ),
                        Text(
                          author.line == null
                              ? 'As it reads on LinkedIn'
                              : '${author.line} · as it reads on LinkedIn',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LandingType.body(
                            12,
                            lineHeight: 15,
                            color: LandingColors.ink55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      FractionallySizedBox(
                        widthFactor: 0.92,
                        child: LandingSkeleton(height: 12, radius: 4),
                      ),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.78,
                        child: LandingSkeleton(height: 12, radius: 4),
                      ),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.6,
                        child: LandingSkeleton(height: 12, radius: 4),
                      ),
                    ],
                  ),
                )
              else
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(text: preview.text),
                      if (preview.truncated)
                        const TextSpan(
                          text: ' …more',
                          style: TextStyle(color: LandingColors.ink55),
                        ),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(
                    14,
                    lineHeight: 20,
                    color: LandingColors.ink88,
                  ),
                ),
              if (image != null) ...<Widget>[const SizedBox(height: 8), image],
            ],
          ),
        ),
      ),
    );

    final bool addImage =
        !imageOnItsWay && imageUrl == null && wantsImage && onAddImage != null;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Flexible(child: card),
          if (addImage)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LandingPressable(
                  onTap: onAddImage,
                  semanticLabel: imageKind == ImageKind.photo
                      ? 'Add your photo. Portrait, 4:5'
                      : 'Add an image. Portrait, 4:5',
                  builder: (BuildContext context, bool pressed) =>
                      ExcludeSemantics(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxHeight: _imageHeight,
                          ),
                          child: SizedBox(
                            height: _imageHeight,
                            child: DashedBox(
                              radius: 14,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const LandingIcon(
                                    LandingIcons.image,
                                    color: LandingColors.ink62,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    imageKind == ImageKind.photo
                                        ? 'Add your photo'
                                        : 'Add an image',
                                    style: LandingType.body(
                                      15,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Portrait, 4:5',
                                    style: LandingType.body(
                                      13,
                                      color: LandingColors.ink62,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                ),
              ),
            ),
          if (!imageOnItsWay && imageUrl == null && textOnly)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                constraints: const BoxConstraints(minHeight: LandingSize.hit),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: LandingColors.glass,
                  border: Border.all(color: LandingColors.glassLine),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'No image',
                            style: LandingType.body(
                              14,
                              weight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                          Text(
                            'Text only',
                            style: LandingType.body(
                              13,
                              height: 1.4,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onAddImage != null)
                      LandingPressable(
                        onTap: onAddImage,
                        builder: (BuildContext context, bool pressed) =>
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: LandingSize.hit,
                              ),
                              child: Center(
                                child: Text(
                                  'Add an image',
                                  style:
                                      LandingType.body(
                                        14,
                                        weight: FontWeight.w700,
                                      ).copyWith(
                                        decoration: TextDecoration.underline,
                                        decorationColor: LandingColors.white,
                                      ),
                                ),
                              ),
                            ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PostActions extends StatelessWidget {
  const _PostActions({
    required this.day,
    required this.result,
    required this.approving,
    required this.publishing,
    required this.unapproving,
    required this.onApprove,
    required this.onPublish,
    required this.onWrite,
    required this.onRewrite,
    required this.onBackToDraft,
    required this.onOpenDetails,
    required this.onEdit,
  });

  final MonthDay day;
  final MonthStateResult result;
  final bool approving;
  final bool publishing;
  final bool unapproving;
  final VoidCallback onApprove;
  final VoidCallback onPublish;
  final VoidCallback onWrite;
  final VoidCallback onRewrite;
  final VoidCallback onBackToDraft;
  final VoidCallback onOpenDetails;
  final ValueChanged<String> onEdit;

  @override
  Widget build(BuildContext context) {
    final MonthState state = result.state;
    final PlanSlot? slot = day.slot;
    final String weekday = dayMonth(day.date);
    final String? postId = slot?.postId;

    if (state == MonthState.noplan) return const SizedBox.shrink();

    if (state == MonthState.unplanned) {
      return Row(
        children: <Widget>[
          Flexible(
            child: CardButton(
              look: CardButtonLook.ghostOff,
              label: 'Write the post · from ${dayMonth(planDay(day.week))}',
              glyph: MonthGlyphs.spark,
              textColor: LandingColors.ink55,
              onPressed: null,
            ),
          ),
        ],
      );
    }

    final Widget details = CardButton(
      look: CardButtonLook.quiet,
      label: 'Details',
      onPressed: onOpenDetails,
    );

    if (state == MonthState.planned) {
      // One line, as on the web; two only when it is too narrow for both
      // (large text). Each keeps its own width.
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8,
        children: <Widget>[
          IntrinsicWidth(child: details),
          IntrinsicWidth(
            child: CardButton(
              label: 'Write the post',
              glyph: MonthGlyphs.spark,
              onPressed: onWrite,
            ),
          ),
        ],
      );
    }

    final Widget approveOff = CardButton(
      look: CardButtonLook.ghostOff,
      label: 'Approve',
      glyph: MonthGlyphs.check,
      glyphSize: 17,
      semanticLabel: state == MonthState.imaging
          ? 'Approve — once its image is in'
          : 'Approve — once it is written',
      onPressed: null,
    );
    final Widget? edit = postId == null
        ? null
        : CardButton(
            label: 'Edit',
            glyph: MonthGlyphs.pencil,
            semanticLabel: 'Edit $weekday’s post',
            onPressed: () => onEdit(postId),
          );

    if (state == MonthState.posted ||
        state == MonthState.missed ||
        state == MonthState.failed) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          if (postId != null)
            CardButton(label: 'View post', onPressed: () => onEdit(postId)),
        ],
      );
    }

    if (state == MonthState.writing || state == MonthState.imaging) {
      if (state == MonthState.imaging && postId != null) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const CardButton(
              look: CardButtonLook.quiet,
              label: 'Rewrite',
              glyph: MonthGlyphs.rewrite,
              glyphSize: 17,
              semanticLabel: 'Rewrite — once its image is in',
              onPressed: null,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[?edit, const SizedBox(width: 8), approveOff],
            ),
          ],
        );
      }
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[approveOff],
      );
    }

    final Widget rewrite = CardButton(
      look: CardButtonLook.quiet,
      label: 'Rewrite',
      glyph: MonthGlyphs.rewrite,
      glyphSize: 17,
      onPressed: onRewrite,
    );

    if (state == MonthState.approved) {
      return Row(
        children: <Widget>[
          CardButton(
            look: CardButtonLook.quiet,
            label: unapproving ? 'Moving back…' : 'Back to draft',
            busy: unapproving,
            semanticLabel: unapproving
                ? null
                : 'Back to draft: $weekday’s post waits for your OK again',
            onPressed: onBackToDraft,
          ),
          const Spacer(),
          ?edit,
        ],
      );
    }

    final bool late = state == MonthState.late;
    // Scaled down, never cut, where a large text size makes the three
    // buttons wider than the card.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: monthCardWidth(context) - 32),
        child: IntrinsicWidth(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              rewrite,
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ?edit,
                  const SizedBox(width: 8),
                  if (late)
                    CardButton(
                      label: publishing ? 'Publishing…' : 'Publish now',
                      busy: publishing,
                      semanticLabel: publishing
                          ? null
                          : slot?.status == SlotStatus.approved
                          ? 'Publish $weekday’s post now'
                          : 'Approve and publish $weekday’s post now',
                      onPressed: onPublish,
                    )
                  else
                    CardButton(
                      label: approving ? 'Approving…' : 'Approve',
                      glyph: MonthGlyphs.check,
                      glyphSize: 17,
                      glyphColor: LandingColors.live,
                      busy: approving,
                      semanticLabel: approving
                          ? null
                          : 'Approve $weekday’s post',
                      onPressed: onApprove,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── The newsletter day: the week's hub ──────────────────────────────────────

/// A row of the newsletter's list that opens its card in another month.
class RowOpen {
  const RowOpen(this.label, this.onOpen);

  final String label;
  final VoidCallback onOpen;
}

class NewsletterRow {
  const NewsletterRow(this.row, {this.open});

  final WeekRow row;
  final RowOpen? open;
}

/// Copying the article: true when it reached the clipboard.
typedef CopyArticle = Future<bool> Function();

class MonthNewsletterCard extends ConsumerStatefulWidget {
  const MonthNewsletterCard({
    required this.day,
    required this.place,
    required this.article,
    required this.words,
    required this.rows,
    required this.readyCount,
    required this.approvingWeek,
    required this.noPlan,
    required this.now,
    required this.onApproveWeek,
    required this.onRead,
    required this.onCopy,
    super.key,
  });

  final MonthDay day;
  final CardPlace place;
  final ArticleState? article;

  /// The article's words, once its body is read (0 until then).
  final int words;
  final List<NewsletterRow> rows;
  final int readyCount;

  /// "Approving 2 of 3…" while this week's approve runs.
  final ({int done, int total})? approvingWeek;
  final bool noPlan;
  final DateTime now;
  final VoidCallback onApproveWeek;
  final VoidCallback onRead;
  final CopyArticle onCopy;

  @override
  ConsumerState<MonthNewsletterCard> createState() =>
      _MonthNewsletterCardState();
}

enum _CopyState { idle, copied, failed }

class _MonthNewsletterCardState extends ConsumerState<MonthNewsletterCard> {
  _CopyState _copy = _CopyState.idle;
  Timer? _reset;

  /// "Pick another post" is open.
  bool _picking = false;

  int get _season => widget.day.plan?.season ?? widget.article?.season ?? 1;

  /// "Write it now" / a pick: the write runs on [articleWriteProvider]; a
  /// plan refusal opens the plan sheet, any other failure shows its line.
  Future<void> _write({String? sourcePostId}) async {
    final ArticleWrite write = ref.read(
      articleWriteProvider(widget.day.week.weekNumber, _season).notifier,
    );
    final ArticleWritten? r = await write.write(sourcePostId: sourcePostId);
    if (!mounted) return;
    if (r != null) {
      setState(() => _picking = false);
      return;
    }
    final Object? e = ref
        .read(articleWriteProvider(widget.day.week.weekNumber, _season))
        .error;
    if (e is PlannerActionFailure && e.refusal != null) {
      write.clear();
      await PlanLimitSheet.show(context, e.refusal!);
    }
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _onCopy() async {
    final ArticleState? a = widget.article;
    if (a?.article == null || (a!.isFirstArticle && a.newsletterName == null)) {
      widget.onRead();
      return;
    }
    final bool ok = await widget.onCopy();
    if (!mounted) return;
    setState(() => _copy = ok ? _CopyState.copied : _CopyState.failed);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _copy = _CopyState.idle);
    });
  }

  static const Color _ink = LandingColors.lavenderInk;
  static const Color _inkMuted = Color(0xB80B0830);
  static const Color _rule = Color(0x290B0830);

  @override
  Widget build(BuildContext context) {
    final MonthDay day = widget.day;
    final WeeklyArticle? article = widget.article?.article;
    final bool planned = day.plan != null;
    final bool noPlan = widget.noPlan;
    final bool hasArticle = planned && article != null;
    final bool posted = article?.isPublished ?? false;
    final DateTime today = midnight(widget.now);
    final bool dayPassed = midnight(day.date).isBefore(today);
    final String title = noPlan
        ? 'No newsletter this week'
        : (article?.title.trim().isNotEmpty ?? false)
        ? article!.title.trim()
        : 'This week’s newsletter';
    final String? thesis = article?.thesis?.trim().isNotEmpty ?? false
        ? article!.thesis!.trim()
        : null;
    final DateTime? publishedAt = DateTime.tryParse(
      article?.publishedAt ?? '',
    )?.toLocal();

    final List<WeekRow> rows = <WeekRow>[
      for (final NewsletterRow r in widget.rows) r.row,
    ];
    final List<WeekRow> pending = rows
        .where((WeekRow r) => r.status != 'Approved' && r.status != 'Posted')
        .toList();
    final WeekRow? lastOut = rows.reversed
        .where((WeekRow r) => r.status == 'Posted')
        .firstOrNull;
    final int toWrite = pending
        .where((WeekRow r) => r.status == 'To write')
        .length;
    final String weekLine = noPlan
        ? 'This week had no content plan.'
        : !planned
        ? 'Plexa plans this week on ${dayMonth(planDay(day.week))}.'
        : pending.isEmpty
        ? 'Week approved.'
              '${lastOut == null ? '' : ' ${dayShort(lastOut.day.date)} went out.'}'
        : toWrite > 0
        ? (toWrite == 1
              ? 'One post still to write.'
              : '${_capital(numberWords.elementAtOrNull(toWrite) ?? '$toWrite')}'
                    ' posts still to write.')
        : pending.any((WeekRow r) => r.status == 'Held')
        ? 'Held · fix it on its card.'
        : 'Nothing ready to approve yet.';

    final String handoff = noPlan
        ? 'No newsletter was written for ${dayMonth(day.date)}.'
        : posted
        ? 'You published it'
              '${publishedAt == null ? '' : ' on ${dayMonth(publishedAt)}'}.'
        : article?.isSkipped ?? false
        // The board's "Not this week" card: markable until the week's
        // Saturday.
        ? 'Not counted as published. You can still mark it until '
              '${dayMonth(addDays(day.date, day.date.weekday == DateTime.sunday ? 6 : DateTime.saturday - day.date.weekday))}.'
        : dayPassed && hasArticle
        ? 'Not marked as published yet.'
        : 'You post it on ${dayMonth(day.date)}.';
    final DateTime eve = addDays(day.date, -1);

    final ({int done, int total})? bulk = widget.approvingWeek;
    final ArticleState? state = widget.article;
    final ArticleSourceOption? source = state?.source;
    final List<ArticleSourceOption> choices = <ArticleSourceOption>[
      for (final ArticleSourceOption o
          in state?.sourceOptions ?? const <ArticleSourceOption>[])
        if (o.postId != article?.sourcePostId) o,
    ];
    final AsyncValue<ArticleWritten?> writing = ref.watch(
      articleWriteProvider(day.week.weekNumber, _season),
    );
    final bool writeBusy = writing.isLoading;
    final Object? writeError = writing.error;
    final String? writeMessage =
        writeError is PlannerActionFailure && writeError.refusal == null
        ? (writeError.message ?? 'Couldn’t write the article. Try again.')
        : null;
    final bool canWriteNow = planned && !noPlan && !dayPassed;
    final bool canPick =
        !noPlan && planned && !posted && !dayPassed && choices.isNotEmpty;

    TextStyle ink(double size, {FontWeight weight = FontWeight.w400}) =>
        LandingType.body(size, weight: weight, height: 1.4, color: _ink);

    return _CardShell(
      day: day,
      place: widget.place,
      tone: PanelTone.lavender,
      stateLabel: noPlan ? 'newsletter, no plan' : 'newsletter',
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          child: Row(
            children: <Widget>[
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: _ink),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.words > 0
                          ? 'Newsletter · ${thousands(widget.words)} words'
                          : 'Newsletter',
                      maxLines: 1,
                      softWrap: false,
                      style: LandingType.body(
                        13,
                        weight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CardNavButtons(
                prevLabel: widget.place.prevLabel,
                nextLabel: widget.place.nextLabel,
                onStep: widget.place.onStep,
                onLavender: true,
              ),
            ],
          ),
        ),
        CardHeading(
          weekLine: _weekLine(day, widget.place),
          title: dayMonth(day.date),
          ordinal: '${widget.place.ordinal} of ${widget.place.total}',
          onLavender: true,
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SizedBox(height: 8),
                Text(
                  title,
                  style: LandingType.display(
                    21,
                    em: -0.035,
                    height: 1.12,
                    color: _ink,
                  ),
                ),
                if (thesis != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(thesis, style: ink(14)),
                ],
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: handoff,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (!noPlan)
                        const TextSpan(
                          text: ' LinkedIn can’t publish articles for us.',
                        ),
                    ],
                  ),
                  style: ink(13.5),
                ),
                if (hasArticle &&
                    !noPlan &&
                    article.sourcePostId != null &&
                    source != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    expandsLine(source, day.week.weekNumber),
                    style: ink(13.5),
                  ),
                ],
                if (canPick) ...<Widget>[
                  const SizedBox(height: 4),
                  _pickSource(choices, hasArticle: hasArticle, busy: writeBusy),
                ],
                if (writeMessage != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Semantics(
                    liveRegion: true,
                    child: Text(writeMessage, style: ink(13)),
                  ),
                ],
                if (!noPlan &&
                    planned &&
                    !hasArticle &&
                    !dayPassed) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'It expands your best post of the last 7 days, with your '
                    'numbers.'
                    '${eve.isBefore(today) ? '' : ' Plexa writes it on ${dayMonth(eve)} evening.'}',
                    style: ink(13.5),
                  ),
                ],
                if (rows.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    'Its ${numberWords.elementAtOrNull(rows.length) ?? rows.length}'
                    ' post${rows.length == 1 ? '' : 's'}',
                    style: LandingType.mono(12, lineHeight: 16, color: _ink),
                  ),
                  const SizedBox(height: 2),
                  Semantics(
                    label: 'This week’s posts and where each one stands',
                    container: true,
                    child: Column(
                      children: <Widget>[
                        for (final NewsletterRow r in widget.rows) _row(r),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (widget.readyCount > 0)
          LandingPressable(
            onTap: widget.approvingWeek == null ? widget.onApproveWeek : null,
            enabled: widget.approvingWeek == null,
            builder: (BuildContext context, bool pressed) => Container(
              constraints: const BoxConstraints(minHeight: LandingSize.hit),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: pressed
                    ? const Color(0x290B0830)
                    : const Color(0x140B0830),
                border: Border.all(color: _ink, width: 1.5),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const LandingIcon(MonthGlyphs.check, size: 16, color: _ink),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      bulk != null
                          ? 'Approving ${math.min(bulk.done + 1, bulk.total)} '
                                'of ${bulk.total}…'
                          : 'Approve this week’s ${widget.readyCount} ready '
                                'post${widget.readyCount == 1 ? '' : 's'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(
                        14.5,
                        weight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0x1A0B0830),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (planned && !noPlan && pending.isEmpty) ...<Widget>[
                  const LandingIcon(MonthGlyphs.check, size: 16, color: _ink),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    weekLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LandingType.body(
                      13.5,
                      weight: FontWeight.w700,
                      lineHeight: 18,
                      color: _ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (!hasArticle && canWriteNow)
          InkPill(
            label: writeBusy ? 'Writing it…' : 'Write it now',
            glyph: MonthGlyphs.book,
            semanticLabel: writeBusy
                ? 'Writing the newsletter'
                : 'Write the newsletter now',
            onPressed: writeBusy ? null : () => _write(),
          )
        else
          // Wraps on a narrow card: two pills side by side overflowed it.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              InkPill(
                // Editable until it is published (a published one is frozen).
                label: posted || !hasArticle ? 'Read it' : 'Read and edit',
                glyph: MonthGlyphs.book,
                onPressed: hasArticle ? widget.onRead : null,
              ),
              InkPill(
                label: switch (_copy) {
                  _CopyState.copied => 'Copied',
                  _CopyState.failed => 'Copy blocked',
                  _CopyState.idle => 'Copy text',
                },
                glyph: _copy == _CopyState.copied
                    ? MonthGlyphs.check
                    : MonthGlyphs.copy,
                onPressed: hasArticle ? _onCopy : null,
              ),
            ],
          ),
      ],
    );
  }

  /// "Pick another post" / "Pick the post to expand" (the web's
  /// `PickSourcePost`): this week's and last week's posts that went out or
  /// are approved; a pick rewrites the article from that post.
  Widget _pickSource(
    List<ArticleSourceOption> choices, {
    required bool hasArticle,
    required bool busy,
  }) {
    final int week = widget.day.week.weekNumber;
    final TextStyle link = LandingType.body(
      13.5,
      weight: FontWeight.w700,
      lineHeight: 18,
      color: _ink,
    ).copyWith(decoration: TextDecoration.underline, decorationColor: _ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LandingPressable(
          onTap: busy ? null : () => setState(() => _picking = !_picking),
          enabled: !busy,
          semanticLabel: busy
              ? 'Writing it from that post'
              : hasArticle
              ? 'Pick another post'
              : 'Pick the post to expand',
          builder: (BuildContext context, bool pressed) => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ExcludeSemantics(
                child: Text(
                  busy
                      ? 'Writing it from that post…'
                      : hasArticle
                      ? 'Pick another post'
                      : 'Pick the post to expand',
                  style: link,
                ),
              ),
            ),
          ),
        ),
        if (_picking && !busy)
          Semantics(
            label: 'Posts the article can expand',
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final ArticleSourceOption o in choices)
                  LandingPressable(
                    onTap: () => _write(sourcePostId: o.postId),
                    semanticLabel: sourceOptionLabel(o, week),
                    builder: (BuildContext context, bool pressed) => Container(
                      constraints: const BoxConstraints(
                        minHeight: LandingSize.hit,
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: pressed
                            ? const Color(0x140B0830)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ExcludeSemantics(
                        child: Text(
                          sourceOptionLabel(o, week),
                          style: LandingType.body(
                            13,
                            height: 1.35,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _row(NewsletterRow r) {
    final WeekRow row = r.row;
    final TextStyle status = LandingType.body(
      13.5,
      weight: row.emphasis == RowEmphasis.bold
          ? FontWeight.w700
          : FontWeight.w400,
      lineHeight: 18,
      color: row.emphasis == RowEmphasis.muted ? _inkMuted : _ink,
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _rule)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: dayMonth(row.day.date),
                    style: LandingType.mono(12, lineHeight: 18, color: _ink),
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: row.role,
                    style: LandingType.body(
                      13.5,
                      weight: FontWeight.w700,
                      lineHeight: 18,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          if (r.open case final RowOpen open)
            LandingPressable(
              onTap: open.onOpen,
              semanticLabel: open.label,
              builder: (BuildContext context, bool pressed) => ExcludeSemantics(
                child: Text(
                  row.status,
                  style: status.copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: _ink,
                  ),
                ),
              ),
            )
          else
            Text(row.status, style: status),
        ],
      ),
    );
  }

  static String _capital(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

// ─── A video day (a week planned before 25 Nov 2026) ─────────────────────────

class MonthVideoCard extends StatelessWidget {
  const MonthVideoCard({
    required this.day,
    required this.place,
    required this.onOpenDetails,
    super.key,
  });

  final MonthDay day;
  final CardPlace place;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) => _CardShell(
    day: day,
    place: place,
    tone: PanelTone.ink,
    stateLabel: 'video script',
    children: <Widget>[
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Row(
          children: <Widget>[
            const Flexible(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LandingChip(
                    label: 'Video · script',
                    dot: LandingColors.magenta,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CardNavButtons(
              prevLabel: place.prevLabel,
              nextLabel: place.nextLabel,
              onStep: place.onStep,
            ),
          ],
        ),
      ),
      CardHeading(
        weekLine: _weekLine(day, place),
        title: dayMonth(day.date),
        ordinal: '${place.ordinal} of ${place.total}',
      ),
      Expanded(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: DashedNote(
            glyph: MonthGlyphs.spark,
            title: (day.slot?.title.isNotEmpty ?? false)
                ? day.slot!.title
                : 'A short video for this day',
            body:
                'You film and post this. Its script, beat by beat, is in its '
                'details.',
          ),
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          CardButton(label: 'Open the script', onPressed: onOpenDetails),
        ],
      ),
    ],
  );
}
