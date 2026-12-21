import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/planner_extras_controllers.dart';
import '../../domain/planner_extras.dart';

/// "First comment ready" — the fold under a planner post or the week's
/// article (the web's `FirstCommentFold`). LinkedIn's API cannot comment as a
/// member, so the user posts it by hand: Copy it, then Open post. A post
/// with no comment yet can have one drafted here ([canDraft]).
class FirstCommentFold extends ConsumerStatefulWidget {
  const FirstCommentFold({
    required this.kind,
    required this.id,
    required this.canDraft,
    super.key,
  });

  final FirstCommentTarget kind;
  final String id;

  /// Offer "Draft it" when there is none (something still to go out).
  final bool canDraft;

  @override
  ConsumerState<FirstCommentFold> createState() => _FirstCommentFoldState();
}

enum _Copied { idle, copied, failed }

class _FirstCommentFoldState extends ConsumerState<FirstCommentFold> {
  bool _open = false;
  _Copied _copied = _Copied.idle;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy(String text) async {
    _Copied next;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      next = _Copied.copied;
    } on Object {
      next = _Copied.failed;
    }
    if (!mounted) return;
    setState(() => _copied = next);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => _copied = _Copied.idle);
    });
  }

  Future<void> _draft() async {
    try {
      await ref
          .read(firstCommentProvider(widget.kind, widget.id).notifier)
          .draft();
    } on PlannerActionFailure catch (e) {
      if (mounted && e.refusal != null) {
        await PlanLimitSheet.show(context, e.refusal!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final FirstCommentView? view = ref
        .watch(firstCommentProvider(widget.kind, widget.id))
        .value;
    if (view == null) return const SizedBox.shrink();
    final FirstCommentWork work = ref.watch(
      firstCommentBusyProvider(widget.kind, widget.id),
    );
    final String? comment = view.firstComment;
    if (comment == null && !widget.canDraft) return const SizedBox.shrink();
    final String what = widget.kind == FirstCommentTarget.article
        ? 'article'
        : 'post';

    if (comment == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'No first comment yet',
                  style: LandingType.body(
                    13.5,
                    height: 1.4,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
              GhostButton(
                label: work.busy ? 'Drafting…' : 'Draft it',
                busy: work.busy,
                onPressed: work.busy ? null : _draft,
              ),
            ],
          ),
          if (work.error case final String error) ...<Widget>[
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: LandingType.body(
                  13,
                  height: 1.4,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],
        ],
      );
    }

    final String? openUrl = view.live ? view.openUrl : null;
    return Container(
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingPressable(
            onTap: () => setState(() => _open = !_open),
            semanticLabel: _open
                ? 'First comment ready. Hide it'
                : 'First comment ready. Show it',
            builder: (BuildContext context, bool pressed) => Container(
              constraints: const BoxConstraints(minHeight: LandingSize.hit),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ExcludeSemantics(
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: LandingColors.live,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'First comment ready',
                        style: LandingType.body(14, weight: FontWeight.w700),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: LandingColors.ink55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 120),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        comment,
                        style: LandingType.body(
                          13.5,
                          height: 1.45,
                          color: LandingColors.ink88,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Post it yourself, right under your $what. LinkedIn '
                    'doesn’t let apps comment for you.',
                    style: LandingType.body(
                      12.5,
                      height: 1.4,
                      color: LandingColors.ink55,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      GhostButton(
                        label: switch (_copied) {
                          _Copied.copied => 'Copied',
                          _Copied.failed => 'Copy blocked',
                          _Copied.idle => 'Copy',
                        },
                        icon: _copied == _Copied.copied
                            ? LandingIcons.check
                            : LandingIcons.copy,
                        onPressed: () => _copy(comment),
                      ),
                      if (openUrl != null)
                        GhostButton(
                          label: what == 'article'
                              ? 'Open article'
                              : 'Open post',
                          onPressed: () => openLinkOrCopy(ref, openUrl),
                        ),
                    ],
                  ),
                  Semantics(
                    liveRegion: true,
                    child: ExcludeSemantics(
                      excluding: _copied == _Copied.idle,
                      child: SizedBox(
                        height: 0,
                        child: Text(switch (_copied) {
                          _Copied.copied => 'First comment copied',
                          _Copied.failed =>
                            'Copy blocked. Select the text and copy it yourself.',
                          _Copied.idle => '',
                        }),
                      ),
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

/// "Try five opening lines" under a written post (the web's hook picker):
/// five alternative first lines, each with its angle; a tap swaps the
/// post's opening and the advisory review re-runs. Gated as a refine.
class HookPickerPanel extends ConsumerWidget {
  const HookPickerPanel({required this.postId, this.onApplied, super.key});

  final String postId;

  /// The new body, so an open editor can take it.
  final ValueChanged<String>? onApplied;

  Future<void> _generate(BuildContext context, WidgetRef ref) async {
    await ref.read(hookPickerProvider(postId).notifier).generate();
    final Object? e = ref.read(hookPickerProvider(postId)).error;
    if (e is PlannerActionFailure && e.refusal != null && context.mounted) {
      await PlanLimitSheet.show(context, e.refusal!);
    }
  }

  Future<void> _apply(BuildContext context, WidgetRef ref, String hook) async {
    try {
      final HookApplied r = await ref
          .read(hookPickerProvider(postId).notifier)
          .apply(hook);
      onApplied?.call(r.content);
    } on PlannerActionFailure catch (e) {
      if (!context.mounted) return;
      if (e.refusal != null) {
        await PlanLimitSheet.show(context, e.refusal!);
        return;
      }
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Couldn’t use that opening. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<HookOption>?> hooks = ref.watch(
      hookPickerProvider(postId),
    );
    final List<HookOption>? options = hooks.value;
    final Object? error = hooks.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: hooks.isLoading
                ? 'Writing five openings…'
                : options == null
                ? 'Try five opening lines'
                : 'Five more',
            busy: hooks.isLoading,
            onPressed: hooks.isLoading ? null : () => _generate(context, ref),
          ),
        ),
        if (error is PlannerActionFailure && error.refusal == null) ...<Widget>[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              error.message ?? 'Couldn’t write the openings. Try again.',
              style: LandingType.body(
                13,
                height: 1.4,
                color: LandingColors.error,
              ),
            ),
          ),
        ],
        if (options != null && options.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            label: 'Opening lines. Tap one to use it',
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final HookOption h in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LandingPressable(
                      onTap: () => _apply(context, ref, h.text),
                      semanticLabel: h.angle.isEmpty
                          ? 'Use: ${h.text}'
                          : 'Use: ${h.text}. ${h.angle}',
                      builder: (BuildContext context, bool pressed) =>
                          Container(
                            constraints: const BoxConstraints(
                              minHeight: LandingSize.hit,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: pressed
                                  ? LandingColors.ghostHover
                                  : LandingColors.glass,
                              border: Border.all(
                                color: LandingColors.glassLine,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: ExcludeSemantics(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    h.text,
                                    style: LandingType.body(
                                      14,
                                      weight: FontWeight.w700,
                                      height: 1.4,
                                    ),
                                  ),
                                  if (h.angle.isNotEmpty)
                                    Text(
                                      h.angle,
                                      style: LandingType.body(
                                        12.5,
                                        height: 1.4,
                                        color: LandingColors.ink55,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
