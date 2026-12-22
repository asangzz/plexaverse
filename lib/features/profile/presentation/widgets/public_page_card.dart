import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/domain/shoutout_words.dart'
    show kAdultDeclarationLabel;
import '../../application/profile_controllers.dart';
import '../../domain/profile_handle.dart';
import '../../domain/public_profile_words.dart';
import '../profile_format.dart';
import 'handle_field.dart';
import 'profile_kit.dart';
import 'public_page_sheets.dart';

/// Said beside the switch while the page is live, and as the switch-off
/// sheet's words (the web's `OFFLINE_NOTE`).
const String kPublicPageOfflineNote =
    'Switch it off and your page goes offline at once, your handle is freed, '
    'and the list of people following it is deleted.';

/// "1 person follows your page." / "23 people follow your page." — the web's
/// `followersWords`.
String followersWords(int n) => n == 1
    ? 'person follows your page. You see how many, never who.'
    : 'people follow your page. You see how many, never who.';

/// "Your public page" — the web's PublicPageCard
/// (components/profile/account/PublicPageCard.tsx), drawn inline on the
/// Profile page as the web's phone draws it: the publish switch, the publish
/// step (off), what the page shows and never shows, the follower count, and
/// "Change your handle" → "Save handle" (on).
///
/// THE CONSENT. `public_profile` is granted only by `PUT /profile` with a
/// handle, the consent's own words on an UN-ticked box and the 18+
/// declaration when none is on record. The switch never publishes by itself:
/// pressed while off it opens the step; pressed while on it asks first
/// ("Take your page offline?") before it withdraws.
///
/// [PublicPageCardState.open] is the hero's "Publish your profile" (the
/// web's `openRequest`): open the step — or the handle editor, when live —
/// bring the card into view and focus the handle.
class PublicPageCard extends ConsumerStatefulWidget {
  const PublicPageCard({super.key});

  @override
  ConsumerState<PublicPageCard> createState() => PublicPageCardState();
}

class PublicPageCardState extends ConsumerState<PublicPageCard> {
  final TextEditingController _handle = TextEditingController();
  final FocusNode _handleFocus = FocusNode(debugLabel: 'public-page-handle');
  Timer? _debounce;
  String _settled = '';
  bool _filling = false;

  /// What the field was last filled from: the handle on record, else the
  /// suggestion (the web's effect on `serverHandle ?? suggestion`).
  String? _filledFrom;

  /// The publish step (off) and the handle editor (on).
  bool _formOpen = false;
  bool _editingHandle = false;
  bool _agreed = false;
  bool _adult = false;

  /// The line after a successful write ("Your page is live." …).
  String? _saved;

  @override
  void initState() {
    super.initState();
    _handle.addListener(_typed);
    ref.listenManual<AsyncValue<PublicProfileSettings>>(
      publicProfileSettingsControllerProvider,
      (_, AsyncValue<PublicProfileSettings> next) {
        final PublicProfileSettings? data = next.value;
        if (data == null) return;
        _fill(data.handle ?? data.suggestedHandle ?? '');
      },
      fireImmediately: true,
    );
  }

  void _fill(String value) {
    if (_filledFrom == value) return;
    _filledFrom = value;
    _filling = true;
    _handle.text = value;
    _filling = false;
    _settled = normaliseHandle(value);
  }

