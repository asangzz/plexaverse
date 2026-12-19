import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/biometric_auth_service.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/unlock_controller.dart';
import '../widgets/auth_parts.dart';

/// The biometric / device-credential unlock gate (root navigator), shown over
/// everything when a signed-in session is locked — on resume from background or
/// relaunch after the app was killed.
///
/// Auto-prompts on open. On success it clears the lock and the router returns
/// the user to where they were. "Log out instead" signs out to /login as the
/// fallback when biometrics changed, the device is locked out, or the user
/// simply prefers to re-enter their password.
///
/// In the Landing kit, as the sign-in screens are (no board draws the gate):
/// on black, a 72px glass disc with the fingerprint, "Locked" in Manrope, the
/// prompt or what went wrong, and the two ways on pinned in the auth boards'
/// bar — the white "Unlock" pill and the ghost "Log out instead".
///
/// **Both operations live on [UnlockController], not here.** `_inProgress`,
/// `_loggingOut` and `_message` were fields on this State, read after an
/// `if (!mounted) return;` — which lost a failure the user never got to see
/// and, worse, could drop a SUCCESSFUL unlock, since clearing the lock sat on
/// the far side of the same guard. What is left on the page is the copy for
/// each outcome, which is the layer that owns user-facing text.
class UnlockPage extends ConsumerStatefulWidget {
  const UnlockPage({super.key});

  @override
  ConsumerState<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends ConsumerState<UnlockPage> {
  @override
  void initState() {
    super.initState();
    // Auto-prompt from the first frame. The controller's own guard is what
    // keeps a rebuild from stacking a second prompt on the first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(unlockControllerProvider.notifier).authenticate();
    });
  }

  /// The sentence for each outcome.
  ///
  /// Null is "nothing to report" — a fresh gate, or a success on its way to a
  /// redirect — and renders the standing prompt instead.
  static String? _messageFor(BiometricOutcome? outcome) => switch (outcome) {
    null || BiometricOutcome.success => null,
    BiometricOutcome.lockedOut =>
      'Too many attempts. Try again later or log out to sign in with '
          'your password.',
    BiometricOutcome.unavailable ||
    BiometricOutcome.failed ||
    BiometricOutcome.canceled => 'Unlock failed. Try again or log out instead.',
  };

  @override
  Widget build(BuildContext context) {
    final UnlockState unlock = ref.watch(unlockControllerProvider);
    final String? message = _messageFor(unlock.lastFailure);

    return LandingScaffold(
      bottomSafe: true,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: LandingColors.glass,
                  border: Border.fromBorderSide(
                    BorderSide(color: LandingColors.glassLine),
                  ),
                ),
                child: const LandingIcon(
                  AuthGlyphs.fingerprint,
                  size: 30,
                  color: LandingColors.white,
                ),
              ),
              const SizedBox(height: 24),
              const AuthTitle('Locked', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: message != null,
                child: Text(
                  message ?? 'Confirm it\'s you to get back into Plexaverse.',
                  textAlign: TextAlign.center,
                  style: LandingType.body(
                    16,
                    height: 1.6,
                    color: message != null
                        ? LandingColors.error
                        : LandingColors.ink62,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottom: AuthBar(
        children: <Widget>[
          AuthPrimaryPill(
            label: 'Unlock',
            leading: const LandingIcon(
              LandingIcons.lock,
              size: 20,
              color: LandingColors.lavenderInk,
            ),
            busy: unlock.authenticating,
            onPressed: unlock.busy
                ? null
                : () => ref
                      .read(unlockControllerProvider.notifier)
                      .authenticate(),
          ),
          GhostButton(
            label: 'Log out instead',
            size: LandingButtonSize.lg,
            expand: true,
            busy: unlock.signingOut,
            onPressed: unlock.signingOut
                ? null
                : () => ref.read(unlockControllerProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}
