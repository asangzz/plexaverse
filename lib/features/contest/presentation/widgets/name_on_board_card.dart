import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../../settings/application/settings_controllers.dart';
import '../../../settings/domain/settings_repository.dart';
import '../../application/name_on_board_controllers.dart';
import '../../domain/levels_words.dart';
import 'contest_kit.dart';

/// "Show my name to other learners" — the `contest_leaderboard` consent,
/// asked in context on the levels page. The web's `NameOnBoardCard`.
///
/// ## Why it is here
///
/// It used to be a box on the join card. There is no join card any more:
/// every learner is entered automatically and anonymously (no consent is
/// recorded for them), and is shown to the others as "Learner". This switch
/// is how a learner chooses to be named instead. Settings → Your data lists
/// the same purpose.
///
/// ## It reflects the server's record, so it starts off
///
/// For anyone who has not switched it on, it is off (DPDP s6: a pre-ticked
/// box is not an affirmative act). A stale yes — taken under a superseded
/// notice — is not a yes: shown off, asked again. Switching it on is the yes,
/// recorded `in_context`; switching it off is the whole withdrawal, one tap.
/// Nothing at all while the ledger loads or could not be read.
class NameOnBoardCard extends ConsumerWidget {
  const NameOnBoardCard({this.padding = EdgeInsets.zero, super.key});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ConsentLedger? ledger = ref.watch(consentControllerProvider).value;
    if (ledger == null) return const SizedBox.shrink();
    ConsentPurposeState? row;
    for (final ConsentPurposeState p in ledger.purposes) {
      if (p.purpose == kNameTogglePurpose) row = p;
    }
    // A server that does not list the purpose: nothing to switch.
    if (row == null) return const SizedBox.shrink();
    final bool on = row.granted && !row.stale;
    final NameOnBoardSave save = ref.watch(nameOnBoardActionsProvider);
    final String? error = save.error;

    final VoidCallback? toggle = save.saving
        ? null
        : () => ref.read(nameOnBoardActionsProvider.notifier).set(on: !on);

    return Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: LandingPanel(
          tone: PanelTone.glass,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  'What other learners see',
                  style: LandingType.mono(
                    14,
                    height: 1.35,
                    color: LandingColors.ink62,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // The whole row is the switch, as the web's label is.
              Semantics(
                toggled: on,
                enabled: toggle != null,
                label: kNameToggleLabel,
                hint: kNameToggleDetail,
                excludeSemantics: true,
                onTap: toggle,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: toggle,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: LandingSize.hitLarge,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  kNameToggleLabel,
                                  style: LandingType.body(
                                    16,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  kNameToggleDetail,
                                  style: LandingType.body(
                                    14,
                                    height: 1.5,
                                    color: LandingColors.ink62,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              _Track(on: on, busy: toggle == null),
                              const SizedBox(height: 6),
                              Text(
                                on ? 'On' : 'Off',
                                style: LandingType.mono(
                                  12,
                                  color: on
                                      ? LandingColors.live
                                      : LandingColors.ink62,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: LandingType.body(14, color: ContestColors.wrongText),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The switch's track and knob, as the boards draw it: glass and a grey
/// knob off; the lavender tab and a lavender-ink knob on.
class _Track extends StatelessWidget {
  const _Track({required this.on, required this.busy});

  final bool on;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Opacity(
      opacity: busy ? 0.6 : 1,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 200),
        width: 46,
        height: 27,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: on ? LandingSurfaces.lavender : null,
          color: on ? null : LandingColors.glass,
          border: Border.all(
            color: on ? Colors.transparent : LandingColors.glassLine,
          ),
        ),
        child: AnimatedAlign(
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? LandingColors.lavenderInk : LandingColors.ink62,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
