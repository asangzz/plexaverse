import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../posts/domain/library_post.dart';
import '../../../guides/domain/linkedin_guides.dart';
import '../../../guides/presentation/widgets/watch_how.dart';
import '../../application/habit_level_controllers.dart';
import '../../domain/habit_level_repository.dart';
import '../../domain/contest_failures.dart';
import '../../domain/contest_path.dart';
import '../../domain/contest_words.dart';
import '../../domain/habit_level_words.dart';
import '../widgets/habit/habit_parts.dart';
import '../widgets/level_sheet/level_sheet.dart';
import '../widgets/skip_level.dart';

/// The post a screenshot is of — UI-only.
final importPostProvider = NotifierProvider.autoDispose<_ImportPost, String?>(
  _ImportPost.new,
);

class _ImportPost extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

/// `/contest/import` — Saturday's "Import your LinkedIn numbers" (owner, 3
/// Dec 2026; the web's `NumbersImport`). LinkedIn's export (.xlsx), or a
/// screenshot of one post's analytics. The file is read once and not kept.
class ContestImportPage extends ConsumerWidget {
  const ContestImportPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<HabitLevelView> level = ref.watch(
      habitLevelProvider(HabitKind.numbersImport),
    );
    final HabitLevelView? view = level.value;
    return LevelSheet(
      onRefresh: () async {
        ref.invalidate(habitLevelProvider(HabitKind.numbersImport));
        ref.invalidate(reachImportStatusProvider);
      },
      children: <Widget>[
        const LevelBack(),
        LevelHeader(
          kicker: 'Saturday · Your numbers',
          title: 'Import your LinkedIn numbers',
          points: view?.points,
          lead:
              'LinkedIn does not share your post numbers with apps. Bring them '
              'in once a week, and Plexa learns which of your posts worked — '
              'Thursday’s article grows from your best one.',
        ),
        level.when(
          loading: () => const HabitLoading(),
          error: (Object e, StackTrace _) => LevelLoadError(
            title: 'Could not load the level',
            message: contestMessage(e),
            onRetry: () =>
                ref.invalidate(habitLevelProvider(HabitKind.numbersImport)),
          ),
          data: (HabitLevelView v) => _Body(view: v),
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view});

  final HabitLevelView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NumbersImportState s = ref.watch(numbersImportActionsProvider);
    final NumbersImportActions actions = ref.read(
      numbersImportActionsProvider.notifier,
    );
    final ReachImportStatus? status = ref
        .watch(reachImportStatusProvider)
        .value;
    final bool done = view.isDone || s.paid != null;
    final bool countedEarly = !done && countedAhead(view);
    final ReachImportResult? result = s.result;
    final BestPost? best = result?.best ?? status?.best;
    final bool settle = view.status == HabitStatus.open && !countedEarly;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (view.status == HabitStatus.unavailable) ...<Widget>[
          HabitUnavailable(view: view),
          const SizedBox(height: 16),
        ],
        if (countedEarly) ...<Widget>[
          LevelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const LevelDot(tone: LevelTone.live, label: kCountedEarlyLine),
                const SizedBox(height: 8),
                Text(
                  'Your import matched your posts this week. The level’s XP '
                  'is added on Saturday, its day.',
                  style: LevelType.meta,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (done) ...<Widget>[
          HabitDone(
            label: 'Your numbers are in',
            view: view,
            paid: s.paid,
            from: PathNodeKind.numbersImport,
          ),
          const SizedBox(height: 16),
        ],
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Export from LinkedIn', style: LevelType.cardTitle),
              const SizedBox(height: 12),
              const HabitSteps(steps: kImportSteps),
              Text(kImportPhoneLine, style: LevelType.meta),
              const SizedBox(height: 12),
              const WatchHow(
                guide: GuideId.exportNumbers,
                variant: WatchHowVariant.pill,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LevelPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'The .xlsx export (up to 10 MB), or a screenshot (up to 8 MB)',
                style: LevelType.meta,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: PrimaryButton(
                  label: s.busy ? 'Reading…' : 'Import the .xlsx export',
                  busy: s.busy,
                  onPressed: () => actions.importExport(settle: settle),
                ),
              ),
              const SizedBox(height: 16),
              _ScreenshotPick(settle: settle, busy: s.busy),
              const SizedBox(height: 12),
              Text(kImportPrivacyLine, style: LevelType.meta),
              if (s.error case final String e) ...<Widget>[
                const SizedBox(height: 12),
                HabitRefusal(message: e, plan: s.plan),
              ],
              if (result != null) ...<Widget>[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(importResultLine(result), style: LevelType.body),
                ),
              ],
            ],
          ),
        ),
        if (status?.lastImport case final LastReachImport last
            when result == null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Last import ${_shortDate(last.at)} · ${formatCount(last.matched)} '
            '${last.matched == 1 ? 'post' : 'posts'} matched',
            style: LevelType.meta,
          ),
        ],
        if (best != null) ...<Widget>[
          const SizedBox(height: 16),
          _BestPostCard(best: best),
        ],
        if (!done) const ContestSkipLevel(kind: PathNodeKind.numbersImport),
      ],
    );
  }
}

