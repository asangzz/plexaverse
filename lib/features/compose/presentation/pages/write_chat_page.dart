import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/platform/image_picking.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/compose_controller.dart';
import '../../application/write_chat_controller.dart';
import '../../domain/compose_context.dart';
import '../../domain/compose_draft.dart';
import '../../domain/linkedin_account.dart';
import '../../domain/write_chat_models.dart';
import '../../domain/write_chat_rules.dart';
import '../widgets/linkedin_preview.dart';
import '../widgets/write_chat_widgets.dart';
import '../widgets/write_states.dart';

/// Write a post, as one chat with Plexa — the web's `WriteChat.tsx` (the
/// LandingChatWrite boards): topic → shape → SLAY draft → image → time →
/// LinkedIn preview + first comment → Approve.
///
/// `/create` for a personal account; `?week=&day=[&season=]` opens on that
/// planner day's plan. Every async flag and result is the controller's
/// ([WriteChatController]); this widget holds only text fields and a timer.
class WriteChatPage extends ConsumerStatefulWidget {
  const WriteChatPage({this.week, this.day, this.season, super.key});

  final int? week;
  final int? day;
  final int? season;

  /// Reads `/create?week=&day=&season=`; a malformed value is ignored.
  factory WriteChatPage.fromQuery(Map<String, String> q, {Key? key}) {
    int? n(String k) => int.tryParse(q[k] ?? '');
    final int? week = n('week');
    final int? day = n('day');
    final bool valid =
        week != null && week >= 1 && day != null && day >= 0 && day <= 6;
    return WriteChatPage(
      week: valid ? week : null,
      day: valid ? day : null,
      season: valid ? n('season') : null,
      key: key,
    );
  }

  @override
  ConsumerState<WriteChatPage> createState() => _WriteChatPageState();
}

class _WriteChatPageState extends ConsumerState<WriteChatPage> {
  final TextEditingController _composer = TextEditingController();
  final TextEditingController _edit = TextEditingController();
  final TextEditingController _steal = TextEditingController();
  final TextEditingController _comment = TextEditingController();
  final ScrollController _scroll = ScrollController();
  Timer? _clock;

  WriteChatDay get _arg =>
      (week: widget.week, day: widget.day, season: widget.season);

  WriteChatController get _chat =>
      ref.read(writeChatControllerProvider(_arg).notifier);

