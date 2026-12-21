import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show LengthLimitingTextInputFormatter, TextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../home/application/connections_controller.dart';
import '../../../home/domain/connection_summary.dart';
import '../../../home/domain/roadmap_planets.dart';
import '../../../plexa/presentation/widgets/plexa_moment.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../application/journey_controller.dart';
import '../../application/missions_controllers.dart';
import '../../domain/missions_repository.dart';

/// **Journey complete** — the web's `/journey-complete`, drawn to the
/// LandingRoadmapComplete board.
///
/// Day 1000 is a finish line, not a loop. This screen says so, shows what the
/// thousand days held (the connections the user logged, the days, the posts
/// LinkedIn confirmed), and offers the two honest answers: start a new
/// 1000-day journey (optionally toward a new target role), or keep going for
/// now. The auto-post chain keeps posting in the final phase either way, so
/// "not yet" costs the user nothing.
///
/// It replaced the Season Complete screen and its three Season 2 paths.
/// `/season-complete` still routes here because old notifications and
/// shipped deep links name it.
///
/// Reached two ways: the roadmap pushes it once per app session when it sees
/// a finished journey ([journeyCompletePromptProvider]), and deep links.
class JourneyCompletePage extends ConsumerStatefulWidget {
  const JourneyCompletePage({super.key});

  @override
  ConsumerState<JourneyCompletePage> createState() =>
      _JourneyCompletePageState();
}

class _JourneyCompletePageState extends ConsumerState<JourneyCompletePage> {
  @override
  void initState() {
    super.initState();
    // Being shown IS the offer, however the user then leaves. The roadmap
    // marks this before it pushes, but a deep link or the `/season-complete`
    // redirect opens the page without it, and the system back or the iOS edge
    // swipe never reach [_leave]. Unmarked, the roadmap would push the page
    // straight back the moment it mounts, and back would seem to fail once.
    // After the frame, because a provider cannot be written while the tree
    // builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(journeyCompletePromptProvider.notifier).markHandled();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<UserPreferences> prefs = ref.watch(
      preferencesControllerProvider,
    );

    return LandingScaffold(
      bottomSafe: true,
      body: switch (prefs) {
        AsyncValue<UserPreferences>(
          hasValue: true,
          :final UserPreferences value,
        )
            when !value.journeyFinished =>
          _NotFinished(preferences: value),
        AsyncValue<UserPreferences>(:final UserPreferences? value) => _Finished(
          preferences: value,
        ),
      },
    );
  }
}

/// Back to the roadmap, and do not offer this screen again this session.
///
/// Pops when there is something to pop to (the normal case: the roadmap
/// pushed this), and goes to the roadmap otherwise (a cold deep link has no
/// stack under it) — the web's `router.push('/roadmap')`.
void _leave(BuildContext context, WidgetRef ref) {
  ref.read(journeyCompletePromptProvider.notifier).markHandled();
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(ZaveRoutes.roadmap);
  }
}

/// `1,000` — grouped as the web's `toLocaleString('en-US')` groups it.
String _count(int value) => NumberFormat.decimalPattern('en_US').format(value);

/// `Wed 14 Feb 2024`, in the device's time zone — the web's `journeyDate`
/// (`en-GB` weekday, day, short month and year).
String _date(DateTime at) =>
    DateFormat('EEE d MMM yyyy', 'en_US').format(at.toLocal());

/// The page's column: 16px in from the sides and the top, 16px between
/// everything (the web's `pt-4 px-4 gap-4 pb-14`).
const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(16, 16, 16, 56);
const double _gap = 16;

/// The back circle and "Roadmap · Day N of 1000".
class _Header extends ConsumerWidget {
  const _Header({required this.day});

  final int day;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: <Widget>[
      LandingIconButton(
        glyph: LandingIcons.back,
        label: 'Back to the roadmap',
        iconSize: 18,
        onPressed: () => _leave(context, ref),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          'Roadmap · Day $day of $roadmapTotalDays',
          style: LandingType.mono(14, color: LandingColors.ink62),
        ),
      ),
    ],
  );
}

/// The finish line itself.
///
/// [preferences] is null only while they load; the celebration and the start
/// do not depend on them, so the screen does not wait.
class _Finished extends ConsumerWidget {
  const _Finished({required this.preferences});

  final UserPreferences? preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<SeasonRecap> recap = ref.watch(seasonRecapProvider);
    final DateTime? startedAt = preferences?.roadmapStartedAt;
    final DateTime? completedAt = preferences?.journeyCompletedAt;
    final String days = _count(roadmapTotalDays);

