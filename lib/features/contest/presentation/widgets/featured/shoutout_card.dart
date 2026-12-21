import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../../../core/links/plexaverse.dart';
import '../../../../../core/router/zave_routes.dart';
import '../../../../../core/ui/app_icons.dart';
import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../application/contest_controllers.dart';
import '../../../application/shoutout_controllers.dart';
import '../../../domain/contest_repository.dart';
import '../../../domain/linkedin_profile_url.dart';
import '../../../domain/shoutout_words.dart';
import '../../../../profile/application/profile_controllers.dart';
import '../../../../profile/domain/profile_handle.dart';
import '../../../../profile/domain/public_profile_words.dart';
import '../contest_kit.dart';
import '../web_link.dart';

/// "Feature me if I make it" — the `contest_shoutout` consent, asked in
/// context on the levels page. The web's `ShoutoutCard`.
///
/// ## The box starts empty, and ticking it is not yet a yes
///
/// It is drawn from the server's record, so for anyone who has not agreed it
/// is un-ticked (DPDP s6: a pre-ticked box is not an affirmative act).
/// Ticking it opens the one thing the yes needs — the public LinkedIn
/// profile link, pre-filled with the one on record to confirm — and the yes
/// is the "Feature me" press that sends it. The words agreed to are the
/// web's, verbatim ([kShoutoutConsentText]), the same ones Settings lists.
///
/// ## Un-ticking is the whole withdrawal
///
/// One tap, no form, no confirmation: withdrawing has to be as easy as
/// agreeing. The server hides the learner on its next read and erases the
/// link.
///
/// The link is checked here with the server's own rule
/// ([isLinkedInProfileUrl]), so a wrong paste is flagged in its field before
/// anything is sent.
///
/// ## 18 or older
///
/// Being featured shows a person to every learner, and the app's own sign-up
/// and join never ask for the 18+ declaration — so this card does: with no
/// declaration on record (`adultDeclared` false, or an ADULT_REQUIRED
/// refusal) it shows an un-ticked "I am 18 or older" box beside the link, and
/// sends it with the yes. Nothing is sent until it is ticked.
///
/// ## Featured with no link
///
/// A consent can be on with no link on record (an older path granted it
/// without one). The card then asks for the link straight away instead of
/// saying "You're in" over a "View on LinkedIn" that will never show.
///
/// ## A public profile, offered — never required (owner, 24 Nov 2026; review)
///
/// A winner who agreed becomes the level "Follow last round's top
/// learners", where learners follow them on Plexaverse — and that level needs
/// a published Plexaverse profile. That is its OWN consent (`public_profile`),
/// with a far wider audience (anyone on the internet), so being featured
/// never depends on it (DPDP s6(1): a consent unconditional and limited to
/// what its purpose needs). A learner without one is OFFERED a handle field
/// (their suggestion pre-filled) and the public profile's own un-ticked box
/// in its own words, in the same step, or can set it up in Settings → Public
/// profile. Ticked, "Feature me" publishes the profile first and then records
/// this consent; unticked, it records this consent alone
/// ([kShoutoutProfileOptionalLine] says what they are not in). The web's card
/// does the same.
///
/// ## Words that changed
///
/// A yes given under earlier words no longer counts. The server says so
/// (`stale`), and the card says why the box is empty ([kShoutoutStaleLine]).
/// Every yes carries the notice date of the words shown
/// ([kShoutoutWordsVersion]; the repository sends it).
class ShoutoutCard extends ConsumerStatefulWidget {
  const ShoutoutCard({this.padding = EdgeInsets.zero, super.key});

  /// Around the card when it draws — nothing while the choice is loading or
  /// could not be read, as on the web.
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<ShoutoutCard> createState() => _ShoutoutCardState();
}

class _ShoutoutCardState extends ConsumerState<ShoutoutCard> {
  final TextEditingController _link = TextEditingController();

  /// The public profile's handle, asked in the same step when there is none.
  final TextEditingController _handle = TextEditingController();

  /// "Publish my profile" — its own box, un-ticked until the learner ticks it.
  bool _publishTick = false;

  /// The box was ticked and the link field is open — not yet a yes.
  bool _open = false;

  /// "Feature me" was pressed: the field is judged only from then on.
  bool _tried = false;

  /// "I am 18 or older" — un-ticked until the learner ticks it.
  bool _adultTick = false;

  @override
  void dispose() {
    _link.dispose();
    _handle.dispose();
    super.dispose();
  }

