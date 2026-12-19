import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/schedule_write_controller.dart';
import '../../application/schedules_controller.dart';
import '../../domain/post_schedule.dart';
import '../widgets/calendar_kit.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_form_sheet.dart';

/// **Schedules** — the web's `/schedules`, on the Landing kit.
///
/// Recurring auto-post rules, not a queue of posts — the web's own line,
/// "Configure when AI generates your posts", is kept under the title because
/// users who read this screen as their queue go looking for drafts here.
///
/// The web's order: the title, "Add schedule", the "LinkedIn account
/// required" notice when it is true, then the schedules or "No schedules
/// yet".
///
/// ## One web bug deliberately not ported
///
/// `app/(dashboard)/schedules/page.tsx` hard-codes `const accounts = []`, so
/// on the web "Add Schedule" is always disabled and the notice always shows.
/// This screen reads the real account list and shows the notice only when it
/// is true.
class SchedulesPage extends ConsumerStatefulWidget {
  const SchedulesPage({super.key});

  @override
  ConsumerState<SchedulesPage> createState() => _SchedulesPageState();
}

/// Holds no write state of its own. Which row is mutating, whether a create is
/// in flight and how the last write went all live on
/// [ScheduleWriteController], which outlives a page the user is free to
/// leave mid-round-trip.
class _SchedulesPageState extends ConsumerState<SchedulesPage> {
  Future<void> _refresh() async {
    ref
      ..invalidate(schedulesControllerProvider)
      ..invalidate(scheduleAccountsProvider)
      ..invalidate(scheduleTopicsProvider);
    await ref.read(schedulesControllerProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<PostSchedule>> schedules = ref.watch(
      schedulesControllerProvider,
    );
    final AsyncValue<List<CalendarAccount>> accounts = ref.watch(
      scheduleAccountsProvider,
    );
    // Watched, not merely read when the sheet opens: these are autoDispose
    // providers, and one nothing watches is torn down inside the same frame,
    // so a `ref.read` at sheet-open time would hand the form no topics.
    final AsyncValue<List<ScheduleTopic>> topics = ref.watch(
      scheduleTopicsProvider,
    );

    return LandingScaffold(
      bottomSafe: true,
      header: LandingBackHeader(onBack: () => calendarBack(context)),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: _refresh,
        child: schedules.when(
          loading: () => const _SchedulesSkeleton(),
          error: (Object error, StackTrace _) => _SchedulesError(
            onRetry: () => ref.invalidate(schedulesControllerProvider),
          ),
          data: (List<PostSchedule> rows) => _body(rows, accounts, topics),
        ),
      ),
    );
  }

  Widget _body(
    List<PostSchedule> rows,
    AsyncValue<List<CalendarAccount>> accounts,
    AsyncValue<List<ScheduleTopic>> topics,
  ) {
    final ScheduleWriteState write = ref.watch(scheduleWriteControllerProvider);

    // The button stays disabled until the account list has arrived —
    // enabling it and then failing on submit is worse than a moment of
    // patience. `write.creating` is NOT folded in: the kit button already
    // refuses taps while busy, and null would dim it behind its own spinner.
    final bool accountsLoaded = accounts.hasValue;
    final List<CalendarAccount> connected =
        accounts.value ?? const <CalendarAccount>[];
    final bool canCreate = accountsLoaded && connected.isNotEmpty;
    final int active = rows.where((PostSchedule s) => s.isActive).length;

    return _SchedulesList(
      children: <Widget>[
        _SchedulesTitle(
          kicker:
              '${rows.length} ${rows.length == 1 ? 'schedule' : 'schedules'}'
              ' · $active active',
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Add schedule',
          icon: LandingIcons.plus,
          size: LandingButtonSize.lg,
          expand: true,
          busy: write.creating,
          onPressed: canCreate
              ? () => _openForm(
                  connected,
                  topics.value ?? const <ScheduleTopic>[],
                )
              : null,
        ),

        if (accountsLoaded && connected.isEmpty) ...<Widget>[
          const SizedBox(height: 16),
          CalendarNotice(
            dot: LandingColors.xp,
            title: 'LinkedIn account required',
            body: 'Connect your LinkedIn account to create posting schedules.',
            action: GhostButton(
              label: 'Connect LinkedIn',
              icon: LandingIcons.linkedin,
              onPressed: () => context.push(ZaveRoutes.accounts),
            ),
          ),
        ],

        if (write.error case final String message) ...<Widget>[
          const SizedBox(height: 16),
          CalendarNotice(
            dot: LandingColors.red,
            title: 'That did not save',
            body: message,
            live: true,
            action: GhostButton(
              label: 'Dismiss',
              onPressed: () => ref
                  .read(scheduleWriteControllerProvider.notifier)
                  .acknowledge(),
            ),
          ),
        ],

        const SizedBox(height: 32),
        if (rows.isEmpty)
          const CalendarEmpty(
            label: 'Nothing automated yet',
            title: 'No schedules yet',
            body: 'Create a schedule to automate your LinkedIn posting.',
          )
        else
          for (int i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            ScheduleCard(
              schedule: rows[i],
              busy: write.isBusy(rows[i].id),
              onToggle: (bool isActive) => ref
                  .read(scheduleWriteControllerProvider.notifier)
                  .setActive(rows[i].id, isActive: isActive),
              onDelete: () => _confirmDelete(rows[i]),
            ),
          ],
      ],
    );
  }

