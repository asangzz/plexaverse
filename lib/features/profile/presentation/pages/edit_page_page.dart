import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../application/profile_controllers.dart';
import '../profile_format.dart';
import '../widgets/handle_field.dart';
import '../widgets/linkedin_pdf_sheet.dart';
import '../widgets/page_extras_card.dart';
import '../widgets/profile_kit.dart';
import '../widgets/public_page_sheets.dart';

/// "Edit my page" — the LandingProfileEdit board (the web's
/// `EditPageClient`): what the public page at plexaverse.com/`<handle>` shows,
/// edited in one place.
///
///   Your page — online for anyone (with the follower count) or offline; the
///               page address (`PUT /profile`, the same handle rule and
///               availability check as the publish step).
///   About you — role, headline, About, experience and skills: the user's
///               preferences (`PATCH /user/preferences`, only what changed),
///               the same rows the page, the CV and the posts read.
///               Experience is filled from the LinkedIn PDF or typed one role
///               at a time ("Type it").
///   Save changes, and "Take my page offline" (a confirm first).
///
/// The page is not published: the address and "Take my page offline" give way
/// to where to put it online — never a silent publish from here.
class EditPagePage extends ConsumerStatefulWidget {
  const EditPagePage({this.openTypeRole = false, super.key});

  /// Open with "Type it" showing (the owner's nudge on their page).
  final bool openTypeRole;

  @override
  ConsumerState<EditPagePage> createState() => _EditPagePageState();
}

class _EditPagePageState extends ConsumerState<EditPagePage> {
  final TextEditingController _handle = TextEditingController();
  final TextEditingController _role = TextEditingController();
  final TextEditingController _headline = TextEditingController();
  final TextEditingController _about = TextEditingController();
  final TextEditingController _skillsText = TextEditingController();
  final TextEditingController _newTitle = TextEditingController();
  final TextEditingController _newCompany = TextEditingController();
  final TextEditingController _newWhen = TextEditingController();
  final FocusNode _roleFocus = FocusNode();

  /// The fields the person changed: every other field follows the record,
  /// so a save made elsewhere (the PDF import) shows here at once and "Save
  /// changes" never writes the old values back over it.
  final Set<String> _touched = <String>{};
  bool _filling = false;

  /// First build done: before it, the record's first values are written
  /// straight in (no rebuild is due yet).
  bool _built = false;

  void _set(VoidCallback fn) => _built && mounted ? setState(fn) : fn();

  List<String> _skills = <String>[];
  List<ProfilePosition> _positions = <ProfilePosition>[];
  late bool _typingRole = widget.openTypeRole;
  bool _skillsOpen = false;

  Timer? _debounce;
  String _settled = '';

  /// Saving, read off the two controllers that do the saving (build watches
  /// both), so the flag outlives this widget and never disagrees with them.
  bool get _busy =>
      ref.read(publicProfileActionsProvider).saving ||
      ref.read(profileDetailsSaveProvider).isLoading;
  ({bool ok, String text})? _result;

  @override
  void initState() {
    super.initState();
    _watchField(_handle, 'handle', onChange: _handleTyped);
    _watchField(_role, 'profession');
    _watchField(_headline, 'headline');
    _watchField(_about, 'summary');
    for (final TextEditingController c in <TextEditingController>[
      _skillsText,
      _newTitle,
      _newCompany,
      _newWhen,
    ]) {
      c.addListener(() => _set(() {}));
    }
    ref.listenManual<AsyncValue<UserPreferences>>(
      preferencesControllerProvider,
      (_, AsyncValue<UserPreferences> next) => _fillPrefs(next.value),
      fireImmediately: true,
    );
    ref.listenManual<AsyncValue<PublicProfileSettings>>(
      publicProfileSettingsControllerProvider,
      (_, AsyncValue<PublicProfileSettings> next) {
        final PublicProfileSettings? s = next.value;
        if (s == null || _touched.contains('handle')) return;
        _fill(_handle, s.handle ?? '');
        _settled = _handle.text.trim();
      },
      fireImmediately: true,
    );
    ref.listenManual<AsyncValue<List<ProfilePosition>>>(
      profilePositionsProvider,
      (_, AsyncValue<List<ProfilePosition>> next) {
        final List<ProfilePosition>? list = next.value;
        if (list == null || _touched.contains('positions')) return;
        _set(() => _positions = List<ProfilePosition>.of(list));
      },
      fireImmediately: true,
    );
  }

