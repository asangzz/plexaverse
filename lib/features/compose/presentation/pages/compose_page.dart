import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/platform/image_picking.dart';
import '../../../../core/router/zave_routes.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/compose_controller.dart';
import '../../domain/compose_context.dart';
import '../../domain/compose_draft.dart';
import '../../domain/compose_models.dart';
import '../../domain/compose_status.dart';
import '../../domain/linkedin_account.dart';
import '../../domain/write_chat_rules.dart' show aiWrittenMarker;
import '../compose_words.dart';
import '../widgets/company_poster_style_picker.dart';
import '../widgets/compose_bits.dart';
import '../widgets/goes_out.dart';
import '../widgets/image_choice.dart';
import '../widgets/linkedin_connection_panel.dart';
import '../widgets/linkedin_preview.dart';
import '../widgets/notes_panel.dart';
import '../widgets/post_optimizer_card.dart';
import '../widgets/post_text_card.dart';
import '../widgets/template_gallery_sheet.dart';
import '../widgets/write_states.dart';

/// **Write** — the composer, the web's `/create` and `/company-post`, drawn
/// as the LandingCreate and LandingWrite* boards: the notes Plexa writes
/// from, then the draft edited in place, its image, its review and when it
/// goes out, with Save draft / Submit for approval pinned at the foot.
///
/// ## One screen, two routes
///
/// Both web routes render the same `PostEditor`; the difference is
/// `UserPreferences.brandType`, which this screen reads for itself. So it is
/// one page that branches on the same flag.
///
/// ## What is not here, and why
///
/// • **The chat Write** (the web's LandingChatWrite boards) — the app has
///   no chat composer; this is the form composer.
/// • **Today's planned post, the Substance Bank, the allowance lines and
///   "Fix with AI"** — the app has no read for any of them yet.
/// • **Poll mode** — hidden on the web too.
///
/// ## A post opened from Posts, and the festive hand-off
///
/// `/create?postId=` opens a saved post here (the web's PostEditor with
/// `?postId=`): its text, title, image and time are seeded, Plexa's notes are
/// not shown (the post is already written), and Save draft / Submit for
/// approval save THAT post (`PATCH /posts/{id}`), leaving its image alone
/// unless it was changed. `/create?source=festive` opens with the festive
/// poster handed in ([ComposeHandoff]) as the image.
class ComposePage extends ConsumerStatefulWidget {
  const ComposePage({
    this.onOpenSettings,
    this.postId,
    this.fromFestive = false,
    super.key,
  });

  /// Routes to settings, where LinkedIn is connected. Supplied by the shell,
  /// which owns the router; null hides the shortcut and leaves the line,
  /// which still tells the user where to go.
  final VoidCallback? onOpenSettings;

  /// The post opened from Posts (`?postId=`), or null for a new post.
  final String? postId;

  /// `?source=festive`: the festive poster is handed in as the image.
  final bool fromFestive;

