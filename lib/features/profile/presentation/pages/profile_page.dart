import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';
import '../../../../core/security/clipboard_policy.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../business_english/application/business_english_controllers.dart';
import '../../../business_english/domain/practice.dart';
import '../../../home/application/connections_controller.dart';
import '../../../home/presentation/widgets/connection_checkpoint.dart';
import '../../../persona/application/persona_controller.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/application/pricing_controller.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../preferences/domain/user_preferences.dart';
import '../../../pricing/domain/billing_state.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_entities.dart';
import '../../../settings/presentation/widgets/account_section.dart'
    show confirmDeleteAccount, confirmSignOut, exportMyData;
import '../../application/free_guide_controllers.dart';
import '../../application/profile_controllers.dart';
import '../../application/profile_level_controllers.dart';
import '../profile_format.dart';
import '../widgets/linkedin_pdf_sheet.dart';
import '../widgets/linkedin_steps_card.dart';
import '../widgets/profile_consistency_card.dart';
import '../widgets/profile_english_card.dart';
import '../widgets/profile_kit.dart';
import '../widgets/profile_gst_card.dart';
import '../widgets/profile_plan_card.dart';
import '../widgets/public_page_card.dart';
import 'public_page_page.dart';

/// The signed-in Profile page — the dock's fifth section (the web's
/// `/profile` below 640px, the LandingProfile board): the person and their
/// counts, the consistency meter, the plan, the rows that lead to Settings,
/// and the page's actions — the public page, Edit profile (the LinkedIn PDF),
/// the ATS CV and Copy link.
///
/// TRUE VALUES ONLY: LinkedIn gives no app a personal profile's follower or
/// connection count, so both are the numbers the user typed; a count never
/// typed, or not readable, is left out rather than drawn as 0. "posts" are
/// the posts LinkedIn confirmed.
///
/// A dock page: the shell draws the header, the dock and the system bars.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({this.editPdf = false, super.key});

  /// `?edit=pdf` (the web's ProfileClient): open the LinkedIn PDF sheet
  /// once, as Edit profile would.
  final bool editPdf;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _pdfOpened = false;

  @override
  void initState() {
    super.initState();
    _maybeOpenPdf();
  }

  @override
  void didUpdateWidget(ProfilePage old) {
    super.didUpdateWidget(old);
    if (widget.editPdf && !old.editPdf) _pdfOpened = false;
    _maybeOpenPdf();
  }

  void _maybeOpenPdf() {
    if (!widget.editPdf || _pdfOpened) return;
    _pdfOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final bool? cvReady = ref
          .read(publicProfileSettingsControllerProvider)
          .value
          ?.cvReady;
      await editLinkedInProfile(context, cvReady: cvReady);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Held while the page is up: the hero that reads it scrolls out of the
    // list's cache, and Edit profile's "Your background" fills from it.
    ref.listen(preferencesControllerProvider, (Object? _, Object? _) {});
    final AsyncValue<AccountSnapshot> account = ref.watch(
      accountSnapshotProvider,
    );
    if (account.isLoading && !account.hasValue) {
      return const ColoredBox(
        color: LandingColors.black,
        child: _ProfileLoading(),
      );
    }
    return ColoredBox(
      color: LandingColors.black,
      child: RefreshIndicator(
        color: LandingColors.lavenderInk,
        backgroundColor: LandingColors.lavender,
        onRefresh: () async => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Keep every section built: the GST row scrolls to its card.
          cacheExtent: 6000,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: <Widget>[
            const _LoadAlert(),
            const _ProfileHero(),
            const SizedBox(height: 12),
            const ProfileConsistencyCard(),
            const ProfilePlanCard(),
            const SizedBox(height: 12),
            const _Rows(),
            const _Actions(),
            // The full sections, as the web's phone draws them under the
            // summary: the public page, the four LinkedIn steps, growth,
            // Business English, then GST details.
            const SizedBox(height: 24),
            PublicPageCard(key: _publicPageKey),
            const SizedBox(height: 24),
            const LinkedInStepsCard(),
            // The web profile's Growth card: the roadmap's weekly
            // connections check-in, its count and graph.
            const SizedBox(height: 24),
            const ConnectionCheckpoint(),
            const SizedBox(height: 24),
            KeyedSubtree(key: _englishKey, child: const ProfileEnglishCard()),
            const SizedBox(height: 24),
            KeyedSubtree(key: _gstKey, child: const ProfileGstCard()),
            const SizedBox(height: 12),
            const _DataPrivacy(),
          ],
        ),
      ),
    );
  }
}

