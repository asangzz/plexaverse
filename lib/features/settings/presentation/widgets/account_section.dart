import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../auth/application/google_link_controller.dart';
import '../../../auth/application/sign_out_controller.dart';
import '../../../auth/domain/auth_repository.dart';
import '../../../contest/domain/shoutout_words.dart';
import '../../../pricing/application/pricing_controller.dart'
    show autopayStatusProvider;
import '../../../pricing/domain/consistency_reward.dart'
    show
        kConsistencyPricingPurpose,
        kRewardGrantInContextLine,
        kRewardNotOfferedLine;
import '../../../profile/domain/public_profile_words.dart';
import '../../application/account_extras_controller.dart';
import '../../domain/account_extras.dart' show ConcernsRead, PastConcern;
import '../../application/privacy_controller.dart';
import '../../application/settings_controllers.dart';
import '../../application/settings_write_controller.dart';
import '../../domain/settings_repository.dart';
import 'settings_page_kit.dart';
import 'settings_section.dart';
import '../../../guides/presentation/widgets/app_settings_rows.dart';
import '../../../notifications/presentation/widgets/push_setting_row.dart';

/// The boards' red: the destructive control's edge and words.
const Color _deleteLine = Color(0x8CFF5A5F);
const Color _deleteInk = Color(0xFFFF8B8F);

/// **Account** — the Account board (LandingSettingsAccount): who you are
/// signed in as, your Google sign-in, and the way out.
///
/// The display name and the photo are edited here as on the web, through
/// `PATCH /mobile/v1/user/profile` and `POST /mobile/v1/user/avatar`.
class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<AccountSnapshot> account = ref.watch(
      accountSnapshotProvider,
    );

    return switch (account) {
      AsyncError<AccountSnapshot>() => SectionError(
        message: "We couldn't load your account.",
        onRetry: () => ref.invalidate(accountSnapshotProvider),
      ),
      AsyncData<AccountSnapshot>(:final AccountSnapshot value) => _AccountBody(
        identity: value.user,
      ),
      _ => const SectionSkeleton(lines: 4),
    };
  }
}

class _AccountBody extends ConsumerStatefulWidget {
  const _AccountBody({required this.identity});

  final AccountIdentity identity;

  @override
  ConsumerState<_AccountBody> createState() => _AccountBodyState();
}

/// LandingSettingsAccount: the face with "Change photo", the name field with
/// Save, the email read-only — the web's `PATCH /api/user/profile` and
/// `POST /api/user/avatar`, through their mobile twins.
class _AccountBodyState extends ConsumerState<_AccountBody> {
  late final TextEditingController _name = TextEditingController(
    text: widget.identity.name,
  );
  String? _nameProblem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final String typed = _name.text.trim();
    if (typed.isEmpty) {
      setState(() => _nameProblem = 'Name cannot be empty');
      return;
    }
    setState(() => _nameProblem = null);
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .saveName(typed);
    if (!mounted) return;
    setState(() => _nameProblem = r.ok ? null : r.fields['name']);
    if (r.message != null && (r.ok || r.fields['name'] == null)) {
      showLandingToast(context, r.message!);
    }
  }

  Future<void> _changePhoto() async {
    final AccountWriteResult r = await ref
        .read(accountExtrasWriteProvider.notifier)
        .pickAndSavePhoto();
    if (!mounted || r.message == null) return;
    showLandingToast(context, r.message!);
  }

  @override
  Widget build(BuildContext context) {
    final AccountIdentity identity = widget.identity;
    final bool savingName = ref.watch(
      accountExtrasWriteProvider.select(
        (Set<String> open) => open.contains(AccountExtrasKey.name),
      ),
    );
    final bool savingPhoto = ref.watch(
      accountExtrasWriteProvider.select(
        (Set<String> open) => open.contains(AccountExtrasKey.photo),
      ),
    );
    final GoogleLinkStatus? google = ref
        .watch(googleLinkControllerProvider)
        .value;
    final bool googleOnly =
        google != null && google.linked && !google.hasPassword;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            AccountAvatar(identity: identity, size: 96),
            const SizedBox(width: 16),
            GhostButton(
              label: 'Change photo',
              busy: savingPhoto,
              onPressed: savingPhoto ? null : _changePhoto,
            ),
            const Spacer(),
            if (identity.isAdmin) const LandingChip(label: 'Admin'),
          ],
        ),
        const SizedBox(height: 18),
        LandingField(
          label: 'Your name',
          controller: _name,
          error: _nameProblem,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.name],
          onSubmitted: (_) => _saveName(),
        ),
        const SizedBox(height: 14),
        _ReadOnly(label: 'Email', value: identity.email),
        if (googleOnly) ...<Widget>[
          const SizedBox(height: 8),
          const SettingsNote('You sign in with Google.'),
        ],
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Save',
          size: LandingButtonSize.lg,
          expand: true,
          busy: savingName,
          onPressed: savingName ? null : _saveName,
        ),
        const SizedBox(height: 22),
        const SettingsSection(
          title: 'Google sign-in',
          padded: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: _GoogleSignInRow(),
          ),
        ),
        const SizedBox(height: 22),
        GhostButton(
          label: 'Sign out',
          size: LandingButtonSize.lg,
          expand: true,
          onPressed: () => confirmSignOut(context, ref),
        ),
        const SizedBox(height: 12),
        DeleteAccountButton(
          onPressed: () => confirmDeleteAccount(context, ref),
        ),
        const SizedBox(height: 10),
        const SettingsNote(
          'Asks you to confirm first. Your posts, plans and levels are '
          'erased; tax invoices are kept as the law asks.',
        ),
      ],
    );
  }
}

