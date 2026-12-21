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
                      child: const LandingIcon(
                        LandingIcons.chevronDown,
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
  const HookPickerPanel({
    required this.postId,
    this.currentContent = '',
    this.onApplied,
    super.key,
  });

  final String postId;

  /// The post's body now, so its opening is shown beside the options.
  final String currentContent;

  /// Where LinkedIn folds a post behind "…see more" (the web's FOLD_CHARS).
  static const int foldChars = 200;

  /// The post's opening — everything up to the first blank line.
  static String openingOf(String body) {
    final int i = body.indexOf(RegExp(r'\n\s*\n'));
    return (i == -1 ? body : body.substring(0, i)).trim();
  }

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
                ? 'Try other openings'
                : 'Five more',
            busy: hooks.isLoading,
            onPressed: hooks.isLoading ? null : () => _generate(context, ref),
          ),
        ),
        if (options != null || hooks.isLoading) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              'Pick an opening',
              style: LandingType.body(14, weight: FontWeight.w700),
            ),
          ),
          Text(
            'LinkedIn hides everything after ~$foldChars characters',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
          if (openingOf(currentContent) case final String now
              when now.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Current',
              style: LandingType.mono(12, color: LandingColors.ink55),
            ),
            Text(
              now,
              style: LandingType.body(
                13,
                height: 1.4,
                color: LandingColors.ink55,
              ),
            ),
          ],
        ],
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
                                  Text(
                                    <String>[
                                      if (h.angle.isNotEmpty) h.angle,
                                      '${h.text.length} chars',
                                    ].join(' · '),
                                    style: LandingType.body(
                                      12.5,
                                      height: 1.4,
                                      color: h.text.length > foldChars
                                          ? LandingColors.xp
                                          : LandingColors.ink55,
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

/// The set-up steps (the web's `CHATGPT_SETUP_STEPS`, one copy there).
/// ChatGPT moves these screens now and then — fix them with the web's.
const List<({String title, String body})> kChatGptSetupSteps =
    <({String title, String body})>[
      (
        title: 'Open ChatGPT on the web or the desktop app',
        body:
            'Go to chatgpt.com (or open the desktop app) and sign in. A '
            'custom connector can only be added there — not from the phone '
            'app.',
      ),
      (
        title: 'Settings → Apps & Connectors',
        body:
            'Click your name, open Settings, then Apps & Connectors. (Some '
            'versions call it Connectors, or Plugins.)',
      ),
      (
        title: 'Create',
        body:
            'On Apps & Connectors, click Create. (Newer versions: Add → Add '
            'custom MCP server.)',
      ),
      (
        title: 'Name it Plexaverse, paste the URL, choose OAuth',
        body:
            'Name: Plexaverse. MCP server URL: the one below. '
            'Authentication: OAuth. Confirm you trust it, then click Create.',
      ),
      (
        title: 'Connect, then sign in and approve',
        body:
            'Click Connect. ChatGPT sends you to Plexaverse — sign in and '
            'approve. That is the only sign-in.',
      ),
      (
        title: 'Use it in a chat',
        body:
            'Start a new chat, open the tools (+) menu and choose Plexaverse. '
            'Then ask it to write a day of your week.',
      ),
    ];

/// The prompt that fills the week (the web's `WEEK_PROMPT`, word for word).
const String kChatGptWeekPrompt =
    'Use my Plexaverse connector to fill this week.\n'
    '\n'
    'Start by calling get_weekly_planner_slots to see which days are still '
    'open and what each one expects,\n'
    'then get_brand_context_and_framework so everything sounds like me '
    'rather than like generic advice.\n'
    '\n'
    'The week has a fixed shape: Monday, Wednesday and Friday are written '
    'posts. Monday teaches, Wednesday\n'
    'tells a real story of mine, Friday takes a position, and each follows '
    'the format its day names —\n'
    'write it to that day\'s format brief. Thursday is the long-form '
    'newsletter. Tuesday and the weekend\n'
    'are rest. No hashtags and no links.\n'
    '\n'
    'Do them ONE DAY AT A TIME, in order, and stop after each one so I can '
    'redirect you before you save it.\n'
    'Show each written post with render_post_preview and the newsletter '
    'with render_article_preview —\n'
    'those cards are how I want to see a draft. Do not summarise the week. '
    'If a save is refused, fix exactly\n'
    'what the refusal lists and save again.\n'
    '\n'
    'Do NOT draw a picture of the plan, a calendar, a dashboard or an '
    'overview of my week. The only images\n'
    'in this whole job go ON a post, one per post, as its format says: a '
    'poster only on a day whose\n'
    'image_kind is ai_poster. Photo and card days get their picture in '
    'Plexaverse, so make none for them.\n'
    'Nothing on an image carries any brand name or logo, mine or '
    'Plexaverse\'s.';

/// "Fill this week from ChatGPT" (the web's `ConnectChatGptPanel`): the
/// connector's state, the set-up steps, the server URL and the prompt.
Future<void> showChatGptSheet(BuildContext context) => LandingSheet.show<void>(
  context,
  builder: (BuildContext _) => const LandingSheet(
    title: 'Fill this week from ChatGPT',
    description:
        'Optional. Connect Plexaverse to ChatGPT and it writes straight '
        'into your planner in your voice and your week’s shape. Generate '
        'in the planner does the same without it.',
    child: ChatGptPanel(),
  ),
);

class ChatGptPanel extends ConsumerStatefulWidget {
  const ChatGptPanel({super.key});

  @override
  ConsumerState<ChatGptPanel> createState() => _ChatGptPanelState();
}

class _ChatGptPanelState extends ConsumerState<ChatGptPanel> {
  /// Which value was just copied ('url' | 'prompt'), for the button's word.
  String? _copied;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy(String what, String value) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
    } on Object {
      // The value is on screen and selectable; not a dead end.
      return;
    }
    if (!mounted) return;
    setState(() => _copied = what);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _copied = null);
    });
  }

  Future<void> _disconnect() async {
    try {
      await ref.read(mcpConnectionControllerProvider.notifier).disconnect();
    } on PlannerActionFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(e.message ?? 'Couldn’t disconnect. Try again.')),
      );
    }
  }

  static String _date(DateTime d) {
    const List<String> months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final DateTime l = d.toLocal();
    return '${l.day} ${months[l.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<McpConnection> conn = ref.watch(
      mcpConnectionControllerProvider,
    );
    final McpConnection? data = conn.value;
    final bool connected = data?.connected ?? false;
    final String serverUrl = data?.serverUrl ?? '';
    final TextStyle label = LandingType.mono(12, color: LandingColors.ink55);
    final TextStyle quiet = LandingType.body(
      13,
      height: 1.5,
      color: LandingColors.ink62,
    );
    final McpClientConnection? first = data?.connections.firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: conn.isLoading
              ? Text('Checking the connection…', style: quiet)
              : LandingChip(
                  label: connected ? 'Connected' : 'Not connected',
                  dot: connected ? LandingColors.live : LandingColors.ink45,
                ),
        ),
        if (conn.hasError && !conn.isLoading) ...<Widget>[
          const SizedBox(height: 8),
          Text('Couldn’t check the connection.', style: quiet),
        ],
        const SizedBox(height: 16),
        if (!connected && !conn.isLoading) ...<Widget>[
          for (final (int i, ({String title, String body}) step)
              in kChatGptSetupSteps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: '${i + 1}. ${step.title}. ',
                      style: LandingType.body(
                        13.5,
                        weight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    TextSpan(text: step.body, style: quiet),
                  ],
                ),
              ),
            ),
          Text(
            'The exact labels may differ slightly as ChatGPT updates. Add it '
            'from the web or desktop app; once added, it also works in the '
            'ChatGPT mobile app on the same account.',
            style: LandingType.body(
              12.5,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text('Server URL', style: label),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: SelectableText(
                serverUrl.isEmpty ? '…' : serverUrl,
                maxLines: 1,
                style: LandingType.mono(13, color: LandingColors.ink62),
              ),
            ),
            if (serverUrl.isNotEmpty)
              GhostButton(
                label: _copied == 'url' ? 'Copied' : 'Copy',
                icon: _copied == 'url' ? LandingIcons.check : LandingIcons.copy,
                onPressed: () => _copy('url', serverUrl),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Prompt to send', style: label),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(maxHeight: 144),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            border: Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              kChatGptWeekPrompt,
              style: LandingType.body(
                13,
                height: 1.5,
                color: LandingColors.ink62,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            PrimaryButton(
              label: connected ? 'Plan my week in ChatGPT' : 'Open ChatGPT',
              onPressed: () => openLinkOrCopy(
                ref,
                'https://chatgpt.com/?q=${Uri.encodeComponent(kChatGptWeekPrompt)}',
              ),
            ),
            GhostButton(
              label: _copied == 'prompt' ? 'Copied' : 'Copy prompt',
              icon: _copied == 'prompt'
                  ? LandingIcons.check
                  : LandingIcons.copy,
              onPressed: () => _copy('prompt', kChatGptWeekPrompt),
            ),
            // The bare origin, as the web's: ChatGPT's settings deep links
            // move; the steps above say where to go in words.
            if (!connected && !conn.isLoading)
              GhostButton(
                label: 'Open ChatGPT',
                onPressed: () => openLinkOrCopy(ref, 'https://chatgpt.com'),
              ),
            if (connected)
              GhostButton(
                label: 'Disconnect',
                busy: conn.isLoading,
                onPressed: conn.isLoading ? null : _disconnect,
              ),
          ],
        ),
        if (connected && first != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            '${first.clientName} connected'
            '${first.connectedAt == null ? '' : ' ${_date(first.connectedAt!)}'}'
            '${first.lastUsedAt == null ? ' · not used yet' : ' · last used ${_date(first.lastUsedAt!)}'}'
            '. It can fill your planner, and nothing else — it cannot publish '
            'to LinkedIn.',
            style: LandingType.body(
              12.5,
              height: 1.45,
              color: LandingColors.ink55,
            ),
          ),
        ],
      ],
    );
  }
}