    // The connections the user logged over the journey: its first and its
    // last. A failed read, or none logged, leaves the panel out.
    final ConnectionSummary? connections = ref
        .watch(connectionSummaryProvider)
        .whenOrNull(data: (ConnectionSummary s) => s);
    final _Readings? readings = completedAt == null || connections == null
        ? null
        : _journeyReadings(connections.history, startedAt, completedAt);

    return ListView(
      padding: _pagePadding,
      children: <Widget>[
        const _Header(day: roadmapTotalDays),
        const SizedBox(height: _gap + 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Journey complete',
                    style: LandingType.mono(
                      13,
                      lineHeight: 18,
                      color: LandingColors.lavender,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      'You reached day $days.',
                      style: LandingType.display(36, em: -0.045, height: 1.02),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // The board's Plexa, animated where the app animates her.
            Transform.translate(
              offset: const Offset(8, 0),
              child: const PlexaMoment(
                PlexaMomentClip.contestFinale,
                width: 110,
              ),
            ),
          ],
        ),
        const SizedBox(height: _gap - 4),
        Text(
          <String>[
            if (startedAt != null && completedAt != null)
              'You started on ${_date(startedAt)} and finished on '
                  '${_date(completedAt)}.'
            else if (completedAt != null)
              'You finished on ${_date(completedAt)}.',
            'Very few people keep showing up for this long.',
          ].join(' '),
          style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
        ),
        if (readings != null) ...<Widget>[
          const SizedBox(height: _gap),
          _ConnectionsPanel(readings: readings),
        ],
        const SizedBox(height: _gap),
        _Facts(days: days, recap: recap),
        const SizedBox(height: _gap + 4),
        _StartSection(
          currentTargetRole: preferences?.targetRole,
          journeyNumber: preferences?.journeyNumber,
        ),
      ],
    );
  }
}

/// The journey's first and last logged connection counts. [first] is null
/// when only one was logged, or when the first cannot be known.
typedef _Readings = ({ConnectionReading? first, ConnectionReading last});

/// How many readings the server sends at most (`HISTORY_CAP` in the web's
/// connections service) — the newest that many.
const int _historyBound = 400;

/// The readings logged between the journey's start and its finish (the
/// web's page reads them the same way), or null when there are none.
///
/// The history holds only the newest [_historyBound] readings. When it is
/// full and its oldest is inside the journey, the journey's real first may
/// be older than anything sent — so only the last is shown, never a first
/// that might not be one.
_Readings? _journeyReadings(
  List<ConnectionReading> history,
  DateTime? startedAt,
  DateTime completedAt,
) {
  final List<(DateTime, ConnectionReading)> dated =
      <(DateTime, ConnectionReading)>[
        for (final ConnectionReading r in history)
          if (DateTime.tryParse(r.measuredAt) case final DateTime at) (at, r),
      ]..sort(
        ((DateTime, ConnectionReading) a, (DateTime, ConnectionReading) b) =>
            a.$1.compareTo(b.$1),
      );
  final List<(DateTime, ConnectionReading)> within =
      <(DateTime, ConnectionReading)>[
        for (final (DateTime, ConnectionReading) d in dated)
          if ((startedAt == null || !d.$1.isBefore(startedAt)) &&
              !d.$1.isAfter(completedAt))
            d,
      ];
  if (within.isEmpty) return null;

  final bool firstKnown =
      history.length < _historyBound ||
      (startedAt != null && dated.first.$1.isBefore(startedAt));
  final ConnectionReading last = within.last.$2;
  final ConnectionReading first = within.first.$2;
  return (
    first:
        firstKnown && within.length > 1 && first.measuredAt != last.measuredAt
        ? first
        : null,
    last: last,
  );
}

/// "LinkedIn connections": the first count logged, an arrow, the last.
class _ConnectionsPanel extends StatelessWidget {
  const _ConnectionsPanel({required this.readings});

  final _Readings readings;