/// A value the app can show but not change, in the board's field shape.
class _ReadOnly extends StatelessWidget {
  const _ReadOnly({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            style: LandingType.body(
              14,
              weight: FontWeight.w700,
              lineHeight: 18,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: LandingColors.glass,
              border: Border.all(color: LandingColors.glassLine),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              value,
              style: LandingType.body(16, lineHeight: 22),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The account's face: the photo (cached), or the initials on lavender — the
/// boards' 56px home-card avatar and 96px Account avatar.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({required this.identity, required this.size, super.key});

  final AccountIdentity identity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? url = identity.avatarUrl;
    if (url != null && url.isNotEmpty) {
      return AvatarFace(
        size: size,
        url: url,
        name: identity.name.isEmpty ? identity.email : identity.name,
      );
    }
    final String source = identity.name.trim().isNotEmpty
        ? identity.name
        : identity.email;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: LandingColors.lavender,
          shape: BoxShape.circle,
        ),
        child: Text(
          source.trim().isEmpty ? identity.initial : landingInitials(source),
          style: LandingType.display(
            size / 3,
            color: LandingColors.lavenderInk,
          ),
        ),
      ),
    );
  }
}

/// The boards' "Delete my account": a red edge, red words, full width.
class DeleteAccountButton extends ConsumerWidget {
  const DeleteAccountButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The erasure's in-flight state; watching it also holds the autoDispose
    // controller open for a request this screen started.
    final bool busy = ref.watch(privacyControllerProvider);
    return LandingPressable(
      onTap: busy ? null : onPressed,
      semanticLabel: 'Delete my account',
      builder: (BuildContext context, bool pressed) => ExcludeSemantics(
        child: Opacity(
          opacity: busy ? 0.5 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: pressed ? LandingColors.ghostHover : null,
              border: Border.all(color: _deleteLine),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Delete my account',
              style: LandingType.body(
                15,
                weight: FontWeight.w700,
                lineHeight: 20,
                color: _deleteInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Sign out?" — asked first. The shared sign-out path: server-side teardown
/// (time-boxed), then the local session clear, then the auth gate flips and
/// the router redirects. Never an imperative navigation from here.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final bool confirmed = await showLandingConfirm(
    context,
    title: 'Sign out?',
    description:
        'Your posts, schedules and connections stay exactly as they are. '
        'You will need to sign in again on this device.',
    confirmLabel: 'Sign out',
    cancelLabel: 'Cancel',
  );
  if (!confirmed) return;
  await ref.read(signOutControllerProvider.notifier).signOut();
}

/// DPDP s12 — erasure, behind a typed phrase and the account's password.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final PrivacyController privacy = ref.read(
    privacyControllerProvider.notifier,
  );
  // The server bcrypt-compares a password only when the row HAS one, and
  // refuses the whole call with PASSWORD_REQUIRED when it has one and none
  // arrives. A Google-only account has nothing to compare, and demanding a
  // password there would block exactly the people who cannot produce one
  // from exercising an s12 right. Null is "we don't know yet" — the status
  // read failed, and it answers null rather than throwing — so we ask
  // without insisting: a status endpoint being down must never be the thing
  // that stops an erasure. Read once here and used twice below, so the
  // sheet and the failure sentence cannot describe different accounts.
  final bool? hasPassword = await privacy.loadHasPassword();
  if (!context.mounted) return;

  final String? password = await LandingSheet.show<String>(
    context,
    builder: (BuildContext ctx) =>
        _DeleteAccountSheet(hasPassword: hasPassword),
  );
  // Null is "backed out". An EMPTY string is a deliberate confirmation from
  // an account that has no password — the repository drops the key for it,
  // which is what the server expects from a Google-only row.
  if (password == null || !context.mounted) return;

  // The sign-out that follows a successful erasure is the controller's, not
  // a line after this await: it must happen whether or not this screen is
  // still here to watch it.
  final ErasureOutcome outcome = await privacy.erase(password: password);
  if (!context.mounted) return;
  showSettingsMessage(context, switch (outcome) {
    ErasureSucceeded(:final List<String> retained) =>
      retained.isEmpty
          ? 'Your account and data have been deleted.'
          : 'Account deleted. Kept for legal reasons: ${retained.join(', ')}.',
    // This route's rejections are not translated into a typed result yet, so
    // a wrong password and an unreachable server land here identically. Name
    // both where a password was in play rather than sending the user off to
    // retype one that was never the problem.
    ErasureFailed() =>
      hasPassword == false
          ? "We couldn't delete your account. Nothing was changed."
          : "We couldn't delete your account — the password may be wrong, "
                "or we couldn't reach the server. Nothing was changed.",
  });
}

/// DPDP s11 — everything we hold, shown on a sheet to read and copy.
Future<void> exportMyData(BuildContext context, WidgetRef ref) async {
  final Map<String, dynamic>? data = await ref
      .read(privacyControllerProvider.notifier)
      .export();
  if (!context.mounted) return;
  if (data == null) {
    showSettingsMessage(context, "We couldn't build your export. Try again.");
    return;
  }
  // Shown, not downloaded: the app has no file-save path wired up, and a
  // body the user can read and copy beats a file they cannot open.
  await LandingSheet.show<void>(
    context,
    builder: (BuildContext ctx) => _ExportSheet(json: data),
  );
}

/// **Sign in with Google** — the escape hatch from the sign-in refusal.
///
/// Signing in with Google is refused for an account that has a password,
/// because both register routes mark an address verified without ever mailing
/// it: anyone can pre-register someone else's email, and auto-linking would
/// hand that person's Google sign-in into a row whose password the attacker
/// still knows. The refusal tells the user to "sign in with your password,
/// then link Google from Settings" — this row is the thing that sentence
/// promises, and without it that message points nowhere.
///
/// Linking is safe here in a way it is not at sign-in: the user has already
/// entered the password, which is the proof of ownership that was missing.
class _GoogleSignInRow extends ConsumerStatefulWidget {
  const _GoogleSignInRow();

