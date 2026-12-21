import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/linkedin.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../profile/application/profile_controllers.dart';
import '../../../profile/domain/public_profile_words.dart';
import '../../application/planner_controller.dart';
import '../../application/planner_month.dart';
import '../../domain/planner_extras.dart' show FirstCommentTarget;
import '../../domain/weekly_article.dart';
import '../month/month_model.dart';
import '../month/month_parts.dart' show MonthGlyphs;
import '../widgets/planner_extras_panels.dart';
import 'planner_sheet_frame.dart';

/// "1,240 words · Week 1 of 5": [weekPosition] is 0-based
/// ([MonthWeek.position]), so the first week of the month reads Week 1.
String articleWeekLine({
  required int words,
  required int weekPosition,
  required int weekCount,
}) =>
    '${words > 0 ? '${thousands(words)} words · ' : ''}Week '
    '${weekPosition + 1} of $weekCount';

/// The week's newsletter (LandingPlannerArticle): the article is PREPARED and
/// handed off — LinkedIn has no API for articles — so the page is the steps
/// to put it up at a computer, a reminder, and "I published it".
///
/// Works on the article controller's week, so the page points
/// [plannerWeekProvider] at the article's week before opening it.
class ArticleSheet extends ConsumerStatefulWidget {
  const ArticleSheet({
    required this.weekNumber,
    required this.season,
    required this.date,
    required this.weekPosition,
    required this.weekCount,
    super.key,
  });

  final int weekNumber;
  final int season;

  /// The newsletter's day.
  final DateTime date;

  /// Its 0-based place in the month on screen ([MonthWeek.position]); the
  /// sheet reads "Week {weekPosition + 1} of {weekCount}".
  final int weekPosition;
  final int weekCount;

  @override
  ConsumerState<ArticleSheet> createState() => _ArticleSheetState();
}

class _ArticleSheetState extends ConsumerState<ArticleSheet> {
  bool _marking = false;
  bool _skipping = false;

  void _say(String m) => showLandingToast(context, m);

  Future<String?> _body(ArticleState a) =>
      ref.read(articleControllerProvider.notifier).fetchArticleBody(a);

  Future<void> _copyTitle(WeeklyArticle article) async {
    await Clipboard.setData(ClipboardData(text: article.title));
    if (mounted) _say('Title copied.');
  }

  Future<void> _copyArticle(ArticleState a) async {
    final String? body = await _body(a);
    if (!mounted) return;
    if (body == null || body.isEmpty) {
      _say("The article didn't load, so there was nothing to copy.");
      return;
    }
    await Clipboard.setData(ClipboardData(text: body));
    if (mounted) _say('Article copied — paste it into the editor.');
  }

  Future<void> _openEditor() async {
    final bool opened = await openLinkKeepingClipboard(
      ref,
      linkedInArticleComposerUrl,
    );
    if (!mounted || opened) return;
    _say('Open LinkedIn and start a new article to paste it.');
  }

  /// "Read and edit": the editor while the article is not published, the
  /// read-only page once it is (a published article is frozen).
  Future<void> _read(ArticleState a) async {
    final String? body = await _body(a);
    if (!mounted) return;
    if (body == null) {
      _say("The article didn't load. Try again.");
      return;
    }
    final WeeklyArticle article = a.article!;
    if (article.isPublished) {
      await showPlannerSheet<void>(
        context,
        builder: (BuildContext ctx) => _ArticleRead(
          article: article,
          body: body,
          day: dayMonth(widget.date),
        ),
      );
      return;
    }
    final bool? saved = await showPlannerSheet<bool>(
      context,
      builder: (BuildContext ctx) => ArticleEditSheet(
        title: article.title,
        body: body,
        onSave: (String? title, String? text) => ref
            .read(articleControllerProvider.notifier)
            .saveEdits(title: title, body: text),
      ),
    );
    if (saved != true || !mounted) return;
    ref.invalidate(
      plannerArticleBodyProvider(widget.weekNumber, widget.season),
    );
    ref.invalidate(plannerMonthProvider);
    _say('Saved. Copy it from here when you are at a computer.');
  }