  @override
  void initState() {
    super.initState();
    // Times are re-judged every 30 s, so a time that passes while the chat is
    // open is never approved.
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _chat.tick();
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _composer.dispose();
    _edit.dispose();
    _steal.dispose();
    _comment.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final double end = _scroll.position.maxScrollExtent;
      if (MediaQuery.of(context).disableAnimations) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(
          end,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onState(WriteChatState? prev, WriteChatState next) {
    if (prev?.step != next.step || prev?.turns.length != next.turns.length) {
      _toEnd();
    }
    if (next.refusal != null && prev?.refusal != next.refusal) {
      final PlanRefusal? refusal = next.refusal;
      _chat.clearRefusal();
      showWriteRefusalSheet(context, refusal);
    }
    if (next.step == ChatStep.finalCheck && prev?.step != ChatStep.finalCheck) {
      _comment.text = next.firstComment;
    }
    if (next.step == ChatStep.saved && prev?.step != ChatStep.saved) {
      _steal.clear();
    }
  }

  void _send() {
    final String text = _composer.text;
    if (text.trim().isEmpty) return;
    _composer.clear();
    _chat.send(text);
  }

  Future<void> _pickPhoto() async {
    final ImagePickResult r = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!mounted) return;
    switch (r) {
      case PickedImage():
        if (!<String>{
          'image/png',
          'image/jpeg',
          'image/webp',
        }.contains(r.mimeType)) {
          _chat.photoFailed(
            'That file isn’t a PNG, JPEG or WebP photo. Pick another.',
          );
        } else if (r.bytes.length > 15 * 1024 * 1024) {
          _chat.photoFailed('That photo is over 15 MB. Pick a smaller one.');
        } else {
          _chat.usePhoto(r.dataUri);
        }
      case ImagePickFailure(:final String? message):
        _chat.photoFailed(message ?? 'Could not open your photos.');
      case ImagePickCancelled():
        break;
    }
  }

  Future<void> _stealScreenshot() async {
    final ImagePickResult r = await ref
        .read(imagePickingProvider)
        .pick(ImageSourceKind.gallery);
    if (!mounted || r is! PickedImage) return;
    await _chat.stealScreenshot(r.bytes, r.name);
  }

  void _restart() {
    _composer.clear();
    _edit.clear();
    _steal.clear();
    _comment.clear();
    _chat.restart();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WriteChatState>(writeChatControllerProvider(_arg), _onState);
    final WriteChatState s = ref.watch(writeChatControllerProvider(_arg));
    final ComposeContextState? ctx = ref
        .watch(composeContextControllerProvider)
        .value;
    final WritePlannedDay? planned = widget.week != null
        ? s.ideas?.planned
        : null;

    return LandingScaffold(
      bottomSafe: s.composerMode == null && !_shapeBarShown(s),
      header: _Header(
        line: planned != null ? '${planned.weekday}’s post' : null,
      ),
      bottom: _shapeBarShown(s)
          ? StructureWriteBar(
              shapeName: _selectedShapeName(s),
              onWrite: _chat.writeSelected,
              disabled: s.step == ChatStep.writing || s.stealing,
            )
          : s.composerMode == null || s.step == ChatStep.writing
          ? null
          : _Composer(
              controller: _composer,
              mode: s.composerMode!,
              busy: s.rewriting,
              hasIdeas: (s.ideas?.ideas.isNotEmpty ?? false),
              onSend: _send,
            ),
      body: Stack(
        children: <Widget>[
          ListView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: _transcript(s, ctx, planned),
          ),
          // The one short line a screen reader hears per step.
          Positioned(
            left: 0,
            top: 0,
            width: 1,
            height: 1,
            child: Semantics(
              liveRegion: true,
              label: s.announce,
              child: const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  /// The shape step's "Write my post" bar shows while its cards do.
  bool _shapeBarShown(WriteChatState s) =>
      s.hasTopic &&
      widget.week == null &&
      s.step == ChatStep.structure &&
      !s.structureChosen &&
      !s.recommending &&
      !s.structuresLoading &&
      s.structures != null;

  String? _selectedShapeName(WriteChatState s) {
    for (final WriteStructure x
        in s.structures?.all ?? const <WriteStructure>[]) {
      if (x.id == s.selectedId) return x.name;
    }
    return null;
  }

  List<Widget> _transcript(
    WriteChatState s,
    ComposeContextState? ctx,
    WritePlannedDay? planned,
  ) {
    final List<Widget> out = <Widget>[];
    final bool busyWriting = s.step == ChatStep.writing;
    final bool topicOpen = s.step == ChatStep.topic && !s.hasTopic;

    List<Widget> topicChoices(List<WriteIdea> list, bool allowNothing) {
      if (list.isEmpty) {
        return <Widget>[
          PlexaLine(
            s.ideas?.question ??
                'What happened at work this week that taught you something? Tell me in a few lines.',
          ),
          if (allowNothing)
            const PlexaLine(
              'Nothing this week? That’s normal. Say so, and I’ll write from your field and experience instead.',
            ),
          if (allowNothing && topicOpen)
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Nothing this week',
                onPressed: _chat.sendNothingThisWeek,
              ),
            ),
        ];
      }
      final String? q = s.ideas?.question;
      return <Widget>[
        PlexaLine(
          q != null
              ? 'What do you want to post about? Pick one of these from your own stories and posts.\n\nOr tell me something new: $q'
              : 'What do you want to post about? Pick one of these from your own stories and posts, or tell me something new.',
        ),
        if (topicOpen) TopicList(ideas: list, onPick: _chat.pickIdea),
      ];
    }

    // 1. The hello: the planner day's plan, or the topics.
    out.add(
      PlexaSays(
        children: s.ideasLoading
            ? const <Widget>[
                PlexaLine(
                  'Looking at what you have to write from…',
                  busy: true,
                ),
              ]
            : s.ideasFailed
            ? <Widget>[
                const PlexaLine(
                  'I couldn’t read your ideas just now. Tell me what happened, and I’ll write from that.',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: QuietButton(
                    label: 'Try again',
                    icon: LandingIcons.retry,
                    onPressed: _chat.loadIdeas,
                  ),
                ),
              ]
            : planned != null
            ? <Widget>[
                PlexaLine(planLine(planned)),
                if (topicOpen && s.planChoice == null)
                  PlanChoiceCard(
                    idea: planned.idea,
                    onPlan: _chat.keepPlan,
                    onOther: _chat.otherTopic,
                    disabled: busyWriting,
                  ),
              ]
            : topicChoices(s.ideas?.ideas ?? const <WriteIdea>[], true),
      ),
    );
    if (planned != null && s.planChoice == 'other') {
      out.add(const YouSaid('I’d like a different topic.'));
      final List<WriteIdea> rest = planned.idea != null
          ? (s.ideas?.ideas ?? const <WriteIdea>[])
                .where((WriteIdea i) => i.key != planned.idea!.key)
                .toList()
          : (s.ideas?.ideas ?? const <WriteIdea>[]);
      out.add(PlexaSays(children: topicChoices(rest, planned.idea != null)));
    }
    if (s.hasTopic) {
      out.add(
        YouSaid(
          s.topicIdea != null
              ? 'Write about: ${s.topicIdea!.label}'
              : s.planChoice == 'plan'
              ? 'Go with the plan.'
              : s.topicText!,
        ),
      );
    }

    // 2. The shape.
    if (s.hasTopic &&
        widget.week == null &&
        (s.step == ChatStep.structure || s.structureChosen)) {
      WriteStructure? picked;
      for (final WriteStructure x
          in s.structures?.all ?? const <WriteStructure>[]) {
        if (x.id == s.pick?.structureId) picked = x;
      }
      out.add(
        PlexaSays(
          children: <Widget>[
            if (s.recommending)
              const PlexaLine('Choosing a shape for this post…', busy: true)
            else
              PlexaLine(
                picked != null
                    ? 'For this one, I’d use “${picked.name}”. Write your post with it, or pick another shape.'
                    : 'Which shape should it follow? Pick one, or write it and I’ll choose.',
              ),
            if (s.step == ChatStep.structure &&
                !s.structureChosen &&
                !s.recommending)
              s.structuresLoading || s.structures == null
                  ? const PlexaLine('Reading the structures…', busy: true)
                  : StructurePicker(
                      structures: s.structures!,
                      selectedId: s.selectedId,
                      recommendedId: picked?.id,
                      reason: s.pick?.reason,
                      onSelect: _chat.selectStructure,
                      stealController: _steal,
                      onStealText: () => _chat.stealText(_steal.text.trim()),
                      onStealScreenshot: _stealScreenshot,
                      stealing: s.stealing,
                      stealError: s.stealError,
                      disabled: busyWriting,
                    ),
          ],
        ),
      );
      if (s.structureChosen) {
        out.add(
          YouSaid(
            s.structureName != null
                ? 'Use: ${s.structureName}'
                : 'You choose the shape.',
          ),
        );
      }
    }

    void pushTurns(bool afterDraft) {
      for (final ChatTurn t in s.turns) {
        if (t.afterDraft != afterDraft) continue;
        out.add(
          t.mine
              ? YouSaid(t.text)
              : PlexaSays(children: <Widget>[PlexaLine(t.text)]),
        );
      }
    }

    pushTurns(false);

    if (s.writeFailed != null &&
        (s.step == ChatStep.structure || s.step == ChatStep.topic)) {
      out.add(
        PlexaSays(
          children: <Widget>[
            AlertLine('${s.writeFailed} It wasn’t counted.'),
            ChatActions(
              children: <Widget>[
                PrimaryButton(label: 'Try again', onPressed: _chat.write),
                if (s.structureChosen)
                  QuietButton(
                    label: 'Choose another shape',
                    onPressed: _chat.chooseAnotherShape,
                  ),
              ],
            ),
          ],
        ),
      );
    }

    // 3. Writing, the question, the draft.
    if (busyWriting) {
      out.add(
        const PlexaSays(
          children: <Widget>[
            PlexaLine(
              'Writing your post in SLAY: story, lesson, one step, your question…',
              busy: true,
            ),
          ],
        ),
      );
    }
    if (s.step == ChatStep.question && s.question != null) {
      out.add(
        PlexaSays(
          children: <Widget>[
            PlexaLine(s.question!),
            Text(
              'I only write from what really happened, so tell me in your own words.',
              style: LandingType.body(
                13,
                lineHeight: 20,
                color: LandingColors.ink55,
              ),
            ),
          ],
        ),
      );
    }
    if (s.draft != null &&
        (s.step == ChatStep.draft || isPast(s.step, ChatStep.draft))) {
      out.add(
        PlexaSays(
          children: <Widget>[
            const PlexaLine(
              'Here’s your post. Tell me what to change, or edit it yourself.',
            ),
            DraftCard(
              content: s.content,
              changes: s.editing ? const <ChangedSpan>[] : s.changes,
              editing: s.editing && s.step == ChatStep.draft,
              editController: _edit,
              onEdit: () {
                _edit.text = s.content;
                _chat.startEditing();
              },
              onChanged: _chat.editContent,
              onDoneEditing: _chat.doneEditing,
              writtenFrom: s.writtenFrom,
              busy: s.rewriting,
            ),
          ],
        ),
      );
    }
    pushTurns(true);
    if (s.draft != null && s.step == ChatStep.draft) {
      if (s.rewriting) {
        out.add(
          const PlexaSays(
            children: <Widget>[PlexaLine('Changing it…', busy: true)],
          ),
        );
      }
      if (!s.editing) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(left: 44, bottom: 18),
            child: ChatActions(
              children: <Widget>[
                PrimaryButton(
                  label: 'Looks good — add an image',
                  onPressed: s.content.trim().isEmpty || s.rewriting
                      ? null
                      : _chat.toImage,
                ),
                QuietButton(
                  label: 'Write it again',
                  onPressed: s.rewriting ? null : _chat.writeAgain,
                ),
              ],
            ),
          ),
        );
      }
    }

    // 4. The image.
    if (s.step == ChatStep.image || isPast(s.step, ChatStep.image)) {
      out.add(
        PlexaSays(
          children: <Widget>[
            const PlexaLine(
              'Add an image? A card from your post is free. Or use your own photo, or text only.',
            ),
            if (s.step == ChatStep.image)
              ImageStepCard(
                image: s.image,
                makingCard: s.makingCard,
                onCard: () => _chat.makeCard(explicit: true),
                onAnotherCard: () =>
                    _chat.makeCard(explicit: true, another: true),
                onPhoto: _pickPhoto,
                onNone: _chat.textOnly,
                onContinue: _chat.toTiming,
                photoError: s.photoError,
              ),
          ],
        ),
      );
      if (isPast(s.step, ChatStep.image)) {
        out.add(
          YouSaid(switch (s.image) {
            ChatCardImage() => 'Use the card.',
            ChatPhotoImage() => 'Use my photo.',
            _ => 'Text only.',
          }),
        );
      }
    }

    // 5. The time.
    final TimingOption? chosen = s.chosenTime();
    if (s.step == ChatStep.timing || isPast(s.step, ChatStep.timing)) {
      out.add(
        PlexaSays(
          children: <Widget>[
            const PlexaLine('When should it go out?'),
            if (s.step == ChatStep.timing && s.timingNotice != null)
              AlertLine(s.timingNotice!),
            if (s.step == ChatStep.timing)
              TimingStepCard(
                options: s.timingOptions(),
                chosenId: s.timingId,
                onPick: _chat.pickTime,
                onContinue: _chat.toFinal,
                loading: s.timingLoading,
                failed: s.timingFailed,
              ),
          ],
        ),
      );
      if (isPast(s.step, ChatStep.timing)) {
        out.add(
          YouSaid(
            chosen != null
                ? 'At ${clockLabel(chosen.localTime)}.'
                : 'I’ll set the time later.',
          ),
        );
      }
    }

    // 6. The final check.
    if (s.step == ChatStep.finalCheck) {
      final LinkedinAccount? account = ctx?.personalAccount;
      final bool connected = ctx?.isConnected ?? false;
      final String? uri = switch (s.image) {
        ChatCardImage(:final String dataUri) => dataUri,
        ChatPhotoImage(:final String dataUri) => dataUri,
        _ => null,
      };
      out.add(
        PlexaSays(
          children: <Widget>[
            PlexaLine(
              chosen != null
                  ? 'Here’s how it looks on LinkedIn, with the first comment you post yourself. Approve it and it goes out at its time.'
                  : 'Here’s how it looks on LinkedIn. Keep it as a draft and give it a time in Posts.',
            ),
            LinkedInPreview(
              content: s.content,
              name: account?.displayName,
              headline: ctx?.preferences.headline,
              avatarUrl: account?.profileImage,
              image: uri == null
                  ? null
                  : ComposeImage(dataUri: uri, aiGenerated: false),
            ),
            FirstCommentCard(
              controller: _comment,
              onChanged: _chat.setFirstComment,
              stale: s.commentStale,
            ),
            if (!connected)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    'Connect LinkedIn to approve a post.',
                    style: LandingType.body(
                      14,
                      lineHeight: 22,
                      color: LandingColors.xp,
                    ),
                  ),
                  QuietButton(
                    label: 'Connect LinkedIn',
                    onPressed: () => context.push(ZaveRoutes.accounts),
                  ),
                ],
              ),
            if (s.saveError != null) AlertLine(s.saveError!),
            ChatActions(
              children: <Widget>[
                if (chosen != null)
                  PrimaryButton(
                    label: 'Approve for ${clockLabel(chosen.localTime)}',
                    size: LandingButtonSize.lg,
                    busy: s.saving == 'approved',
                    onPressed: !connected || s.saving != null
                        ? null
                        : () =>
                              _chat.save(approve: true, accountId: account?.id),
                  ),
                GhostButton(
                  label: 'Save as draft',
                  size: LandingButtonSize.lg,
                  busy: s.saving == 'draft',
                  onPressed: s.saving != null
                      ? null
                      : () =>
                            _chat.save(approve: false, accountId: account?.id),
                ),
                QuietButton(
                  label: 'Back to the post',
                  onPressed: s.saving != null ? null : _chat.backToPost,
                ),
              ],
            ),
          ],
        ),
      );
    }

    // 7. Saved.
    final ChatSaved? saved = s.saved;
    if (s.step == ChatStep.saved && saved != null) {
      final bool hasComment = s.firstComment.trim().isNotEmpty;
      out.add(
        PlexaSays(
          children: <Widget>[
            PlexaLine(saved.line),
            if (hasComment)
              PlexaLine(
                saved.firstCommentSaved
                    ? 'Once it’s live, post your first comment under it — it’s kept with the post in Posts.'
                    : 'Your first comment didn’t save. Copy it now and post it under the post once it’s live:',
              ),
            if (hasComment && !saved.firstCommentSaved)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: LandingColors.glass,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SelectableText(
                  s.firstComment,
                  style: LandingType.body(
                    14,
                    lineHeight: 22,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            ChatActions(
              children: <Widget>[
                PrimaryButton(
                  label: 'Open Posts',
                  onPressed: () => context.go(ZaveRoutes.posts),
                ),
                QuietButton(label: 'Write another', onPressed: _restart),
              ],
            ),
          ],
        ),
      );
    }
    return out;
  }
}