  void _toggle(bool next, ShoutoutSettings settings) {
    final ContestShoutoutActions actions = ref.read(
      contestShoutoutActionsProvider.notifier,
    );
    actions.reset();
    ref.read(publicProfileActionsProvider.notifier).reset();
    if (next) {
      final PublicProfileSettings? profile = ref
          .read(publicProfileSettingsControllerProvider)
          .value;
      setState(() {
        _open = true;
        _tried = false;
        _link.text = settings.linkedinUrl ?? '';
        _handle.text = profile?.handle ?? profile?.suggestedHandle ?? '';
        _publishTick = false;
      });
      return;
    }
    setState(() {
      _open = false;
      _tried = false;
      _adultTick = false;
      _publishTick = false;
      _link.clear();
      _handle.clear();
    });
    // A stale yes is off but still holds the link: declining again withdraws
    // it, which erases the link (as the web's card does).
    if (settings.featured || settings.stale) {
      unawaited(actions.save(featured: false));
    }
  }

  Future<void> _submit({
    required bool needAdult,
    required bool needProfile,
  }) async {
    setState(() => _tried = true);
    if (!isLinkedInProfileUrl(_link.text)) return;
    if (needAdult && !_adultTick) return;
    // The Plexaverse profile the follow level needs — offered only for a new
    // yes (a featured learner adding a missing link is not asked again here),
    // and published only if they ticked it: being featured never depends on it.
    if (needProfile && _publishTick) {
      final HandleCheck handle = checkHandle(_handle.text);
      if (handle is! HandleOk) return;
      final bool published = await ref
          .read(publicProfileActionsProvider.notifier)
          .publish(handle: handle.handle, adult: needAdult);
      if (!published || !mounted) return;
    }
    final bool saved = await ref
        .read(contestShoutoutActionsProvider.notifier)
        .save(featured: true, linkedinUrl: _link.text.trim(), adult: needAdult);
    if (!saved || !mounted) return;
    setState(() {
      _open = false;
      _tried = false;
      _adultTick = false;
      _publishTick = false;
      _link.clear();
      _handle.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ShoutoutSettings? settings = ref.watch(contestShoutoutProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final ShoutoutSave save = ref.watch(contestShoutoutActionsProvider);
    final AsyncValue<PublicProfileSettings> profile = ref.watch(
      publicProfileSettingsControllerProvider,
    );
    final PublicProfileSave publish = ref.watch(publicProfileActionsProvider);
    final bool busy = save.saving || publish.saving;
    final bool featured = settings.featured;
    final String? onRecord = profileHref(settings.linkedinUrl);
    // On, but with no link to show: ask for it now.
    final bool missingLink = featured && onRecord == null;
    final bool asking = (_open && !featured) || missingLink;
    final bool needAdult =
        !settings.adultDeclared || save.adultRequired || publish.adultRequired;
    // The public profile: known once read (or the read failed — then it is
    // asked for). Only a new yes asks for it.
    final bool profileKnown = profile.hasValue || profile.hasError;
    final bool hasProfile = profile.value?.published ?? false;
    final bool needProfile = !missingLink && profileKnown && !hasProfile;
    final HandleCheck handleCheck = checkHandle(_handle.text);
    // The handle is judged only when the learner chose to publish a profile.
    final String? profileProblem = !_tried || !needProfile || !_publishTick
        ? null
        : handleCheck is HandleProblem
        ? handleCheck.message
        : (publish.adultRequired ? null : publish.error);
    final String? fieldProblem = _tried && !isLinkedInProfileUrl(_link.text)
        ? kShoutoutBadLink
        : (asking && save.badLink ? save.error : null);
    final String? adultProblem = _tried && needAdult && !_adultTick
        ? kShoutoutNeedsAdult
        : (asking && save.adultRequired ? save.error : null);
    final String? serverProblem = (save.badLink || save.adultRequired) && asking
        ? null
        : save.error;

    return Padding(
      padding: widget.padding,
      child: ContestPanel(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'The prize is a shoutout',
                style: ContestType.cardTitle,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'The top learners when the levels reset, and each week’s top '
              'learners, can be featured to every Plexaverse learner — only '
              'if they agree. The top learners also become a level of the '
              'next round, where learners follow them on LinkedIn and on '
              'Plexaverse.',
              style: ContestType.meta.copyWith(height: 1.6),
            ),
            const SizedBox(height: 16),
            if (settings.stale && !featured && !_open) ...<Widget>[
              Text(
                kShoutoutStaleLine,
                style: ContestType.meta.copyWith(height: 1.6),
              ),
              const SizedBox(height: 8),
              ContestTextLink(
                key: const ValueKey<String>('shoutout-stale-remove'),
                label: kShoutoutStaleRemoveLabel,
                fontSize: 15,
                onTap: busy ? null : () => _toggle(false, settings),
              ),
              const SizedBox(height: 12),
            ],
            _ConsentBox(
              checked: featured || _open,
              onChanged: busy ? null : (bool next) => _toggle(next, settings),
            ),
            if (asking) ...<Widget>[
              if (missingLink) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  'You agreed to be featured, but we have no profile link for '
                  'you yet. Add it so others can find you.',
                  style: ContestType.meta.copyWith(height: 1.6),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Your public LinkedIn profile link',
                style: ContestType.body.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: LandingColors.ink88,
                ),
              ),
              const SizedBox(height: 8),
              _ProfileField(
                controller: _link,
                problem: fieldProblem,
                enabled: !busy,
                onChanged: (_) {
                  ref.read(contestShoutoutActionsProvider.notifier).reset();
                  // Re-judged as it changes once "Feature me" was pressed:
                  // the line must not keep naming a problem just fixed.
                  if (_tried) setState(() {});
                },
                onSubmitted: (_) =>
                    _submit(needAdult: needAdult, needProfile: needProfile),
              ),
              if (needAdult) ...<Widget>[
                const SizedBox(height: 12),
                _ConsentBox(
                  checked: _adultTick,
                  title: kAdultDeclarationLabel,
                  body: kAdultDeclarationReason,
                  label: '$kAdultDeclarationLabel $kAdultDeclarationReason',
                  onChanged: busy
                      ? null
                      : (bool next) => setState(() => _adultTick = next),
                ),
                if (adultProblem != null) ...<Widget>[
                  SizedBox(height: 6),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      adultProblem,
                      style: ContestType.meta.copyWith(
                        fontSize: 13,
                        color: ContestColors.wrongText,
                      ),
                    ),
                  ),
                ],
              ],
              if (needProfile) ...<Widget>[
                const SizedBox(height: 16),
                _PublicProfileAsk(
                  handle: _handle,
                  ticked: _publishTick,
                  enabled: !busy,
                  problem: profileProblem,
                  onTick: (bool next) => setState(() => _publishTick = next),
                  onHandleChanged: (_) {
                    ref.read(publicProfileActionsProvider.notifier).reset();
                    if (_tried) setState(() {});
                  },
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 12.0,
                runSpacing: 8.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  ContestGhostPill(
                    label: busy
                        ? 'Saving…'
                        : (missingLink ? 'Add my link' : 'Feature me'),
                    // Waits for the profile to be known: whether to ask for
                    // it is decided on it.
                    onPressed: busy || (!missingLink && !profileKnown)
                        ? null
                        : () => _submit(
                            needAdult: needAdult,
                            needProfile: needProfile,
                          ),
                  ),
                  if (!missingLink)
                    ContestTextLink(
                      label: 'Not now',
                      fontSize: 15,
                      onTap: busy ? null : () => _toggle(false, settings),
                    ),
                ],
              ),
            ],
            if (featured && !missingLink) ...<Widget>[
              const SizedBox(height: 16),
              const ContestDot(
                tone: ContestTone.live,
                label: 'You’re in if you make it',
              ),
              if (profile.hasValue && !hasProfile) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Without a public Plexaverse profile you are not in the '
                  'level where learners follow last round’s top learners.',
                  style: ContestType.meta.copyWith(height: 1.6),
                ),
                ContestTextLink(
                  label: 'Publish one in Settings → Public profile',
                  fontSize: 15,
                  onTap: () => context.push(ZaveRoutes.settings),
                ),
              ],
              if (onRecord != null)
                ContestWebLink(
                  before: 'Your link: ',
                  label: onRecord.replaceFirst('https://', ''),
                  url: onRecord,
                ),
            ],
            if (serverProblem != null) ...<Widget>[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  serverProblem,
                  style: ContestType.meta.copyWith(
                    color: ContestColors.wrongText,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              kShoutoutWithdrawLine,
              style: ContestType.meta.copyWith(height: 1.6),
            ),
            const ContestWebLink(
              label: 'How featuring works',
              url: '$plexaverseLevelsRulesUrl#featured',
            ),
          ],
        ),
      ),
    );
  }
}

