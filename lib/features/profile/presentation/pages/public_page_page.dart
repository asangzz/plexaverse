import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../application/free_guide_controllers.dart';
import '../../application/profile_controllers.dart';
import '../profile_format.dart';
import '../widgets/linkedin_pdf_sheet.dart';
import '../widgets/profile_kit.dart';
import '../widgets/public_page_sections.dart';
import '../widgets/public_page_sheets.dart';
import 'edit_page_page.dart';

/// "Your public page" — the owner's own page, in the app (the LandingProfilePage
/// board; the web's `OwnerPagePhone`): the address with an Online chip, Edit
/// my page / Share link, then "What visitors see" — a compact preview of the
/// page with the Follow drawn off (the owner cannot follow themself), About,
/// the "Only you see this" experience card, Skills — then Download my CV and
/// the way to take the page offline.
///
/// Below the preview, the rest of the page as a visitor reads it
/// (`GET /profile/<handle>/full`): results, guide, posts and newsletter.
/// Opened from the Profile page; pops itself once the page goes offline.
class PublicPagePage extends ConsumerStatefulWidget {
  const PublicPagePage({super.key});

  @override
  ConsumerState<PublicPagePage> createState() => _PublicPagePageState();
}

class _PublicPagePageState extends ConsumerState<PublicPagePage> {
  bool _copied = false;
  bool _nudgeDismissed = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _share(String url) async {
    await ClipboardPolicy.copyNonSensitive(url);
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _edit({bool typeRole = false}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext ctx) => EditPagePage(openTypeRole: typeRole),
    ),
  );

  Future<void> _uploadPdf(bool cvReady) async {
    final PdfSheetOutcome outcome = await showLinkedInPdfSheet(
      context,
      cvReady: cvReady,
    );
    if (outcome == PdfSheetOutcome.typeRole && mounted) _edit(typeRole: true);
  }

  Future<void> _takeOffline(String handle) async {
    final bool off = await showTakeOfflineSheet(context, handle);
    if (!off || !mounted) return;
    showLandingToast(
      context,
      'Your page is offline and your address is free for someone else.',
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final PublicProfileSettings? settings = ref
        .watch(publicProfileSettingsControllerProvider)
        .value;
    final String? handle = settings != null && settings.published
        ? settings.handle
        : null;

    return LandingScaffold(
      header: const LandingBackHeader(backLabel: 'Back to Profile'),
      body: handle == null
          ? _Unavailable(loading: settings == null)
          : _body(context, settings!, handle),
    );
  }

  Widget _body(
    BuildContext context,
    PublicProfileSettings settings,
    String handle,
  ) {
    final AccountIdentity? me = ref.watch(accountSnapshotProvider).value?.user;
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .value;
    final int? followers = ref.watch(ownPageProvider(handle)).value?.followers;
    final List<ProfilePosition>? positions = ref
        .watch(profilePositionsProvider)
        .value;
    final CvDownload cv = ref.watch(cvDownloadActionsProvider);

    final String url = settings.url ?? 'https://www.plexaverse.com/$handle';
    final String name = (me?.name.trim().isNotEmpty ?? false)
        ? me!.name.trim()
        : 'Your profile';
    final String? headline = _text(prefs?.headline);
    final String? about = _text(prefs?.summary);
    final List<String> skills = prefs?.skills ?? const <String>[];
    final List<ProfilePosition> roles = (positions ?? const <ProfilePosition>[])
        .where((ProfilePosition p) => p.shown)
        .toList();
    final TextStyle quiet = LandingType.body(
      13,
      height: 1.6,
      color: LandingColors.ink55,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            'Your public page',
            style: LandingType.display(36, em: -0.045, height: 1.04),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              displayUrl(url),
              style: LandingType.mono(
                14,
                height: 1.45,
                color: LandingColors.ink88,
              ),
            ),
            const LandingChip(label: 'Online', dot: LandingColors.live),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: PrimaryButton(
                label: 'Edit my page',
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: _edit,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: GhostButton(
                  label: _copied ? 'Link copied' : 'Share link',
                  size: LandingButtonSize.lg,
                  expand: true,
                  onPressed: () => _share(url),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LandingPanel(
          tone: PanelTone.night,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const ProfileMonoLabel('What visitors see', header: true),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  AvatarFace(
                    size: 64,
                    url: me?.avatarUrl,
                    name: name,
                    ring: LandingColors.lavender,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          name,
                          style: LandingType.display(
                            22,
                            em: -0.03,
                            height: 1.1,
                          ),
                        ),
                        if (headline != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            headline,
                            style: LandingType.body(
                              14,
                              height: 1.5,
                              color: LandingColors.ink88,
                            ),
                          ),
                        ],
                        if (followers != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            '${followersLine(followers)} on Plexaverse',
                            style: LandingType.body(
                              13,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _FollowOff(),
              if (about != null) ...<Widget>[
                const SizedBox(height: 16),
                const ProfileMonoLabel('About'),
                const SizedBox(height: 6),
                Text(
                  about,
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink88,
                  ),
                ),
              ],
              if (roles.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                const ProfileMonoLabel('Experience'),
                const SizedBox(height: 8),
                for (final ProfilePosition role in roles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RoleLine(role),
                  ),
              ] else if (positions != null && !_nudgeDismissed) ...<Widget>[
                const SizedBox(height: 16),
                _ExperienceNudge(
                  onUpload: () => _uploadPdf(settings.cvReady),
                  onType: () => _edit(typeRole: true),
                  onDismiss: () => setState(() => _nudgeDismissed = true),
                ),
              ],
              if (skills.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                const ProfileMonoLabel('Skills'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String s in skills) LandingChip(label: s),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        // What else the page holds, read as a visitor reads it: the results,
        // the guide, the posts LinkedIn confirmed and the newsletter.
        PublicPageSections(handle: handle),
        const SizedBox(height: 8),
        if (settings.cvReady) ...<Widget>[
          const SizedBox(height: 16),
          GhostButton(
            label: 'Download my CV',
            size: LandingButtonSize.lg,
            expand: true,
            busy: cv.busy,
            onPressed: () =>
                ref.read(cvDownloadActionsProvider.notifier).download(),
          ),
          const SizedBox(height: 8),
          Text(
            'A plain one-column PDF that applicant tracking systems can '
            'read. Made when you ask, never stored.',
            textAlign: TextAlign.center,
            style: quiet,
          ),
          if (cv.error != null) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                cv.error!,
                textAlign: TextAlign.center,
                style: LandingType.body(
                  13,
                  weight: FontWeight.w600,
                  height: 1.6,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        // The web's "Only you see this" foot: the guide, then offline.
        Center(
          child: UnderlinedAction(
            label: ref.watch(freeGuideProvider).value?.ready ?? false
                ? 'Edit my free guide'
                : 'Make a free guide for my page',
            onPressed: () => context.push(ZaveRoutes.profileGuide),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: UnderlinedAction(
            label: 'Take my page offline',
            onPressed: () => _takeOffline(handle),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'It goes offline at once, and $handle is free for someone else.',
          textAlign: TextAlign.center,
          style: quiet,
        ),
      ],
    );
  }

  static String? _text(String? v) =>
      v != null && v.trim().isNotEmpty ? v.trim() : null;
}

/// While the settings load, a skeleton; a page that is not online has
/// nothing to show here.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
    child: loading
        ? const LandingSkeletonGroup(
            label: 'Loading your page',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LandingSkeleton(height: 40, width: 260),
                SizedBox(height: 16),
                LandingSkeleton(height: 52, radius: 999),
                SizedBox(height: 16),
                LandingSkeleton(height: 240, radius: 32),
              ],
            ),
          )
        : Text(
            'Your page is offline.',
            style: LandingType.body(15, color: LandingColors.ink62),
          ),
  );
}

/// The visitor's Follow, drawn off: the owner cannot follow themself.
class _FollowOff extends StatelessWidget {
  const _FollowOff();

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: false,
    label: 'Follow',
    hint: 'Visitors see a Follow button here.',
    child: ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: LandingColors.glass,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: LandingColors.ghostLine),
        ),
        child: Text(
          'Follow',
          style: LandingType.body(
            16,
            weight: FontWeight.w600,
            color: LandingColors.ink55,
          ),
        ),
      ),
    ),
  );
}

