import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../pricing/application/billing_state_controller.dart';
import '../../../pricing/domain/billing_state.dart';
import '../../../profile/application/profile_controllers.dart';
import '../../../profile/presentation/widgets/public_profile_section.dart';
import '../../application/privacy_controller.dart';
import '../../application/account_extras_controller.dart';
import '../../application/settings_controllers.dart';
import '../../domain/settings_repository.dart';
import '../widgets/account_section.dart';
import '../widgets/approval_channel_section.dart';
import '../widgets/billing_section.dart';
import '../widgets/cadence_section.dart';
import '../widgets/company_brand_section.dart';
import '../widgets/connections_section.dart';
import '../widgets/plexa_section.dart';
import '../widgets/profile_section.dart';
import '../widgets/settings_page_kit.dart';
import '../widgets/settings_section.dart';
import '../widgets/studio_token_section.dart';
import '../widgets/subjects_section.dart';
import '../../../guides/presentation/widgets/app_settings_rows.dart';
import '../widgets/your_voice_section.dart';

/// **Settings** — the boards' LandingSettingsHome: the account card, a search
/// field, then the settings as groups of rows, each opening its own screen
/// (Profile, Posting, App, Account, Plan & billing, Your data & consent).
///
/// The web still draws Settings as one long page; the boards — and the owner's
/// "Settings is a list of screens" (16 Dec 2026) — split it, so the app does.
/// Every section the long page held lives on one of the screens below, with
/// its own loading, error and retry.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(preferencesControllerProvider)
      ..invalidate(accountSnapshotProvider)
      ..invalidate(linkedinAccountsControllerProvider)
      ..invalidate(slackControllerProvider)
      ..invalidate(calendarControllerProvider)
      ..invalidate(geoPricingProvider);
    await ref.read(preferencesControllerProvider.future);
  }

  void _open(String route) => context.push(route);

  @override
  Widget build(BuildContext context) {
    final AsyncValue<UserPreferences> preferences = ref.watch(
      preferencesControllerProvider,
    );
    final UserPreferences? prefs = preferences.value;
    final BillingState? billingState = ref.watch(billingStateProvider).value;
    final bool? published = ref
        .watch(publicProfileSettingsControllerProvider)
        .value
        ?.published;
    final AccountSnapshot? account = ref.watch(accountSnapshotProvider).value;
    final String? planValue = account == null
        ? null
        : accountPlanLabel(
            account.subscription,
            isCompany: prefs?.isCompany ?? false,
          );
    final String query = _search.text.trim().toLowerCase();

    String? approvalName(String channel) => switch (channel) {
      'whatsapp' => 'WhatsApp',
      'slack' => 'Slack',
      'email' => 'Email',
      _ => null,
    };

    final List<_HomeGroup> groups = <_HomeGroup>[
      _HomeGroup('Your profile', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.person,
          'Profile details',
          prefs?.profession,
          () => _open(ZaveRoutes.settingsProfile),
          'profession headline brand company',
        ),
        _HomeRow(
          SettingsGlyphs.voice,
          'Your voice',
          null,
          () => _open(ZaveRoutes.settingsProfile),
          'writing samples style teach voice',
        ),
        _HomeRow(
          SettingsGlyphs.globe,
          'Public profile',
          published == null ? null : (published ? 'On' : 'Off'),
          () => _open(ZaveRoutes.settingsPublicProfile),
          'handle page follow cv',
        ),
      ]),
      _HomeGroup('Posting', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.send,
          'Auto-post',
          prefs == null ? null : (prefs.autoPostEnabled ? 'On' : 'Off'),
          () => _open(ZaveRoutes.settingsPosting),
          'automatic planned posts',
        ),
        _HomeRow(
          SettingsGlyphs.link,
          'Connected accounts',
          null,
          () => _open(ZaveRoutes.settingsPosting),
          'linkedin slack calendar whatsapp',
        ),
        _HomeRow(
          SettingsGlyphs.approve,
          'Approvals',
          prefs == null ? null : approvalName(prefs.approvalChannel),
          () => _open(ZaveRoutes.settingsPosting),
          'approve send approvals',
        ),
        _HomeRow(
          SettingsGlyphs.bubble,
          'Comment topics',
          prefs == null ? null : '${prefs.postCategories.length}',
          () => _open(ZaveRoutes.settingsPosting),
          'subjects comments',
        ),
      ]),
      _HomeGroup('App', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.bell,
          'Notifications',
          null,
          () => _open(ZaveRoutes.settingsApp),
          'push alerts',
        ),
        _HomeRow(
          SettingsGlyphs.clock,
          'Time zone',
          prefs?.timezone,
          () => _open(ZaveRoutes.settingsApp),
          'mission time reminder',
        ),
      ]),
      _HomeGroup('Plan & billing', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.card,
          'Plan & billing',
          planValue,
          () => _open(ZaveRoutes.settingsBilling),
          'autopay subscription invoices pass allowances',
        ),
        _HomeRow(
          SettingsGlyphs.receipt,
          'GST details',
          billingState?.stateName ?? billingStateName(billingState?.stateCode),
          () => _open(ZaveRoutes.settingsBillingAt('gst')),
          'gst state gstin tax invoices',
        ),
      ]),
      _HomeGroup('Privacy', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.shield,
          'Your data & consent',
          null,
          () => _open(ZaveRoutes.settingsPrivacy),
          'consent nominee grievance concern delete',
        ),
        _HomeRow(
          SettingsGlyphs.download,
          'Download my data',
          null,
          () => exportMyData(context, ref),
          'export',
        ),
      ]),
      _HomeGroup('More', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.key,
          'Studio API token',
          null,
          () => _open(ZaveRoutes.settingsStudioToken),
          'figma plugin token api',
        ),
      ]),
    ];

    bool matches(_HomeRow r) =>
        query.isEmpty ||
        r.label.toLowerCase().contains(query) ||
        r.keywords.contains(query);

    final List<Widget> visibleGroups = <Widget>[
      for (final _HomeGroup g in groups)
        if (g.rows.any(matches))
          SettingsGroup(
            title: g.title,
            rows: <Widget>[
              for (final _HomeRow r in g.rows.where(matches))
                SettingsNavRow(
                  glyph: r.glyph,
                  label: r.label,
                  value: r.value,
                  onTap: r.onTap,
                ),
            ],
          ),
      if (query.isEmpty || 'meet plexa'.contains(query)) const PlexaSection(),
    ];

    return LandingScaffold(
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SettingsBackCircle(label: 'Back'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Semantics(
                header: true,
                child: Text(
                  'Settings',
                  style: LandingType.display(32, em: -0.045, lineHeight: 33),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (preferences
                      case AsyncError<UserPreferences>()) ...<Widget>[
                    SectionError(
                      message: "We couldn't load your settings.",
                      onRetry: () =>
                          ref.invalidate(preferencesControllerProvider),
                    ),
                    const SizedBox(height: 22),
                  ],
                  _AccountCard(onTap: () => _open(ZaveRoutes.settingsAccount)),
                  const SizedBox(height: 22),
                  LandingField(
                    label: 'Search settings',
                    hideLabel: true,
                    placeholder: 'Search settings',
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                  for (final Widget g in visibleGroups) ...<Widget>[
                    const SizedBox(height: 22),
                    g,
                  ],
                  if (visibleGroups.isEmpty) ...<Widget>[
                    const SizedBox(height: 22),
                    Semantics(
                      liveRegion: true,
                      child: const SettingsNote(
                        'No setting matches that.',
                        align: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  GhostButton(
                    label: 'Sign out',
                    size: LandingButtonSize.lg,
                    expand: true,
                    onPressed: () => confirmSignOut(context, ref),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: _DeleteLink(
                      onTap: () => confirmDeleteAccount(context, ref),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeGroup {
  const _HomeGroup(this.title, this.rows);
  final String title;
  final List<_HomeRow> rows;
}

class _HomeRow {
  const _HomeRow(this.glyph, this.label, this.value, this.onTap, this.keywords);
  final LandingGlyph glyph;
  final String label;
  final String? value;
  final VoidCallback onTap;
  final String keywords;
}

/// The home's account card: the face, name, email and plan, opening Account.
class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AccountSnapshot> account = ref.watch(
      accountSnapshotProvider,
    );
    final AccountSnapshot? snap = account.value;
    if (snap == null) {
      return account.hasError
          ? SectionError(
              message: "We couldn't load your account.",
              onRetry: () => ref.invalidate(accountSnapshotProvider),
            )
          : const LandingSkeleton(
              width: double.infinity,
              height: 88,
              radius: 26,
            );
    }
    final AccountIdentity user = snap.user;
    final String name = user.name.isEmpty ? 'Your account' : user.name;
    final bool isCompany =
        ref.watch(preferencesControllerProvider).value?.isCompany ?? false;
    final String? plan = accountPlanLabel(
      snap.subscription,
      isCompany: isCompany,
    );
    return LandingPressable(
      onTap: onTap,
      semanticLabel: 'Account, $name, ${user.email}',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pressed ? LandingColors.ghostHover : LandingColors.glass,
            border: Border.all(color: LandingColors.glassLine),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: <Widget>[
              AccountAvatar(identity: user, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.display(19, em: -0.03, lineHeight: 23),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LandingType.body(
                        14,
                        lineHeight: 20,
                        color: LandingColors.ink62,
                      ),
                    ),
                    if (plan != null) ...<Widget>[
                      const SizedBox(height: 8),
                      _PlanChip(label: plan),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const LandingIcon(
                SettingsGlyphs.chevron,
                size: 18,
                color: LandingColors.ink45,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanChip extends StatelessWidget {
  const _PlanChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            LandingColors.lavenderTabTop,
            LandingColors.lavenderTabBottom,
          ],
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: LandingType.body(
          12,
          weight: FontWeight.w700,
          lineHeight: 16,
          color: LandingColors.lavenderInk,
        ),
      ),
    );
  }
}

/// The home's quiet "Delete my account" link (14/600, the boards' red).
/// The account card's plan chip: the plan the billing section names, shown
/// only when the server says the account is on one.
@visibleForTesting
String? accountPlanLabel(
  SubscriptionState subscription, {
  required bool isCompany,
}) {
  if (subscription.entitled != true) return null;
  return isCompany ? 'Company plan' : 'Personal plan';
}

/// The home's "Delete my account" link.
///
/// Watches the erasure controller: it is autoDispose, and the confirm sheet
/// that follows a tap takes no watch of its own — without one here the
/// controller is torn down while the sheet is open and the erasure never runs.
class _DeleteLink extends ConsumerWidget {
  const _DeleteLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool busy = ref.watch(privacyControllerProvider);
    return LandingPressable(
      onTap: busy ? null : onTap,
      semanticLabel: 'Delete my account',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Text(
              'Delete my account',
              style: LandingType.body(
                14,
                weight: FontWeight.w600,
                lineHeight: 20,
                color: const Color(
                  0xFFFF8B8F,
                ).withValues(alpha: pressed ? 0.7 : 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Waits on preferences for a sub-page whose sections need them.
class _WithPreferences extends ConsumerWidget {
  const _WithPreferences({required this.builder});

  final Widget Function(UserPreferences prefs) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(preferencesControllerProvider)) {
      AsyncData<UserPreferences>(:final UserPreferences value) => builder(
        value,
      ),
      AsyncError<UserPreferences>() => SectionError(
        message: "We couldn't load your settings.",
        onRetry: () => ref.invalidate(preferencesControllerProvider),
      ),
      _ => const SectionSkeleton(lines: 3),
    };
  }
}

List<Widget> _spaced(List<Widget> children) => <Widget>[
  for (int i = 0; i < children.length; i++) ...<Widget>[
    if (i > 0) SizedBox(height: SettingsSection.gap),
    children[i],
  ],
];

/// LandingSettingsProfile — "Profile & voice".
class SettingsProfilePage extends ConsumerWidget {
  const SettingsProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsSubPage(
      title: 'Profile & voice',
      onRefresh: () async {
        ref
          ..invalidate(preferencesControllerProvider)
          ..invalidate(voiceSummaryProvider);
        await ref.read(preferencesControllerProvider.future);
      },
      children: <Widget>[
        _WithPreferences(
          builder: (UserPreferences prefs) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _spaced(<Widget>[
              ProfileSection(preferences: prefs),
              const YourVoiceSection(),
              BrandTypeSection(preferences: prefs),
              // Company-brand identity renders only for a company brand,
              // exactly as the web gates it on `brandType === 'company'`.
              if (prefs.isCompany) CompanyBrandSection(preferences: prefs),
            ]),
          ),
        ),
      ],
    );
  }
}

/// The public profile, on its own screen (the profile feature's section).
class SettingsPublicProfilePage extends StatelessWidget {
  const SettingsPublicProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SettingsSubPage(
      title: 'Public profile',
      children: <Widget>[PublicProfileSection()],
    );
  }
}

/// LandingSettingsPosting.
class SettingsPostingPage extends ConsumerWidget {
  const SettingsPostingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsSubPage(
      title: 'Posting',
      onRefresh: () async {
        ref
          ..invalidate(preferencesControllerProvider)
          ..invalidate(linkedinAccountsControllerProvider)
          ..invalidate(slackControllerProvider)
          ..invalidate(calendarControllerProvider);
        await ref.read(preferencesControllerProvider.future);
      },
      children: <Widget>[
        _WithPreferences(
          builder: (UserPreferences prefs) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _spaced(<Widget>[
              AutoPostSection(preferences: prefs),
              ConnectionsSection(brandType: prefs.brandType),
              ApprovalChannelSection(preferences: prefs),
              SubjectsSection(preferences: prefs),
            ]),
          ),
        ),
      ],
    );
  }
}

/// LandingSettingsApp.
class SettingsAppPage extends StatelessWidget {
  const SettingsAppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'App',
      children: <Widget>[
        const NotificationsSection(),
        _WithPreferences(
          builder: (UserPreferences prefs) =>
              CadenceSection(preferences: prefs),
        ),
        const ProductGuidesSection(),
      ],
    );
  }
}

/// LandingSettingsAccount.
class SettingsAccountPage extends ConsumerWidget {
  const SettingsAccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsSubPage(
      title: 'Account',
      onRefresh: () async {
        ref.invalidate(accountSnapshotProvider);
        await ref.read(accountSnapshotProvider.future);
      },
      children: const <Widget>[AccountSection()],
    );
  }
}

/// LandingBilling — "Plan & billing".
///
/// Opened from a notice at one of its cards ([section]: `debit`,
/// `invoices`, `gst`, `allowances` — the web's `#debit` …): that card is
/// scrolled to the middle of the screen and focused once it is drawn; the
/// next debit (`debit`) or the newest document (`invoices`) is marked "From
/// your notice" on the highlighted box. Each card loads on its own, so the
/// page waits for the card itself, for up to 10 s, as the web does.
class SettingsBillingPage extends ConsumerStatefulWidget {
  const SettingsBillingPage({this.section, super.key});

  final String? section;

  /// The cards a notice can name.
  static const Set<String> sections = <String>{
    'debit',
    'invoices',
    'gst',
    'allowances',
  };

  @override
  ConsumerState<SettingsBillingPage> createState() =>
      _SettingsBillingPageState();
}

class _SettingsBillingPageState extends ConsumerState<SettingsBillingPage> {
  late final Map<String, GlobalKey> _anchors = <String, GlobalKey>{
    for (final String s in SettingsBillingPage.sections)
      s: GlobalKey(debugLabel: 'billing-$s'),
  };
  late final Map<String, FocusNode> _focus = <String, FocusNode>{
    for (final String s in SettingsBillingPage.sections)
      s: FocusNode(debugLabel: 'billing-$s', skipTraversal: true),
  };
  Timer? _seek;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    final String? section = widget.section;
    if (section != null && _anchors.containsKey(section)) {
      _seek = Timer.periodic(const Duration(milliseconds: 250), (Timer t) {
        _tries += 1;
        final BuildContext? target = _anchors[section]!.currentContext;
        if (target != null) {
          t.cancel();
          // The web's scrollIntoView({ block: 'center' }) and focus(): the
          // card the notice is about, centred, with focus on it.
          Scrollable.ensureVisible(
            target,
            alignment: 0.5,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
          );
          _focus[section]!.requestFocus();
        } else if (_tries >= 40) {
          t.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    _seek?.cancel();
    for (final FocusNode node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'Plan & billing',
      onRefresh: () async {
        ref
          ..invalidate(accountSnapshotProvider)
          ..invalidate(geoPricingProvider);
        await ref.read(accountSnapshotProvider.future);
      },
      children: <Widget>[
        _WithPreferences(
          builder: (UserPreferences prefs) => BillingSection(
            preferences: prefs,
            showAllowances: true,
            anchors: _anchors,
            focusNodes: _focus,
            fromNotice: widget.section == 'debit',
            invoicesFromNotice: widget.section == 'invoices',
          ),
        ),
      ],
    );
  }
}

/// Settings → More → Studio API token (the web's /settings/studio-token).
class SettingsStudioTokenPage extends StatelessWidget {
  const SettingsStudioTokenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SettingsSubPage(
      title: 'Studio API token',
      children: <Widget>[StudioTokenSection()],
    );
  }
}

/// "Your data & consent".
class SettingsPrivacyPage extends StatelessWidget {
  const SettingsPrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SettingsSubPage(
      title: 'Your data & consent',
      children: <Widget>[DataPrivacySection()],
    );
  }
}