  @override
  ConsumerState<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends ConsumerState<ComposePage> {
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _body = TextEditingController();
  final TextEditingController _reference = TextEditingController();
  final FocusNode _bodyFocus = FocusNode();
  final ScrollController _scroll = ScrollController();
  final GlobalKey _problemKey = GlobalKey();

  PostRole? _role;
  ComposeTone _tone = ComposeTone.professional;
  ComposeLength _length = ComposeLength.medium;
  String? _posterTag;

  /// A company page's poster style; null = the page's saved default.
  String? _posterStyle;
  bool _showReference = false;

  /// The template applied last — marked in the gallery (the web's
  /// `selectedTemplateId`, set only once a template was applied).
  String? _templateId;

  /// The text as Plexa last wrote it. The draft's chip reads "AI draft"
  /// while the text is still this, and a rewrite over anything else asks
  /// first — it would replace the user's own words.
  String? _aiBaseline;

  /// A post opened from Posts that Plexa wrote and the person had already
  /// edited: the text as opened stands in for Plexa's (the web's
  /// `openedAiText`), so "Edited by you" holds while some of it survives.
  String? _openedAiText;

  /// The text step failed: "Plexa couldn't write the post" shows above the
  /// kept draft until the next write.
  bool _writeFailed = false;
  String? _writeError;

  /// The opened post has been seeded into the draft (once per post).
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _bodyFocus.addListener(_onFocus);
    final String? id = widget.postId;
    if (id != null) {
      ref.listenManual<AsyncValue<ExistingPost>>(
        composeExistingPostProvider(id),
        (_, AsyncValue<ExistingPost> next) {
          final ExistingPost? post = next.value;
          if (post != null && !_seeded) {
            // After the frame: a provider may not change while building.
            WidgetsBinding.instance.addPostFrameCallback((_) => _seed(post));
          }
        },
        fireImmediately: true,
      );
    } else if (widget.fromFestive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ComposeHandoffImage? handed = ref
            .read(composeHandoffProvider.notifier)
            .take();
        if (handed != null) {
          _drafts.setTemplateImage(handed.image, title: handed.title);
        }
      });
    }
  }

  void _seed(ExistingPost post) {
    if (!mounted || _seeded) return;
    _seeded = true;
    _drafts.loadExisting(post);
    _body.text = post.content;
    _title.text = post.title ?? '';
    // "AI draft" only while the text is still Plexa's, as the server says;
    // "Edited by you" while some of an edited one survives.
    final bool plexas = post.aiWritten && post.content.isNotEmpty;
    setState(() {
      _aiBaseline = plexas && !post.contentEdited ? post.content : null;
      _openedAiText = plexas && post.contentEdited ? post.content : null;
    });
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _bodyFocus.removeListener(_onFocus);
    _notes.dispose();
    _title.dispose();
    _body.dispose();
    _reference.dispose();
    _bodyFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  ComposeActions get _actions => ref.read(composeActionsProvider.notifier);
  ComposeDraftController get _drafts =>
      ref.read(composeDraftControllerProvider.notifier);

  /// Pushes draft text into the fields when something OTHER than typing
  /// changed it — a generation, or the reset after a save. When the user
  /// types, the controller already holds the text, so nothing is written
  /// back and the caret does not jump.
  void _onDraft(ComposeDraft? _, ComposeDraft next) {
    if (_body.text != next.content) {
      _aiBaseline = next.content.trim().isEmpty ? null : next.content;
      _body.text = next.content;
    }
    if (_title.text != next.title) _title.text = next.title;
  }

  void _onStatus(ComposeStatus? prev, ComposeStatus next) {
    final bool wasWriting = prev?.busy == ComposeBusy.writing;
    final bool wasGenerating = prev?.isGenerating ?? false;

    if (next.busy == ComposeBusy.writing && _writeFailed) {
      setState(() => _writeFailed = false);
    }
    if (wasWriting && next.error != null && !next.insufficientXp) {
      setState(() {
        _writeFailed = true;
        _writeError = next.error;
      });
    }
    if (wasGenerating &&
        next.insufficientXp &&
        !(prev?.insufficientXp ?? false)) {
      showWriteRefusalSheet(context, _actions.refusal);
    }
    if (next.outcome != null &&
        prev?.outcome == null &&
        widget.postId != null) {
      // A post opened from Posts: saved, so back to it (the web goes back
      // to Posts).
      showLandingToast(
        context,
        next.outcome == ComposeOutcome.draftSaved
            ? 'Saved as draft.'
            : 'Submitted for approval.',
      );
      // Opened straight from a link (nothing under it), go to the post.
      final NavigatorState nav = Navigator.of(context);
      if (nav.canPop()) {
        nav.pop();
      } else {
        context.go(ZaveRoutes.post(widget.postId!));
      }
      return;
    }
    if (next.outcome != null && prev?.outcome == null) {
      // Saved: the next post starts clean, and the outcome is in view.
      _notes.clear();
      _reference.clear();
      setState(() {
        _role = null;
        _showReference = false;
        _writeFailed = false;
        _aiBaseline = null;
      });
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
    if (!wasWriting && next.error != null && prev?.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? c = _problemKey.currentContext;
        if (c != null && c.mounted) Scrollable.ensureVisible(c);
      });
    }
  }

  Future<bool> _confirmRewrite() async {
    final bool? ok = await LandingSheet.show<bool>(
      context,
      builder: (BuildContext ctx) => LandingSheet(
        title: 'Rewrite replaces your edits',
        description:
            'Plexa rewrites the whole post from your notes. Your edits go.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              inMutuallyExclusiveGroup: true,
              checked: true,
              child: LandingPanel(
                tone: PanelTone.lavender,
                radius: 20,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Text(
                  'The whole post',
                  style: LandingType.body(
                    16,
                    weight: FontWeight.w700,
                    color: LandingColors.lavenderInk,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Rewrite the whole post',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 6),
            Center(
              child: ComposeTextLink(
                label: 'Keep my edits',
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ),
          ],
        ),
      ),
    );
    return ok ?? false;
  }

  /// Write it / Rewrite. A rewrite over text the person changed asks first.
  Future<void> _write() async {
    if (ref.read(composeActionsProvider).isBusy) return;
    final String topic = composeTopic(_notes.text, _role);
    if (_notes.text.trim().isEmpty) return;
    final String content = ref.read(composeDraftControllerProvider).content;
    if (content.trim().isNotEmpty && content != _aiBaseline) {
      if (!await _confirmRewrite() || !mounted) return;
    }
    await _actions.generate(
      topic: topic,
      tone: _tone,
      length: _length,
      posterTag: _posterTag,
      posterStyle: _posterStyle,
      reference: _reference.text.trim(),
    );
  }

  Future<void> _onImagePick(ImagePick pick) async {
    switch (pick) {
      case ImagePick.newPoster:
        await _actions.regeneratePoster();
      case ImagePick.none:
        _drafts.removeImage();
      case ImagePick.template:
        final String? id = await pickTemplate(context, selectedId: _templateId);
        if (id == null || !mounted) return;
        // A failure shows on the problem card, as every composer error does.
        final bool applied = await _actions.applyTemplate(id);
        if (applied && mounted) setState(() => _templateId = id);
      case ImagePick.photo || ImagePick.camera:
        final ImageSourceKind source = sourceFor(pick)!;
        final String? error = await _drafts.pickImage(source);
        if (error != null && mounted) showLandingToast(context, error);
    }
  }

  void _onBody(String value) {
    _actions.clearFeedback();
    _drafts.setContent(value);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ComposeDraft>(composeDraftControllerProvider, _onDraft);
    ref.listen<ComposeStatus>(composeActionsProvider, _onStatus);

    final AsyncValue<ComposeContextState> brandAsync = ref.watch(
      composeContextControllerProvider,
    );
    final ComposeDraft draft = ref.watch(composeDraftControllerProvider);
    final ComposeStatus status = ref.watch(composeActionsProvider);
    final ComposeContextState? brand = brandAsync.value;
    final bool isCompany = brand?.isCompanyBrand ?? false;
    final List<PosterTagOption> styles =
        (ref.watch(posterTagOptionsProvider).value ?? const <PosterTagOption>[])
            .where((PosterTagOption o) => o.usable)
            .toList(growable: false);

    final LinkedinAccount? account = brand?.activeAccount(draft.accountId);
    final String? authorName = brand == null
        ? null
        : isCompany
        ? brand.companyPageLabel
        : account?.displayName;
    final String? authorImage = isCompany ? null : account?.profileImage;
    final String? authorLine = isCompany
        ? 'LinkedIn Company Page'
        : (account?.profileHeadline?.trim().isNotEmpty ?? false)
        ? account!.profileHeadline!.trim()
        : null;

    final DateTime? at = draft.scheduledFor;
    final bool writing = status.busy == ComposeBusy.writing;
    final bool showProblem =
        (status.error != null || status.insufficientXp) &&
        !(_writeFailed && !status.insufficientXp);
    // The web's draftOriginOf: the same rule as the marker a save sends.
    final AiWrittenMark marker = aiWrittenMarker(
      draft.content,
      _aiBaseline,
      openedAiText: _openedAiText,
    );
    final DraftOrigin origin = !marker.aiWritten
        ? DraftOrigin.hand
        : marker.aiEdited
        ? DraftOrigin.edited
        : DraftOrigin.ai;

    final String? postId = widget.postId;
    if (postId != null && !_seeded) {
      final AsyncValue<ExistingPost> opened = ref.watch(
        composeExistingPostProvider(postId),
      );
      return LandingScaffold(
        bottomSafe: true,
        header: const _CloseHeader(line: 'Your post'),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: opened.hasError && !opened.isLoading
              ? _OpenFailed(
                  onRetry: () =>
                      ref.invalidate(composeExistingPostProvider(postId)),
                )
              : const LandingSkeletonGroup(
                  label: 'Opening your post',
                  child: Column(
                    children: <Widget>[
                      LandingSkeleton(height: 72, radius: 24),
                      SizedBox(height: 14),
                      LandingSkeleton(height: 260, radius: 32),
                    ],
                  ),
                ),
        ),
      );
    }
    final bool editing = draft.postId != null;

    final List<Widget> sections = <Widget>[
      if (status.outcome != null) ComposeOutcomeCard(status: status),
      _TitleBlock(isCompany: isCompany, opened: editing),
      if (!editing && !isCompany)
        RoleChips(
          role: _role,
          onRoleChange: (PostRole? r) => setState(() => _role = r),
          disabled: status.isGenerating,
        ),
      if (!editing)
        ListenableBuilder(
          listenable: _notes,
          builder: (BuildContext context, Widget? _) => NotesCard(
            controller: _notes,
            onChanged: (_) {},
            isGenerating: status.isGenerating,
            hasContent: draft.content.trim().isNotEmpty,
            canWrite: _notes.text.trim().isNotEmpty && !status.isBusy,
            onWrite: _write,
            progress: status.isGenerating ? status.progress : null,
          ),
        ),
      if (!editing)
        WritingOptions(
          tone: _tone,
          onToneChange: (ComposeTone t) => setState(() => _tone = t),
          length: _length,
          onLengthChange: (ComposeLength l) => setState(() => _length = l),
          posterStyles: styles,
          posterTag: _posterTag,
          onPosterTagChange: (String? t) => setState(() => _posterTag = t),
          referenceController: _reference,
          showReference: _showReference,
          onShowReferenceChange: (bool v) => setState(() => _showReference = v),
          isGenerating: status.isGenerating,
        ),
      if (isCompany && !editing)
        CompanyPosterStylePicker(
          value: _posterStyle,
          enabled: !status.isGenerating,
          onChanged: (String? v) => setState(() => _posterStyle = v),
        ),
      if (writing)
        const WritingCard()
      else ...<Widget>[
        if (_writeFailed)
          WriteFailedCard(
            reason: _writeError,
            onRetry: _notes.text.trim().isEmpty || status.isBusy
                ? null
                : _write,
          ),
        PostTextCard(
          controller: _body,
          focusNode: _bodyFocus,
          onChanged: _onBody,
          origin: origin,
          charCount: draft.charCount,
          nearLimit: draft.nearLimit,
          authorName: authorName,
          authorImage: authorImage,
          when: at == null ? null : fullPostTime(at),
        ),
        PostOptimizerCard(content: draft.content),
      ],
      if (showProblem)
        KeyedSubtree(
          key: _problemKey,
          child: ComposeProblemCard(
            status: status,
            refusal: status.insufficientXp ? _actions.refusal : null,
            // A poster was attempted and did not land: the brief is kept and
            // there is no image. Not offered when a limit refused it.
            onRetryPoster:
                draft.lastPosterPrompt != null &&
                    draft.image == null &&
                    !status.insufficientXp
                ? _actions.regeneratePoster
                : null,
          ),
        ),
      ImageChoice(
        image: draft.image,
        canMakePoster: draft.lastPosterPrompt != null,
        busy: status.isBusy,
        busyLabel: status.busy == ComposeBusy.designing
            ? 'Designing your poster…'
            : status.busy == ComposeBusy.applyingTemplate
            ? 'Applying the template…'
            : null,
        onPick: _onImagePick,
      ),
      GoesOut(
        draft: draft,
        preferredTime: brand?.preferences.preferredTime ?? '09:00',
        onScheduled: _drafts.setScheduled,
        onDate: _drafts.setDate,
        onTime: _drafts.setTime,
      ),
      LandingField(
        label: 'Post title (optional)',
        hideLabel: true,
        controller: _title,
        placeholder: 'Post title (optional)',
        onChanged: (String value) {
          _actions.clearFeedback();
          _drafts.setTitle(value);
        },
      ),
      brandAsync.when(
        loading: () => const LandingSkeletonGroup(
          label: 'Checking your LinkedIn connection',
          child: LandingSkeleton(height: 68, radius: 20),
        ),
        error: (Object e, StackTrace _) => _ContextError(
          onRetry: () => ref.invalidate(composeContextControllerProvider),
        ),
        data: (ComposeContextState state) => LinkedInConnectionPanel(
          state: state,
          selectedAccountId: draft.accountId,
          onSelectAccount: _drafts.setAccount,
          onOpenSettings: widget.onOpenSettings,
        ),
      ),
      if (isCompany)
        GhostButton(
          label: 'Publish now to ${brand?.companyPageLabel ?? 'the page'}',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed:
              draft.canSubmit &&
                  !status.isBusy &&
                  (brand?.companyAccount != null)
              ? _actions.publishToCompanyPage
              : null,
          busy:
              (status.isSubmitting || status.busy == ComposeBusy.publishing) &&
              status.intent == ComposeOutcome.published,
        ),
      LinkedInPreview(
        content: draft.content,
        name: authorName,
        headline: authorLine,
        avatarUrl: authorImage,
        image: draft.image,
      ),
    ];

    return LandingScaffold(
      bottomSafe: true,
      header: _CloseHeader(
        line: at == null
            ? (editing ? 'Your post' : 'A post of your own')
            : postSlotLabel(at),
      ),
      body: ListView.separated(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        itemCount: sections.length,
        separatorBuilder: (BuildContext _, int _) => const SizedBox(height: 14),
        itemBuilder: (BuildContext _, int i) => sections[i],
      ),
      bottom: _bodyFocus.hasFocus
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: PrimaryButton(
                label: 'Done editing',
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: _bodyFocus.unfocus,
              ),
            )
          : _CommitBar(
              saving: status.isSubmitting,
              savingDraft:
                  status.isSubmitting &&
                  status.intent == ComposeOutcome.draftSaved,
              submitting:
                  status.isSubmitting &&
                  (status.intent == ComposeOutcome.submitted ||
                      status.intent == ComposeOutcome.scheduled),
              blockedReason: status.isGenerating
                  ? 'Plexa is writing the post.'
                  : !draft.canSubmit
                  ? 'Write or paste your post first.'
                  : null,
              onSaveDraft: draft.canSubmit && !status.isBusy
                  ? () => _actions.saveDraft(marker: marker)
                  : null,
              onSubmit: draft.canSubmit && !status.isBusy
                  ? () => _actions.submitForApproval(marker: marker)
                  : null,
            ),
    );
  }
}