  @override
  Widget build(BuildContext context) {
    final ConnectionReading? first = readings.first;
    return LandingPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'LinkedIn connections',
                style: LandingType.mono(
                  13,
                  weight: FontWeight.w500,
                  lineHeight: 18,
                  color: LandingColors.ink62,
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (first != null)
              Row(
                children: <Widget>[
                  Expanded(child: _Reading(reading: first, first: true)),
                  const SizedBox(width: 10),
                  const LandingIcon(
                    LandingIcons.arrowRight,
                    size: 22,
                    color: LandingColors.ink50,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Reading(reading: readings.last, first: false),
                  ),
                ],
              )
            else
              _Reading(reading: readings.last, first: false),
            const SizedBox(height: 14),
            Text(
              'Every number here is one you logged or one LinkedIn confirmed.',
              style: LandingType.body(
                13,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading({required this.reading, required this.first});

  final ConnectionReading reading;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final DateTime? at = DateTime.tryParse(reading.measuredAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _count(reading.count),
          style: LandingType.display(
            32,
            em: -0.04,
            height: 1,
            color: first ? LandingColors.ink62 : LandingColors.white,
          ),
        ),
        if (at != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            'You logged it on ${_date(at)}',
            style: LandingType.body(
              13,
              height: 1.4,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ],
    );
  }
}

/// The glass tiles: the days, the posts LinkedIn confirmed and the
/// newsletter articles (`GET /journey/recap`; left out, never guessed, when
/// only the older read answered). The posts and articles are a
/// nice-to-have: while they load their tile is a skeleton, and a failed read
/// drops it rather than putting an error between the user and the decision
/// this screen is for.
class _Facts extends StatelessWidget {
  const _Facts({required this.days, required this.recap});

  final String days;
  final AsyncValue<SeasonRecap> recap;

  @override
  Widget build(BuildContext context) {
    final Widget? posts = switch (recap) {
      AsyncValue<SeasonRecap>(:final SeasonRecap value) => _Tile(
        // `100+` when the count hit its page limit — an honest ceiling beats
        // a number the app cannot stand behind.
        value: value.postsAtLeast
            ? '${_count(value.postsPublished)}+'
            : _count(value.postsPublished),
        label: 'Posts published',
      ),
      AsyncValue<SeasonRecap>(hasError: true) => null,
      _ => const LandingSkeletonGroup(
        label: 'Loading your posts',
        child: LandingSkeleton(height: 82, radius: 32),
      ),
    };
    final int? articles = recap.value?.articlesWritten;

    return Semantics(
      container: true,
      label: 'What you did in $days days',
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: _Tile(value: days, label: 'Days'),
            ),
            if (posts != null) ...<Widget>[
              const SizedBox(width: 8),
              Expanded(child: posts),
            ],
            if (articles != null) ...<Widget>[
              const SizedBox(width: 8),
              Expanded(
                child: _Tile(
                  value: _count(articles),
                  label: 'Newsletter articles',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(value, style: LandingType.display(26, em: -0.04, height: 1)),
        const SizedBox(height: 4),
        Text(
          label,
          style: LandingType.body(13, height: 1.35, color: LandingColors.ink62),
        ),
      ],
    ),
  );
}

/// "What next?": the optional new target role, "Start a new journey" and
/// "Keep going for now".
///
/// Stateful for the text field, the start's failure, and the journey number
/// seen before a start. The in-flight flag is on
/// [journeyStartControllerProvider], so popping mid-request cannot leave a
/// second start available.
class _StartSection extends ConsumerStatefulWidget {
  const _StartSection({
    required this.currentTargetRole,
    required this.journeyNumber,
  });

  final String? currentTargetRole;

  /// The journey this screen is finishing, or null while preferences load.
  final int? journeyNumber;

  @override
  ConsumerState<_StartSection> createState() => _StartSectionState();
}

class _StartSectionState extends ConsumerState<_StartSection> {
  final TextEditingController _targetRole = TextEditingController();

  /// The server's own cap (`TARGET_ROLE_MAX_LENGTH`); longer is refused.
  static const int _maxRoleLength = 120;

  @override
  void dispose() {
    _targetRole.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (ref.read(journeyStartControllerProvider)) return;
    // Captured before the await: the success path leaves this screen, and the
    // confirmation has to land on whatever is showing afterwards.
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    final String role = _targetRole.text.trim();
    // Read before the call: the start refetches preferences, and the number
    // has to be the one this screen was finishing.
    final int? before = widget.journeyNumber;
    final JourneyStartError error = ref.read(journeyStartErrorProvider.notifier)
      ..set(null);
    final JourneyStartResult result;
    try {
      result = await ref
          .read(journeyStartControllerProvider.notifier)
          .start(targetRole: role.isEmpty ? null : role);
    } on Object {
      error.set('Something went wrong. Please try again.');
      return;
    }
    if (!result.startedAfter(before)) {
      // The server refused because this journey is not finished — the app's
      // day-1000 fallback reads the device clock, which can run ahead of the
      // server's. Nothing changed, so say that and stay put.
      error.set('Your journey is not finished yet.');
      return;
    }
    // Started, or already started by an earlier tap or another device —
    // either way the user is on a new journey now, and the roadmap is where
    // it begins.
    ref.read(journeyCompletePromptProvider.notifier).markHandled();
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(_toast('Your new journey starts today.'));
    if (mounted) context.go(ZaveRoutes.roadmap);
  }

  @override
  Widget build(BuildContext context) {
    final bool starting = ref.watch(journeyStartControllerProvider);
    final String? current = widget.currentTargetRole?.trim();
    final String? error = ref.watch(journeyStartErrorProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'What next?',
            style: LandingType.display(24, em: -0.035, height: 1.08),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'A fresh ${_count(roadmapTotalDays)} days, starting at day 1. '
          'Your posts, articles and history stay where they are.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
        const SizedBox(height: 12),
        Text(
          'New target role (optional)',
          style: LandingType.body(14, height: 1.4, color: LandingColors.ink62),
        ),
        const SizedBox(height: 8),
        _RoleField(
          controller: _targetRole,
          placeholder: (current != null && current.isNotEmpty)
              ? 'Keep "$current"'
              : 'e.g. Head of Product',
          busy: starting,
          maxLength: _maxRoleLength,
        ),
        const SizedBox(height: 8),
        Text(
          'Leave it blank if you have arrived where you were heading.',
          style: LandingType.body(13, height: 1.6, color: LandingColors.ink62),
        ),
        if (error != null) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            container: true,
            child: Row(
              children: <Widget>[
                const LandingIcon(
                  LandingIcons.alert,
                  size: 16,
                  color: LandingColors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(error, style: LandingType.body(14, height: 1.5)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        PrimaryButton(
          label: starting ? 'Starting…' : 'Start a new journey',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () {
            if (!starting) _start();
          },
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Keep going for now',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: starting ? null : () => _leave(context, ref),
        ),
        const SizedBox(height: 12),
        Text(
          'Until you start a new one, your posts keep going as they are.',
          textAlign: TextAlign.center,
          style: LandingType.body(13, height: 1.6, color: LandingColors.ink62),
        ),
      ],
    );
  }
}

/// The role field (the board's): 52px, a glass fill and line, read-only and
/// faded while the start is in flight.
class _RoleField extends StatelessWidget {
  const _RoleField({
    required this.controller,
    required this.placeholder,
    required this.busy,
    required this.maxLength,
  });

  final TextEditingController controller;
  final String placeholder;
  final bool busy;
  final int maxLength;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: busy ? 0.5 : 1,
    child: Container(
      constraints: const BoxConstraints(minHeight: 52),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Semantics(
        label: 'New target role (optional)',
        child: TextField(
          controller: controller,
          readOnly: busy,
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(maxLength),
          ],
          textInputAction: TextInputAction.done,
          cursorColor: LandingColors.white,
          style: LandingType.body(16, height: 1.25),
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            hintText: placeholder,
            hintStyle: LandingType.body(
              16,
              height: 1.25,
              color: LandingColors.ink55,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The kit's toast (`showLandingToast`), built ahead so it can be shown on a
/// messenger captured before the page leaves.
SnackBar _toast(String message) => SnackBar(
  behavior: SnackBarBehavior.floating,
  backgroundColor: LandingColors.inkCardTop,
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
    side: const BorderSide(color: LandingColors.glassLine),
  ),
  content: Text(
    message,
    style: LandingType.body(15, height: 1.5, color: LandingColors.ink88),
  ),
);

/// A deep link that arrived while the journey is still running — an old
/// notification, or a link opened after a new journey already started.
///
/// The web redirects these to the roadmap. Saying so is kinder than a silent
/// bounce, and offering the start here would only be refused.
class _NotFinished extends ConsumerWidget {
  const _NotFinished({required this.preferences});

  final UserPreferences preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: _pagePadding,
      children: <Widget>[
        _Header(day: preferences.journeyDay),
        const SizedBox(height: _gap + 2),
        Text(
          preferences.journeyNumber > 1
              ? 'Journey ${preferences.journeyNumber}'
              : 'Your journey',
          style: LandingType.mono(
            13,
            lineHeight: 18,
            color: LandingColors.lavender,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(
            'Day ${_count(preferences.journeyDay)} of '
            '${_count(roadmapTotalDays)}',
            style: LandingType.display(36, em: -0.045, height: 1.02),
          ),
        ),
        const SizedBox(height: _gap - 4),
        Text(
          'Your journey is still running. This page opens when you reach '
          'day ${_count(roadmapTotalDays)}.',
          style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
        ),
        const SizedBox(height: _gap + 4),
        PrimaryButton(
          label: 'Back to the roadmap',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () => _leave(context, ref),
        ),
      ],
    );
  }
}