  @override
  ConsumerState<_GoogleSignInRow> createState() => _GoogleSignInRowState();
}

class _GoogleSignInRowState extends ConsumerState<_GoogleSignInRow> {
  Future<void> _act(
    Future<GoogleLinkResult> Function() action,
    String succeeded,
  ) async {
    final GoogleLinkResult result = await action();
    if (!mounted) return;
    final String? note = switch (result) {
      GoogleLinkSucceeded(alreadyLinked: true) =>
        'That Google account was already linked.',
      GoogleLinkSucceeded() => succeeded,
      // Silent. The user closed the browser; they know they did.
      GoogleLinkCancelled() => null,
      // The server's own copy where it sent some — its refusals name the one
      // thing the user has to do next, which a generic message would lose.
      GoogleLinkFailed(:final String? message) =>
        message ?? "We couldn't change your Google sign-in.",
    };
    if (note != null) showSettingsMessage(context, note);
  }

  Future<void> _confirmUnlink() async {
    final bool confirmed = await showLandingConfirm(
      context,
      title: 'Unlink Google?',
      description:
          'You will sign in with your email and password from then on. '
          'Nothing else about your account changes.',
      confirmLabel: 'Unlink',
      cancelLabel: 'Cancel',
    );
    if (!confirmed) return;
    await _act(
      () => ref.read(settingsWriteControllerProvider.notifier).unlinkGoogle(),
      'Google unlinked.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GoogleLinkStatus?> status = ref.watch(
      googleLinkControllerProvider,
    );
    // The browser hand-off outlives this row — it leaves the app entirely —
    // so the flag that says it is open cannot live on the row.
    final bool busy = ref.watch(
      settingsWriteControllerProvider.select(
        (Set<String> open) => open.contains(SettingsWrite.googleLink),
      ),
    );

    return switch (status) {
      // A null value is "unknown", not "not linked" — see the controller.
      // Offering "Link Google" to someone who already linked it would send
      // them through the browser to a refusal.
      AsyncError<GoogleLinkStatus?>() ||
      AsyncData<GoogleLinkStatus?>(value: null) => SectionError(
        message: "We couldn't check your Google sign-in.",
        onRetry: () => ref.invalidate(googleLinkControllerProvider),
      ),
      AsyncData<GoogleLinkStatus?>(value: final GoogleLinkStatus value) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ConnectionRow(
              name: 'Google',
              status: value.linked
                  ? ConnectionStatus.live
                  : ConnectionStatus.absent,
              detail: value.linked
                  ? 'You can sign in with Google'
                  : 'Sign in with Google instead of your password',
              // The row IS Google. A generic person glyph here was the one
              // vendor row in Settings still wearing one of ours.
              icon: LandingIcons.google,
              trailing: value.linked
                  ? (value.canUnlink
                        ? SettingsPillButton(
                            label: 'Unlink',
                            semanticLabel: 'Unlink Google',
                            busy: busy,
                            onPressed: busy ? null : _confirmUnlink,
                          )
                        : null)
                  : SettingsPillButton(
                      label: 'Link',
                      semanticLabel: 'Link Google',
                      busy: busy,
                      onPressed: busy
                          ? null
                          : () => _act(
                              () => ref
                                  .read(
                                    settingsWriteControllerProvider.notifier,
                                  )
                                  .linkGoogle(),
                              'Google linked.',
                            ),
                    ),
            ),
            // Unlinking the only sign-in method would strand the account for
            // good — there is no password-reset path onto a row that never had
            // a password. The server refuses it; saying so here is better than
            // offering a button that always fails.
            if (value.linked && !value.canUnlink) ...<Widget>[
              const SizedBox(height: 8),
              const UnavailableNote(
                message:
                    'Google is the only way into this account, so it cannot '
                    'be unlinked. Set a password in the web app first.',
              ),
            ],
          ],
        ),
      _ => const SectionSkeleton(lines: 1),
    };
  }
}