/// The close circle and, beside it, which post this is (LandingCreate).
class _CloseHeader extends StatelessWidget {
  const _CloseHeader({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    final NavigatorState nav = Navigator.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: <Widget>[
          if (nav.canPop()) ...<Widget>[
            LandingIconButton(
              glyph: LandingIcons.close,
              label: 'Close',
              onPressed: () => nav.maybePop(),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
        ],
      ),
    );
  }
}

/// "What happened?" and what Plexa does with the answer — or, for a post
/// opened from Posts, "Your post" and the web's opened lead.
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.isCompany, this.opened = false});

  final bool isCompany;
  final bool opened;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            opened ? 'Your post' : 'What happened?',
            style: LandingType.display(30, em: -0.04, height: 1.05),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          opened
              ? 'Your post from Posts. Nothing goes out until you approve it.'
              : 'Tell Plexa in your words. The post is written by AI from '
                    'your notes.',
          style: LandingType.body(15, height: 1.7, color: LandingColors.ink62),
        ),
        if (isCompany) ...<Widget>[
          const SizedBox(height: 10),
          const LandingChip(label: 'Company brand', dot: LandingColors.live),
        ],
      ],
    );
  }
}

/// Save draft / Submit for approval, pinned at the foot — the web's
/// `CommitBar`. The labels never wrap inside a pill: a narrow screen puts
/// them on two lines instead.
class _CommitBar extends StatelessWidget {
  const _CommitBar({
    required this.saving,
    required this.savingDraft,
    required this.submitting,
    required this.blockedReason,
    required this.onSaveDraft,
    required this.onSubmit,
  });

