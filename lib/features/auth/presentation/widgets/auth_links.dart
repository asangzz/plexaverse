import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/plexaverse.dart';
import '../../../../core/ui/landing/landing_kit.dart';
import '../../../../core/ui/widgets/open_link.dart';

/// The web's reset-password page. The app has no reset of its own — no API
/// and no screen — so "Forgot password?" opens the web's
/// (LandingAuthReset), on the same host as the Terms and the Privacy Notice.
final String plexaverseResetPasswordUrl = Uri.parse(
  plexaversePrivacyUrl,
).replace(path: '/reset-password').toString();

/// Opens one of the sign-in screen's web pages in the browser. If nothing
/// can open it, the address goes on the clipboard and a toast says so in
/// the kit — naming the page, never "LinkedIn" (the shared helper's words).
Future<void> openAuthLink(
  BuildContext context,
  WidgetRef ref,
  String url,
  String pageName,
) async {
  final bool opened = await openLinkKeepingClipboard(ref, url);
  if (opened || !context.mounted) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (!context.mounted) return;
  showLandingToast(
    context,
    'Could not open the $pageName — its link is copied instead.',
  );
}