/// "Edit profile": the LinkedIn PDF; "Type my role instead" opens "Your
/// background". Also what `?edit=pdf` opens.
Future<void> editLinkedInProfile(
  BuildContext context, {
  required bool? cvReady,
}) async {
  final PdfSheetOutcome outcome = await showLinkedInPdfSheet(
    context,
    cvReady: cvReady,
  );
  if (outcome == PdfSheetOutcome.typeRole && context.mounted) {
    await showBackgroundSheet(context);
  }
}

/// Every read this page draws, read again.
void _refresh(WidgetRef ref) {
  ref
    ..invalidate(accountSnapshotProvider)
    ..invalidate(preferencesControllerProvider)
    ..invalidate(publicProfileSettingsControllerProvider)
    ..invalidate(personaControllerProvider)
    ..invalidate(connectionSummaryProvider)
    ..invalidate(publishedPostCountProvider)
    ..invalidate(autopayStatusProvider)
    ..invalidate(billingStateProvider)
    ..invalidate(taxDocumentsProvider)
    ..invalidate(profileLevelsProvider)
    ..invalidate(freeGuideProvider);
}

/// "Couldn’t load your profile" — LandingProfileStates1's second state: a
/// read again failed, the copy already on screen is kept, and the alert says
/// so, with Try again. Shown only while some card still shows an EARLIER
/// copy; a card with nothing to keep draws its own state in place.
class _LoadAlert extends ConsumerWidget {
  const _LoadAlert();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<AsyncValue<Object?>> reads = <AsyncValue<Object?>>[
      ref.watch(publicProfileSettingsControllerProvider),
      ref.watch(autopayStatusProvider),
      ref.watch(personaControllerProvider),
      ref.watch(connectionSummaryProvider),
    ];
    final bool stale = reads.any(
      (AsyncValue<Object?> r) => r.hasError && r.hasValue,
    );
    if (!stale) return const SizedBox.shrink();
    final bool busy = reads.any((AsyncValue<Object?> r) => r.isLoading);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const ProfileAlert(
            title: 'Couldn’t load your profile',
            detail: 'Check your connection. You’re seeing an earlier copy.',
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Try again',
            busy: busy,
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () => _refresh(ref),
          ),
        ],
      ),
    );
  }
}

/// LandingProfile's centred night card: the photo with a lavender ring, the
/// name, the headline, the public address while the page is published, and
/// the counts that exist.
class _ProfileHero extends ConsumerWidget {
  const _ProfileHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AccountIdentity? me = ref.watch(accountSnapshotProvider).value?.user;
    final UserPreferences? prefs = ref
        .watch(preferencesControllerProvider)
        .value;
    final PublicProfileSettings? page = ref
        .watch(publicProfileSettingsControllerProvider)
        .value;
    final int? followers = ref
        .watch(personaControllerProvider)
        .value
        ?.followers
        ?.count;
    final int? connections = ref
        .watch(connectionSummaryProvider)
        .value
        ?.reading
        ?.count;
    final int? posts = ref.watch(publishedPostCountProvider).value;

    final String? name = (me?.name.trim().isNotEmpty ?? false)
        ? me!.name.trim()
        : null;
    final String? headline = (prefs?.headline?.trim().isNotEmpty ?? false)
        ? prefs!.headline!.trim()
        : null;
    final String? url = page != null && page.published && page.url != null
        ? page.url
        : null;
    final List<HeroStat> stats = heroStats(
      followers: followers,
      connections: connections,
      posts: posts,
    );

