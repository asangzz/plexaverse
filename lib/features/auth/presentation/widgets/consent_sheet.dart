import 'package:flutter/material.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/auth_repository.dart';
import 'auth_parts.dart';
import 'consent_block.dart';

/// The notice step of a Google sign-up — LandingAuthStates' "New Google
/// account" sheet: the ink card rising from the foot over black/55, 32px top
/// corners under the ghost edge, the grabber, "One last thing" in Manrope
/// 28px, who Google said they are, the boxes in a glass "Your consent"
/// group, then the white pill and the way out.
///
/// Reached only when the server answered `consent_required`, which it does
/// **without writing anything**. So dismissing this sheet leaves no account
/// and no record — that is the point of the server deferring the write, and
/// why the dismissal path here simply returns null rather than trying to
/// clean anything up. It is also why the way out says "Cancel sign-up", not
/// the board's "Cancel and sign out": nobody is signed in yet.
class ConsentSheet extends StatefulWidget {
  const ConsentSheet({
    required this.profile,
    required this.purposes,
    this.onOpenPrivacy,
    super.key,
  });

  final GoogleProfile profile;
  final List<ConsentPurposeOption> purposes;
  final VoidCallback? onOpenPrivacy;

  /// Returns the decision, or null if the user backed out.
  static Future<ConsentDecision?> show(
    BuildContext context, {
    required GoogleProfile profile,
    required List<ConsentPurposeOption> purposes,
    VoidCallback? onOpenPrivacy,
  }) {
    return showModalBottomSheet<ConsentDecision>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8C000000),
      isScrollControlled: true,
      useSafeArea: true,
      // Deliberately dismissible. A consent step you cannot back out of is
      // not a free choice.
      isDismissible: true,
      builder: (BuildContext ctx) => ConsentSheet(
        profile: profile,
        purposes: purposes,
        onOpenPrivacy: onOpenPrivacy,
      ),
    );
  }

  @override
  State<ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends State<ConsentSheet> {
  ConsentDecision _decision = const ConsentDecision(
    acceptedNotice: false,
    consents: <String, bool>{},
  );

  /// "Riya Kapoor (riya@example.com)" when Google gave a name, else the
  /// address alone.
  String get _who {
    final String name = widget.profile.name?.trim() ?? '';
    return name.isEmpty
        ? widget.profile.email
        : '$name (${widget.profile.email})';
  }

  @override
  Widget build(BuildContext context) {
    final bool ready = _decision.isComplete;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LandingSurfaces.ink,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: LandingColors.ghostLine)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LandingColors.ghostLine,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const AuthTitle('One last thing', size: 28),
                const SizedBox(height: 12),
                Text(
                  'You signed in with Google as $_who. '
                  'Before we create your account:',
                  style: LandingType.body(
                    15,
                    height: 1.6,
                    color: LandingColors.ink62,
                  ),
                ),
                const SizedBox(height: 12),
                _ConsentGroup(
                  child: ConsentBlock(
                    decision: _decision,
                    purposes: widget.purposes,
                    onOpenPrivacy: widget.onOpenPrivacy,
                    onChanged: (ConsentDecision d) =>
                        setState(() => _decision = d),
                  ),
                ),
                const SizedBox(height: 12),
                AuthPrimaryPill(
                  label: 'Create my account',
                  // Disabled until the required box is ticked — the same gate
                  // the web's submit button uses, and the same one the server
                  // enforces. Three layers, because this is the one the Act
                  // actually cares about.
                  onPressed: ready
                      ? () => Navigator.of(context).pop(_decision)
                      : null,
                  semanticHint: ready
                      ? null
                      : 'Tick the required box to continue.',
                ),
                if (!ready) ...<Widget>[
                  const SizedBox(height: 12),
                  ExcludeSemantics(
                    child: Text(
                      'Tick the required box to continue.',
                      textAlign: TextAlign.center,
                      style: LandingType.body(
                        13,
                        height: 1.5,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                AuthQuietLink(
                  label: 'Cancel sign-up',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The board's fieldset: glass, the glass edge, 20px corners, 16px in, its
/// mono "Your consent" legend sitting in a gap in the top edge — the edge is
/// drawn round the words, as a fieldset's is, so nothing has to guess the
/// sheet's colour behind them.
class _ConsentGroup extends StatelessWidget {
  const _ConsentGroup({required this.child});

  final Widget child;

  static const double _legendLeft = 10;
  static const double _legendPad = 6;

  @override
  Widget build(BuildContext context) {
    final TextStyle legendStyle = LandingType.mono(
      13,
      lineHeight: 18,
      color: LandingColors.ink62,
    );
    final TextPainter measure = TextPainter(
      text: TextSpan(text: 'Your consent', style: legendStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final double legendHeight = measure.height;
    final double gapWidth = measure.width + _legendPad * 2;
    measure.dispose();

    return Stack(
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(top: legendHeight / 2),
          child: CustomPaint(
            painter: _FieldsetPainter(
              gapStart: _legendLeft,
              gapWidth: gapWidth,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, legendHeight / 2 + 2, 16, 2),
              child: child,
            ),
          ),
        ),
        Positioned(
          left: _legendLeft + _legendPad,
          top: 0,
          child: Semantics(
            header: true,
            child: Text('Your consent', style: legendStyle),
          ),
        ),
      ],
    );
  }
}

class _FieldsetPainter extends CustomPainter {
  const _FieldsetPainter({required this.gapStart, required this.gapWidth});

  final double gapStart;
  final double gapWidth;

  static const double _r = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(_r),
    );
    canvas.drawRRect(box, Paint()..color = LandingColors.glass);

    // The edge, 0.5px in so the 1px line sits inside the box, leaving the
    // legend's gap open.
    const double h = 0.5;
    final double w = size.width - h;
    final double b = size.height - h;
    final Path edge = Path()
      ..moveTo(gapStart + gapWidth, h)
      ..lineTo(w - _r, h)
      ..arcToPoint(Offset(w, _r), radius: const Radius.circular(_r - h))
      ..lineTo(w, b - _r)
      ..arcToPoint(Offset(w - _r, b), radius: const Radius.circular(_r - h))
      ..lineTo(_r, b)
      ..arcToPoint(Offset(h, b - _r), radius: const Radius.circular(_r - h))
      ..lineTo(h, _r)
      ..arcToPoint(Offset(_r, h), radius: const Radius.circular(_r - h))
      ..lineTo(gapStart, h);
    canvas.drawPath(
      edge,
      Paint()
        ..color = LandingColors.glassLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_FieldsetPainter old) =>
      old.gapStart != gapStart || old.gapWidth != gapWidth;
}