  void _watchField(
    TextEditingController c,
    String key, {
    VoidCallback? onChange,
  }) {
    c.addListener(() {
      if (!_filling) {
        _touched.add(key);
        onChange?.call();
      }
      _set(() {});
    });
  }

  void _fill(TextEditingController c, String value) {
    if (c.text == value) return;
    _filling = true;
    c.text = value;
    _filling = false;
  }

  void _fillPrefs(UserPreferences? p) {
    if (p == null) return;
    if (!_touched.contains('profession')) _fill(_role, p.profession ?? '');
    if (!_touched.contains('headline')) _fill(_headline, p.headline ?? '');
    if (!_touched.contains('summary')) _fill(_about, p.summary ?? '');
    if (!_touched.contains('skills')) {
      _set(() => _skills = List<String>.of(p.skills));
    }
  }

  void _handleTyped() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _settled = _handle.text.trim());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final TextEditingController c in <TextEditingController>[
      _handle,
      _role,
      _headline,
      _about,
      _skillsText,
      _newTitle,
      _newCompany,
      _newWhen,
    ]) {
      c.dispose();
    }
    _roleFocus.dispose();
    super.dispose();
  }

  /// The PATCH body: each field whose (trimmed) value differs from the
  /// record — the web's `prefsChanges`.
  Map<String, dynamic> _changes(
    UserPreferences p,
    List<ProfilePosition> record,
  ) {
    final Map<String, dynamic> out = <String, dynamic>{};
    void text(String key, String form, String? was) {
      if (form.trim() != (was ?? '').trim()) out[key] = form.trim();
    }

    text('profession', _role.text, p.profession);
    text('headline', _headline.text, p.headline);
    text('summary', _about.text, p.summary);
    if (_skills.join('\u0000') != p.skills.join('\u0000')) {
      out['skills'] = _skills;
    }
    if (!_samePositions(_positions, record)) {
      out['positions'] = <Map<String, dynamic>>[
        for (final ProfilePosition r in _positions) r.raw,
      ];
    }
    return out;
  }

  static bool _samePositions(List<ProfilePosition> a, List<ProfilePosition> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!identical(a[i].raw, b[i].raw) &&
          (a[i].title != b[i].title ||
              a[i].company != b[i].company ||
              (a[i].duration ?? '') != (b[i].duration ?? ''))) {
        return false;
      }
    }
    return true;
  }

  Future<void> _save({
    required bool changedHandle,
    required String typed,
    required Map<String, dynamic> changes,
  }) async {
    setState(() => _result = null);
    if (changedHandle) {
      final bool ok = await ref
          .read(publicProfileActionsProvider.notifier)
          .publish(handle: typed);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _result = (
            ok: false,
            text:
                ref.read(publicProfileActionsProvider).error ??
                'Nothing changed. Try once more.',
          );
        });
        return;
      }
      _touched.remove('handle');
    }
    if (changes.isNotEmpty) {
      final bool ok = await ref
          .read(profileDetailsSaveProvider.notifier)
          .save(changes);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _result = (ok: false, text: 'Nothing changed. Try once more.');
        });
        return;
      }
    }
    // Saved: the record now holds these values, so the fields follow it.
    _touched.clear();
    setState(() {
      _result = (
        ok: true,
        text: changedHandle
            ? 'Saved. Your page is now at plexaverse.com/$typed.'
            : 'Saved. Your page shows it now.',
      );
    });
  }

  Future<void> _takeOffline(String? handle) async {
    setState(() => _result = null);
    final bool off = await showTakeOfflineSheet(context, handle);
    if (!off || !mounted) return;
    _touched.remove('handle');
    _fill(_handle, '');
    setState(
      () => _result = (
        ok: true,
        text:
            'Your page is offline and your address is free for someone '
            'else.',
      ),
    );
  }

  Future<void> _uploadPdf(bool cvReady) async {
    final PdfSheetOutcome outcome = await showLinkedInPdfSheet(
      context,
      cvReady: cvReady,
    );
    // This page has its own role field: close the sheet and go there.
    if (outcome == PdfSheetOutcome.typeRole && mounted) {
      _roleFocus.requestFocus();
    }
  }

  void _addRole() {
    final String title = _newTitle.text.trim();
    final String company = _newCompany.text.trim();
    if (title.isEmpty || company.isEmpty) return;
    setState(() {
      _touched.add('positions');
      _positions = <ProfilePosition>[
        ..._positions,
        ProfilePosition.typed(
          title: title,
          company: company,
          duration: _newWhen.text,
        ),
      ];
      _typingRole = false;
    });
    _newTitle.clear();
    _newCompany.clear();
    _newWhen.clear();
  }

  @override
  Widget build(BuildContext context) {
    _built = true;
    // Kept alive while this page is open: the saves below are awaited, and
    // an unwatched save would be disposed before it refreshes the record.
    ref
      ..watch(publicProfileActionsProvider)
      ..watch(profileDetailsSaveProvider);
    final AsyncValue<PublicProfileSettings> settingsRead = ref.watch(
      publicProfileSettingsControllerProvider,
    );
    final AsyncValue<UserPreferences> prefsRead = ref.watch(
      preferencesControllerProvider,
    );
    final PublicProfileSettings? data = settingsRead.value;
    final UserPreferences? prefs = prefsRead.value;
    final bool published =
        data != null && data.published && data.handle != null;

    final Widget body;
    if (data == null || prefs == null) {
      final bool failed =
          (data == null && settingsRead.hasError) ||
          (prefs == null && prefsRead.hasError);
      body = failed
          ? _LoadFailed(
              onRetry: () => ref
                ..invalidate(publicProfileSettingsControllerProvider)
                ..invalidate(preferencesControllerProvider),
            )
          : const _Loading();
    } else {
      body = _form(context, data, prefs, published);
    }

    return LandingScaffold(
      header: LandingBackHeader(
        backLabel: published ? 'Back to your public page' : 'Back to Profile',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 56),
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Edit my page',
              style: LandingType.display(36, em: -0.045, height: 1.04),
            ),
          ),
          const SizedBox(height: 18),
          body,
          if (data != null && prefs != null) ...<Widget>[
            const SizedBox(height: 32),
            PageExtrasCard(handle: data.handle, published: published),
          ],
        ],
      ),
    );
  }

  Widget _form(
    BuildContext context,
    PublicProfileSettings data,
    UserPreferences prefs,
    bool published,
  ) {
    final List<ProfilePosition> record =
        ref.watch(profilePositionsProvider).value ?? const <ProfilePosition>[];
    final int? followers = published
        ? ref.watch(ownPageProvider(data.handle!)).value?.followers
        : null;
    final HandleStatus status = watchHandleStatus(
      ref,
      raw: _handle.text,
      current: data.handle,
      settled: _settled,
      emptyProblem: 'Your page needs an address.',
    );
    final bool changedHandle = published && status.changed;
    final bool handleOk = !changedHandle || status.ok;
    // The role is the one thing the posts need: changed, never emptied.
    final bool roleMissing =
        (prefs.profession?.trim().isNotEmpty ?? false) &&
        _role.text.trim().isEmpty;
    final Map<String, dynamic> changes = _changes(prefs, record);
    final bool dirty = changedHandle || changes.isNotEmpty;
    final bool canSave = dirty && handleOk && !roleMissing && !_busy;
    final TextStyle quiet = LandingType.body(
      14,
      height: 1.6,
      color: LandingColors.ink62,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const ProfileMonoLabel('Your page', size: 14, header: true),
        const SizedBox(height: 12),
        Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: published
                      ? LandingColors.live
                      : const Color(0x66FFFFFF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  published ? 'Online for anyone' : 'Offline',
                  style: LandingType.body(16, weight: FontWeight.w700),
                ),
              ),
              if (followers != null)
                Text(
                  followersLine(followers),
                  style: LandingType.body(13, color: LandingColors.ink62),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (published)
          HandleField(
            label: 'Page address',
            controller: _handle,
            status: status,
            rule: '3 to 30 letters, numbers or single hyphens.',
            enabled: !_busy,
          )
        else
          Text(
            'Your page is offline. Put it online from Profile → Public '
            'profile, where you choose its address and see what you agree '
            'to. What you save here shows once it is online.',
            style: quiet,
          ),
        const SizedBox(height: 22),
        const ProfileMonoLabel('About you', size: 14, header: true),
        const SizedBox(height: 14),
        LandingField(
          label: 'Your role',
          controller: _role,
          focusNode: _roleFocus,
          maxLength: 120,
          enabled: !_busy,
          textCapitalization: TextCapitalization.sentences,
          error: roleMissing
              ? 'Your role is the one thing your posts need. Type it to save.'
              : null,
        ),
        const SizedBox(height: 14),
        LandingField(
          label: 'Headline',
          controller: _headline,
          maxLength: 220,
          enabled: !_busy,
        ),
        const SizedBox(height: 14),
        LandingField(
          label: 'About',
          controller: _about,
          multiline: true,
          minLines: 3,
          maxLength: 2600,
          enabled: !_busy,
        ),
        const SizedBox(height: 14),
        _experience(data.cvReady, quiet),
        const SizedBox(height: 14),
        _skillsBlock(quiet),
        const SizedBox(height: 14),
        Text(
          'Your posts LinkedIn confirmed and the articles you marked '
          'published appear on their own.',
          style: quiet,
        ),
        const SizedBox(height: 22),
        if (_result != null) ...<Widget>[
          if (_result!.ok)
            SavedLine(_result!.text)
          else
            ProfileAlert(title: 'We couldn’t save that', detail: _result!.text),
          const SizedBox(height: 14),
        ],
        PrimaryButton(
          label: _busy ? 'Saving…' : 'Save changes',
          busy: _busy,
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: canSave
              ? () => _save(
                  changedHandle: changedHandle,
                  typed: status.typed,
                  changes: changes,
                )
              : null,
        ),
        if (published) ...<Widget>[
          const SizedBox(height: 6),
          Center(
            child: UnderlinedAction(
              label: 'Take my page offline',
              onPressed: _busy ? null : () => _takeOffline(data.handle),
            ),
          ),
          Text(
            'It goes offline at once, and ${data.handle} is free for someone '
            'else.',
            textAlign: TextAlign.center,
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink55,
            ),
          ),
        ],
      ],
    );
  }

  Widget _experience(bool cvReady, TextStyle quiet) {
    final List<ProfilePosition> shown = _positions
        .where((ProfilePosition p) => p.shown)
        .toList();
    return DashedBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              'Experience',
              style: LandingType.body(16, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          if (shown.isEmpty)
            Text(
              'Your experience is empty. Your LinkedIn PDF fills it in; '
              'LinkedIn makes the PDF on a computer.',
              style: quiet,
            )
          else
            for (final ProfilePosition p in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              p.title,
                              style: LandingType.body(
                                15,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              <String>[
                                p.company,
                                ?p.duration,
                              ].where((String s) => s.isNotEmpty).join(' · '),
                              style: LandingType.body(
                                14,
                                color: LandingColors.ink62,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Semantics(
                      label: 'Remove ${p.title} at ${p.company}',
                      button: true,
                      excludeSemantics: true,
                      child: UnderlinedAction(
                        label: 'Remove',
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _touched.add('positions');
                                _positions = <ProfilePosition>[
                                  for (final ProfilePosition q in _positions)
                                    if (!identical(q, p)) q,
                                ];
                              }),
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 10),
          if (_typingRole)
            Semantics(
              label: 'Add a role',
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  LandingField(
                    label: 'Job title',
                    hideLabel: true,
                    placeholder: 'Job title',
                    controller: _newTitle,
                    autofocus: true,
                    maxLength: 120,
                  ),
                  const SizedBox(height: 10),
                  LandingField(
                    label: 'Company',
                    hideLabel: true,
                    placeholder: 'Company',
                    controller: _newCompany,
                    maxLength: 120,
                  ),
                  const SizedBox(height: 10),
                  LandingField(
                    label: 'When (optional)',
                    hideLabel: true,
                    placeholder: 'When, e.g. 2022 – now (optional)',
                    controller: _newWhen,
                    maxLength: 60,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: GhostButton(
                          label: 'Add role',
                          size: LandingButtonSize.lg,
                          expand: true,
                          onPressed:
                              _newTitle.text.trim().isEmpty ||
                                  _newCompany.text.trim().isEmpty
                              ? null
                              : _addRole,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GhostButton(
                          label: 'Not now',
                          size: LandingButtonSize.lg,
                          expand: true,
                          onPressed: () => setState(() => _typingRole = false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Row(
              children: <Widget>[
                Expanded(
                  child: GhostButton(
                    label: 'Upload a PDF',
                    size: LandingButtonSize.lg,
                    expand: true,
                    onPressed: _busy ? null : () => _uploadPdf(cvReady),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GhostButton(
                    label: 'Type it',
                    size: LandingButtonSize.lg,
                    expand: true,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _typingRole = true),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _skillsBlock(TextStyle quiet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(
        'Skills on your page',
        style: LandingType.body(14, lineHeight: 20, color: LandingColors.ink62),
      ),
      const SizedBox(height: 10),
      if (_skills.isNotEmpty)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final String s in _skills) LandingChip(label: s),
          ],
        )
      else
        Text('No skills yet.', style: quiet),
      const SizedBox(height: 10),
      if (_skillsOpen) ...<Widget>[
        LandingField(
          label: 'Your skills, separated by commas',
          controller: _skillsText,
          autofocus: true,
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: 'Done',
            size: LandingButtonSize.lg,
            onPressed: () => setState(() {
              _touched.add('skills');
              _skills = parseSkills(_skillsText.text);
              _skillsOpen = false;
            }),
          ),
        ),
      ] else
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: 'Edit skills',
            size: LandingButtonSize.lg,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _skillsText.text = _skills.join(', ');
                    _skillsOpen = true;
                  }),
          ),
        ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading your page',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const LandingSkeleton(height: 52),
        const SizedBox(height: 12),
        const LandingSkeleton(height: 52),
        const SizedBox(height: 12),
        const LandingSkeleton(height: 52),
        const SizedBox(height: 12),
        const LandingSkeleton(height: 96),
        const SizedBox(height: 12),
        Text(
          'Loading your page',
          textAlign: TextAlign.center,
          style: LandingType.body(14, color: LandingColors.ink62),
        ),
      ],
    ),
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const ProfileAlert(
        title: 'Couldn’t load your page',
        detail: 'Check your connection, then try again.',
      ),
      const SizedBox(height: 18),
      PrimaryButton(
        label: 'Try again',
        size: LandingButtonSize.lg,
        expand: true,
        onPressed: onRetry,
      ),
    ],
  );
}
