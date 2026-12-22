import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/linkedin.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../../profile/application/profile_controllers.dart';
import '../../../profile/domain/public_profile_words.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../application/planner_controller.dart';
import '../../application/planner_month.dart';
import '../../domain/article_blocks.dart';
import '../../domain/planner_extras.dart' show FirstCommentTarget;
import '../../domain/weekly_article.dart';
import '../month/month_parts.dart' show MonthGlyphs;
import '../widgets/planner_extras_panels.dart';
import 'planner_sheet_frame.dart';

/// The fallback that goes with the editor link everywhere it is offered —
/// the web's `MANUAL_ROUTE_STEP` (components/planner/SundayArticlePanel.tsx).
const String manualRouteStep =
    "If that page doesn't open the editor, click “Write article” in the share "
    'box on your LinkedIn home — same editor, two clicks.';

/// The longest newsletter name the panel takes (the web's
/// `MAX_NEWSLETTER_LENGTH`).
const int maxNewsletterLength = 60;

/// The week's newsletter hand-off — the web's `SundayArticlePanel`.
///
/// LinkedIn's API cannot publish an article or create a newsletter, so the
/// article is the one thing the user moves by hand: the body shown readably,
/// Copy title / Copy article, the steps for LinkedIn's editor, a reminder and
/// "I published it". On a first article the newsletter is named here first
/// (Step 1), and everything that hands the article over waits for it.
///
/// Phone adaptations: the copy is plain text (a phone's clipboard carries no
/// HTML, so it never claims the formatting was kept), the editor opens in the
/// browser after its steps instead of the web's split-screen panel, and the
/// reminder's time comes from the phone's own time picker.
///
/// Works on the article controller's week, so the page points
/// [plannerWeekProvider] at the article's week before opening it.
class ArticleSheet extends ConsumerStatefulWidget {
  const ArticleSheet({
    required this.weekNumber,
    required this.season,
    required this.date,
    super.key,
  });

  final int weekNumber;
  final int season;

  /// The newsletter's day — the reminder is for this day.
  final DateTime date;

  @override
  ConsumerState<ArticleSheet> createState() => _ArticleSheetState();
}

enum _Copy { idle, copied, failed }

class _ArticleSheetState extends ConsumerState<ArticleSheet> {
  bool _marking = false;
  bool _titleCopied = false;
  _Copy _copy = _Copy.idle;

  /// The article went onto the clipboard at least once this visit: the
  /// editor's steps then say so (and do not forget it with the button).
  bool _everCopied = false;
  Timer? _titleReset;
  Timer? _copyReset;

