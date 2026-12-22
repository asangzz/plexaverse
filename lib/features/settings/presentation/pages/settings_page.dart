import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/zave_routes.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../guides/application/app_settings_controllers.dart';
import '../../../notifications/application/push_registration.dart';
import '../../../preferences/application/preferences_controller.dart';
import '../../../pricing/application/pricing_controller.dart'
    show autopayStatusProvider;
import '../../../pricing/domain/autopay.dart';
import '../../../profile/application/profile_controllers.dart';
import '../../../profile/presentation/widgets/public_profile_section.dart';
import '../../application/account_extras_controller.dart';
import '../../application/settings_controllers.dart';
import '../../domain/plan_billing.dart' show untilDay;
import '../../domain/settings_repository.dart';
import '../../domain/time_zones.dart';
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
    final bool? published = ref
        .watch(publicProfileSettingsControllerProvider)
        .value
        ?.published;
    final String? planValue = planShortLine(
      ref.watch(autopayStatusProvider).value,
    );
    final List<LinkedinAccount>? linkedin = ref
        .watch(linkedinAccountsControllerProvider)
        .value;
    final PushSetting? push = ref.watch(pushSettingControllerProvider).value;
    final bool? vibration = ref.watch(hapticsSettingProvider).value;
    final String query = _search.text;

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
          professionValue(prefs?.profession),
          () => _open(ZaveRoutes.settingsProfile),
          'profession title headline role',
        ),
        _HomeRow(
          SettingsGlyphs.voice,
          'Your voice',
          null,
          () =>
              _open(ZaveRoutes.settingsAt(ZaveRoutes.settingsProfile, 'voice')),
          'writing samples style teach voice',
        ),
        _HomeRow(
          SettingsGlyphs.globe,
          'Public profile',
          published == null ? null : (published ? 'On' : 'Off'),
          () => _open(ZaveRoutes.settingsPublicProfile),
          'handle page cv resume public',
        ),
        _HomeRow(
          SettingsGlyphs.bubble,
          'Discover',
          null,
          () => _open(ZaveRoutes.discoverSettings),
          'discover members shown follow hide leave',
        ),
      ]),
      _HomeGroup('Posting', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.send,
          'Auto-post',
          prefs == null ? null : (prefs.autoPostEnabled ? 'On' : 'Off'),
          () => _open(
            ZaveRoutes.settingsAt(ZaveRoutes.settingsPosting, 'auto-post'),
          ),
          'automatic generate pause chain',
        ),
        _HomeRow(
          SettingsGlyphs.link,
          'Connected accounts',
          linkedinValue(linkedin, isCompany: prefs?.isCompany ?? false),
          () => _open(
            ZaveRoutes.settingsAt(ZaveRoutes.settingsPosting, 'accounts'),
          ),
          'linkedin whatsapp slack google calendar connect disconnect company logo poster brand template',
        ),
        _HomeRow(
          SettingsGlyphs.approve,
          'Approvals',
          prefs == null ? null : approvalName(prefs.approvalChannel),
          () => _open(
            ZaveRoutes.settingsAt(ZaveRoutes.settingsPosting, 'approvals'),
          ),
          'approval channel whatsapp slack',
        ),
        _HomeRow(
          SettingsGlyphs.bubble,
          'Comment topics',
          null,
          () => _open(
            ZaveRoutes.settingsAt(ZaveRoutes.settingsPosting, 'comment-topics'),
          ),
          'topics comments top voices',
        ),
      ]),
      _HomeGroup('App', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.bell,
          'Notifications',
          push == null
              ? null
              : push.on
              ? 'On'
              : push.blocked
              ? 'Blocked'
              : push.unavailable
              ? 'Unavailable'
              : 'Off',
          () => _open(ZaveRoutes.settingsApp),
          'push alerts reminder',
        ),
        _HomeRow(
          SettingsGlyphs.phone,
          'Vibration',
          vibration == null ? null : (vibration ? 'On' : 'Off'),
          () =>
              _open(ZaveRoutes.settingsAt(ZaveRoutes.settingsApp, 'vibration')),
          'haptics vibrate',
        ),
        _HomeRow(
          SettingsGlyphs.clock,
          'Time zone',
          prefs == null ? null : timeZoneLabel(prefs.timezone),
          () =>
              _open(ZaveRoutes.settingsAt(ZaveRoutes.settingsApp, 'timezone')),
          'timezone time reminder',
        ),
      ]),
      _HomeGroup('Plan & billing', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.card,
          'Plan & billing',
          planValue,
          () => _open(ZaveRoutes.settingsBilling),
          'plan autopay upi stop invoice payment subscription pass',
        ),
        _HomeRow(
          SettingsGlyphs.receipt,
          'GST details',
          // The web's GST details row shows no value.
          null,
          () => _open(ZaveRoutes.settingsBillingAt('gst')),
          'gst gstin state invoice tax',
        ),
      ]),
      _HomeGroup('Privacy', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.shield,
          'Your data & consent',
          null,
          () => _open(ZaveRoutes.settingsPrivacy),
          'consent privacy nominee grievance delete erase',
        ),
        _HomeRow(
          SettingsGlyphs.download,
          'Download my data',
          null,
          () => _open(ZaveRoutes.settingsPrivacyAt('export')),
          'export download data',
        ),
      ]),
      _HomeGroup('More', <_HomeRow>[
        _HomeRow(
          SettingsGlyphs.play,
          'Replay product guides',
          null,
          () => _open(ZaveRoutes.settingsAt(ZaveRoutes.settingsApp, 'guides')),
          'guides tour walkthrough',
        ),
        _HomeRow(
          SettingsGlyphs.key,
          'Studio API token',
          null,
          () => _open(ZaveRoutes.settingsStudioToken),
          'figma plugin token api',
        ),
      ]),
    ];

    // The web's filterGroups: every word must be in the row's label, its
    // group's label or its keywords.
    final List<String> words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    bool Function(_HomeRow) matchesIn(_HomeGroup g) => (_HomeRow r) {
      final String hay = '${r.label} ${g.title} ${r.keywords}'.toLowerCase();
      return words.every(hay.contains);
    };

    final List<Widget> visibleGroups = <Widget>[
      for (final _HomeGroup g in groups)
        if (g.rows.any(matchesIn(g)))
          SettingsGroup(
            title: g.title,
            rows: <Widget>[
              for (final _HomeRow r in g.rows.where(matchesIn(g)))
                SettingsNavRow(
                  glyph: r.glyph,
                  label: r.label,
                  value: r.value,
                  onTap: r.onTap,
                ),
            ],
          ),
      if (words.every('meet plexa'.contains)) const PlexaSection(),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Profile',
                    style: LandingType.mono(13, color: LandingColors.ink55),
                  ),
                  const SizedBox(height: 6),
                  Semantics(
                    header: true,
                    child: Text(
                      'Settings',
                      style: LandingType.display(
                        32,
                        em: -0.045,
                        lineHeight: 33,
                      ),
                    ),
                  ),
                ],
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
                      child: Text(
                        'No setting matches “${query.trim()}”.',
                        style: LandingType.body(15, color: LandingColors.ink62),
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
                      onTap: () =>
                          _open(ZaveRoutes.settingsPrivacyAt('delete-account')),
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
    final String? plan = planShortLine(ref.watch(autopayStatusProvider).value);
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

/// The plan in a few words when the UPI AutoPay row says it ("Free until 8
/// Dec", "AutoPay off", "UPI AutoPay on"); null otherwise — the web's
/// `planShortLine`, shown on the account card and the Plan & billing row.
@visibleForTesting
String? planShortLine(AutopayStatus? data) {
  if (data == null || !data.isToken) return null;
  if (!data.canStop) return 'AutoPay off';
  final DateTime? trialEnds = data.trialEndsAt;
  final DateTime? access = data.accessUntil;
  if (data.inTrial && trialEnds != null) {
    return 'Free until ${untilDay(trialEnds)}';
  }
  if (access != null) return 'Paid until ${untilDay(access)}';
  return 'UPI AutoPay on';
}

/// Profile details' value: the profession, trimmed; nothing when blank (the
/// web's `useSettingsValues`).
@visibleForTesting
String? professionValue(String? profession) {
  final String p = profession?.trim() ?? '';
  return p.isEmpty ? null : p;
}

/// Connected accounts' value: the brand's LinkedIn account — "LinkedIn"
/// when it can publish, "Reconnect" when it cannot, "Connect" when there is
/// none (the web's `useSettingsValues`). Null until the accounts are read.
@visibleForTesting
String? linkedinValue(
  List<LinkedinAccount>? accounts, {
  required bool isCompany,
}) {
  if (accounts == null) return null;
  LinkedinAccount? account;
  for (final LinkedinAccount a in accounts) {
    if (a.isCompany == isCompany) {
      account = a;
      break;
    }
  }
  if (account == null) return 'Connect';
  return account.isHealthy ? 'LinkedIn' : 'Reconnect';
}

/// The home's quiet "Delete my account" link (14/600, the boards' red). It
/// opens Your data & consent at "Delete your account", as the web's link to
/// `/settings/privacy#delete-account` does — the erasure itself is asked
/// there.
class _DeleteLink extends StatelessWidget {
  const _DeleteLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LandingPressable(
      onTap: onTap,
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

/// LandingSettingsProfile — "Profile & voice". Opened at "Your voice"
/// ([section] `voice`, the web's `/settings/profile#voice`) from the home's
/// row.
class SettingsProfilePage extends ConsumerWidget {
  const SettingsProfilePage({this.section, super.key});

  final String? section;

  /// The sections a link can name (the web's ids).
  static const Set<String> sections = <String>{'details', 'voice'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SectionSeeker(
      section: section,
      ids: sections,
      builder: (Map<String, GlobalKey> anchors) => SettingsSubPage(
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
                // The web's Profile & voice holds these two only: no brand
                // switch (the web never offers one after onboarding), and the
                // company brand lives on Posting.
                KeyedSubtree(
                  key: anchors['details'],
                  child: ProfileSection(preferences: prefs),
                ),
                KeyedSubtree(
                  key: anchors['voice'],
                  child: const YourVoiceSection(),
                ),
              ]),
            ),
          ),
        ],
      ),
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

/// LandingSettingsPosting. Opened at one of its sections ([section]
/// `auto-post`, `accounts`, `approvals`, `company-brand`, `comment-topics` —
/// the web's `/settings/posting#…`) from the home's rows.
class SettingsPostingPage extends ConsumerWidget {
  const SettingsPostingPage({this.section, super.key});

  final String? section;

  /// The sections a link can name (the web's ids).
  static const Set<String> sections = <String>{
    'auto-post',
    'accounts',
    'approvals',
    'company-brand',
    'comment-topics',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SectionSeeker(
      section: section,
      ids: sections,
      builder: (Map<String, GlobalKey> anchors) => SettingsSubPage(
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
                KeyedSubtree(
                  key: anchors['auto-post'],
                  child: AutoPostSection(preferences: prefs),
                ),
                KeyedSubtree(
                  key: anchors['accounts'],
                  child: ConnectionsSection(brandType: prefs.brandType),
                ),
                KeyedSubtree(
                  key: anchors['approvals'],
                  child: ApprovalChannelSection(preferences: prefs),
                ),
                // The web's PostingSettings: a company brand's section sits
                // between Approvals and Comment topics.
                if (prefs.isCompany)
                  KeyedSubtree(
                    key: anchors['company-brand'],
                    child: SettingsSection(
                      title: 'Company brand',
                      lead:
                          'What your company page’s posts and posters are made '
                          'from.',
                      boxed: false,
                      child: CompanyBrandSection(preferences: prefs),
                    ),
                  ),
                KeyedSubtree(
                  key: anchors['comment-topics'],
                  child: SubjectsSection(preferences: prefs),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// LandingSettingsApp. Opened at one of its sections ([section] `device`,
/// `vibration`, `timezone`, `guides` — the web's `/settings/app#…`) from the
/// home's rows. Vibration is a row of "On this phone", so it lands there.
class SettingsAppPage extends StatelessWidget {
  const SettingsAppPage({this.section, super.key});

  final String? section;

  /// The sections a link can name (the web's ids).
  static const Set<String> sections = <String>{'device', 'timezone', 'guides'};

  @override
  Widget build(BuildContext context) {
    return SectionSeeker(
      section: section == 'vibration' ? 'device' : section,
      ids: sections,
      builder: (Map<String, GlobalKey> anchors) => SettingsSubPage(
        title: 'App',
        children: <Widget>[
          KeyedSubtree(
            key: anchors['device'],
            child: const NotificationsSection(),
          ),
          _WithPreferences(
            builder: (UserPreferences prefs) => KeyedSubtree(
              key: anchors['timezone'],
              child: CadenceSection(preferences: prefs),
            ),
          ),
          KeyedSubtree(
            key: anchors['guides'],
            child: const ProductGuidesSection(),
          ),
        ],
      ),
    );
  }
}

/// Opens a screen at one of its sections, as the web's `#id` links do: the
/// [builder] gets a key per id in [ids] to put on that section, and once
/// [section]'s key is drawn — the sections above it load on their own, so it
/// waits for the page to settle, up to 10 s — it is scrolled into view.
class SectionSeeker extends StatefulWidget {
  const SectionSeeker({
    required this.section,
    required this.ids,
    required this.builder,
    super.key,
  });

  final String? section;
  final Set<String> ids;
  final Widget Function(Map<String, GlobalKey> anchors) builder;

  @override
  State<SectionSeeker> createState() => _SectionSeekerState();
}

class _SectionSeekerState extends State<SectionSeeker> {
  late final Map<String, GlobalKey> _anchors = <String, GlobalKey>{
    for (final String s in widget.ids) s: GlobalKey(debugLabel: 'section-$s'),
  };
  Timer? _seek;

  @override
  void initState() {
    super.initState();
    final String? section = widget.section;
    if (section == null || !_anchors.containsKey(section)) return;
    int tries = 0;
    _seek = Timer.periodic(const Duration(milliseconds: 250), (Timer t) {
      tries += 1;
      final BuildContext? target = _anchors[section]!.currentContext;
      if (target != null && tries >= 2) {
        t.cancel();
        Scrollable.ensureVisible(
          target,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
        );
      } else if (tries >= 40) {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _seek?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_anchors);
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

/// "Your data & consent" — the web's PrivacySettings. Opened at one of its
/// parts ([section]: `consent`, `export`, `delete-account` — the web's
/// `#consent` …), that part is scrolled into view once it is drawn, as the
/// web's `useScrollToHashOnce` does.
class SettingsPrivacyPage extends StatefulWidget {
  const SettingsPrivacyPage({this.section, super.key});

  final String? section;

  @override
  State<SettingsPrivacyPage> createState() => _SettingsPrivacyPageState();
}

class _SettingsPrivacyPageState extends State<SettingsPrivacyPage> {
  late final Map<String, GlobalKey> _anchors = <String, GlobalKey>{
    for (final String s in DataPrivacySection.sections)
      s: GlobalKey(debugLabel: 'privacy-$s'),
  };
  Timer? _seek;

  @override
  void initState() {
    super.initState();
    final String? section = widget.section;
    if (section != null && _anchors.containsKey(section)) {
      int tries = 0;
      // Polled, as Plan & billing's: the parts above it load on their own,
      // and the scroll waits until the page has settled around it.
      _seek = Timer.periodic(const Duration(milliseconds: 250), (Timer t) {
        tries += 1;
        final BuildContext? target = _anchors[section]!.currentContext;
        if (target != null && tries >= 2) {
          t.cancel();
          Scrollable.ensureVisible(
            target,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 300),
          );
        } else if (tries >= 40) {
          t.cancel();
        }
      });
    }
  }

  @override
  void dispose() {
    _seek?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsSubPage(
      title: 'Your data & consent',
      children: <Widget>[DataPrivacySection(anchors: _anchors)],
    );
  }
}