  void _typed() {
    if (_filling) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _settled = normaliseHandle(_handle.text));
    });
    setState(() => _saved = null);
    ref.read(publicProfileActionsProvider.notifier).reset();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _handle.dispose();
    _handleFocus.dispose();
    super.dispose();
  }

  /// The hero's "Publish your profile": open the step (or the editor while
  /// live), scroll the card into view and focus the handle.
  void open() {
    final PublicProfileSettings? data = ref
        .read(publicProfileSettingsControllerProvider)
        .value;
    final bool published =
        data != null && data.published && data.handle != null;
    setState(() {
      _saved = null;
      if (published) {
        _editingHandle = true;
      } else {
        _formOpen = true;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration: still ? Duration.zero : const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        ),
      );
      _handleFocus.requestFocus();
    });
  }

  Future<void> _publish(PublicProfileSettings data, String handle) async {
    setState(() => _saved = null);
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .publish(handle: handle, adult: !data.adultDeclared && _adult);
    if (!ok || !mounted) return;
    setState(() {
      _formOpen = false;
      _agreed = false;
      _saved = 'Your page is live.';
    });
  }

  Future<void> _saveHandle(String handle) async {
    setState(() => _saved = null);
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .publish(handle: handle);
    if (!ok || !mounted) return;
    setState(() {
      _editingHandle = false;
      _saved = 'Your page is now at $kPublicProfileHost$handle.';
    });
  }

  Future<void> _withdraw() async {
    setState(() => _saved = null);
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .unpublish();
    if (!ok || !mounted) return;
    setState(() {
      _editingHandle = false;
      _saved = 'Your page is offline and your handle is freed.';
    });
  }

  Future<void> _switchOff(String? handle) async {
    final bool off = await showTakeOfflineSheet(
      context,
      handle,
      offlineNote: kPublicPageOfflineNote,
    );
    if (!off || !mounted) return;
    setState(() {
      _editingHandle = false;
      _saved = 'Your page is offline and your handle is freed.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PublicProfileSettings> read = ref.watch(
      publicProfileSettingsControllerProvider,
    );
    final PublicProfileSave save = ref.watch(publicProfileActionsProvider);
    final PublicProfileSettings? data = read.value;

    if (data == null) {
      return LandingPanel(
        tone: PanelTone.ink,
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
        child: read.hasError
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const _Title(),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Could not load your public page. Refresh to try again.',
                      style: LandingType.body(15, color: LandingColors.ink62),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GhostButton(
                    label: 'Try again',
                    onPressed: () =>
                        ref.invalidate(publicProfileSettingsControllerProvider),
                  ),
                ],
              )
            : const LandingSkeletonGroup(
                label: 'Loading your public page',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    LandingSkeleton(width: 192, height: 24),
                    SizedBox(height: 16),
                    LandingSkeleton(height: 16),
                    SizedBox(height: 16),
                    LandingSkeleton(height: 160),
                  ],
                ),
              ),
      );
    }

    final bool published = data.published && data.handle != null;
    final String? url =
        data.url ??
        (data.handle != null
            ? 'https://www.plexaverse.com/${data.handle}'
            : null);
    final bool heldOffline = !published && data.handle != null;
    final bool active = _formOpen || _editingHandle;
    final HandleStatus status = watchHandleStatus(
      ref,
      raw: _handle.text,
      current: data.handle,
      settled: active ? _settled : normaliseHandle(data.handle ?? ''),
    );
    final bool canPublish =
        !save.saving &&
        _agreed &&
        status.ok &&
        status.typed.isNotEmpty &&
        (data.adultDeclared || _adult);
    final bool canSaveHandle =
        !save.saving &&
        status.ok &&
        status.typed.isNotEmpty &&
        status.typed != data.handle;
    final TextStyle quiet = LandingType.body(
      13,
      height: 1.6,
      color: LandingColors.ink55,
    );
    final Widget? error = save.error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              save.error!,
              style: LandingType.body(
                14,
                weight: FontWeight.w600,
                height: 1.6,
                color: LandingColors.error,
              ),
            ),
          );

    final List<Widget> parts = <Widget>[
      // The heading, its two lines, then the switch (wrapped under them on a
      // phone, as the web's flex-wrap draws it).
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Title(),
          const SizedBox(height: 8),
          Text(
            'Anyone on the internet can read it, and it shows only what is '
            'listed below.',
            style: LandingType.body(
              15,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            published && url != null
                ? 'You agreed to publish your profile at ${displayUrl(url)} '
                      'for anyone on the internet. Switching it back on asks '
                      'for your handle and these words again.'
                : 'Your page is offline. Switching it on asks for your handle '
                      'and the words you agree to.',
            style: quiet,
          ),
          const SizedBox(height: 16),
          _PublishSwitch(
            on: published,
            onPress: () {
              if (published) {
                ref.read(publicProfileActionsProvider.notifier).reset();
                unawaited(_switchOff(data.handle));
              } else {
                open();
              }
            },
          ),
        ],
      ),
      if (!published && _formOpen)
        _FormBox(
          children: <Widget>[
            HandleField(
              label: 'Your handle',
              controller: _handle,
              focusNode: _handleFocus,
              status: status,
              rule: kHandleHint,
              enabled: !save.saving,
            ),
            LandingCheckRow(
              label: kPublicProfileConsentText,
              value: _agreed,
              onChanged: save.saving
                  ? null
                  : (bool v) => setState(() {
                      _saved = null;
                      _agreed = v;
                    }),
            ),
            if ((_agreed && !data.adultDeclared) || save.adultRequired)
              LandingCheckRow(
                label: kAdultDeclarationLabel,
                value: _adult,
                onChanged: save.saving
                    ? null
                    : (bool v) => setState(() => _adult = v),
              ),
            Text(kPublicProfileAutomaticLine, style: quiet),
            Text(kPublicProfileWithdrawLine, style: quiet),
            ?error,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                GhostButton(
                  label: save.saving ? 'Publishing…' : 'Publish my page',
                  busy: save.saving,
                  onPressed: canPublish
                      ? () => _publish(data, status.typed)
                      : null,
                ),
                QuietButton(
                  label: 'Not now',
                  onPressed: save.saving
                      ? null
                      : () => setState(() => _formOpen = false),
                ),
              ],
            ),
          ],
        ),
      if (heldOffline && !_formOpen)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'The words you agreed to have changed, so your page is offline '
              '— but $kPublicProfileHost${data.handle} is still held for you.',
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
            UnderlinedAction(
              label: 'Withdraw my earlier yes and free the handle',
              busy: save.saving,
              onPressed: _withdraw,
            ),
          ],
        ),
      const PublicPageShownLists(),
      if (published) ...<Widget>[
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Followers(handle: data.handle!),
                if (!_editingHandle) ...<Widget>[
                  const SizedBox(height: 12),
                  LandingTextLink(
                    label: 'Change your handle',
                    // The web's button: no underline, a chevron after.
                    underlineColor: const Color(0x00000000),
                    padding: EdgeInsets.zero,
                    trailing: LandingIcons.chevronRight,
                    onPressed: () {
                      ref.read(publicProfileActionsProvider.notifier).reset();
                      _fill(data.handle ?? '');
                      setState(() {
                        _saved = null;
                        _editingHandle = true;
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _handleFocus.requestFocus();
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_editingHandle)
          _FormBox(
            children: <Widget>[
              HandleField(
                label: 'Your handle',
                controller: _handle,
                focusNode: _handleFocus,
                status: status,
                rule: kHandleHint,
                enabled: !save.saving,
              ),
              Text(
                'Your old address stops working once the new one is saved.',
                style: quiet,
              ),
              ?error,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  GhostButton(
                    label: save.saving ? 'Saving…' : 'Save handle',
                    busy: save.saving,
                    onPressed: canSaveHandle
                        ? () => _saveHandle(status.typed)
                        : null,
                  ),
                  QuietButton(
                    label: 'Cancel',
                    onPressed: save.saving
                        ? null
                        : () => setState(() => _editingHandle = false),
                  ),
                ],
              ),
            ],
          ),
        Text(kPublicPageOfflineNote, style: quiet),
      ],
      if (_saved != null)
        Semantics(
          liveRegion: true,
          child: Text(
            _saved!,
            style: LandingType.body(14, weight: FontWeight.w600),
          ),
        ),
    ];

    return LandingPanel(
      tone: PanelTone.ink,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < parts.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 22),
            parts[i],
          ],
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Your public page',
      style: LandingType.mono(20, height: 1.2, color: LandingColors.white),
    ),
  );
}