  /// Set the moment the name saves, so the panel moves on at once and the
  /// first-edition step stays (LinkedIn still asks to create it).
  String? _savedName;
  bool _naming = false;
  String? _nameNote;
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _titleReset?.cancel();
    _copyReset?.cancel();
    _name.dispose();
    super.dispose();
  }

  Future<bool> _put(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _copyTitle(WeeklyArticle article) async {
    final bool ok = await _put(article.title);
    if (!mounted) return;
    setState(() {
      _titleCopied = ok;
      if (!ok) _copy = _Copy.failed;
    });
    _titleReset?.cancel();
    _titleReset = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _titleCopied = false);
    });
  }

  Future<void> _copyArticle(List<ArticleBlock> blocks) async {
    final bool ok = blocks.isNotEmpty && await _put(blocksToPlain(blocks));
    if (!mounted) return;
    setState(() {
      _copy = ok ? _Copy.copied : _Copy.failed;
      if (ok) _everCopied = true;
    });
    _copyReset?.cancel();
    _copyReset = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _copy = _Copy.idle);
    });
  }

  Future<void> _saveName() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _naming) return;
    setState(() {
      _naming = true;
      _nameNote = null;
    });
    final String? failure = await ref
        .read(articleControllerProvider.notifier)
        .setNewsletterName(name);
    if (!mounted) return;
    setState(() {
      _naming = false;
      if (failure == null) {
        _savedName = name;
      } else {
        _nameNote = failure;
      }
    });
  }

  Future<void> _markPublished() async {
    setState(() => _marking = true);
    try {
      await ref.read(articleControllerProvider.notifier).markPublished();
      ref.invalidate(plannerMonthProvider);
    } on Object {
      if (mounted) {
        showLandingToast(context, 'Failed to mark the article published');
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _openHandoff({required bool firstEdition, String? name}) =>
      LandingSheet.show<void>(
        context,
        builder: (BuildContext ctx) => ArticleHandoffSheet(
          copied: _everCopied,
          firstEdition: firstEdition,
          newsletterName: name,
        ),
      );

  @override
  Widget build(BuildContext context) {
    const String title = 'Your article for this week';
    const String closeLabel = 'Close the article panel';
    final AsyncValue<ArticleState> read = ref.watch(articleControllerProvider);
    final ArticleState? state = read.value;
    final bool ours =
        state != null &&
        state.weekNumber == widget.weekNumber &&
        state.season == widget.season;

    final Widget intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'LinkedIn has no API for articles, so this one goes over by hand. '
          'Copy, paste, publish — two minutes.',
          style: LandingType.body(15, height: 1.5, color: LandingColors.ink62),
        ),
        const SizedBox(height: 12),
        Text(
          'Newsletter · Week ${widget.weekNumber}',
          style: LandingType.mono(14, color: LandingColors.ink50),
        ),
        const SizedBox(height: 16),
      ],
    );

    if (!ours || state.article == null) {
      final bool failed = read.hasError && !read.isLoading;
      return PlannerSheetFrame(
        title: title,
        closeLabel: closeLabel,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              intro,
              if (failed || (ours && state.article == null))
                ArticleEmptyBox(failed: failed)
              else
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: LandingColors.lavender,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Loading the article…',
                          style: LandingType.mono(
                            14,
                            color: LandingColors.ink62,
                          ),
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

    final WeeklyArticle article = state.article!;
    final AsyncValue<String> bodyRead = article.hasBody
        ? AsyncData<String>(article.body)
        : ref.watch(
            plannerArticleBodyProvider(widget.weekNumber, widget.season),
          );
    final List<ArticleBlock> blocks = parseArticleBlocks(bodyRead.value);
    final bool published = article.isPublished;
    // LinkedIn asks for the newsletter on the first article — still true
    // after the name is saved here (the server's flag follows the name).
    final bool firstEdition = state.isFirstArticle || _savedName != null;
    final String? chosen = _savedName ?? state.newsletterName;
    final bool needsNewsletter = chosen == null && firstEdition;
    final bool publicProfileOn =
        ref.watch(publicProfileSettingsControllerProvider).value?.published ??
        false;
    final String? preferredTime = ref
        .watch(preferencesControllerProvider)
        .value
        ?.preferredTime;

    return PlannerSheetFrame(
      title: title,
      closeLabel: closeLabel,
      footer: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.45,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: ArticleActions(
              article: article,
              published: published,
              needsNewsletter: needsNewsletter,
              titleCopied: _titleCopied,
              articleCopied: _copy == _Copy.copied,
              copyFailed: _copy == _Copy.failed,
              publicProfileOn: publicProfileOn,
              marking: _marking,
              reminder: ArticleReminder(
                date: widget.date,
                preferredTime: preferredTime,
                scheduledFor: article.scheduledFor,
              ),
              onCopyTitle: () => _copyTitle(article),
              onCopyArticle: () => _copyArticle(blocks),
              onOpenEditor: () =>
                  _openHandoff(firstEdition: firstEdition, name: chosen),
              onMarkPublished: _markPublished,
              onDone: () => Navigator.of(context).maybePop(),
              firstComment: FirstCommentFold(
                kind: FirstCommentTarget.article,
                id: article.id,
                canDraft: !published,
              ),
            ),
          ),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            intro,
            if (published) ...<Widget>[
              const ArticlePublishedBox(),
              const SizedBox(height: 20),
            ],
            if (!published && needsNewsletter) ...<Widget>[
              _newsletterStep(article),
              const SizedBox(height: 20),
            ],
            Opacity(
              opacity: needsNewsletter && !published ? 0.45 : 1,
              child: ArticleBody(
                article: article,
                blocks: blocks,
                loading: bodyRead.isLoading && !bodyRead.hasValue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "Step 1 · Create your newsletter" — the first article only.
  Widget _newsletterStep(WeeklyArticle article) {
    final List<String> suggestions = article.newsletterNameSuggestions;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LandingColors.white.withValues(alpha: 0.05),
        border: Border.all(color: LandingColors.white.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Step 1 · Create your newsletter',
            style: LandingType.mono(14, color: LandingColors.ink62),
          ),
          const SizedBox(height: 6),
          Text(
            'A newsletter means every future weekly article lands with your '
            'subscribers directly, instead of waiting to be found in the '
            'feed. Pick the name here — you’ll create it inside LinkedIn’s '
            'editor in a moment, and only ever once.',
            style: LandingType.body(
              14,
              height: 1.65,
              color: LandingColors.ink62,
            ),
          ),
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Semantics(
              label: 'Suggested names',
              container: true,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String s in suggestions)
                    ChipToggle(
                      label: s,
                      pressed: _name.text.trim() == s,
                      onPressed: _naming
                          ? null
                          : () => setState(() {
                              _name
                                ..text = s
                                ..selection = TextSelection.collapsed(
                                  offset: s.length,
                                );
                            }),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          LandingField(
            label: 'Newsletter name',
            controller: _name,
            placeholder: 'Pick one above, or write your own',
            maxLength: maxNewsletterLength,
            enabled: !_naming,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _saveName(),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: _naming ? 'Saving…' : 'Save',
            size: LandingButtonSize.lg,
            busy: _naming,
            onPressed: _name.text.trim().isEmpty || _naming ? null : _saveName,
          ),
          if (_nameNote case final String note) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                note,
                style: LandingType.body(14, color: const Color(0xFFFFB3B5)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Couldn’t load this week’s article." / "No article for this week yet."
class ArticleEmptyBox extends StatelessWidget {
  const ArticleEmptyBox({required this.failed, super.key});

  final bool failed;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
    decoration: BoxDecoration(
      color: LandingColors.white.withValues(alpha: 0.04),
      border: Border.all(color: LandingColors.white.withValues(alpha: 0.1)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Semantics(
      liveRegion: true,
      child: Column(
        children: <Widget>[
          Text(
            failed
                ? 'Couldn’t load this week’s article.'
                : 'No article for this week yet.',
            textAlign: TextAlign.center,
            style: LandingType.body(15, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            failed
                ? 'Close this and open it again — nothing has been lost.'
                : 'It is written with the week plan, on the Saturday before '
                      'the week begins.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Published" — the settled state.
class ArticlePublishedBox extends StatelessWidget {
  const ArticlePublishedBox({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    decoration: BoxDecoration(
      color: LandingColors.live.withValues(alpha: 0.07),
      border: Border.all(color: LandingColors.live.withValues(alpha: 0.3)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: LandingColors.live.withValues(alpha: 0.15),
          ),
          child: const LandingIcon(
            MonthGlyphs.check,
            size: 14,
            color: LandingColors.live,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Published',
                style: LandingType.body(15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'This week’s captions mention it by name, so every post '
                'points back here.',
                style: LandingType.body(
                  14,
                  height: 1.6,
                  color: LandingColors.ink62,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// The article itself: title, subtitle, "N words" / "N sections", the body.
class ArticleBody extends StatelessWidget {
  const ArticleBody({
    required this.article,
    required this.blocks,
    this.loading = false,
    super.key,
  });

  final WeeklyArticle article;
  final List<ArticleBlock> blocks;
  final bool loading;

  TextSpan _inline(String text, TextStyle base) => TextSpan(
    style: base,
    children: <InlineSpan>[
      for (final InlineRun r in inlineRuns(text))
        TextSpan(
          text: r.text,
          style: r.bold
              ? const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: LandingColors.white,
                )
              : r.italic
              ? const TextStyle(fontStyle: FontStyle.italic)
              : null,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final int words = countArticleWords(blocks);
    final int sections = articleSections(blocks);
    final TextStyle para = LandingType.body(
      15,
      height: 1.7,
      color: LandingColors.white.withValues(alpha: 0.7),
    );
    Widget pill(String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: LandingColors.white.withValues(alpha: 0.06),
        border: Border.all(color: LandingColors.white.withValues(alpha: 0.1)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: LandingType.mono(
          13,
          color: LandingColors.white.withValues(alpha: 0.8),
        ),
      ),
    );

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              article.title,
              style: LandingType.body(
                22,
                weight: FontWeight.w800,
                height: 1.25,
                em: -0.02,
              ),
            ),
          ),
          if (article.subtitle case final String sub
              when sub.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              sub.trim(),
              style: LandingType.body(
                16,
                height: 1.5,
                color: LandingColors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!loading)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                pill('$words words'),
                if (sections > 0) pill('$sections sections'),
              ],
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: LandingColors.white.withValues(alpha: 0.03),
              border: Border.all(
                color: LandingColors.white.withValues(alpha: 0.08),
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: loading
                ? const LandingSkeletonGroup(
                    label: 'Loading the article',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        LandingSkeleton(height: 14),
                        SizedBox(height: 10),
                        LandingSkeleton(height: 14),
                        SizedBox(height: 10),
                        LandingSkeleton(width: 180, height: 14),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < blocks.length; i++)
                        switch (blocks[i]) {
                          ArticleH2(:final String text) => Padding(
                            padding: EdgeInsets.only(
                              top: i == 0 ? 0 : 20,
                              bottom: 6,
                            ),
                            child: Semantics(
                              header: true,
                              child: Text.rich(
                                _inline(
                                  text,
                                  LandingType.body(
                                    16,
                                    weight: FontWeight.w700,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ArticleH3(:final String text) => Padding(
                            padding: EdgeInsets.only(
                              top: i == 0 ? 0 : 16,
                              bottom: 4,
                            ),
                            child: Text.rich(
                              _inline(
                                text,
                                LandingType.body(
                                  15,
                                  weight: FontWeight.w600,
                                  height: 1.35,
                                  color: LandingColors.ink88,
                                ),
                              ),
                            ),
                          ),
                          ArticleBullets(:final List<String> items) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (final String item in items)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 4,
                                      bottom: 4,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text('•  ', style: para),
                                        Expanded(
                                          child: Text.rich(_inline(item, para)),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          ArticleParagraph(:final String text) => Padding(
                            padding: EdgeInsets.only(
                              bottom: i == blocks.length - 1 ? 0 : 10,
                            ),
                            child: Text.rich(_inline(text, para)),
                          ),
                        },
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The panel's foot (the web dialog's footer): the first comment, then Copy
/// title / Copy article, the editor, "I published it", the reminder and the
/// manual route — or "Done" once it is published.
class ArticleActions extends StatelessWidget {
  const ArticleActions({
    required this.article,
    required this.published,
    required this.needsNewsletter,
    required this.titleCopied,
    required this.articleCopied,
    required this.copyFailed,
    required this.publicProfileOn,
    required this.marking,
    required this.reminder,
    required this.onCopyTitle,
    required this.onCopyArticle,
    required this.onOpenEditor,
    required this.onMarkPublished,
    required this.onDone,
    this.firstComment,
    super.key,
  });

  final WeeklyArticle article;

  /// The article's first comment (the web's `ArticleFirstComment`).
  final Widget? firstComment;
  final bool published;
  final bool needsNewsletter;
  final bool titleCopied;
  final bool articleCopied;
  final bool copyFailed;
  final bool publicProfileOn;
  final bool marking;
  final Widget reminder;
  final VoidCallback onCopyTitle;
  final VoidCallback onCopyArticle;
  final VoidCallback onOpenEditor;
  final VoidCallback onMarkPublished;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final bool off = needsNewsletter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (firstComment case final Widget fold) ...<Widget>[
          fold,
          const SizedBox(height: 10),
        ],
        if (published)
          GhostButton(label: 'Done', expand: true, onPressed: onDone)
        else ...<Widget>[
          Row(
            children: <Widget>[
              GhostButton(
                label: titleCopied ? 'Title copied' : 'Copy title',
                icon: titleCopied ? MonthGlyphs.check : MonthGlyphs.copy,
                onPressed: off ? null : onCopyTitle,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  // A phone's clipboard carries text only: never "formatting
                  // kept" (the web's rich copy).
                  label: articleCopied ? 'Copied' : 'Copy article',
                  icon: articleCopied ? MonthGlyphs.check : MonthGlyphs.copy,
                  expand: true,
                  onPressed: off ? null : onCopyArticle,
                ),
              ),
            ],
          ),
          if (copyFailed) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                'Your phone blocked the clipboard. Select the text above and '
                'copy it by hand.',
                style: LandingType.body(
                  14,
                  height: 1.6,
                  color: const Color(0xFFFFB3B5),
                ),
              ),
            ),
          ],
          if (publicProfileOn) ...<Widget>[
            const SizedBox(height: 10),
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
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostButton(
                  label: 'Open LinkedIn’s editor',
                  expand: true,
                  onPressed: off ? null : onOpenEditor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostButton(
                  label: marking ? 'Saving…' : 'I published it',
                  expand: true,
                  busy: marking,
                  onPressed: marking || off ? null : onMarkPublished,
                ),
              ),
            ],
          ),
          if (!off) ...<Widget>[const SizedBox(height: 10), reminder],
          const SizedBox(height: 10),
          Text(
            manualRouteStep,
            textAlign: TextAlign.center,
            style: LandingType.mono(
              13,
              height: 1.5,
              color: LandingColors.ink55,
            ),
          ),
        ],
      ],
    );
  }
}

/// "Set a reminder" for the newsletter's day — the web's `ArticleReminder`
/// (components/planner/month/ArticleReminder.tsx). It never publishes: the
/// words say "Remind me", never "Publish" or "Schedule".
class ArticleReminder extends ConsumerStatefulWidget {
  const ArticleReminder({
    required this.date,
    required this.preferredTime,
    required this.scheduledFor,
    super.key,
  });

  /// The newsletter's day.
  final DateTime date;
  final String? preferredTime;

  /// The reminder on file (ISO), or null.
  final String? scheduledFor;

  @override
  ConsumerState<ArticleReminder> createState() => _ArticleReminderState();
}

class _ArticleReminderState extends ConsumerState<ArticleReminder> {
  bool _open = false;
  bool _setting = false;
  String? _refused;
  late TimeOfDay _time = _initial(widget.preferredTime);

  static TimeOfDay _initial(String? preferred) {
    final List<String> parts = (preferred ?? '').split(':');
    final int? h = int.tryParse(parts.first);
    final int? m = parts.length > 1 ? int.tryParse(parts[1]) : null;
    return h == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(hour: h, minute: m ?? 0);
  }

  Future<void> _save(DateTime? when) async {
    setState(() {
      _setting = true;
      _refused = null;
    });
    final String? failure = await ref
        .read(articleControllerProvider.notifier)
        .setArticleReminder(when);
    if (!mounted) return;
    setState(() {
      _setting = false;
      _refused = failure;
      if (failure == null) _open = false;
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? at = DateTime.tryParse(
      widget.scheduledFor ?? '',
    )?.toLocal();
    if (at != null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: GhostButton(
          label: _setting
              ? 'Clearing…'
              : 'Reminder at ${reminderClock(at)} · clear',
          semanticLabel: 'Clear this reminder',
          busy: _setting,
          onPressed: _setting ? null : () => _save(null),
        ),
      );
    }
    if (!_open) {
      return Align(
        alignment: Alignment.centerLeft,
        child: GhostButton(
          label: 'Set a reminder',
          onPressed: () => setState(() => _open = true),
        ),
      );
    }
    final DateTime when = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      _time.hour,
      _time.minute,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Time to be reminded',
          style: LandingType.body(14, weight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        GhostButton(
          label: reminderClock(when),
          icon: LandingIcons.clock,
          semanticLabel: 'Time to be reminded: ${reminderClock(when)}',
          onPressed: _setting ? null : _pickTime,
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: _setting ? 'Setting…' : 'Remind me',
          busy: _setting,
          onPressed: _setting ? null : () => _save(when),
        ),
        const SizedBox(height: 6),
        Text(
          'We can’t publish an article for you — this reminds you to.',
          style: LandingType.body(13, height: 1.55, color: LandingColors.ink62),
        ),
        if (_refused case final String note) ...<Widget>[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              note,
              style: LandingType.body(
                13,
                weight: FontWeight.w600,
                color: const Color(0xFFFFB3B5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "9:00 AM" — the web's `toLocaleTimeString('en-US', { hour: 'numeric',
/// minute: '2-digit' })`.
String reminderClock(DateTime at) {
  final int h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  return '$h:${at.minute.toString().padLeft(2, '0')} '
      '${at.hour < 12 ? 'AM' : 'PM'}';
}

/// "Open LinkedIn’s editor": the hand-off's steps, then the editor in the
/// browser — the web's LinkedIn panel, whose split screen a phone has not.
class ArticleHandoffSheet extends ConsumerWidget {
  const ArticleHandoffSheet({
    required this.copied,
    required this.firstEdition,
    this.newsletterName,
    super.key,
  });

  /// The article was copied this visit: say it is on the clipboard.
  final bool copied;

  /// LinkedIn will ask to create the newsletter while this one is published.
  final bool firstEdition;
  final String? newsletterName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextStyle step = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink62,
    );
    const TextStyle strong = TextStyle(
      fontWeight: FontWeight.w700,
      color: LandingColors.white,
    );
    final List<InlineSpan> steps = <InlineSpan>[
      const TextSpan(
        children: <InlineSpan>[
          TextSpan(text: 'Paste the '),
          TextSpan(text: 'title', style: strong),
          TextSpan(
            text:
                ' into LinkedIn\'s title field — the “Copy title” button put '
                'it on your clipboard.',
          ),
        ],
      ),
      const TextSpan(
        // Not the web's "Headings and bold come through": a phone copies
        // plain text.
        text: 'Click into the body and paste the article (⌘V / Ctrl+V).',
      ),
      if (firstEdition)
        TextSpan(
          children: <InlineSpan>[
            const TextSpan(text: 'Before publishing, choose '),
            const TextSpan(text: 'Create a newsletter', style: strong),
            const TextSpan(text: ' and name it '),
            if (newsletterName case final String name)
              TextSpan(text: name, style: strong)
            else
              const TextSpan(text: 'the name you picked'),
            const TextSpan(
              text:
                  '. LinkedIn asks only on your first article — every week '
                  'after this one goes out to the subscribers it collects.',
            ),
          ],
        ),
      const TextSpan(
        text:
            'Read it once. It is yours — change any line that isn\'t how '
            'you\'d say it.',
      ),
      const TextSpan(
        children: <InlineSpan>[
          TextSpan(text: 'Hit '),
          TextSpan(text: 'Publish', style: strong),
          TextSpan(text: ', then come back and press “I published it”.'),
        ],
      ),
      const TextSpan(text: manualRouteStep),
    ];

    return LandingSheet(
      title: 'Open LinkedIn’s editor',
      closeLabel: 'Close and go back to the article',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (copied) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LandingColors.live.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const LandingIcon(
                    MonthGlyphs.check,
                    size: 16,
                    color: LandingColors.live,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Article copied',
                          style: LandingType.body(
                            13,
                            weight: FontWeight.w600,
                            color: LandingColors.live,
                          ),
                        ),
                        Text(
                          'It is on your clipboard. Paste it into the editor.',
                          style: LandingType.body(
                            13,
                            height: 1.5,
                            color: LandingColors.ink62,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          PrimaryButton(
            label: 'Open LinkedIn\'s article editor',
            icon: LandingIcons.external,
            expand: true,
            onPressed: () async {
              final bool opened = await openLinkKeepingClipboard(
                ref,
                linkedInArticleComposerUrl,
              );
              if (!opened && context.mounted) {
                showLandingToast(
                  context,
                  'Open LinkedIn and start a new article to paste it.',
                );
              }
            },
          ),
          const SizedBox(height: 20),
          Text(
            'GUIDED ACTION',
            style: LandingType.mono(
              12,
              weight: FontWeight.w700,
              color: LandingColors.white,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: LandingColors.lavender.withValues(alpha: 0.2),
                      border: Border.all(
                        color: LandingColors.lavender.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: LandingType.mono(
                        12,
                        weight: FontWeight.w700,
                        color: LandingColors.lavender,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(style: step, children: <InlineSpan>[steps[i]]),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