  /// "I published it": the link is optional (LandingPlannerArticle's "Mark
  /// the article as published").
  Future<void> _markPublished() async {
    final String? link = await LandingSheet.show<String>(
      context,
      builder: (BuildContext ctx) => const MarkArticlePublishedSheet(),
    );
    if (link == null || !mounted) return;
    setState(() => _marking = true);
    try {
      await ref
          .read(articleControllerProvider.notifier)
          .markPublished(url: link.isEmpty ? null : link);
      ref.invalidate(plannerMonthProvider);
      if (mounted) _say('Marked as published.');
    } on Object {
      if (mounted) _say('That did not save. Try again.');
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  /// "Not this week": not counted as published; still markable after.
  Future<void> _skip() async {
    setState(() => _skipping = true);
    final String? failure = await ref
        .read(articleControllerProvider.notifier)
        .skipThisWeek();
    if (!mounted) return;
    setState(() => _skipping = false);
    ref.invalidate(plannerMonthProvider);
    if (failure != null) _say(failure);
  }

  Future<void> _nameNewsletter(ArticleState state) async {
    final String? name = await LandingSheet.show<String>(
      context,
      builder: (BuildContext ctx) => _NewsletterNameSheet(
        suggestions:
            state.article?.newsletterNameSuggestions ?? const <String>[],
      ),
    );
    if (name == null) return;
    final String? failure = await ref
        .read(articleControllerProvider.notifier)
        .setNewsletterName(name);
    if (!mounted) return;
    _say(failure ?? 'Saved. Captions will name it from now on.');
  }

  Future<void> _setReminder(ArticleState state) async {
    final DateTime? existing = state.article?.reminderAt();
    if (existing != null) {
      final bool? clear = await LandingSheet.show<bool>(
        context,
        builder: (BuildContext ctx) => LandingSheet(
          title: 'Reminder',
          description:
              'We will nudge you at this time. We cannot post the article for '
              'you — LinkedIn has no API for articles — so this is a reminder '
              'to paste it in yourself.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PrimaryButton(
                label: 'Pick a different time',
                expand: true,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
              const SizedBox(height: 12),
              GhostButton(
                label: 'Clear the reminder',
                expand: true,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
        ),
      );
      if (clear == null || !mounted) return;
      if (clear) {
        await _saveReminder(null);
        return;
      }
    }

    final DateTime now = DateTime.now();
    if (!mounted) return;
    final DateTime? day = await showDatePicker(
      context: context,
      initialDate: existing ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (day == null || !mounted) return;
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: existing == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(existing),
    );
    if (time == null || !mounted) return;
    await _saveReminder(
      DateTime(day.year, day.month, day.day, time.hour, time.minute),
    );
  }

  Future<void> _saveReminder(DateTime? when) async {
    final String? failure = await ref
        .read(articleControllerProvider.notifier)
        .setArticleReminder(when);
    if (!mounted) return;
    _say(
      failure ??
          (when == null ? 'Reminder cleared.' : 'We will nudge you then.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String header = '${dayMonth(widget.date)} · Newsletter';
    final AsyncValue<ArticleState> read = ref.watch(articleControllerProvider);
    final ArticleState? state = read.value;
    final bool ours =
        state != null &&
        state.weekNumber == widget.weekNumber &&
        state.season == widget.season;

    if (!ours || state.article == null) {
      final bool failed = read.hasError && !read.isLoading;
      return PlannerSheetFrame(
        title: header,
        closeLabel: 'Close and go back to the Planner',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: failed || (ours && state.article == null)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        failed
                            ? 'Couldn’t load this week’s article.'
                            : 'No article for this week yet',
                        style: LandingType.h3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      failed
                          ? 'Close this and open it again — nothing has been '
                                'lost.'
                          : 'It is written with the week plan, on Saturday.',
                      style: LandingType.body(
                        15,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                    if (failed) ...<Widget>[
                      const SizedBox(height: 16),
                      GhostButton(
                        label: 'Try again',
                        icon: LandingIcons.retry,
                        onPressed: () =>
                            ref.invalidate(articleControllerProvider),
                      ),
                    ],
                  ],
                )
              : const LandingSkeletonGroup(
                  label: 'Loading the article',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      LandingSkeleton(width: 160, height: 14),
                      SizedBox(height: 14),
                      LandingSkeleton(height: 60),
                      SizedBox(height: 14),
                      LandingSkeleton(height: 260),
                    ],
                  ),
                ),
        ),
      );
    }

    final WeeklyArticle article = state.article!;
    final String? body = ref
        .watch(plannerArticleBodyProvider(widget.weekNumber, widget.season))
        .value;
    final int words = body == null ? 0 : wordCount(body);
    final bool publicProfileOn =
        ref.watch(publicProfileSettingsControllerProvider).value?.published ??
        false;

    return PlannerSheetFrame(
      title: header,
      closeLabel: 'Close and go back to the Planner',
      action: LandingIconButton(
        glyph: article.isPublished ? MonthGlyphs.book : MonthGlyphs.pencil,
        label: article.isPublished
            ? 'Read the article'
            : 'Read and edit the article',
        onPressed: () => _read(state),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ArticleSteps(
              state: state,
              weekLine: articleWeekLine(
                words: words,
                weekPosition: widget.weekPosition,
                weekCount: widget.weekCount,
              ),
              words: words,
              day: widget.date,
              publicProfileOn: publicProfileOn,
              marking: _marking,
              skipping: _skipping,
              onSkip: _skip,
              onCopyTitle: () => _copyTitle(article),
              onCopyArticle: () => _copyArticle(state),
              onOpenEditor: _openEditor,
              onMarkPublished: _markPublished,
              onNameNewsletter: () => _nameNewsletter(state),
              onSetReminder: () => _setReminder(state),
            ),
            // The comment the user posts under the article by hand.
            const SizedBox(height: 16),
            FirstCommentFold(
              kind: FirstCommentTarget.article,
              id: article.id,
              canDraft: !article.isPublished,
            ),
          ],
        ),
      ),
    );
  }
}