/// One role: its title, then the company and when.
class _RoleLine extends StatelessWidget {
  const _RoleLine(this.role);

  final ProfilePosition role;

  @override
  Widget build(BuildContext context) {
    final String meta = <String>[
      role.company,
      ?role.duration,
    ].where((String s) => s.isNotEmpty).join(' · ');
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (role.title.isNotEmpty)
            Text(
              role.title,
              style: LandingType.body(15, weight: FontWeight.w600, height: 1.4),
            ),
          if (meta.isNotEmpty)
            Text(meta, style: LandingType.body(14, color: LandingColors.ink62)),
        ],
      ),
    );
  }
}

/// "Only you see this" — the dashed card on the owner's own page when their
/// experience is empty: their LinkedIn PDF fills it in, or they type it.
/// Dismiss hides it for this visit.
class _ExperienceNudge extends StatelessWidget {
  const _ExperienceNudge({
    required this.onUpload,
    required this.onType,
    required this.onDismiss,
  });

  final VoidCallback onUpload;
  final VoidCallback onType;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => DashedBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const ProfileMonoLabel('Only you see this'),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            'Experience',
            style: LandingType.body(16, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Your experience is empty. Your LinkedIn PDF fills it in; LinkedIn '
          'makes the PDF on a computer.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: GhostButton(
                label: 'Upload a PDF',
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: onUpload,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GhostButton(
                label: 'Type it',
                size: LandingButtonSize.lg,
                expand: true,
                onPressed: onType,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: UnderlinedAction(label: 'Dismiss', onPressed: onDismiss),
        ),
      ],
    ),
  );
}