  final bool saving;
  final bool savingDraft;
  final bool submitting;

  /// Why Submit is off, in words — or null when it is on.
  final String? blockedReason;
  final VoidCallback? onSaveDraft;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: LandingColors.black,
        border: Border(top: BorderSide(color: LandingColors.hairline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: <Widget>[
                GhostButton(
                  label: 'Save draft',
                  size: LandingButtonSize.lg,
                  busy: savingDraft,
                  onPressed: saving ? null : onSaveDraft,
                ),
                PrimaryButton(
                  label: 'Submit for approval',
                  size: LandingButtonSize.lg,
                  busy: submitting,
                  onPressed: saving || blockedReason != null ? null : onSubmit,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                blockedReason ?? 'It won’t go out until you approve it.',
                style: blockedReason != null
                    ? LandingType.body(
                        13,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: const Color(0xCCFFFFFF),
                      )
                    : LandingType.small,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The post opened from Posts could not be read.
class _OpenFailed extends StatelessWidget {
  const _OpenFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: Text(
            'Couldn’t open that post. Check your connection and try again.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink88,
            ),
          ),
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: 'Try again',
          icon: LandingIcons.retry,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// The accounts / preferences call failed. The editor still works — a draft
/// can be saved without knowing which account will publish it.
class _ContextError extends StatelessWidget {
  const _ContextError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ComposeGlassRow(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: ComposeDot(LandingColors.xp),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "We couldn't check your LinkedIn connection. You can still "
                  'write and save a draft.',
                  style: LandingType.body(
                    14,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GhostButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}