/// A screenshot needs to say which post it is of.
class _ScreenshotPick extends ConsumerWidget {
  const _ScreenshotPick({required this.settle, required this.busy});

  final bool settle;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<LibraryPost> posts =
        ref.watch(importablePostsProvider).value ?? const <LibraryPost>[];
    final String? chosen = ref.watch(importPostProvider);
    if (posts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Or a screenshot — which post is it?', style: LevelType.meta),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: chosen,
          isExpanded: true,
          dropdownColor: LandingColors.inkCardTop,
          style: LandingType.body(15, color: LandingColors.ink88),
          hint: Text(
            'Choose a published post',
            style: LandingType.body(15, color: LandingColors.ink50),
          ),
          items: <DropdownMenuItem<String>>[
            for (final LibraryPost p in posts)
              DropdownMenuItem<String>(
                value: p.id,
                child: Text(
                  _postLabel(p),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (String? id) =>
              ref.read(importPostProvider.notifier).set(id),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: 'Upload a screenshot',
            onPressed: chosen == null || busy
                ? null
                : () => ref
                      .read(numbersImportActionsProvider.notifier)
                      .importScreenshot(chosen, settle: settle),
          ),
        ),
      ],
    );
  }

  static String _postLabel(LibraryPost p) {
    final String t = (p.title?.trim().isNotEmpty ?? false)
        ? p.title!.trim()
        : p.content.trim();
    final String head = t.length > 70 ? t.substring(0, 70) : t;
    final DateTime? at = p.publishedAt;
    return at == null ? head : '$head · ${_shortDate(at.toIso8601String())}';
  }
}

class _BestPostCard extends StatelessWidget {
  const _BestPostCard({required this.best});

  final BestPost best;

  @override
  Widget build(BuildContext context) {
    final String? title = best.title;
    return Semantics(
      label: 'Your best post this week',
      container: true,
      explicitChildNodes: true,
      child: LevelPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Your best post of the last 7 days', style: LevelType.meta),
            const SizedBox(height: 6),
            Text(
              title == null || title.isEmpty ? best.excerpt : title,
              style: LevelType.cardTitle,
            ),
            if (title != null && title.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(best.excerpt, style: LevelType.meta),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: <Widget>[
                ?_figure('impressions', best.impressions),
                ?_figure('reactions', best.reactions),
                ?_figure('comments', best.comments),
                ?_figure('reposts', best.reposts),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget? _figure(String label, int? value) {
    if (value == null) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(formatCount(value), style: LandingType.display(20, em: -0.02)),
        Text(label, style: LevelType.meta),
      ],
    );
  }
}

String _shortDate(String iso) {
  final DateTime? d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  const List<String> mo = <String>[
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
  return '${d.day} ${mo[d.month - 1]}';
}