/// **Notifications** — the App board's "On this phone": this phone's push
/// switch (the web's `PushRow`) and Vibration.
class NotificationsSection extends StatelessWidget {
  const NotificationsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const SettingsSection(
      title: 'On this phone',
      lead: 'These are kept on this phone. Your other devices have their own.',
      boxed: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[PushSettingRow(), VibrationSettingRow()],
      ),
    );
  }
}

/// **Your data & consent** — the DPDP rights surface, as the web's
/// `PrivacyDataPanel` draws it: five sections in its order — Your data &
/// consent, Download your data, Nominate someone (India, or one on file),
/// Raise a concern (with "Your concerns"), Delete your account.
///
/// [anchors] carry the web's `#consent`, `#export` and `#delete-account`, so
/// the Settings home's "Download my data" and "Delete my account" land on
/// their part, as the web's links do.
class DataPrivacySection extends ConsumerStatefulWidget {
  const DataPrivacySection({this.anchors, super.key});

  /// `consent`, `export`, `delete-account` → the key on that section.
  final Map<String, GlobalKey>? anchors;

  /// The parts a link can name (the web's ids).
  static const Set<String> sections = <String>{
    'consent',
    'export',
    'delete-account',
  };

  @override
  ConsumerState<DataPrivacySection> createState() => _DataPrivacySectionState();
}

/// The web's SHARED_WITH_LINE (lib/privacy-region.ts), by privacy region.
String sharedWithLine(String privacyRegion) => privacyRegion == 'INTL'
    ? 'Everything we hold about you, what we do with it, and every company '
          'we share it with — including our AI providers.'
    : 'Everything we hold about you, what we do with it, and every company '
          'we share it with — including the AI providers outside India.';

/// Stateful only for `mounted`: every one of these flows crosses a dialog the
/// user can sit in indefinitely, and the request state they used to carry now
/// lives on [PrivacyController] with the use cases themselves.
class _DataPrivacySectionState extends ConsumerState<DataPrivacySection> {
  void _say(String message) {
    if (!mounted) return;
    showSettingsMessage(context, message);
  }

  /// DPDP s14 — who may act for the user if they cannot act for themselves.
  /// [existing] pre-fills the sheet (the web's "Change").
  Future<void> _nominate(Nominee? existing) async {
    final PrivacyController privacy = ref.read(
      privacyControllerProvider.notifier,
    );
    final Nominee? next = await LandingSheet.show<Nominee>(
      context,
      builder: (BuildContext ctx) => _NominationSheet(existing: existing),
    );
    if (next == null || !mounted) return;

    final String? failure = await privacy.saveNomination(next);
    if (failure == null) ref.invalidate(nomineeOnFileProvider);
    _say(failure ?? 'Nomination saved.');
  }

