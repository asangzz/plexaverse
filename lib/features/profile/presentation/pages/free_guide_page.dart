import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/plan/plan_limit_sheet.dart';
import '../../../../core/plan/plan_refusal.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/free_guide_controllers.dart';
import '../../domain/free_guide.dart';
import '../widgets/profile_chat_parts.dart';
import '../widgets/profile_kit.dart';

/// "Your free guide" — one short guide that solves one problem for the
/// people the user writes for, made from their own material (the web's
/// /profile/guide, components/profile/guide/GuideBuilder.tsx):
///
///   1 · Pick an idea — three from Plexa, or the user's own.
///   2 · Your guide — the outline to edit, rewrite with Plexa, or the
///       user's own PDF instead; the PDF to save or share.
///   3 · On your page — the `public_guide` box (its words verbatim) and the
///       link for LinkedIn Featured.
class FreeGuidePage extends ConsumerStatefulWidget {
  const FreeGuidePage({super.key});

  @override
  ConsumerState<FreeGuidePage> createState() => _FreeGuidePageState();
}

class _FreeGuidePageState extends ConsumerState<FreeGuidePage> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _promise = TextEditingController();
  final TextEditingController _ownTitle = TextEditingController();
  final TextEditingController _ownPromise = TextEditingController();
  final TextEditingController _ask = TextEditingController();
  final List<TextEditingController> _stepTitles = <TextEditingController>[];
  final List<TextEditingController> _stepBodies = <TextEditingController>[];

  /// The view the fields were last filled from, so a save or rewrite
  /// refills them and typing does not.
  GuideView? _filledFrom;

  /// Which idea is picked: an index into the ideas, or -1 for "My own idea".
  int? _pickedIdea;

  /// The user asked to start from another idea while one is written.
  bool _repicking = false;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _title,
      _promise,
      _ownTitle,
      _ownPromise,
      _ask,
      ..._stepTitles,
      ..._stepBodies,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(GuideView v) {
    if (identical(_filledFrom, v)) return;
    _filledFrom = v;
    _title.text = v.title ?? '';
    _promise.text = v.promise ?? '';
    final List<GuideStep> steps = v.outline?.steps ?? const <GuideStep>[];
    while (_stepTitles.length > steps.length) {
      _stepTitles.removeLast().dispose();
      _stepBodies.removeLast().dispose();
    }
    while (_stepTitles.length < steps.length) {
      _stepTitles.add(TextEditingController());
      _stepBodies.add(TextEditingController());
    }
    for (int i = 0; i < steps.length; i++) {
      _stepTitles[i].text = steps[i].title;
      _stepBodies[i].text = steps[i].body;
    }
  }

  List<GuideStep> get _steps => <GuideStep>[
    for (int i = 0; i < _stepTitles.length; i++)
      GuideStep(title: _stepTitles[i].text, body: _stepBodies[i].text),
  ];

  GuideActions get _actions => ref.read(guideActionsProvider.notifier);

  bool _dirty(GuideView v) =>
      _title.text.trim() != (v.title ?? '') ||
      (_promise.text.trim().isNotEmpty &&
          _promise.text.trim() != (v.promise ?? '')) ||
      guideOutlineChanged(v.outline, _steps);

  Future<void> _writeOutline(GuideView v) async {
    final int? i = _pickedIdea;
    if (i == null) return;
    final String title = i < 0 ? _ownTitle.text.trim() : v.ideas[i].title;
    final String promise = i < 0 ? _ownPromise.text.trim() : v.ideas[i].promise;
    if (title.isEmpty || promise.isEmpty) return;
    final bool ok = await _actions.outline(title, promise);
    if (ok && mounted) setState(() => _repicking = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<GuideWork>(guideActionsProvider, (GuideWork? _, GuideWork n) {
      final PlanRefusal? no = n.refusal;
      if (no == null) return;
      _actions.clear();
      PlanLimitSheet.show(context, no);
    });
    final AsyncValue<GuideView> read = ref.watch(freeGuideProvider);
    final GuideWork work = ref.watch(guideActionsProvider);
    final GuideView? v = read.value;
    if (v != null) _fill(v);

    return LandingScaffold(
      header: const LandingBackHeader(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LandingSize.gutter,
          12,
          LandingSize.gutter,
          48,
        ),
        children: <Widget>[
          const LandingPageTitle('Your free guide'),
          const SizedBox(height: 10),
          Text(
            'One short guide that solves one problem for the people you '
            'write for. Put its link in your LinkedIn Featured, and anyone '
            'can read it — no sign-up, no email.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 20),
          if (work.error != null) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: ProfileAlert(
                title: 'That didn’t work',
                detail: work.error!,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(label: 'Dismiss', onPressed: _actions.clear),
            ),
            const SizedBox(height: 16),
          ],
          if (v == null && read.hasError) ...<Widget>[
            const ProfileAlert(
              title: 'Couldn’t load your guide',
              detail: 'Check your connection, then try again.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: GhostButton(
                label: 'Try again',
                onPressed: () => ref.invalidate(freeGuideProvider),
              ),
            ),
          ] else if (v == null)
            const StepLoading('Loading your guide')
          else ...<Widget>[
            if (!v.ready || _repicking) ...<Widget>[
              _ideasSection(v, work),
              const SizedBox(height: 28),
            ],
            if (v.ready) ...<Widget>[
              _guideSection(v, work),
              const SizedBox(height: 28),
            ],
            _uploadSection(v, work),
            const SizedBox(height: 28),
            _pageSection(v, work),
          ],
        ],
      ),
    );
  }

  // 1 · Pick an idea ─────────────────────────────────────────────────────────

  Widget _ideasSection(GuideView v, GuideWork work) {
    final bool thinking = work.busy == 'ideas';
    final bool writing = work.busy == 'outline';
    final bool ownReady =
        _ownTitle.text.trim().isNotEmpty && _ownPromise.text.trim().isNotEmpty;
    final bool canWrite =
        _pickedIdea != null &&
        (_pickedIdea! >= 0 || ownReady) &&
        work.busy == null;
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileMonoLabel('1 · Pick an idea', header: true),
          const SizedBox(height: 14),
          if (v.ideas.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: thinking ? 'Thinking…' : 'Get 3 ideas from Plexa',
                busy: thinking,
                onPressed: work.busy != null ? null : _actions.ideas,
              ),
            )
          else ...<Widget>[
            for (int i = 0; i < v.ideas.length; i++)
              _IdeaCard(
                title: v.ideas[i].title,
                promise: v.ideas[i].promise,
                source: v.ideas[i].source,
                selected: _pickedIdea == i,
                onTap: () => setState(() => _pickedIdea = i),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: thinking ? 'Thinking…' : 'Three other ideas',
                busy: thinking,
                onPressed: work.busy != null ? null : _actions.ideas,
              ),
            ),
          ],
          const SizedBox(height: 10),
          _IdeaCard(
            title: 'My own idea',
            promise: 'Type the title and what the reader gets.',
            selected: _pickedIdea == -1,
            onTap: () => setState(() => _pickedIdea = -1),
          ),
          if (_pickedIdea == -1) ...<Widget>[
            const SizedBox(height: 8),
            LandingField(
              label: 'Title',
              controller: _ownTitle,
              maxLength: GuideLimits.title,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            LandingField(
              label: 'What the reader gets, in one line',
              controller: _ownPromise,
              maxLength: GuideLimits.promise,
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: PrimaryButton(
              label: writing
                  ? 'Writing the outline…'
                  : v.ready
                  ? 'Write a new outline'
                  : 'Write the outline',
              busy: writing,
              onPressed: canWrite ? () => _writeOutline(v) : null,
            ),
          ),
          if (v.ready) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'A new outline replaces the one you have.',
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ],
          if (_repicking) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Keep my guide',
                onPressed: () => setState(() => _repicking = false),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 2 · Your guide ───────────────────────────────────────────────────────────

  Widget _guideSection(GuideView v, GuideWork work) {
    final bool dirty = _dirty(v);
    final bool saving = work.busy == 'save';
    final bool rewriting = work.busy == 'rewrite';
    final bool canSave =
        dirty &&
        work.busy == null &&
        guideSaveValid(v, _title.text, _promise.text, _steps);
    final String? extras = v.outline?.extrasLine;
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileMonoLabel('2 · Your guide', header: true),
          if (v.contents != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              v.contents!,
              style: LandingType.mono(12, color: LandingColors.ink62),
            ),
          ],
          const SizedBox(height: 14),
          LandingField(
            label: 'Title',
            controller: _title,
            maxLength: GuideLimits.title,
            onChanged: (_) => setState(() {}),
          ),
          if (v.outline != null) ...<Widget>[
            const SizedBox(height: 12),
            LandingField(
              label: 'What the reader gets',
              controller: _promise,
              maxLength: GuideLimits.promise,
              onChanged: (_) => setState(() {}),
            ),
            for (int i = 0; i < _stepTitles.length; i++) ...<Widget>[
              const SizedBox(height: 16),
              LandingField(
                label: 'Step ${i + 1} title',
                controller: _stepTitles[i],
                maxLength: GuideLimits.stepTitle,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              LandingField(
                label: 'Step ${i + 1} text',
                controller: _stepBodies[i],
                multiline: true,
                minLines: 4,
                maxLength: GuideLimits.stepBody,
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (extras != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                extras,
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
            ],
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              PrimaryButton(
                label: saving ? 'Saving…' : 'Save changes',
                busy: saving,
                onPressed: canSave
                    ? () => _actions.save(
                        guideSavePayload(v, _title.text, _promise.text, _steps),
                      )
                    : null,
              ),
              if (work.done == 'save' && !dirty)
                Semantics(liveRegion: true, child: const SavedLine('Saved.')),
            ],
          ),
          if (v.outline != null) ...<Widget>[
            const SizedBox(height: 20),
            LandingField(
              label: 'Ask Plexa to change it',
              controller: _ask,
              placeholder: 'For example: make step 2 shorter, add a checklist',
              maxLength: GuideLimits.instruction,
              onChanged: (_) => setState(() {}),
            ),
            if (dirty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'Save your changes first, so Plexa starts from them.',
                style: LandingType.body(13, color: LandingColors.ink55),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: GhostButton(
                label: rewriting ? 'Rewriting…' : 'Rewrite the outline',
                busy: rewriting,
                onPressed:
                    dirty || work.busy != null || _ask.text.trim().isEmpty
                    ? null
                    : () async {
                        final bool ok = await _actions.rewrite(
                          v.title ?? _title.text.trim(),
                          v.promise ?? _promise.text.trim(),
                          _ask.text.trim(),
                        );
                        if (ok && mounted) _ask.clear();
                      },
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              GhostButton(
                label: 'Save or share the PDF',
                icon: LandingIcons.external,
                busy: work.busy == 'pdf',
                onPressed: work.busy != null ? null : _actions.sharePdf,
              ),
              QuietButton(
                label: 'Start from another idea',
                onPressed: work.busy != null
                    ? null
                    : () => setState(() => _repicking = true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Or use your own PDF ──────────────────────────────────────────────────────

  Widget _uploadSection(GuideView v, GuideWork work) {
    final bool uploading = work.busy == 'upload';
    return LandingPanel(
      tone: PanelTone.glass,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileMonoLabel('Or use your own PDF', header: true),
          const SizedBox(height: 10),
          if (v.upload == null) ...<Widget>[
            Text(
              'Up to 10 MB. Kept privately and shown only through your page '
              'while you choose to show it.',
              style: LandingType.body(
                14,
                height: 1.55,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: GhostButton(
                label: uploading ? 'Uploading…' : 'Upload a PDF',
                busy: uploading,
                onPressed: work.busy != null
                    ? null
                    : () => _actions.upload(
                        titleIfNone: v.title == null ? '' : null,
                      ),
              ),
            ),
          ] else ...<Widget>[
            Text(
              guideUploadLine(v.upload),
              style: LandingType.body(15, color: LandingColors.ink88),
            ),
            const SizedBox(height: 6),
            Text(
              v.uploaded
                  ? 'Your page and the download use this PDF.'
                  : 'Your page and the download use the outline.',
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                if (v.outline != null)
                  GhostButton(
                    label: v.uploaded ? 'Use the outline' : 'Use my PDF',
                    busy: work.busy == 'use',
                    onPressed: work.busy != null
                        ? null
                        : () => _actions.use(v.uploaded ? 'outline' : 'upload'),
                  ),
                QuietButton(
                  label: 'Remove my PDF',
                  busy: work.busy == 'remove',
                  onPressed: work.busy != null ? null : _actions.removeUpload,
                ),
              ],
            ),
          ],
          if (work.uploadProblem != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                work.uploadProblem!,
                style: LandingType.body(14, color: LandingColors.error),
              ),
            ),
          ],
          if (!v.ready && v.upload == null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Download the guide once it is made.',
              style: LandingType.body(13, color: LandingColors.ink55),
            ),
          ],
          if (v.ready && v.outline == null) ...<Widget>[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: QuietButton(
                label: 'Save or share the PDF',
                busy: work.busy == 'pdf',
                onPressed: work.busy != null ? null : _actions.sharePdf,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 3 · On your page ─────────────────────────────────────────────────────────

  Widget _pageSection(GuideView v, GuideWork work) {
    final ({bool checked, bool grantDisabled, String? heldLine}) box =
        guideToggleState(v);
    final String? handle = handleFromGuideUrl(v.publicUrl);
    final bool busy = work.busy == 'show';
    return LandingPanel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileMonoLabel('3 · On your page', header: true),
          const SizedBox(height: 12),
          if (!v.profilePublished) ...<Widget>[
            Text(
              'Your guide lives on your public page, which is offline. Put '
              'it online from Profile → Public profile, then come back here. '
              'You can still download the PDF and add it to LinkedIn '
              'Featured yourself.',
              style: LandingType.body(
                14,
                height: 1.55,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (v.profilePublished && !v.ready) ...<Widget>[
            Text(
              'Make your guide first: pick an idea above, or upload a PDF.',
              style: LandingType.body(
                14,
                height: 1.55,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 12),
          ],
          LandingCheckRow(
            label: kGuideToggleLabel,
            description: '${guideConsentWords(handle)}\n\n$kGuideToggleLine',
            value: box.checked,
            onChanged: busy || (box.grantDisabled && !box.checked)
                ? null
                : (bool on) => _actions.show(on),
          ),
          if (box.heldLine != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              box.heldLine!,
              style: LandingType.body(14, color: LandingColors.ink62),
            ),
          ],
          if (v.showOnPage && v.publicUrl != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              'Your guide’s link',
              style: LandingType.body(14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            SelectableText(
              featuredLinkLabel(v.publicUrl!),
              style: LandingType.mono(14, color: LandingColors.white),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: GhostButton(
                label: 'Copy link for LinkedIn Featured',
                icon: LandingIcons.copy,
                onPressed: () => copyStepText(
                  context,
                  v.publicUrl!,
                  said:
                      'Copied. On LinkedIn: your profile → Add section → '
                      'Featured → Add a link.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            kGuideLinkLine,
            style: LandingType.body(
              13,
              height: 1.5,
              color: LandingColors.ink55,
            ),
          ),
        ],
      ),
    );
  }
}

/// One idea as a radio card.
class _IdeaCard extends StatelessWidget {
  const _IdeaCard({
    required this.title,
    required this.promise,
    required this.selected,
    required this.onTap,
    this.source = '',
  });

  final String title;
  final String promise;
  final String source;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        child: LandingPressable(
          onTap: onTap,
          selected: selected,
          builder: (BuildContext context, bool down) => Container(
            constraints: const BoxConstraints(minHeight: LandingSize.hit),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: selected ? LandingColors.ghostHover : LandingColors.glass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? LandingColors.lavender
                    : LandingColors.glassLine,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: LandingType.body(16, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  promise,
                  style: LandingType.body(
                    14,
                    height: 1.45,
                    color: LandingColors.ink88,
                  ),
                ),
                if (source.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    source,
                    style: LandingType.mono(12, color: LandingColors.ink55),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