/// Close, Plexa, "Write a post", and the day it is for.
/// The phone header of the web's Write chat (and the Write tour board): the
/// mono "Plexa" over "Write a post", Close at the right, a hairline under.
/// A planner day's line ("Wednesday’s post") is kept under the title.
class _Header extends StatelessWidget {
  const _Header({this.line});

  final String? line;

  @override
  Widget build(BuildContext context) {
    final NavigatorState nav = Navigator.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: LandingColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Plexa',
                    style: LandingType.mono(13, color: LandingColors.ink50),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      'Write a post',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.display(24, em: -0.04),
                    ),
                  ),
                  if (line != null)
                    Text(
                      line!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.mono(12, color: LandingColors.ink50),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Always there, as on the web: back where the user came from,
            // else the Planner (the web's closeTarget).
            LandingIconButton(
              glyph: LandingIcons.close,
              label: 'Close',
              onPressed: () => nav.canPop()
                  ? nav.maybePop()
                  : context.go(ZaveRoutes.planner),
            ),
          ],
        ),
      ),
    );
  }
}

/// The box at the foot: the topic, an answer, or what to change.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.mode,
    required this.busy,
    required this.hasIdeas,
    required this.onSend,
  });

  final TextEditingController controller;
  final String mode;
  final bool busy;
  final bool hasIdeas;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final String placeholder = switch (mode) {
      'topic' =>
        hasIdeas ? 'Or tell Plexa what happened…' : 'Tell Plexa what happened…',
      'answer' => 'Your answer…',
      _ => 'Tell Plexa what to change…',
    };
    final int max = mode == 'rewrite' ? instructionMax : notesMax;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: LandingColors.black,
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: LandingField(
                label: placeholder,
                hideLabel: true,
                placeholder: placeholder,
                controller: controller,
                multiline: true,
                minLines: 1,
                maxLines: 5,
                maxLength: max,
                enabled: !busy,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (BuildContext context, TextEditingValue v, _) =>
                  LandingIconButton(
                    glyph: LandingIcons.arrowRight,
                    label: 'Send',
                    tone: LandingIconButtonTone.white,
                    onPressed: busy || v.text.trim().isEmpty ? null : onSend,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `/create`: the chat for a personal account; the composer for a company
/// page, a post opened from Posts (`?postId=`) and the festive hand-off
/// (`?source=festive`) — the web's `usesWriteChat`.
class CreatePostEntry extends ConsumerWidget {
  const CreatePostEntry({
    required this.query,
    required this.composer,
    super.key,
  });

  final Map<String, String> query;

  /// The form composer, for a company page.
  final Widget composer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A post opened from Posts and the festive hand-off are the composer's,
    // for everyone (the web's `usesWriteChat`).
    if ((query['postId']?.isNotEmpty ?? false) ||
        query['source'] == 'festive') {
      return composer;
    }
    final AsyncValue<ComposeContextState> brand = ref.watch(
      composeContextControllerProvider,
    );
    final ComposeContextState? ctx = brand.value;
    if (ctx == null && brand.isLoading) {
      return const LandingScaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: LandingSkeleton(height: 120, radius: 28),
          ),
        ),
      );
    }
    if (ctx?.isCompanyBrand ?? false) return composer;
    return WriteChatPage.fromQuery(query);
  }
}