  Future<void> _removeNominee() async {
    final String? failure = await ref
        .read(privacyControllerProvider.notifier)
        .clearNomination();
    if (failure == null) ref.invalidate(nomineeOnFileProvider);
    _say(failure ?? 'Nomination removed.');
  }

  /// DPDP s13 — raise a concern, and report the deadline it carries.
  Future<void> _raiseGrievance() async {
    final ({String category, String message})? entry =
        await LandingSheet.show<({String category, String message})>(
          context,
          builder: (BuildContext ctx) => const _GrievanceSheet(),
        );
    if (entry == null || !mounted) return;

    final int? days = await ref
        .read(privacyControllerProvider.notifier)
        .raiseGrievance(category: entry.category, message: entry.message);
    if (days != null) ref.invalidate(pastConcernsProvider);
    _say(
      days == null
          ? "We couldn't submit that. Try again."
          : 'Sent. We will come back to you.',
    );
  }

  Widget _anchored(String id, Widget child) {
    final GlobalKey? key = widget.anchors?[id];
    return key == null ? child : KeyedSubtree(key: key, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ConsentLedger> consents = ref.watch(
      consentControllerProvider,
    );
    final ConsentLedger? ledger = consents.value;
    final Nominee? nominee = ref.watch(nomineeOnFileProvider).value;
    // The web: offered in India; outside it, only while one is on file.
    final bool showNominee =
        ledger == null || ledger.offersNominee || nominee != null;
    // Watched, not read: this is the export's and the erasure's in-flight
    // state, and watching it is also what holds the autoDispose controller
    // open for the length of a request this screen started.
    final bool busy = ref.watch(privacyControllerProvider);
    // Whether Billing has the consistency reward's switch to send them to.
    final bool rewardOffered =
        ref.watch(autopayStatusProvider).value?.consistencyReward?.live == true;
    final ConcernsRead? concerns = ref.watch(pastConcernsProvider).value;
    final int responseDays = concerns?.responseDays ?? 30;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── Consent ──────────────────────────────────────────────────────
        _anchored(
          'consent',
          SettingsSection(
            title: 'Your data & consent',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SettingsPara(
                  'What you have allowed us to do. Change any of it whenever '
                  'you like — turning something off stops that processing.',
                ),
                if (ledger != null &&
                    ledger.noticeVersion.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  SettingsNote(
                    'Privacy notice version ${ledger.noticeVersion}',
                  ),
                ],
                const SizedBox(height: 8),
                switch (consents) {
                  AsyncError<ConsentLedger>() => SectionError(
                    boxed: false,
                    message: "We couldn't load your consent settings.",
                    onRetry: () => ref.invalidate(consentControllerProvider),
                  ),
                  AsyncData<ConsentLedger>(:final ConsentLedger value) =>
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (
                          int i = 0;
                          i < value.purposes.length;
                          i++
                        ) ...<Widget>[
                          if (i > 0) const SettingsDivider(),
                          _ConsentRow(
                            purpose: value.purposes[i],
                            rewardOffered: rewardOffered,
                            onWithdraw: _staleInContextGrant(value.purposes[i])
                                ? () async {
                                    final String? failure = await ref
                                        .read(
                                          consentControllerProvider.notifier,
                                        )
                                        .set(value.purposes[i].purpose, false);
                                    if (failure != null) _say(failure);
                                  }
                                : null,
                            // The shoutout, the public profile and the
                            // reward are switched ON only on their own cards
                            // (the server refuses a grant from here). OFF
                            // works here like any other.
                            onChanged:
                                value.purposes[i].required_ ||
                                    _onlyOnItsCard(value.purposes[i])
                                ? null
                                : (bool next) async {
                                    final String? failure = await ref
                                        .read(
                                          consentControllerProvider.notifier,
                                        )
                                        .set(value.purposes[i].purpose, next);
                                    _say(
                                      failure ??
                                          (next
                                              ? 'Turned on.'
                                              : 'Turned off. We have stopped '
                                                    'that processing.'),
                                    );
                                  },
                          ),
                        ],
                      ],
                    ),
                  _ => const SectionSkeleton(lines: 3, boxed: false),
                },
              ],
            ),
          ),
        ),
        SizedBox(height: SettingsSection.gap),
        // ── Access (s11) ────────────────────────────────────────────────
        _anchored(
          'export',
          SettingsSection(
            title: 'Download your data',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SettingsPara(sharedWithLine(ledger?.privacyRegion ?? 'IN')),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Download my data',
                  busy: busy,
                  onPressed: busy ? null : () => exportMyData(context, ref),
                ),
              ],
            ),
          ),
        ),
        // ── Nomination (s14) ────────────────────────────────────────────
        if (showNominee) ...<Widget>[
          SizedBox(height: SettingsSection.gap),
          SettingsSection(
            title: 'Nominate someone',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SettingsPara(
                  'You can name someone to act on your behalf — to access or '
                  'delete your data — if you die or become unable to do it '
                  'yourself.',
                ),
                const SizedBox(height: 14),
                if (nominee != null)
                  _NomineeOnFile(
                    nominee: nominee,
                    onChange: () => _nominate(nominee),
                    onRemove: _removeNominee,
                  )
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PrimaryButton(
                      label: 'Name someone',
                      onPressed: () => _nominate(null),
                    ),
                  ),
              ],
            ),
          ),
        ],
        SizedBox(height: SettingsSection.gap),
        // ── Grievance (s13) ─────────────────────────────────────────────
        SettingsSection(
          title: 'Raise a concern',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SettingsPara(
                'Something wrong with how we handle your data? Tell us here. '
                'We respond within $responseDays days.',
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: PrimaryButton(
                  label: 'Raise a concern',
                  onPressed: _raiseGrievance,
                ),
              ),
              _PastConcerns(concerns: concerns?.concerns),
            ],
          ),
        ),
        SizedBox(height: SettingsSection.gap),
        // ── Erasure (s12) ───────────────────────────────────────────────
        _anchored(
          'delete-account',
          SettingsSection(
            title: 'Delete your account',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SettingsPara(
                  'This erases your posts, drafts, writing samples, images and '
                  'connections, and disconnects LinkedIn. It cannot be undone.',
                ),
                const SizedBox(height: 8),
                const SettingsNote(
                  'We keep billing records — Indian tax law requires it — '
                  'with your name and email removed. Posts you already '
                  'published stay on LinkedIn; we cannot remove those for '
                  'you.',
                ),
                const SizedBox(height: 14),
                DeleteAccountButton(
                  onPressed: () => confirmDeleteAccount(context, ref),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The nominee on file, with Change and Remove (the web's card).
class _NomineeOnFile extends StatelessWidget {
  const _NomineeOnFile({
    required this.nominee,
    required this.onChange,
    required this.onRemove,
  });

  final Nominee nominee;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final String? relationship = nominee.relationship?.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  nominee.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(15, lineHeight: 20),
                ),
                Text(
                  relationship == null || relationship.isEmpty
                      ? nominee.email
                      : '${nominee.email} · $relationship',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LandingType.body(
                    13,
                    lineHeight: 18,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SettingsPillButton(label: 'Change', onPressed: onChange),
          const SizedBox(width: 8),
          SettingsPillButton(label: 'Remove', onPressed: onRemove),
        ],
      ),
    );
  }
}

/// The web's "Your concerns", inside Raise a concern: each concern raised,
/// its kind, whether it is open, and our reply once there is one. Nothing
/// while none, loading, or unreadable — the button above still works.
class _PastConcerns extends StatelessWidget {
  const _PastConcerns({required this.concerns});

  final List<PastConcern>? concerns;

  @override
  Widget build(BuildContext context) {
    final List<PastConcern> list = concerns ?? const <PastConcern>[];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SettingsDivider(),
          const SizedBox(height: 16),
          Text(
            'Your concerns',
            style: LandingType.mono(12, color: LandingColors.ink55),
          ),
          const SizedBox(height: 10),
          for (final PastConcern c in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ConcernCard(concern: c),
            ),
        ],
      ),
    );
  }
}