/// The web's `PublishSwitch`: a glass pill with "Publish my profile" and the
/// track. Its state is its position and `toggled`.
class _PublishSwitch extends StatelessWidget {
  const _PublishSwitch({required this.on, required this.onPress});

  final bool on;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      toggled: on,
      button: true,
      label: kPublicProfileToggleLabel,
      excludeSemantics: true,
      child: LandingPressable(
        onTap: onPress,
        builder: (BuildContext context, bool pressed) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.only(left: 18, right: 14),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LandingColors.glassLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  kPublicProfileToggleLabel,
                  style: LandingType.body(
                    15,
                    weight: FontWeight.w600,
                    color: LandingColors.ink88,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 24,
                padding: const EdgeInsets.all(3),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: on ? LandingColors.lavender : const Color(0x3DFFFFFF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const SizedBox(
                  width: 18,
                  height: 18,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: LandingColors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The publish step's and the handle editor's box: 24px corners, white/10
/// edge, white/4 fill, 18px in, 12px between parts.
class _FormBox extends StatelessWidget {
  const _FormBox({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0x0AFFFFFF),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0x1AFFFFFF)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            children[i],
          ],
        ],
      ),
    ),
  );
}

/// How many people follow the page — the count, never who.
class _Followers extends ConsumerWidget {
  const _Followers({required this.handle});

  final String handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PageSummary> page = ref.watch(ownPageProvider(handle));
    final PageSummary? summary = page.value;
    if (summary != null) {
      return MergeSemantics(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 10,
          children: <Widget>[
            Text(
              grouped(summary.followers),
              style: LandingType.display(
                24,
                weight: FontWeight.w800,
                em: -0.03,
                height: 1,
              ),
            ),
            Text(
              followersWords(summary.followers),
              style: LandingType.body(
                15,
                height: 1.5,
                color: LandingColors.ink62,
              ),
            ),
          ],
        ),
      );
    }
    if (page.hasError) {
      return Text(
        'We could not load how many people follow your page.',
        style: LandingType.body(15, height: 1.5, color: LandingColors.ink62),
      );
    }
    return const LandingSkeleton(width: 256, height: 24);
  }
}
