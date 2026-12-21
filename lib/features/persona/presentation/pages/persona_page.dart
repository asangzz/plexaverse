import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/linkedin.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';
import '../../application/persona_controller.dart';
import '../../application/persona_write_controller.dart';
import '../../domain/persona_repository.dart';
import '../widgets/audience_section.dart';
import '../widgets/identity_section.dart';
import '../widgets/persona_chrome.dart';

/// **Your Persona** — the web's `/persona`.
///
/// The trust surface: everything Plexa knows about the user, and what it has to
/// write from. Two tabs, as on the web — a chat with Plexa, and the read-only
/// persona.
///
/// ## What is real here, and what is not
///
/// The web serves this screen from a `getPersona()` service returning
/// `{identity, bank, reach}`. **The mobile API has no `/persona` route at all**,
/// nor a substance bank, reach import, audience suggestion or persona chat. So:
///
///   • **Who you are** is composed from `/user/preferences` + `/auth/me`. Real.
///   • **Who you're writing for** writes `serveRole` / `serveIndustry` /
///     `problemSolved` through the preferences PATCH. Real and editable.
///   • **Your material**, **reach** and **Talk to Plexa** have no endpoint and
///     say so.
///
/// The last point is the important one. The web's empty material bank carries a
/// promise — "Plexa won't invent a story" — and rendering a missing endpoint as
/// an empty bank would turn that promise into a lie and push the user to re-add
/// material they already have. The web guards this with an explicit
/// `unavailable` flag; this screen's version of it is [PersonaUnavailableNote].
///
/// Drawn in the Landing kit: black ground, the boards' back circle, a Manrope
/// title, pill tabs, and each block as a Landing panel.
class PersonaPage extends ConsumerWidget {
  const PersonaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<PersonaSnapshot> persona = ref.watch(
      personaControllerProvider,
    );
    final PersonaTab tab = ref.watch(personaTabControllerProvider);

    // A full-screen route over the shell, so it draws its own back control and
    // keeps clear of the home indicator.
    return LandingScaffold(
      bottomSafe: true,
      header: const LandingBackHeader(),
      body: RefreshIndicator(
        color: LandingColors.white,
        backgroundColor: LandingColors.inkCardTop,
        onRefresh: () async {
          ref.invalidate(personaControllerProvider);
          await ref.read(personaControllerProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            LandingSize.gutter,
            20,
            LandingSize.gutter,
            32,
          ),
          children: <Widget>[
            const _PageTitle(
              title: 'Your Persona',
              subtitle:
                  'Everything Plexa knows about you, and what it has to write '
                  'from.',
            ),
            const SizedBox(height: 22),
            // The web's two-segment control, drawn as the boards' pill tabs:
            // the selected one lavender, the other glass.
            LandingPillTabs<PersonaTab>(
              label: 'Persona sections',
              tabs: const <LandingTab<PersonaTab>>[
                LandingTab<PersonaTab>(PersonaTab.persona, 'Your Persona'),
                LandingTab<PersonaTab>(PersonaTab.chat, 'Talk to Plexa'),
              ],
              selected: tab,
              onSelect: (PersonaTab next) =>
                  ref.read(personaTabControllerProvider.notifier).show(next),
            ),
            const SizedBox(height: 22),

            if (tab == PersonaTab.chat)
              const _ChatTab()
            else
              switch (persona) {
                AsyncError<PersonaSnapshot>() => _PersonaError(
                  onRetry: () => ref.invalidate(personaControllerProvider),
                ),
                AsyncData<PersonaSnapshot>(:final PersonaSnapshot value) =>
                  _PersonaTab(snapshot: value),
                _ => const _PersonaSkeletonBody(),
              },
          ],
        ),
      ),
    );
  }
}

/// The page title as the sub-page boards set it: Manrope 800, 36 / 1.02,
/// -0.045em, with the subtitle under it.
///
/// Its own widget because the kit's `LandingPageTitle` sets the title in
/// Urbanist, while the boards set it in Manrope.
class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: LandingType.display(
              36,
              weight: FontWeight.w800,
              em: -0.045,
              height: 1.02,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          style: LandingType.body(15, height: 1.6, color: LandingColors.ink62),
        ),
      ],
    );
  }
}

class _PersonaTab extends StatelessWidget {
  const _PersonaTab({required this.snapshot});