  Future<void> _openForm(
    List<CalendarAccount> accounts,
    List<ScheduleTopic> topics,
  ) async {
    final ScheduleDraft? draft = await ScheduleFormSheet.show(
      context,
      accounts: accounts,
      topics: topics,
    );
    // `mounted` guards the START of the write — `ref.read` on a disposed
    // ConsumerState throws — but not its outcome, which is the controller's.
    if (draft == null || !mounted) return;

    final bool ok = await ref
        .read(scheduleWriteControllerProvider.notifier)
        .create(
          linkedinAccountId: draft.linkedinAccountId,
          dayOfWeek: draft.dayOfWeek,
          timeOfDay: draft.timeOfDay,
          topicId: draft.topicId,
        );
    if (ok && mounted) showLandingToast(context, 'Schedule created.');
  }

  Future<void> _confirmDelete(PostSchedule schedule) async {
    final bool confirmed = await showLandingConfirm(
      context,
      title: 'Delete this schedule?',
      description:
          '${schedule.accountLabel} · ${schedule.daysLabel}. Posts already '
          'made are not affected, only the rule that keeps making them.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
    );
    if (!confirmed || !mounted) return;

    final bool ok = await ref
        .read(scheduleWriteControllerProvider.notifier)
        .remove(schedule.id);
    if (ok && mounted) showLandingToast(context, 'Schedule deleted.');
  }
}

/// The page's scroll: always scrollable, so pull to refresh works on a short
/// list too.
class _SchedulesList extends StatelessWidget {
  const _SchedulesList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      LandingSize.gutter,
      24,
      LandingSize.gutter,
      40,
    ),
    children: children,
  );
}

/// "Schedules" and the web's own line under it.
class _SchedulesTitle extends StatelessWidget {
  const _SchedulesTitle({this.kicker});

  final String? kicker;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      CalendarPageTitle(kicker: kicker, title: 'Schedules'),
      const SizedBox(height: 12),
      Text('Configure when AI generates your posts.', style: LandingType.lead),
    ],
  );
}

class _SchedulesSkeleton extends StatelessWidget {
  const _SchedulesSkeleton();

  @override
  Widget build(BuildContext context) => const _SchedulesList(
    children: <Widget>[
      _SchedulesTitle(),
      SizedBox(height: 24),
      LandingSkeletonGroup(
        label: 'Loading your schedules',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LandingSkeleton(height: LandingSize.hitLarge, radius: 999),
            SizedBox(height: 32),
            LandingSkeleton(height: 168, radius: 28),
            SizedBox(height: 12),
            LandingSkeleton(height: 168, radius: 28),
          ],
        ),
      ),
    ],
  );
}

class _SchedulesError extends StatelessWidget {
  const _SchedulesError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _SchedulesList(
    children: <Widget>[
      const _SchedulesTitle(),
      const SizedBox(height: 24),
      Semantics(
        liveRegion: true,
        child: CalendarEmpty(
          dot: LandingColors.red,
          label: 'Could not load',
          title: 'Your schedules did not load.',
          body: 'Check your connection, then try again.',
          action: GhostButton(
            label: 'Try again',
            icon: LandingIcons.retry,
            onPressed: onRetry,
          ),
        ),
      ),
    ],
  );
}
