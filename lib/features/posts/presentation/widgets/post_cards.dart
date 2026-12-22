import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../planner/domain/planner_repository.dart'
    show PlannerActionFailure;
import '../../../pricing/application/pricing_controller.dart'
    show planAllowancesProvider;
import '../../../pricing/domain/allowance.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/application/settings_write_controller.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../application/post_library_controllers.dart';
import '../../application/post_notice_controller.dart';
import '../../domain/library_post.dart';
import '../post_words.dart';
import 'post_kit.dart';
import 'time_sheet.dart';

// The library's cards (LandingPostsDidntGo, LandingPostsStates1/2; the web's
// components/posts/PostCards.tsx): an ink panel, padding 18/18/20, gap 12 —
// the chip and the mono kicker, the Manrope 22 title, then the state's own
// line and actions. Every action is real.

/// A post waiting for the user's OK, with its own Approve.
class NeedsCard extends StatelessWidget {
  const NeedsCard({
    required this.post,
    required this.busy,
    required this.onApprove,
    required this.onOpen,
    super.key,
  });

  final LibraryPost post;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final String title = tileText(post).title;
    final bool timed = post.scheduledFor?.isAfter(DateTime.now()) ?? false;
    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PostCardHead(post),
          const SizedBox(height: 12),
          PostHeading(title, size: 22, height: 1.08, em: -0.04),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              // A post whose time has gone needs a new time first: its own
              // page asks for one (the web's "Choose a time").
              PrimaryButton(
                label: timed
                    ? (busy ? 'Approving…' : 'Approve')
                    : 'Choose a time',
                busy: busy,
                semanticLabel: timed ? 'Approve “$title”' : null,
                onPressed: busy ? null : (timed ? onApprove : onOpen),
              ),
              PostTextLink(label: 'Read the whole post', onTap: onOpen),
            ],
          ),
        ],
      ),
    );
  }
}

/// A post that did not go out, with its reason and its way out. The reason
/// is the post's own read (`failure`); while it loads the reason's place is
/// held, and a failed read says so with Try again.
class FailedCard extends ConsumerStatefulWidget {
  const FailedCard({
    required this.post,
    required this.onOpen,
    required this.onEdit,
    this.head = true,
    this.readLink = true,
    this.whyBox = false,
    super.key,
  });

  final LibraryPost post;

  /// "Read the whole post": the post's own page.
  final VoidCallback onOpen;

  /// "Edit" on a held post: the post in Write (`/create?postId=`).
  final VoidCallback onEdit;

  /// The board's "Why" box (the list's "Didn't go out" tab) rather than one
  /// line (the post's own page) — the web's `whyBox`.
  final bool whyBox;

  /// Draw the chip, the kicker and the title (false on the post's own page,
  /// whose header already draws them).
  final bool head;

  /// "Read the whole post" (the list's card; the post's page has the post).
  final bool readLink;

  @override
  ConsumerState<FailedCard> createState() => _FailedCardState();
}

class _FailedCardState extends ConsumerState<FailedCard> {
  ({bool ok, String text})? _message;

  LibraryPost get post => widget.post;

  // Both actions run on the post's own controller (PostDetail, by its server
  // id), which calls the server whether or not the library list is loaded and
  // then folds the result into the list. Through the library's controller a
  // post's own page opened with no list loaded sent nothing and said it had.
  PostDetailAction get _actions =>
      ref.read(postDetailActionProvider(post.id).notifier);

  Future<void> _publish() async {
    setState(() => _message = null);
    final ({String? url, Object? error}) outcome = await _actions.publish();
    // The card leaves the tree once the post is no longer failed, so the
    // ref may already be gone.
    if (!mounted) return;
    ref.invalidate(postCountsProvider);
    final Object? error = outcome.error;
    setState(
      () => _message = error == null
          ? (ok: true, text: 'Published to LinkedIn.')
          : (
              ok: false,
              text: failureText(error, 'Could not publish that post.'),
            ),
    );
  }

