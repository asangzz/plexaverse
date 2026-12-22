import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/profile_controllers.dart';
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

/// "Shown on your page" and "Never shown", with a tick and a dash.
class PublicPageShownLists extends StatelessWidget {
  const PublicPageShownLists({super.key});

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
///
/// [offlineNote] is the Profile card's switch (the web's PublicPageCard
/// dialog): its description is that note, a line on publishing again (or
/// the server's reason) under it, and "Keep it on". Without it, Edit my
/// page's words (EditPageClient.tsx).
Future<bool> showTakeOfflineSheet(
  BuildContext context,
  String? handle, {
  String? offlineNote,
}) async =>
    await LandingSheet.show<bool>(
      context,
      builder: (BuildContext ctx) =>
          _TakeOfflineSheet(handle: handle, offlineNote: offlineNote),
    ) ??
    false;

class _TakeOfflineSheet extends ConsumerStatefulWidget {
  const _TakeOfflineSheet({required this.handle, this.offlineNote});

  final String? handle;
  final String? offlineNote;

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
        showClose: !save.saving,
        title: 'Take your page offline?',
        description:
            widget.offlineNote ??
            'It goes offline at once, ${widget.handle ?? 'your address'} is '
                'free for someone else, and the list of people following it '
                'is deleted.',
        children: <Widget>[
          if (widget.offlineNote != null)
            Semantics(
              liveRegion: save.error != null,
              child: Text(
                save.error ??
                    'You can publish it again later; you will choose a '
                        'handle and agree to the words again.',
                style: save.error != null
                    ? LandingType.body(
                        14,
                        weight: FontWeight.w600,
                        height: 1.6,
                        color: LandingColors.error,
                      )
                    : LandingType.body(
                        14,
                        height: 1.6,
                        color: LandingColors.ink62,
                      ),
              ),
            )
          else if (save.error != null)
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
            label: widget.offlineNote != null ? 'Keep it on' : 'Keep it online',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: save.saving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