class _ConcernCard extends StatelessWidget {
  const _ConcernCard({required this.concern});

  final PastConcern concern;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        border: Border.all(color: LandingColors.glassLine),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                concern.categoryLabel,
                style: LandingType.body(13, color: LandingColors.ink62),
              ),
              LandingChip(
                label: concern.statusLabel,
                dot: concern.isOpen ? LandingColors.xp : LandingColors.live,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            concern.message,
            style: LandingType.body(
              15,
              height: 1.55,
              color: LandingColors.ink88,
            ),
          ),
          if (concern.response != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: LandingColors.ghostLine, width: 2),
                ),
              ),
              child: Text(
                concern.response!,
                style: LandingType.body(15, height: 1.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A purpose that is off and can only be switched ON on its own card: the
/// shoutout (on the levels page, with its link and the 18+ tick) and the
/// public profile (in Settings → Public profile, with its handle). The
/// consent routes refuse a grant of either. OFF works here like any other.
bool _onlyOnItsCard(ConsentPurposeState p) =>
    _grantedInContext(p.purpose) && !p.granted;

/// The purposes the server grants only on their own card (409 from the
/// consent routes): the shoutout, the public profile and the consistency
/// reward (`consistency_pricing`, granted beside the reward in Billing).
bool _grantedInContext(String purpose) =>
    purpose == kShoutoutPurpose ||
    purpose == kPublicProfilePurpose ||
    purpose == kConsistencyPricingPurpose;

/// An earlier yes to an in-context purpose under words since changed: its
/// switch cannot grant here, but what was given for the old yes is held
/// until it is withdrawn — so withdrawing it is offered, as easily as it was
/// given (DPDP s6(4)). The web's `isStaleInContextGrant`.
bool _staleInContextGrant(ConsentPurposeState p) =>
    _grantedInContext(p.purpose) && p.stale && !p.granted;

/// Where an [_onlyOnItsCard] purpose is switched on, in a sentence.
/// [rewardOffered]: the consistency reward applies to this account now, so
/// Billing has the switch to send them to.
String _whereToGrant(ConsentPurposeState p, {required bool rewardOffered}) =>
    switch (p.purpose) {
      kPublicProfilePurpose => kPublicProfileGrantInContextLine,
      kConsistencyPricingPurpose =>
        rewardOffered ? kRewardGrantInContextLine : kRewardNotOfferedLine,
      _ => kShoutoutGrantOnContestLine,
    };

/// The web's `STALE_WITHDRAW_LABEL`.
const String _staleWithdrawLabel = 'Withdraw my earlier yes';

/// One purpose and its switch.
///
/// A REQUIRED purpose renders disabled with the reason, rather than being
/// hidden: the user is entitled to see everything being done with their data,
/// including the part they cannot switch off.
///
/// `stale` means a decision exists but predates the current notice, so it is
/// not a current yes — the row says so rather than showing it as granted.
class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.purpose,
    required this.onChanged,
    this.rewardOffered = false,
    this.onWithdraw,
  });

  final ConsentPurposeState purpose;
  final ValueChanged<bool>? onChanged;
  final bool rewardOffered;

  /// Withdraws a stale in-context yes; null when there is none.
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final String? subtitle = purpose.required_
        ? 'Required to run your account. To stop everything, delete your '
              'account below.'
        : _onlyOnItsCard(purpose)
        ? _whereToGrant(purpose, rewardOffered: rewardOffered)
        : null;
    // The web shows the stale line on any row decided under an older
    // notice, and under an in-context purpose the way to withdraw it.
    final List<Widget> below = <Widget>[
      if (purpose.stale)
        const SettingsNote(
          'Our privacy notice changed since you decided this — please choose '
          'again.',
          color: LandingColors.xp,
        ),
      if (_onlyOnItsCard(purpose) && onWithdraw != null)
        Align(
          alignment: Alignment.centerLeft,
          child: SettingsPillButton(
            label: _staleWithdrawLabel,
            onPressed: onWithdraw,
          ),
        ),
    ];
    return SettingsSwitchRow(
      title: purpose.label,
      subtitle: subtitle,
      value: purpose.granted,
      onChanged: onChanged,
      below: below.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < below.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: 6),
                  below[i],
                ],
              ],
            ),
    );
  }
}

