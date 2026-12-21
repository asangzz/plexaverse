import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../contest/domain/shoutout_words.dart';
import '../../application/profile_controllers.dart';
import '../../domain/public_profile_words.dart';
import 'handle_field.dart';
import 'profile_kit.dart';

/// What the page shows — the web's `SHOWN_ON_PAGE`.
const List<String> kShownOnPage = <String>[
  'Your name, photo and headline',
  'About, skills, experience and education',
  'How many people follow your page',
  'Posts published to your own LinkedIn profile through Plexaverse',
  'Newsletter articles, once you mark them published',
];

/// What it never shows — the web's `NEVER_SHOWN`.
const List<String> kNeverShown = <String>[
  'Your email or phone number',
  'Drafts and scheduled posts',
  'Posts to a company page or to another LinkedIn account you connected',
  'Your XP and levels',
];

/// "Publish your profile" — the web's PublicPageCard publish step, as a
/// sheet: the handle (the one on record, else the suggestion), the
/// `public_profile` consent's own words on an un-ticked box, the 18+ tick
/// when none is on record, and the two lines on how it works and how it is
/// undone. Never a silent publish: only the person's tick and press send it.
///
/// True once the page is live.
Future<bool> showPublishPageSheet(BuildContext context) async =>
    await LandingSheet.show<bool>(
      context,
      builder: (BuildContext ctx) => const _PublishPageSheet(),
    ) ??
    false;

class _PublishPageSheet extends ConsumerStatefulWidget {
  const _PublishPageSheet();

  @override
  ConsumerState<_PublishPageSheet> createState() => _PublishPageSheetState();
}

class _PublishPageSheetState extends ConsumerState<_PublishPageSheet> {
  final TextEditingController _handle = TextEditingController();
  Timer? _debounce;
  String _settled = '';
  bool _filled = false;
  bool _filling = false;
  bool _starting = true;
  bool _agreed = false;
  bool _adult = false;

  @override
  void initState() {
    super.initState();
    _handle.addListener(_typed);
    // The field follows the server: the handle on record, else the
    // suggestion. Filled once; the person's typing wins after that.
    ref.listenManual<AsyncValue<PublicProfileSettings>>(
      publicProfileSettingsControllerProvider,
      (_, AsyncValue<PublicProfileSettings> next) {
        final PublicProfileSettings? data = next.value;
        if (data == null || _filled) return;
        _filled = true;
        _filling = true;
        _handle.text = data.handle ?? data.suggestedHandle ?? '';
        _filling = false;
        _settled = _handle.text.trim();
        // In initState the first build is still to come.
        if (mounted && !_starting) setState(() {});
      },
      fireImmediately: true,
    );
    _starting = false;
    Future<void>.microtask(() {
      if (mounted) ref.read(publicProfileActionsProvider.notifier).reset();
    });
  }