/// "Feature me if I make it" — a checkbox in its tile, the whole tile its
/// tap target, drawn as the join card's leaderboard box is: Zave has a switch
/// but no checkbox, and the web's control is a box that is ticked, not a
/// setting that is on.
class _ConsentBox extends StatelessWidget {
  const _ConsentBox({
    required this.checked,
    required this.onChanged,
    this.title = kShoutoutToggleLabel,
    this.body = '$kShoutoutConsentText.',
    this.label = '$kShoutoutToggleLabel. $kShoutoutConsentText.',
  });

  final bool checked;

  /// Null while a save is in flight: the consent sent is the one shown.
  final ValueChanged<bool>? onChanged;

  /// The box's own name and the words under it — the consent's by default;
  /// the 18+ declaration's for that box.
  final String title;
  final String body;

  /// What a screen reader reads for the whole tile.
  final String label;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? change = onChanged;
    final BorderRadius radius = const BorderRadius.all(Radius.circular(20));
    return Semantics(
      checked: checked,
      enabled: change != null,
      label: label,
      excludeSemantics: true,
      onTap: change == null ? null : () => change(!checked),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: change == null ? null : () => change(!checked),
          borderRadius: radius,
          child: Ink(
            padding: EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: LandingColors.glass,
              border: Border.all(color: LandingColors.glassLine),
              borderRadius: radius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: checked ? LandingColors.white : Colors.transparent,
                    border: Border.all(
                      color: checked
                          ? LandingColors.white
                          : LandingColors.ink50,
                      width: 1.5,
                    ),
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  child: checked
                      ? const Icon(
                          AppIcons.check,
                          size: 13,
                          color: ContestColors.ink,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: ContestType.body.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: ContestType.body.copyWith(
                          fontSize: 14,
                          height: 1.6,
                          color: LandingColors.ink50,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The profile link field, drawn the contest's way: a wrong link turns its
/// border red and says why underneath, in red.
class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.problem,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String? problem;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final String? said = problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: LandingColors.glass,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: said != null
                  ? ContestColors.wrongDot
                  : LandingColors.glassLine,
            ),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            cursorColor: LandingColors.white,
            style: ContestType.body.copyWith(
              fontSize: 15,
              color: LandingColors.white,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              semanticCounterText: '',
              hintText: 'https://www.linkedin.com/in/your-name',
              hintStyle: ContestType.body.copyWith(
                fontSize: 15,
                color: LandingColors.ink50,
              ),
              hintMaxLines: 1,
            ),
          ),
        ),
        if (said != null) ...<Widget>[
          SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              said,
              style: ContestType.meta.copyWith(
                fontSize: 13,
                color: ContestColors.wrongText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The public profile, asked in the same step as the shoutout when the
/// learner has none: why, the handle (their suggestion pre-filled), and the
/// profile's OWN un-ticked box in its own words. Or Settings → Public
/// profile. The web's `shoutout-public-profile` block.
class _PublicProfileAsk extends StatelessWidget {
  const _PublicProfileAsk({
    required this.handle,
    required this.ticked,
    required this.enabled,
    required this.problem,
    required this.onTick,
    required this.onHandleChanged,
  });

  final TextEditingController handle;
  final bool ticked;
  final bool enabled;
  final String? problem;
  final ValueChanged<bool> onTick;
  final ValueChanged<String> onHandleChanged;

  @override
  Widget build(BuildContext context) {
    final String? said = problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Last round’s top learners become a level where learners follow '
          'them on LinkedIn and on Plexaverse, which needs a public '
          'Plexaverse profile. $kShoutoutProfileOptionalLine To publish one, '
          'choose its handle and tick the box here, or set it up in Settings '
          '→ Public profile.',
          style: ContestType.meta.copyWith(height: 1.6),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: ContestTextLink(
            label: 'Set it up in Settings → Public profile',
            fontSize: 15,
            onTap: () => context.push(ZaveRoutes.settings),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your Plexaverse handle',
          style: ContestType.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: LandingColors.ink88,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Text(kPublicProfileHost, style: ContestType.meta),
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: LandingColors.glass,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LandingColors.glassLine),
                ),
                child: TextField(
                  controller: handle,
                  enabled: enabled,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onChanged: onHandleChanged,
                  cursorColor: LandingColors.white,
                  style: ContestType.body.copyWith(
                    fontSize: 15,
                    color: LandingColors.white,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    semanticCounterText: '',
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ConsentBox(
          checked: ticked,
          title: kPublicProfileToggleLabel,
          body: kPublicProfileConsentText,
          label: '$kPublicProfileToggleLabel. $kPublicProfileConsentText',
          onChanged: enabled ? onTick : null,
        ),
        if (said != null) ...<Widget>[
          SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              said,
              style: ContestType.meta.copyWith(
                fontSize: 13,
                color: ContestColors.wrongText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