/// The newsletter page's content: its title, the hand-off at a computer as
/// four steps, the reminder and "I published it".
class ArticleSteps extends StatelessWidget {
  const ArticleSteps({
    required this.state,
    required this.weekLine,
    required this.words,
    required this.day,
    required this.publicProfileOn,
    required this.onCopyTitle,
    required this.onCopyArticle,
    required this.onOpenEditor,
    required this.onMarkPublished,
    required this.onNameNewsletter,
    required this.onSetReminder,
    this.marking = false,
    this.skipping = false,
    this.onSkip,
    this.now,
    super.key,
  });

  final ArticleState state;

  /// "1,380 words · Week 3 of 5".
  final String weekLine;
  final int words;
  final DateTime day;
  final bool publicProfileOn;
  final bool marking;
  final VoidCallback onCopyTitle;
  final VoidCallback onCopyArticle;
  final VoidCallback onOpenEditor;
  final VoidCallback onMarkPublished;
  final VoidCallback onNameNewsletter;
  final VoidCallback onSetReminder;

  /// "Not this week" is busy.
  final bool skipping;

  /// "Not this week" — offered once the article's day has passed unmarked.
  final VoidCallback? onSkip;

  /// The clock the day-passed states read; null = now.
  final DateTime? now;

  static String _when(DateTime at) =>
      '${dayMonth(at)}, ${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final WeeklyArticle article = state.article!;
    final bool published = article.isPublished;
    final bool skipped = article.isSkipped;
    final DateTime today = midnight(now ?? DateTime.now());
    // The article's day is over and nobody said whether it went out.
    final bool unmarked =
        !published && !skipped && midnight(day).isBefore(today);
    final DateTime? reminder = article.reminderAt();
    final DateTime? publishedAt = DateTime.tryParse(
      article.publishedAt ?? '',
    )?.toLocal();
    final String? linkedinUrl = articleLinkOf(article.publishedUrl);
    final bool needsName = state.isFirstArticle && state.newsletterName == null;
    final TextStyle sub = LandingType.body(
      13,
      height: 1.4,
      color: LandingColors.ink55,
    );
    final TextStyle tag = LandingType.mono(12, color: LandingColors.ink62);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          weekLine,
          style: LandingType.mono(
            13,
            lineHeight: 18,
            color: LandingColors.ink62,
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            article.title,
            style: LandingType.display(28, em: -0.04, height: 1.06),
          ),
        ),
        if (article.thesis case final String thesis
            when thesis.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            thesis.trim(),
            style: LandingType.body(
              15,
              height: 1.5,
              color: LandingColors.ink62,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: published
              ? const LandingChip(label: 'Published', dot: LandingColors.live)
              : skipped
              ? const LandingChip(label: 'Not this week')
              : unmarked
              ? const LandingChip(
                  label: 'Not marked as published',
                  dot: LandingColors.xp,
                )
              : const LandingChip(
                  label: 'Ready to copy into LinkedIn',
                  dot: LandingColors.white,
                ),
        ),
        if (state.newsletterName case final String name) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            '${article.readMinutes} min read · $name',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
        ],
        const SizedBox(height: 14),
        if (published) ...<Widget>[
          if (publishedAt != null) ...<Widget>[
            Text(
              'You marked it on ${dayMonth(publishedAt)} at '
              '${clockLabel(publishedAt)}.',
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
            const SizedBox(height: 12),
          ],
          LandingPanel(
            tone: PanelTone.nightCorner,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 16, 18, 18),
            child: Text(
              'This week’s captions mention it by name, so every post points '
              'back here.',
              style: LandingType.body(
                14,
                height: 1.45,
                color: LandingColors.ink62,
              ),
            ),
          ),
          if (linkedinUrl != null) ...<Widget>[
            const SizedBox(height: 14),
            Center(child: OpenLinkButton(url: linkedinUrl)),
          ],
        ] else if (unmarked || skipped) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              skipped
                  ? 'Not counted as published. You can still mark it until '
                        '${dayMonth(weekEndOf(day))}.'
                  : '${weekdayName(day)} has passed and the article isn’t '
                        'marked. If it went out, mark it so it counts.',
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: marking ? 'Saving…' : 'I published it',
            icon: MonthGlyphs.check,
            expand: true,
            busy: marking,
            onPressed: marking ? null : onMarkPublished,
          ),
          if (publicProfileOn) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              kPublicProfileArticleLine,
              key: const ValueKey<String>('article-public-profile-line'),
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
          if (unmarked && onSkip != null) ...<Widget>[
            const SizedBox(height: 10),
            GhostButton(
              label: 'Not this week',
              expand: true,
              busy: skipping,
              onPressed: skipping ? null : onSkip,
            ),
          ],
        ] else ...<Widget>[
          LandingPanel(
            tone: PanelTone.nightCorner,
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Finish this one at a computer',
                  style: LandingType.body(
                    17,
                    weight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'LinkedIn’s phone app can’t write articles, so Plexaverse '
                  'can’t publish it either. The steps wait here for later.',
                  style: LandingType.body(
                    14,
                    height: 1.45,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
          // The first edition: LinkedIn asks the user to CREATE the
          // newsletter while they publish it. The note stays once a name is
          // recorded — the name is ours; LinkedIn is where it comes to be.
          if (state.isFirstArticle) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: LandingColors.glass,
                border: Border.all(color: LandingColors.glassLine),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: LandingIcon(
                          MonthGlyphs.info,
                          size: 18,
                          color: LandingColors.xp,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'You will need to create a newsletter on LinkedIn '
                          'first.',
                          style: LandingType.body(
                            14,
                            height: 1.45,
                            color: LandingColors.ink88,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (needsName) ...<Widget>[
                    const SizedBox(height: 12),
                    GhostButton(
                      label: 'Name your newsletter',
                      onPressed: onNameNewsletter,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Semantics(
            container: true,
            label: 'Steps',
            child: Column(
              children: <Widget>[
                _Step(
                  n: 1,
                  title: 'Copy the title',
                  sub: Text('Ready', style: sub),
                  trailing: LandingIconButton(
                    glyph: MonthGlyphs.copy,
                    label: 'Copy the title',
                    onPressed: onCopyTitle,
                  ),
                ),
                _Step(
                  n: 2,
                  title: 'Copy the article',
                  sub: Text(
                    words > 0 ? '${thousands(words)} words · ready' : 'Ready',
                    style: sub,
                  ),
                  trailing: LandingIconButton(
                    glyph: MonthGlyphs.copy,
                    label: 'Copy the article',
                    onPressed: onCopyArticle,
                  ),
                ),
                _Step(
                  n: 3,
                  title: 'Open LinkedIn’s article editor',
                  sub: Text('Paste the title, then the article', style: sub),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('Computer', style: tag),
                      const SizedBox(width: 4),
                      LandingIconButton(
                        glyph: LandingIcons.external,
                        tone: LandingIconButtonTone.ghost,
                        label: 'Open LinkedIn’s article editor',
                        onPressed: onOpenEditor,
                      ),
                    ],
                  ),
                ),
                _Step(
                  n: 4,
                  title: 'I published it',
                  sub: Text('Add the link if you like', style: sub),
                  trailing: Text('Not yet', style: tag),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: reminder == null
                ? 'Set a reminder'
                : 'Reminder set for ${_when(reminder)}',
            icon: LandingIcons.clock,
            expand: true,
            size: LandingButtonSize.lg,
            onPressed: onSetReminder,
          ),
          const SizedBox(height: 8),
          Text(
            '${dayMonth(day)} at the time you pick. We can’t publish an '
            'article for you — this reminds you to.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              13,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
          if (publicProfileOn) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              kPublicProfileArticleLine,
              key: const ValueKey<String>('article-public-profile-line'),
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Center(
            child: GhostButton(
              label: marking ? 'Saving…' : 'I published it',
              icon: MonthGlyphs.check,
              busy: marking,
              onPressed: marking ? null : onMarkPublished,
            ),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.n,
    required this.title,
    required this.sub,
    required this.trailing,
  });

  final int n;
  final String title;
  final Widget sub;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: LandingColors.hairline)),
    ),
    child: Row(
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: LandingColors.ghostLine),
          ),
          child: Text(
            '$n',
            style: LandingType.mono(13, color: LandingColors.ink88),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: LandingType.body(
                  15,
                  weight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              sub,
            ],
          ),
        ),
        const SizedBox(width: 12),
        trailing,
      ],
    ),
  );
}

