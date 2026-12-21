import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/company_repository.dart';

/// The one skeleton block every company screen builds its loading state from.
///
/// A block at the height of the thing it stands in for.
class CompanySkeleton extends StatelessWidget {
  const CompanySkeleton({required this.height, super.key});

  final double height;

  @override
  Widget build(BuildContext context) =>
      LandingSkeleton(height: height, radius: 24);
}

/// A column of [CompanySkeleton]s at one height.
class CompanySkeletonList extends StatelessWidget {
  const CompanySkeletonList({
    required this.count,
    required this.height,
    super.key,
  });

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) => LandingSkeletonGroup(
    label: 'Loading',
    child: Column(
      children: <Widget>[
        for (int i = 0; i < count; i++) ...<Widget>[
          CompanySkeleton(height: height),
          if (i != count - 1) const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

/// The card every company screen shows when it cannot render.
///
/// It says WHICH precondition is missing, because the two that matter are
/// different problems with different fixes: "you have not connected a company
/// LinkedIn account" is a trip to Settings, "you have not chosen which Company
/// Page" is a trip to the company compose screen's one-time setup. The web
/// collapses both into "Access Restricted" plus whatever sentence the server
/// happened to send, and then greps that sentence for the word "linked" to
/// decide which button to show.
///
/// The XP amber dot throughout: none of these is a destructive state — they
/// are all "needs attention".
class CompanyUnavailableCard extends StatelessWidget {
  const CompanyUnavailableCard({
    required this.failure,
    this.onRetry,
    this.onOpenSettings,
    super.key,
  });

  final CompanyUnavailable failure;

  /// Offered for [CompanyPrecondition.upstreamRefused] only — retrying a
  /// missing connection cannot fix it, and a Try-again button that never works
  /// is worse than no button.
  final VoidCallback? onRetry;

  /// Where the user goes to connect the account or link the page.
  final VoidCallback? onOpenSettings;

  String get _headline => switch (failure.reason) {
    CompanyPrecondition.noCompanyAccount => 'No company LinkedIn connected',
    CompanyPrecondition.pageUnlinked => 'No Company Page linked',
    CompanyPrecondition.noPersonalAccount => 'No personal LinkedIn connected',
    CompanyPrecondition.upstreamRefused => 'LinkedIn did not answer',
  };

  String get _explanation => switch (failure.reason) {
    CompanyPrecondition.noCompanyAccount =>
      'Company analytics, the inbox and advocacy all read from a connected '
          'company LinkedIn account. Connect one in Settings to switch them on.',
    CompanyPrecondition.pageUnlinked =>
      'Your company account is connected, but no Company Page is chosen yet. '
          'Pick the page once and everything here starts reporting on it.',
    CompanyPrecondition.noPersonalAccount =>
      'Resharing publishes to your own feed, which is a different connection '
          'from the company one. Connect your personal profile to amplify.',
    CompanyPrecondition.upstreamRefused =>
      'LinkedIn refused the request. This is usually temporary.',
  };

  bool get _canRetry =>
      failure.reason == CompanyPrecondition.upstreamRefused && onRetry != null;

  @override
  Widget build(BuildContext context) {
    return _StateCard(
      chip: const LandingChip(label: 'Needs attention', dot: LandingColors.xp),
      children: <Widget>[
        Text(_headline, style: _titleStyle),
        const SizedBox(height: 8),
        Text(_explanation, style: _bodyStyle),
        if (failure.message != null) ...<Widget>[
          const SizedBox(height: 8),
          // The server's own sentence, kept verbatim — it is more specific
          // than anything written here can be.
          Text(
            failure.message!,
            style: LandingType.body(13, color: LandingColors.ink50),
          ),
        ],
        if (_canRetry || onOpenSettings != null) ...<Widget>[
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              if (_canRetry)
                GhostButton(label: 'Try again', onPressed: onRetry),
              if (onOpenSettings != null)
                PrimaryButton(
                  label: 'Open settings',
                  onPressed: onOpenSettings,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

TextStyle get _titleStyle => LandingType.body(17, weight: FontWeight.w700);

TextStyle get _bodyStyle =>
    LandingType.body(14, height: 1.55, color: LandingColors.ink62);

/// The glass card every state here sits in.
class _StateCard extends StatelessWidget {
  const _StateCard({required this.children, this.chip});

  final Widget? chip;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LandingPanel(
    tone: PanelTone.glass,
    radius: 28,
    padding: const EdgeInsets.all(22),
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (chip != null) ...<Widget>[chip!, const SizedBox(height: 12)],
          ...children,
        ],
      ),
    ),
  );
}

/// The generic "this did not load" card, for a failure that is not a company
/// precondition.
class CompanyErrorCard extends StatelessWidget {
  const CompanyErrorCard({
    required this.title,
    required this.onRetry,
    super.key,
  });

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _StateCard(
    chip: const LandingChip(label: 'Could not load', dot: LandingColors.xp),
    children: <Widget>[
      Text(title, style: _titleStyle),
      const SizedBox(height: 16),
      GhostButton(label: 'Try again', onPressed: onRetry),
    ],
  );
}

/// An empty state: a headline, a sentence, and at most one action.
class CompanyEmptyCard extends StatelessWidget {
  const CompanyEmptyCard({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => _StateCard(
    children: <Widget>[
      Text(title, style: _titleStyle),
      const SizedBox(height: 6),
      Text(body, style: _bodyStyle),
      if (actionLabel != null && onAction != null) ...<Widget>[
        const SizedBox(height: 16),
        PrimaryButton(label: actionLabel!, onPressed: onAction),
      ],
    ],
  );
}