  final PersonaSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    const double gap = PersonaSection.gap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Keyed on the saved audience so the form's controllers are rebuilt
        // from the server's value after a save, rather than holding the text
        // the user typed as if it were the stored state.
        AudienceSection(
          key: ValueKey<String>(
            '${snapshot.audience.role}|${snapshot.audience.industry}|'
            '${snapshot.audience.problem}',
          ),
          audience: snapshot.audience,
        ),
        const SizedBox(height: gap),
        const _ReachSection(),
        const SizedBox(height: gap),
        IdentitySection(
          identity: snapshot.identity,
          voiceSampleCount: snapshot.voiceSampleCount,
        ),
        const SizedBox(height: gap),
        _MaterialSection(bank: snapshot.bank),
      ],
    );
  }
}

/// **How far your posts are going.**
///
/// LinkedIn's API tells a personal profile nothing about its own performance,
/// which is why the web's version is an *import*: the user downloads their own
/// analytics export and hands it over. That import, the screenshot fallback and
/// the hand-entry form are all mobile-routeless, and two of the three would
/// additionally need a file picker this build does not ship.
class _ReachSection extends StatelessWidget {
  const _ReachSection();

  @override
  Widget build(BuildContext context) {
    return const PersonaSection(
      title: 'How far your posts are going',
      lead:
          "LinkedIn doesn't share personal-profile analytics with any app — "
          'but it lets you download them.',
      child: _ImportReachButton(),
    );
  }
}

/// **Your material** — the substance bank.
///
/// The copy below is the web's, verbatim, because it is a promise rather than a
/// description: Plexa writes from these and only these, and when the bank runs
/// empty it writes general posts instead of inventing a story.
class _MaterialSection extends StatelessWidget {
  const _MaterialSection({required this.bank});

  final SubstanceBank bank;

  @override
  Widget build(BuildContext context) {
    return PersonaSection(
      title: 'Your material',
      lead:
          'Real things that happened to you. Plexa writes posts from these — '
          'and only these. When this runs empty it writes general posts '
          'instead of inventing a story.',
      child: _body(),
    );
  }