    return LandingPanel(
      tone: PanelTone.night,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
      child: Column(
        children: <Widget>[
          AvatarFace(
            size: 88,
            url: me?.avatarUrl,
            name: name,
            ring: LandingColors.lavender,
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              name ?? 'Your profile',
              textAlign: TextAlign.center,
              style: LandingType.display(28, em: -0.04, height: 1.05),
            ),
          ),
          if (headline != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              headline,
              textAlign: TextAlign.center,
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink88,
              ),
            ),
          ],
          if (url != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              displayUrl(url),
              textAlign: TextAlign.center,
              style: LandingType.mono(13, color: LandingColors.ink62),
            ),
          ],
          if (stats.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                for (int i = 0; i < stats.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        children: <Widget>[
                          Text(
                            stats[i].value,
                            textAlign: TextAlign.center,
                            style: LandingType.display(22),
                          ),
                          Text(
                            stats[i].label,
                            textAlign: TextAlign.center,
                            style: LandingType.body(
                              13,
                              color: LandingColors.ink62,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "Your public page", which the Public profile row scrolls to (the web's
/// `#public-page-settings`) and "Publish your profile" opens.
final GlobalKey<PublicPageCardState> _publicPageKey =
    GlobalKey<PublicPageCardState>(debugLabel: 'profile-public-page');

/// GST details, which its row scrolls to (the web's `#gst-card`).
final GlobalKey _gstKey = GlobalKey(debugLabel: 'profile-gst');

/// Business English practice, which its row scrolls to (the web's
/// `#pw-english-card`).
final GlobalKey _englishKey = GlobalKey(debugLabel: 'profile-english');

/// Scrolls the section under [key] into view, still when motion is off.
void _scrollToSection(BuildContext context, GlobalKey key) {
  final BuildContext? c = key.currentContext;
  if (c == null) return;
  final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  Scrollable.ensureVisible(
    c,
    duration: still ? Duration.zero : const Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
  );
}

/// LandingProfile's rows (the web's PhoneRows): a name and its state, each
/// scrolling to its section below — Public profile, Business English
/// practice (today's calls left from its own overview) and GST details. No
/// Settings row: the web's phone has none, and the menu opens Settings.
class _Rows extends ConsumerWidget {
  const _Rows();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PublicProfileSettings? page = ref
        .watch(publicProfileSettingsControllerProvider)
        .value;
    final PracticeOverview? english = ref
        .watch(practiceOverviewControllerProvider)
        .value;
    final BillingState? gst = ref.watch(billingStateProvider).value;
    final List<Widget> rows = <Widget>[
      if (page != null)
        _ProfileRow(
          label: 'Public profile',
          value: page.published ? 'On' : 'Off',
          live: page.published,
          onTap: () => _scrollToSection(context, _publicPageKey),
        ),
      _ProfileRow(
        label: 'Business English practice',
        // The web's rule (ProfileClient PhoneRows): a count only once the
        // server can call and the plan covers it.
        value: english != null && english.configured && english.entitled
            ? callsLeftLabel(english)
            : null,
        onTap: () => _scrollToSection(context, _englishKey),
      ),
      // The web's rule: asked of India buyers, or shown once one is on
      // record; it opens GST details further down the page.
      if (gst != null && (gst.isIndia || gst.stateCode != null))
        _ProfileRow(
          label: 'GST details',
          value: gst.stateName != null && gst.stateCode != null
              ? '${gst.stateName} (${gst.stateCode})'
              : 'Not set yet',
          onTap: () => _scrollToSection(context, _gstKey),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final Widget row in rows) ...<Widget>[
          row,
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// "Your data & privacy" — the web profile's last block (`DataPrivacy`):
/// the ways to the DPDP rights (consent in Settings, the s11 export, s12
/// erasure — each with its own words and confirmations, the same flows
/// Settings runs) and Log out.
class _DataPrivacy extends ConsumerWidget {
  const _DataPrivacy();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    container: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              'Your data & privacy',
              style: LandingType.mono(14, color: LandingColors.ink62),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _ProfileRow(
          label: 'Your data & consent',
          chevron: true,
          onTap: () => context.push(ZaveRoutes.settings),
        ),
        const SizedBox(height: 8),
        _ProfileRow(
          label: 'Download your data',
          chevron: true,
          onTap: () => exportMyData(context, ref),
        ),
        const SizedBox(height: 8),
        _ProfileRow(
          label: 'Delete your account',
          chevron: true,
          onTap: () => confirmDeleteAccount(context, ref),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: GhostButton(
            label: 'Log out',
            icon: LandingIcons.signOut,
            onPressed: () => confirmSignOut(context, ref),
          ),
        ),
      ],
    ),
  );
}

/// A LandingProfile row: 52px, glass, 20px corners, the name at 15px and its
/// state at 14px — green and semibold while live.
class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    required this.onTap,
    this.value,
    this.live = false,
    this.chevron = false,
  });

  final String label;
  final String? value;
  final bool live;
  final bool chevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hitLarge),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: pressed ? LandingColors.ghostHover : LandingColors.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LandingColors.glassLine),
      ),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: LandingType.body(15))),
          if (value != null) ...<Widget>[
            const SizedBox(width: 12),
            Text(
              value!,
              style: LandingType.body(
                14,
                weight: live ? FontWeight.w600 : FontWeight.w400,
                color: live ? LandingColors.live : LandingColors.ink62,
              ),
            ),
          ],
          if (chevron)
            const LandingIcon(
              LandingIcons.chevronRight,
              size: 16,
              color: LandingColors.ink62,
            ),
        ],
      ),
    ),
  );
}

