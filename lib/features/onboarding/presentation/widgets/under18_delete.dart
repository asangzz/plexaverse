import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/onboarding_chat_controller.dart';

/// "Delete your account?" for someone who said they are under 18
/// (LandingOnbUnder18 "Confirm deletion"; the web's Under18Panel sheet):
/// what is deleted, "Delete my account" and "Keep my account". No typed
/// phrase — the person is a minor leaving, not an adult weighing an erasure —
/// and the password only once the server asks for it.
///
/// The deletion runs on [OnboardingChatController]; the sheet closes itself
/// once the account is gone, and the page shows "Your account is deleted."
Future<void> showUnder18DeleteSheet(BuildContext context) =>
    LandingSheet.show<void>(
      context,
      builder: (BuildContext ctx) => const _Under18DeleteSheet(),
    );

class _Under18DeleteSheet extends ConsumerStatefulWidget {
  const _Under18DeleteSheet();

  @override
  ConsumerState<_Under18DeleteSheet> createState() =>
      _Under18DeleteSheetState();
}

class _Under18DeleteSheetState extends ConsumerState<_Under18DeleteSheet> {
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final bool gone = await ref
        .read(onboardingChatControllerProvider.notifier)
        .deleteAccountUnder18(password: _password.text);
    if (gone && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingChatState chat = ref.watch(
      onboardingChatControllerProvider,
    );
    final bool busy = chat.deletingAccount;
    final bool needsPassword = chat.deleteNeedsPassword;
    return PopScope(
      canPop: !busy,
      child: LandingSheet(
        title: 'Delete your account?',
        description:
            'This deletes your Plexaverse account and the data we hold about '
            'you. It can’t be undone.',
        closeLabel: 'Keep my account',
        showClose: !busy,
        footer: <Widget>[
          PrimaryButton(
            label: busy ? 'Deleting…' : 'Delete my account',
            size: LandingButtonSize.lg,
            expand: true,
            busy: busy,
            onPressed: busy || (needsPassword && _password.text.isEmpty)
                ? null
                : _delete,
          ),
          GhostButton(
            label: 'Keep my account',
            size: LandingButtonSize.lg,
            expand: true,
            onPressed: busy ? null : () => Navigator.of(context).maybePop(),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (needsPassword)
              LandingField(
                label: 'Your Plexaverse password',
                controller: _password,
                obscure: true,
                autofillHints: const <String>[AutofillHints.password],
                onChanged: (_) => setState(() {}),
              ),
            if (chat.deleteError != null) ...<Widget>[
              if (needsPassword) const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  chat.deleteError!,
                  style: LandingType.body(
                    14,
                    weight: FontWeight.w600,
                    height: 1.6,
                    color: LandingColors.error,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Your account is deleted." (LandingOnbUnder18 "Account deleted"; the
/// web's takeover): over everything, since the chat behind belongs to an
/// account that is gone. Its one button signs this phone out.
class AccountDeletedScreen extends StatelessWidget {
  const AccountDeletedScreen({required this.onLeave, super.key});

  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      'Your account is deleted.',
                      style: LandingType.display(30, em: -0.04, height: 1.08),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'We deleted your account and its data. Thanks for '
                    'stopping by.',
                    style: LandingType.body(
                      15,
                      height: 1.6,
                      color: LandingColors.ink62,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: LandingColors.black,
            border: Border(top: BorderSide(color: LandingColors.hairline)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: PrimaryButton(
              label: 'Go to plexaverse.com',
              size: LandingButtonSize.lg,
              expand: true,
              onPressed: onLeave,
            ),
          ),
        ),
      ],
    );
  }
}