  Widget _body() {
    // A bank that could not be READ is not an empty bank, and must never wear
    // the empty state's face. The empty copy is a promise ("Plexa won't invent
    // a story"); showing it after a failed read is a lie that would push the
    // user to re-enter material they already gave us.
    if (bank.unavailable) {
      return const PersonaUnavailableNote(
        title: 'Could not read your material',
        message:
            'This is NOT an empty bank — it is a bank we failed to load. '
            'Nothing of yours has been lost. Pull to refresh, or try again in '
            'a moment.',
      );
    }

    if (bank.isEmpty) {
      // The boards' empty card: a quiet outline, not a panel.
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LandingColors.ghostLine),
        ),
        child: Text(
          'Nothing here yet. Tell Plexa about something that actually happened '
          'and it will write from that instead of writing in general.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Wrap: two chips whose labels carry counts are wider than a narrow
        // phone leaves once the numbers reach three digits, and a Row gives
        // neither of them anywhere to go.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            LandingChip(
              label: '${bank.availableCount} ready',
              dot: LandingColors.live,
            ),
            LandingChip(
              label: '${bank.usedCount} used',
              dot: LandingColors.tickOff,
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final SubstanceItem item in bank.available) ...<Widget>[
          _MaterialRow(item: item),
          const SizedBox(height: 8),
        ],
        if (bank.used.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: LandingLabel('Already used (${bank.usedCount})', size: 13),
          ),
          const SizedBox(height: 12),
          for (final SubstanceItem item in bank.used) ...<Widget>[
            _MaterialRow(item: item),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

/// The web's names for the kinds of material it asks for.
const Map<String, String> _kindLabels = <String, String>{
  'story': 'Something that happened',
  'metric': 'A number',
  'lesson': 'Something I learned',
  'opinion': 'An opinion I hold',
  'project': 'Something I built',
  'milestone': 'A milestone',
  'mistake': 'A mistake I made',
  'news': 'News in my field',
};

String? _kindLabel(String kind) {
  final String k = kind.trim();
  if (k.isEmpty) return null;
  return _kindLabels[k.toLowerCase()] ??
      '${k[0].toUpperCase()}${k.substring(1)}';
}

/// When a piece of material happened, the way the web says it.
String? _when(DateTime? at, DateTime now) {
  if (at == null) return null;
  final int days = now.difference(at).inDays;
  if (days <= 0) return 'today';
  if (days == 1) return 'yesterday';
  if (days < 7) return '$days days ago';
  if (days < 14) return 'last week';
  if (days < 60) return '${days ~/ 7} weeks ago';
  return '${days ~/ 30} months ago';
}

/// One item of material: a glass row, a status dot, the text, and a quiet line
/// of what kind it is and when it happened.
class _MaterialRow extends StatelessWidget {
  const _MaterialRow({required this.item});

  final SubstanceItem item;

  @override
  Widget build(BuildContext context) {
    final bool used = item.isUsed;
    final List<String> meta = <String>[
      ?_kindLabel(item.kind),
      ?_when(item.happenedAt, DateTime.now()),
      if (used) 'Used in a post',
    ];

    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: used ? null : LandingColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: used ? LandingColors.hairline : LandingColors.glassLine,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: used ? LandingColors.tickOff : LandingColors.live,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.text,
                    style: LandingType.body(
                      15,
                      weight: FontWeight.w600,
                      height: 1.55,
                      color: used ? LandingColors.ink45 : LandingColors.ink88,
                    ),
                  ),
                  if (meta.isNotEmpty || (item.hasNumber && !used)) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (meta.isNotEmpty)
                          LandingLabel(meta.join(' · '), size: 12),
                        // A figure in the material is worth flagging: it is
                        // what makes a grounded post concrete rather than
                        // merely true.
                        if (item.hasNumber && !used)
                          PersonaTag('Has a number', color: LandingColors.live),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// **Talk to Plexa** — the chat that fills the bank.
class _ChatTab extends ConsumerStatefulWidget {
  const _ChatTab();

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  final TextEditingController _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final String text = _input.text;
    if (text.trim().isEmpty || _awaitingReply(ref.read(personaChatProvider))) {
      return;
    }
    _input.clear();
    await ref.read(personaChatProvider.notifier).send(text);
  }

  /// Plexa owes a reply while the last turn is the user's: [PersonaChat.send]
  /// appends the user's turn first and always follows it with Plexa's (or the
  /// "couldn't reply" line), so this is the in-flight flag, read off the
  /// controller's own state rather than kept on the widget.
  static bool _awaitingReply(List<PersonaTurn> turns) =>
      turns.isNotEmpty && turns.last.fromUser;

  @override
  Widget build(BuildContext context) {
    final List<PersonaTurn> turns = ref.watch(personaChatProvider);
    final bool sending = _awaitingReply(turns);

    return PersonaSection(
      title: 'Talk to Plexa',
      lead: 'Free — it never counts against your plan.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (turns.isEmpty)
            Text(
              'Tell Plexa what you shipped, broke or argued about this week. '
              'It turns that into material your posts are written from.',
              style: LandingType.body(
                15,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
          for (int i = 0; i < turns.length; i++) ...<Widget>[
            _Turn(
              turn: turns[i],
              onAccept: () async {
                await ref
                    .read(personaControllerProvider.notifier)
                    .applyProposals(turns[i].proposals);
                ref.read(personaChatProvider.notifier).clearProposals(i);
              },
              onDismiss: () =>
                  ref.read(personaChatProvider.notifier).clearProposals(i),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 16),
          LandingField(
            controller: _input,
            label: 'Message to Plexa',
            hideLabel: true,
            placeholder: 'What happened this week?',
            multiline: true,
            minLines: 3,
            maxLines: 6,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 14),
          // The one white button on this tab.
          PrimaryButton(
            label: 'Send',
            busy: sending,
            expand: true,
            size: LandingButtonSize.lg,
            onPressed: sending ? null : _send,
          ),
        ],
      ),
    );
  }
}

/// One line of the conversation.
///
/// A Plexa reply may carry PROPOSALS — suggested edits to the user's persona.
/// They render as an explicit accept/dismiss pair and are never applied by the
/// reply itself: a conversation must not silently rewrite who the user says
/// they are.
class _Turn extends StatelessWidget {
  const _Turn({
    required this.turn,
    required this.onAccept,
    required this.onDismiss,
  });

  final PersonaTurn turn;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final bool mine = turn.fromUser;

    return Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: <Widget>[
        // Plexa's replies are announced as they land.
        Semantics(
          container: true,
          liveRegion: !mine,
          label: mine ? 'You said' : 'Plexa said',
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: mine ? LandingColors.lavender : LandingColors.glass,
              borderRadius: BorderRadius.circular(20),
              border: mine ? null : Border.all(color: LandingColors.glassLine),
            ),
            child: Text(
              turn.text,
              style: LandingType.body(
                15,
                weight: mine ? FontWeight.w600 : FontWeight.w400,
                height: 1.5,
                color: mine ? LandingColors.lavenderInk : LandingColors.ink88,
              ),
            ),
          ),
        ),
        if (turn.proposals.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          LandingPanel(
            tone: PanelTone.ink,
            radius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const LandingLabel('Plexa suggests', size: 13),
                const SizedBox(height: 8),
                for (final PersonaProposal p in turn.proposals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${p.label ?? p.field}: ${p.to}',
                      style: LandingType.body(
                        15,
                        height: 1.5,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GhostButton(
                        label: 'Apply',
                        icon: LandingIcons.check,
                        expand: true,
                        onPressed: onAccept,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: QuietButton(
                        label: 'Not now',
                        onPressed: onDismiss,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PersonaError extends StatelessWidget {
  const _PersonaError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: LandingPanel(
        tone: PanelTone.glass,
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const LandingIcon(
                  LandingIcons.alert,
                  size: 22,
                  color: LandingColors.red,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "We couldn't load your persona.",
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'This is a problem on our side. Nothing of yours has been lost — '
              'pull to refresh in a moment.',
              style: LandingType.body(
                14,
                height: 1.6,
                color: LandingColors.ink62,
              ),
            ),
            const SizedBox(height: 16),
            GhostButton(
              label: 'Try again',
              icon: LandingIcons.retry,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonaSkeletonBody extends StatelessWidget {
  const _PersonaSkeletonBody();

  @override
  Widget build(BuildContext context) {
    return LandingSkeletonGroup(
      label: 'Loading your persona',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: PersonaSection.gap),
            const PersonaSkeleton(),
          ],
        ],
      ),
    );
  }
}

/// The upload arrow — the kit has the download arrow but not this one.
const LandingGlyph _uploadGlyph = LandingGlyph(
  '<path d="M12 15V4"/><path d="M7.5 8.5L12 4l4.5 4.5"/><path d="M5 20h14"/>',
);

/// Imports the LinkedIn analytics export.
///
/// LinkedIn shares no personal-profile analytics with any app — the export
/// a member downloads is the only route to this data, which is why the
/// screen explains the numbers before it has any. It needed a DOCUMENT
/// picker rather than a photo one, which is the whole reason it waited.
class _ImportReachButton extends ConsumerWidget {
  const _ImportReachButton();

  /// The pick, the upload and the flag that disables the button are
  /// [PersonaWriteController]'s — see [PersonaWriteController.importReach].
  /// Only the toast is left here, because a [ScaffoldMessenger] needs a
  /// [BuildContext] and that is the one thing application/ cannot hold.
  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final String? note = await ref
        .read(personaWriteControllerProvider.notifier)
        .importReach();
    if (note == null || !context.mounted) return;
    showLandingToast(context, note);
  }

  /// Opens creator analytics; if nothing can, the link is copied and the
  /// toast says so.
  Future<void> _openAnalytics(BuildContext context, WidgetRef ref) async {
    final String? note = await openLinkOrCopy(ref, linkedInCreatorAnalyticsUrl);
    if (note == null || !context.mounted) return;
    showLandingToast(context, note);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool busy = ref.watch(
      personaWriteControllerProvider.select(
        (Set<String> open) => open.contains(PersonaWrite.reach),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The old text sent the user down Settings › Data privacy › Get a copy
        // of your data — a slower route than the web's, which links straight
        // to creator analytics where the download button lives. The app was
        // describing a longer journey AND not linking to it.
        Text(
          'Open your LinkedIn analytics, tap the download button at the top '
          'right, then pick the .xlsx here.',
          style: LandingType.body(14, height: 1.6, color: LandingColors.ink62),
        ),
        const SizedBox(height: 14),
        GhostButton(
          label: 'Open LinkedIn analytics',
          trailingIcon: LandingIcons.external,
          expand: true,
          semanticLabel: 'Open LinkedIn analytics, opens LinkedIn',
          onPressed: () => _openAnalytics(context, ref),
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: 'Import my LinkedIn export',
          icon: _uploadGlyph,
          expand: true,
          busy: busy,
          onPressed: busy ? null : () => _import(context, ref),
        ),
      ],
    );
  }
}