/// The typed confirmation, plus the password when the account signs in with
/// one. Pops the password on confirm (`''` when there is none) and null when
/// the user backs out.
///
/// Erasure is irreversible and a phone is easy to mis-tap, so the first gate is
/// a phrase the user has to mean. The password is the SERVER's gate, not
/// decoration: `DELETE /user/account` bcrypt-compares it whenever the row has
/// one and rejects the call outright when it does not arrive.
class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet({required this.hasPassword});

  /// Whether this account has a password. **Null is unknown**, not false — the
  /// status read answers null on any failure, and treating that as "no
  /// password" would quietly restore the bug this field exists to fix.
  final bool? hasPassword;

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  static const String _phrase = 'DELETE MY ACCOUNT';
  final TextEditingController _typed = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Offered whenever a password might exist; demanded only when we KNOW one
    // does. Demanding it on an unknown would strand a Google-only user behind
    // a field they can never fill.
    final bool offerPassword = widget.hasPassword != false;
    // Mirrors the server's own rule so a password account is told while typing
    // rather than after a round trip that erased nothing. Not trimmed: a space
    // can be part of a password.
    final bool ready =
        _typed.text.trim() == _phrase &&
        (widget.hasPassword != true || _password.text.isNotEmpty);
    return LandingSheet(
      title: 'Delete your account?',
      description:
          'This erases your posts, schedules, connections and plans. It '
          'cannot be undone. Some records are kept where the law requires '
          'it, and we will tell you which.',
      closeLabel: 'Keep my account',
      footer: <Widget>[
        // No value: null is how the caller tells backing out apart from a
        // confirmed deletion that carries an empty password.
        GhostButton(
          label: 'Keep my account',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Delete',
          onPressed: ready
              ? () => Navigator.of(context).pop(_password.text)
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'Type $_phrase to confirm',
            controller: _typed,
            placeholder: _phrase,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
          if (offerPassword) ...<Widget>[
            const SizedBox(height: 16),
            LandingField(
              label: widget.hasPassword == true
                  ? 'Enter your password'
                  : 'Enter your password, if you sign in with one',
              controller: _password,
              obscure: true,
              // A password the user may never have typed on this device — let
              // the password manager offer it rather than making a forgotten
              // one the reason an erasure cannot proceed.
              autofillHints: const <String>[AutofillHints.password],
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
      ),
    );
  }
}

/// The s11 export, rendered rather than downloaded.
class _ExportSheet extends StatelessWidget {
  const _ExportSheet({required this.json});

  final Map<String, dynamic> json;

  @override
  Widget build(BuildContext context) {
    final String pretty = const JsonEncoder.withIndent('  ').convert(json);
    return LandingSheet(
      title: 'Your data',
      footer: <Widget>[
        PrimaryButton(
          label: 'Copy',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: pretty));
            showLandingToast(context, 'Copied.');
          },
        ),
      ],
      child: SelectableText(
        pretty,
        style: LandingType.mono(12, lineHeight: 18, color: LandingColors.ink88),
      ),
    );
  }
}