  /// "Pick a time": the web's TimeSheet, which stays open until the OK for
  /// the chosen time went through, and says in itself why it did not.
  Future<void> _pick() async {
    final String day = shortDay(post.scheduledFor ?? post.createdAt);
    final PostDetailAction actions = _actions;
    // The card leaves the tree once the post is approved, so the counts are
    // refreshed through the scope, not this card's ref. The sheet's error is
    // written through the scope too, at the moment it fails: nothing on the
    // list watches postNoticeProvider, so a notifier read before the sheet
    // opened is disposed by then, and the sheet watches a new one.
    final ProviderContainer scope = ProviderScope.containerOf(
      context,
      listen: false,
    );
    await showTimeSheet(
      context,
      postId: post.id,
      heading: 'Pick a time',
      description:
          '${day.isEmpty ? 'This' : '$day\u2019s'} post didn\u2019t go out. When should it go out?',
      onPick: (DateTime at) async {
        final Object? problem = await actions.approveAt(at);
        if (problem != null) {
          scope
              .read(postNoticeProvider(post.id).notifier)
              .sheetError(
                failureText(problem, 'Could not change the schedule.'),
              );
          return false;
        }
        scope.invalidate(postCountsProvider);
        if (mounted) {
          setState(
            () => _message = (
              ok: true,
              text: 'Approved. It goes out at the time you picked.',
            ),
          );
        }
        return true;
      },
    );
  }

  /// "Reconnect and try again", in place (the web runs LinkedIn's sign-in
  /// and comes back to this card): the app's LinkedIn hand-off for the
  /// personal account, after which the account list is read again and the
  /// card offers Publish now / Pick a time. A closed browser is silent.
  Future<void> _reconnect() async {
    setState(() => _message = null);
    final ConnectOutcome outcome = await ref
        .read(settingsWriteControllerProvider.notifier)
        .connectLinkedin('personal');
    if (!mounted) return;
    switch (outcome) {
      case ConnectSucceeded():
        ref.invalidate(postDetailProvider(post.id));
      case ConnectCancelled():
        break;
      case ConnectFailed(:final String? message):
        setState(
          () => _message = (
            ok: false,
            text: message ?? 'Could not connect LinkedIn. Try again.',
          ),
        );
    }
  }

  /// Fix with AI — the planner's refine for the day this post fills. A plan
  /// refusal opens the plan sheet; anything else is said on the card.
  Future<void> _refine(PostPlannedSlot slot) async {
    setState(() => _message = null);
    final outcome = await _actions.refine(slot);
    if (!mounted) return;
    final Object? error = outcome.error;
    if (error is PlannerActionFailure && error.refusal != null) {
      await PlanLimitSheet.show(context, error.refusal!);
      return;
    }
    setState(
      () => _message = error != null
          ? (
              ok: false,
              text: error is PlannerActionFailure && error.message != null
                  ? error.message!
                  : 'Could not fix this post.',
            )
          : (outcome.result?.ok ?? false)
          ? (
              ok: true,
              text:
                  'Fixed. It keeps the writing rules now \u2014 pick a time for it.',
            )
          : (
              ok: false,
              text:
                  'It still breaks a rule. Edit it yourself, or try once more.',
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<LibraryPost> detail = ref.watch(
      postDetailProvider(post.id),
    );
    final AsyncValue<List<LinkedinAccount>> accounts = ref.watch(
      linkedinAccountsControllerProvider,
    );
    final bool connecting = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.linkedin('personal')),
      ),
    );
    final PostFailure? failure = detail.value?.failure;
    final ({String why, String line, String? when})? words = failure == null
        ? null
        : failureWords(failure);
    final bool reconnectKind = failure?.kind == 'reconnect';
    final bool held = failure?.kind == 'held';
    // A held post the user rewrote, or whose review passes now, can go out.
    final bool fixed = held && (detail.value?.heldFixed ?? false);
    final PostPlannedSlot? slot = detail.value?.plannedSlot;
    final Allowance? fixes = held && !fixed && slot != null
        ? ref
              .watch(planAllowancesProvider)
              .value
              ?.rows
              .where((Allowance a) => a.key == 'ai_refine_post')
              .firstOrNull
        : null;
    final bool accountsKnown = accounts.hasValue;
    final bool noAccountNow = accountsKnown && accounts.requireValue.isEmpty;
    // What LinkedIn needs NOW (the web's `isConnected`): an account that can
    // still publish, not merely a row whose token has died.
    final bool connectedNow =
        accountsKnown &&
        accounts.requireValue.any((LinkedinAccount a) => a.isHealthy);
    final bool needsReconnect = reconnectKind && !connectedNow;
    final PostDetailOp? running = ref.watch(postDetailActionProvider(post.id));
    final bool busy = running != null;
    final bool publishing = running == PostDetailOp.publish;
    final bool picking = running == PostDetailOp.schedule;
    final bool refining = running == PostDetailOp.refine;

