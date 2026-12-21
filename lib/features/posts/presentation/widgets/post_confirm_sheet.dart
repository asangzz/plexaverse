import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';

/// Asks before a destructive action, on the kit's confirm sheet. Resolves
/// `true` only on the confirm tap; a dismiss or "Not now" is `false`.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) => showLandingConfirm(
  context,
  title: title,
  description: message,
  confirmLabel: confirmLabel,
);