/// Naming a nominee. Email is validated server-side too; the check here is
/// so the user is told before a round trip, not instead of one.
class _NominationSheet extends StatefulWidget {
  const _NominationSheet({required this.existing});

  final Nominee? existing;

  @override
  State<_NominationSheet> createState() => _NominationSheetState();
}

class _NominationSheetState extends State<_NominationSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.existing?.email ?? '',
  );
  late final TextEditingController _relationship = TextEditingController(
    text: widget.existing?.relationship ?? '',
  );

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _relationship.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool ready =
        _name.text.trim().isNotEmpty &&
        _emailPattern.hasMatch(_email.text.trim());

    return LandingSheet(
      title: 'Name someone to act for you',
      description:
          'If you die or cannot act for yourself, this person may exercise '
          'your rights over your data on your behalf.',
      closeLabel: 'Cancel',
      footer: <Widget>[
        GhostButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Save',
          onPressed: ready
              ? () => Navigator.of(context).pop(
                  Nominee(
                    name: _name.text.trim(),
                    email: _email.text.trim(),
                    relationship: _relationship.text.trim().isEmpty
                        ? null
                        : _relationship.text.trim(),
                  ),
                )
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LandingField(
            label: 'Their name',
            controller: _name,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          LandingField(
            label: 'Their email',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          LandingField(
            label: 'Relationship',
            tag: LandingFieldTag.optional,
            controller: _relationship,
          ),
        ],
      ),
    );
  }
}

/// Raising a concern. The 10-character floor mirrors the server's, so the
/// user is told while typing rather than after submitting.
class _GrievanceSheet extends StatefulWidget {
  const _GrievanceSheet();

  @override
  State<_GrievanceSheet> createState() => _GrievanceSheetState();
}

class _GrievanceSheetState extends State<_GrievanceSheet> {
  /// Mirrors the server's list. An unrecognised value becomes `other` there
  /// rather than being refused, so this list going stale degrades gently.
  static const Map<String, String> _categories = <String, String>{
    'data_access': 'Getting my data',
    'data_correction': 'Correcting my data',
    'data_erasure': 'Deleting my data',
    'consent': 'Consent',
    'other': 'Something else',
  };

  String _category = 'other';
  final TextEditingController _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool ready = _message.text.trim().length >= 10;

    return LandingSheet(
      title: 'Raise a concern',
      closeLabel: 'Cancel',
      footer: <Widget>[
        GhostButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Send',
          onPressed: ready
              ? () => Navigator.of(
                  context,
                ).pop((category: _category, message: _message.text.trim()))
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final MapEntry<String, String> e in _categories.entries)
                ChipToggle(
                  label: e.value,
                  pressed: _category == e.key,
                  onPressed: () => setState(() => _category = e.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LandingField(
            label: 'What happened?',
            controller: _message,
            multiline: true,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}