/// The whole article, to read before it goes over.
class _ArticleRead extends StatelessWidget {
  const _ArticleRead({
    required this.article,
    required this.body,
    required this.day,
  });

  final WeeklyArticle article;
  final String body;
  final String day;

  @override
  Widget build(BuildContext context) => PlannerSheetFrame(
    title: '$day · Read it',
    closeLabel: 'Close and go back to the article',
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '${thousands(wordCount(body))} words',
            style: LandingType.mono(13, color: LandingColors.ink62),
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              article.title,
              style: LandingType.display(28, em: -0.04, height: 1.06),
            ),
          ),
          if (article.thesis case final String thesis
              when thesis.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              thesis.trim(),
              style: LandingType.body(
                17,
                weight: FontWeight.w600,
                height: 1.5,
                color: LandingColors.ink88,
              ),
            ),
          ],
          const SizedBox(height: 20),
          LandingPanel(
            tone: PanelTone.night,
            radius: 24,
            padding: const EdgeInsets.all(18),
            child: SelectableText(
              body,
              style: LandingType.body(
                15,
                height: 1.7,
                color: LandingColors.ink88,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Name your newsletter": the first edition creates it on LinkedIn, and the
/// name typed here is what later captions call it.
class _NewsletterNameSheet extends StatefulWidget {
  const _NewsletterNameSheet({required this.suggestions});

  final List<String> suggestions;

  @override
  State<_NewsletterNameSheet> createState() => _NewsletterNameSheetState();
}

class _NewsletterNameSheetState extends State<_NewsletterNameSheet> {
  final TextEditingController _controller = TextEditingController();

  static const int _maxLength = 120;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => LandingSheet(
    title: 'Name your newsletter',
    description:
        'Create it in LinkedIn’s own composer while you publish, then tell us '
        'what you called it. Every later edition goes into the same '
        'newsletter.',
    footer: <Widget>[
      PrimaryButton(
        label: 'Save the name',
        onPressed: _controller.text.trim().isEmpty ? null : _save,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.suggestions.isNotEmpty) ...<Widget>[
          Text('Ideas', style: LandingType.fieldLabel),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String s in widget.suggestions)
                ChipToggle(
                  label: s,
                  pressed: _controller.text.trim() == s,
                  onPressed: () => setState(() {
                    _controller
                      ..text = s
                      ..selection = TextSelection.collapsed(offset: s.length);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        LandingField(
          label: 'Newsletter name',
          controller: _controller,
          placeholder: 'The Onboarding Letter',
          maxLength: _maxLength,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
      ],
    ),
  );
}

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "Thursday".
String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

/// The Saturday that ends [d]'s Sunday-to-Saturday planner week.
DateTime weekEndOf(DateTime d) =>
    addDays(d, d.weekday == 7 ? 6 : 6 - d.weekday);

/// "8:40 pm".
String clockLabel(DateTime at) {
  final int h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '$h:${at.minute.toString().padLeft(2, '0')} '
      '${at.hour < 12 ? 'am' : 'pm'}';
}

/// A link to the article on LinkedIn the user pasted, or null: only an
/// https address on linkedin.com is opened (the web's `linkedinArticleUrl`).
String? articleLinkOf(String? raw) {
  final String text = raw?.trim() ?? '';
  if (text.isEmpty || text.length > 600) return null;
  final Uri? u = Uri.tryParse(text);
  if (u == null || u.scheme != 'https' || u.userInfo.isNotEmpty) return null;
  if (u.hasPort && u.port != 443) return null;
  final String host = u.host.toLowerCase();
  return host == 'linkedin.com' || host.endsWith('.linkedin.com') ? text : null;
}

/// "View on LinkedIn" for a published article with its link.
class OpenLinkButton extends ConsumerWidget {
  const OpenLinkButton({required this.url, super.key});

  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GhostButton(
    label: 'View on LinkedIn',
    icon: LandingIcons.external,
    onPressed: () => openLinkKeepingClipboard(ref, url),
  );
}

/// "Mark the article as published" — pops the link ('' for none), or null
/// on Cancel.
class MarkArticlePublishedSheet extends StatefulWidget {
  const MarkArticlePublishedSheet({super.key});

  @override
  State<MarkArticlePublishedSheet> createState() =>
      _MarkArticlePublishedSheetState();
}

class _MarkArticlePublishedSheetState extends State<MarkArticlePublishedSheet> {
  final TextEditingController _link = TextEditingController();

  /// The link's format problem, checked here before the sheet closes.
  String? _linkProblem;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _mark() {
    final String text = _link.text.trim();
    if (text.isNotEmpty && articleLinkOf(text) == null) {
      setState(
        () => _linkProblem =
            'That isn’t a LinkedIn link. Paste the address from LinkedIn, '
            'or leave it empty.',
      );
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => LandingSheet(
    title: 'Mark the article as published',
    footer: <Widget>[
      PrimaryButton(label: 'Mark as published', onPressed: _mark),
      GhostButton(
        label: 'Cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
    child: LandingField(
      label: 'Link to the article on LinkedIn (optional)',
      controller: _link,
      hint: 'It’s in your browser’s address bar on LinkedIn.',
      error: _linkProblem,
      placeholder: 'https://www.linkedin.com/pulse/…',
      keyboardType: TextInputType.url,
      textInputAction: TextInputAction.done,
      onChanged: (_) {
        if (_linkProblem != null) setState(() => _linkProblem = null);
      },
      onSubmitted: (_) => _mark(),
    ),
  );
}

/// "Read and edit" (LandingPlannerArticle): the title and the whole article,
/// editable in place, with Copy text and Save changes. Pops true once saved.
class ArticleEditSheet extends ConsumerStatefulWidget {
  const ArticleEditSheet({
    required this.title,
    required this.body,
    required this.onSave,
    super.key,
  });

  final String title;
  final String body;

  /// Saves the changed fields (null = unchanged); answers an error sentence
  /// or null.
  final Future<String?> Function(String? title, String? body) onSave;

  @override
  ConsumerState<ArticleEditSheet> createState() => _ArticleEditSheetState();
}

class _ArticleEditSheetState extends ConsumerState<ArticleEditSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.title,
  );
  late final TextEditingController _body = TextEditingController(
    text: widget.body,
  );

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  bool get _changed =>
      _title.text.trim() != widget.title.trim() ||
      _body.text.trim() != widget.body.trim();

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _body.text));
    if (mounted) showLandingToast(context, 'Article copied.');
  }

  Future<void> _save() async {
    final String title = _title.text.trim();
    final String body = _body.text.trim();
    final bool saved = await ref
        .read(articleEditSaveProvider.notifier)
        .run(
          () => widget.onSave(
            title == widget.title.trim() ? null : title,
            body == widget.body.trim() ? null : body,
          ),
        );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ({bool saving, String? error}) save = ref.watch(
      articleEditSaveProvider,
    );
    return _frame(save.saving, save.error);
  }

  Widget _frame(bool saving, String? failure) => PlannerSheetFrame(
    title: 'Read and edit',
    closeLabel: 'Close and go back to the article',
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Read and edit',
              style: LandingType.display(28, em: -0.04, height: 1.06),
            ),
          ),
          const SizedBox(height: 16),
          LandingField(
            label: 'Title',
            controller: _title,
            multiline: true,
            minLines: 1,
            maxLines: 3,
            maxLength: 200,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _body,
            builder: (BuildContext context, TextEditingValue v, _) =>
                LandingField(
                  label: 'The article · ${thousands(wordCount(v.text))} words',
                  controller: _body,
                  multiline: true,
                  minLines: 10,
                  maxLines: 24,
                  onChanged: (_) => setState(() {}),
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'What you copy is what you see here. LinkedIn’s editor can still '
            'change it after you paste.',
            style: LandingType.body(
              13,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
          if (failure case final String e) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                e,
                style: LandingType.body(
                  14,
                  height: 1.45,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: 'Copy text',
                  icon: MonthGlyphs.copy,
                  expand: true,
                  onPressed: _copy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Save changes',
                  expand: true,
                  busy: saving,
                  onPressed: saving || !_changed ? null : _save,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