  void _typed() {
    if (_filling) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _settled = _handle.text.trim());
    });
    setState(() {});
    ref.read(publicProfileActionsProvider.notifier).reset();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _handle.dispose();
    super.dispose();
  }

  Future<void> _publish(PublicProfileSettings data, String handle) async {
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .publish(handle: handle, adult: !data.adultDeclared && _adult);
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _withdraw() async {
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .unpublish();
    if (ok && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PublicProfileSettings> read = ref.watch(
      publicProfileSettingsControllerProvider,
    );
    final PublicProfileSave save = ref.watch(publicProfileActionsProvider);
    final PublicProfileSettings? data = read.value;

    final List<Widget> body;
    if (data == null) {
      body = <Widget>[
        if (read.hasError)
          const ProfileAlert(
            title: 'Couldn’t load your page',
            detail: 'Check your connection, then try again.',
          )
        else
          const LandingSkeleton(height: 52),
        if (read.hasError)
          PrimaryButton(
            label: 'Try again',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () =>
                ref.invalidate(publicProfileSettingsControllerProvider),
          ),
      ];
    } else {
      final HandleStatus status = watchHandleStatus(
        ref,
        raw: _handle.text,
        current: data.handle,
        settled: _settled,
      );
      final bool askAdult =
          (_agreed && !data.adultDeclared) || save.adultRequired;
      final bool heldOffline = !data.published && data.handle != null;
      final bool canPublish =
          !save.saving &&
          _agreed &&
          status.ok &&
          status.typed.isNotEmpty &&
          (data.adultDeclared || _adult);
      final TextStyle quiet = LandingType.body(
        13,
        height: 1.6,
        color: LandingColors.ink55,
      );
      body = <Widget>[
        if (heldOffline) ...<Widget>[
          Text(
            'The words you agreed to have changed, so your page is offline — '
            'but $kPublicProfileHost${data.handle} is still held for you.',
            style: LandingType.body(
              14,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: UnderlinedAction(
              label: 'Withdraw my earlier yes and free the handle',
              busy: save.saving,
              onPressed: _withdraw,
            ),
          ),
        ],
        HandleField(
          label: 'Your handle',
          controller: _handle,
          status: status,
          rule: kHandleHint,
          enabled: !save.saving,
        ),
        LandingCheckRow(
          label: kPublicProfileConsentText,
          value: _agreed,
          onChanged: save.saving
              ? null
              : (bool v) {
                  ref.read(publicProfileActionsProvider.notifier).reset();
                  setState(() => _agreed = v);
                },
        ),
        if (askAdult)
          LandingCheckRow(
            label: kAdultDeclarationLabel,
            value: _adult,
            onChanged: save.saving
                ? null
                : (bool v) => setState(() => _adult = v),
          ),
        Text(kPublicProfileAutomaticLine, style: quiet),
        Text(kPublicProfileWithdrawLine, style: quiet),
        if (save.error != null)
          Semantics(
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
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            GhostButton(
              label: save.saving ? 'Publishing…' : 'Publish my page',
              busy: save.saving,
              onPressed: canPublish ? () => _publish(data, status.typed) : null,
            ),
            QuietButton(
              label: 'Not now',
              onPressed: save.saving ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const _ShownLists(),
      ];
    }

    return PopScope(
      canPop: !save.saving,
      child: ProfileSheet(
        title: 'Your public page',
        description:
            'Anyone on the internet can read it, and it shows only what is '
            'listed below.',
        children: body,
      ),
    );
  }
}

/// "Shown on your page" and "Never shown", with a tick and a dash.
class _ShownLists extends StatelessWidget {
  const _ShownLists();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const ProfileMonoLabel('Shown on your page', size: 14, header: true),
      const SizedBox(height: 10),
      for (final String item in kShownOnPage)
        _ListLine(item, glyph: LandingIcons.checkThin, dim: false),
      const SizedBox(height: 20),
      const ProfileMonoLabel('Never shown', size: 14, header: true),
      const SizedBox(height: 10),
      for (final String item in kNeverShown)
        _ListLine(item, glyph: null, dim: true),
    ],
  );
}

class _ListLine extends StatelessWidget {
  const _ListLine(this.text, {required this.glyph, required this.dim});

  final String text;
  final LandingGlyph? glyph;
  final bool dim;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: SizedBox(
            width: 16,
            height: 16,
            child: glyph != null
                ? LandingIcon(glyph!, size: 16, color: LandingColors.live)
                : Center(
                    child: Container(
                      width: 10,
                      height: 2,
                      color: LandingColors.ink45,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: LandingType.body(
              15,
              height: 1.5,
              color: dim ? LandingColors.ink62 : LandingColors.ink88,
            ),
          ),
        ),
      ],
    ),
  );
}

/// "Take your page offline?" — the consent's withdrawal, confirmed first:
/// the page goes offline at once, the handle is freed and the list of
/// people following it is deleted. True once it is offline.
Future<bool> showTakeOfflineSheet(BuildContext context, String? handle) async =>
    await LandingSheet.show<bool>(
      context,
      builder: (BuildContext ctx) => _TakeOfflineSheet(handle: handle),
    ) ??
    false;

class _TakeOfflineSheet extends ConsumerStatefulWidget {
  const _TakeOfflineSheet({required this.handle});

  final String? handle;

  @override
  ConsumerState<_TakeOfflineSheet> createState() => _TakeOfflineSheetState();
}

class _TakeOfflineSheetState extends ConsumerState<_TakeOfflineSheet> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) ref.read(publicProfileActionsProvider.notifier).reset();
    });
  }

  Future<void> _go() async {
    final bool ok = await ref
        .read(publicProfileActionsProvider.notifier)
        .unpublish();
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final PublicProfileSave save = ref.watch(publicProfileActionsProvider);
    return PopScope(
      canPop: !save.saving,
      child: ProfileSheet(
        title: 'Take your page offline?',
        description:
            'It goes offline at once, ${widget.handle ?? 'your address'} is '
            'free for someone else, and the list of people following it is '
            'deleted.',
        children: <Widget>[
          if (save.error != null)
            const ProfileAlert(
              title: 'Your page is still online',
              detail: 'Nothing changed. Try once more.',
            ),
          PrimaryButton(
            label: save.saving ? 'Taking it offline…' : 'Take it offline',
            busy: save.saving,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: _go,
          ),
          GhostButton(
            label: 'Keep it online',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: save.saving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