    final List<Widget> body = <Widget>[];
    if (detail.hasError && !detail.hasValue) {
      body.add(
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Couldn\u2019t load why this post didn\u2019t go out.',
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GhostButton(
              label: 'Try again',
              onPressed: () => ref.invalidate(postDetailProvider(post.id)),
            ),
          ],
        ),
      );
    } else if (!detail.hasValue) {
      body.add(
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LandingSkeleton(width: c.maxWidth * 0.86),
              const SizedBox(height: 8),
              LandingSkeleton(width: c.maxWidth * 0.62, height: 12),
            ],
          ),
        ),
      );
    } else {
      final TextStyle lineStyle = LandingType.body(
        14,
        height: 1.6,
        color: LandingColors.ink88,
      );
      if (widget.whyBox && words != null && !(held && fixed)) {
        body.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: LandingColors.glass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LandingColors.glassLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Why',
                  style: LandingType.mono(13, color: LandingColors.ink62),
                ),
                const SizedBox(height: 4),
                Text(words.why, style: LandingType.body(15, height: 1.6)),
                if (words.when != null)
                  Text(
                    words.when!,
                    style: LandingType.body(
                      13,
                      height: 1.6,
                      color: LandingColors.ink55,
                    ),
                  ),
                if (reconnectKind && connectedNow)
                  Text(
                    'LinkedIn is connected now, so it can go out.',
                    style: LandingType.body(
                      13,
                      height: 1.6,
                      color: LandingColors.ink88,
                    ),
                  ),
              ],
            ),
          ),
        );
        body.add(const SizedBox(height: 12));
      } else if (words != null) {
        // One line (the web's `line`): the post's own page.
        body.add(
          Text(
            held && fixed
                ? 'Fixed: it keeps the writing rules now. Pick a time for it.'
                : reconnectKind && connectedNow
                ? '${words.line} LinkedIn is connected now, so it can go out.'
                : words.line,
            style: lineStyle,
          ),
        );
        body.add(const SizedBox(height: 12));
      }
      if (needsReconnect) {
        body.addAll(<Widget>[
          PrimaryButton(
            label: noAccountNow
                ? 'Connect LinkedIn and try again'
                : 'Reconnect and try again',
            busy: connecting,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: connecting || busy ? null : _reconnect,
          ),
          const SizedBox(height: 8),
          Text(
            '${noAccountNow ? 'After you connect' : 'After you reconnect'}, you choose: publish now, or pick a time.',
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink55,
            ),
          ),
        ]);
      } else if (held && !fixed) {
        body.add(
          Row(
            children: <Widget>[
              if (slot != null) ...<Widget>[
                Expanded(
                  child: PrimaryButton(
                    label: refining ? 'Fixing…' : 'Fix with AI',
                    busy: refining,
                    size: LandingButtonSize.lg,
                    expand: true,
                    onPressed: busy || fixes?.remaining == 0
                        ? null
                        : () => _refine(slot),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: GhostButton(
                  label: 'Edit',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: busy ? null : widget.onEdit,
                ),
              ),
            ],
          ),
        );
        if (fixes != null && fixes.enabled && fixes.remaining != null) {
          body.addAll(<Widget>[
            const SizedBox(height: 8),
            Text(
              '${fixes.remaining} of ${fixes.limit} fixes left ${_periodPhrase(fixes.period)}',
              style: LandingType.body(
                13,
                height: 1.6,
                color: LandingColors.ink55,
              ),
            ),
          ]);
        }
      } else {
        body.add(
          Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: publishing
                      ? 'Publishing…'
                      : (reconnectKind || held ? 'Publish now' : 'Try again'),
                  busy: publishing,
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: busy ? null : _publish,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostButton(
                  label: 'Pick a time',
                  busy: picking,
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: busy ? null : _pick,
                ),
              ),
            ],
          ),
        );
      }
    }

    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.head) ...<Widget>[
            PostCardHead(detail.value ?? post),
            const SizedBox(height: 12),
            PostHeading(
              tileText(post).title,
              size: 22,
              height: 1.08,
              em: -0.04,
            ),
            const SizedBox(height: 12),
          ],
          ...body,
          Semantics(
            liveRegion: true,
            child: _message == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _message!.text,
                      style: LandingType.body(
                        13,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: _message!.ok
                            ? LandingColors.ink88
                            : LandingColors.error,
                      ),
                    ),
                  ),
          ),
          if (widget.readLink) ...<Widget>[
            const SizedBox(height: 4),
            PostTextLink(label: 'Read the whole post', onTap: widget.onOpen),
          ],
        ],
      ),
    );
  }
}

/// "today" / "this week" / "this month" — the web's `periodPhrase`.
String _periodPhrase(AllowancePeriod period) => switch (period) {
  AllowancePeriod.day => 'today',
  AllowancePeriod.week => 'this week',
  AllowancePeriod.month => 'this month',
};