/// The page's actions, after the board's summary (the web's
/// `PhoneActions`): the white pill — "View your public page" once published,
/// "Publish your profile" once we KNOW it is not, a placeholder while the
/// settings load, nothing when they cannot be read — then Edit profile, the
/// ATS CV, Copy link while published, and what the CV is.
class _Actions extends ConsumerStatefulWidget {
  const _Actions();

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy(String url) async {
    await ClipboardPolicy.copyNonSensitive(url);
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  /// The web's `onPublish`: the card below opens its publish step, comes
  /// into view and focuses the handle.
  void _publish() => _publicPageKey.currentState?.open();

  void _viewPage() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext ctx) => const PublicPagePage(),
    ),
  );

  /// "Edit profile": the LinkedIn PDF; "Type my role instead" opens "Your
  /// background".
  Future<void> _edit(bool? cvReady) =>
      editLinkedInProfile(context, cvReady: cvReady);

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PublicProfileSettings> read = ref.watch(
      publicProfileSettingsControllerProvider,
    );
    final PublicProfileSettings? settings = read.value;
    final CvDownload cv = ref.watch(cvDownloadActionsProvider);
    final String? url = settings != null && settings.published
        ? settings.url
        : null;

    final Widget? primary = settings == null
        ? (read.hasError
              ? null
              : const LandingSkeletonGroup(
                  label: 'Loading your public page',
                  child: LandingSkeleton(height: 52, radius: 999),
                ))
        : settings.published && settings.handle != null
        ? PrimaryButton(
            label: 'View your public page',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: _viewPage,
          )
        : PrimaryButton(
            label: 'Publish your profile',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: _publish,
          );

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (primary != null) ...<Widget>[primary, const SizedBox(height: 12)],
          GhostButton(
            label: 'Edit profile',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: () => _edit(settings?.cvReady),
          ),
          const SizedBox(height: 12),
          GhostButton(
            label: 'Download ATS CV (PDF)',
            icon: LandingIcons.download,
            size: LandingButtonSize.lg,
            expand: true,
            busy: cv.busy,
            // Nothing to put in a CV yet: the button opens Edit profile,
            // which says so and offers the import.
            onPressed: settings?.cvReady == false
                ? () => _edit(false)
                : () => ref.read(cvDownloadActionsProvider.notifier).download(),
          ),
          if (cv.error != null) ...<Widget>[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                cv.error!,
                style: LandingType.body(
                  14,
                  weight: FontWeight.w600,
                  height: 1.6,
                  color: LandingColors.error,
                ),
              ),
            ),
          ],
          if (url != null) ...<Widget>[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                liveRegion: true,
                child: GhostButton(
                  label: _copied ? 'Copied' : 'Copy link',
                  icon: LandingIcons.copy,
                  onPressed: () => _copy(url),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            cvLine(),
            style: LandingType.body(
              13,
              height: 1.6,
              color: LandingColors.ink62,
            ),
          ),
        ],
      ),
    );
  }
}

/// While the account loads — LandingProfileStates1's "Loading": the night
/// hero with a disc and two bars, a glass card of bars, two glass blocks, and
/// "Loading your profile and plan".
class _ProfileLoading extends StatelessWidget {
  const _ProfileLoading();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: <Widget>[
      Semantics(
        liveRegion: true,
        label: 'Loading your profile and plan',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const LandingPanel(
                tone: PanelTone.nightCorner,
                padding: EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  children: <Widget>[
                    LandingSkeleton(width: 72, height: 72, radius: 999),
                    SizedBox(height: 12),
                    LandingSkeleton(width: 174, height: 16, radius: 999),
                    SizedBox(height: 12),
                    LandingSkeleton(width: 236, height: 10, radius: 999),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const LandingPanel(
                tone: PanelTone.glass,
                radius: 28,
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    LandingSkeleton(width: 128, height: 10, radius: 999),
                    SizedBox(height: 12),
                    LandingSkeleton(height: 18, radius: 999),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const LandingSkeleton(height: 52),
              const SizedBox(height: 12),
              const LandingSkeleton(height: 52),
              const SizedBox(height: 12),
              Text(
                'Loading your profile and plan',
                textAlign: TextAlign.center,
                style: LandingType.body(14, color: LandingColors.ink62),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
