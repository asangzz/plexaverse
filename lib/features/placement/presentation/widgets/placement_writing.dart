import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../domain/placement_repository.dart';
import 'placement_parts.dart';

/// The optional writing task, and the consent it needs. A port of the web's
/// `PlacementWriting.tsx`.
///
/// ## Consent is asked here, on the button that uses it
///
/// `assessment_grading` covers one thing: this text going to an AI provider
/// to be graded. So the explanation sits directly above the one button that
/// sends it, and pressing "Grade my writing" under those words IS the
/// affirmative act — recorded first, as `in_context`, and only then is the
/// text sent.
///
/// ## Declining costs nothing, and the copy says so
///
/// The level is already set by the time this screen shows. "Skip writing"
/// only shows the result that is stored; writing never moves the band. A
/// learner who thinks skipping lowers their score will agree to a disclosure
/// under pressure, which is not consent — so nothing here may suggest the
/// level waits on this step.
///
/// ## The draft survives every failure that is not "this attempt moved on"
///
/// It lives in this widget, which the page keeps mounted while the writing
/// screen is up. A grading failure worth retrying stored nothing, and losing
/// a paragraph to someone else's outage is the one thing this screen must not
/// do. "Already in" keeps it too, until a fresh status says which way it went.
///
/// ## The limits are the server's
///
/// [WritingTask] carries the same minimum and maximum the server enforces,
/// counted after trimming, as the server counts — thirty spaces is not thirty
/// characters of writing.
class PlacementWriting extends StatefulWidget {
  const PlacementWriting({
    required this.task,
    required this.needsAgreement,
    required this.grading,
    required this.skipping,
    required this.checking,
    required this.onGrade,
    required this.onSkip,
    required this.onPrivacy,
    this.errorTitle = '',
    this.error,
    super.key,
  });

  final WritingTask task;

  /// No agreement on record, so pressing Grade records one. False when the
  /// learner agreed earlier — the card then says so instead of asking again.
  final bool needsAgreement;

  /// Recording consent or grading is in flight.
  final bool grading;

  /// Reading back the result without writing is in flight.
  final bool skipping;

  /// A refused send is being checked against a fresh status. The draft stays;
  /// nothing can be pressed.
  final bool checking;

  /// What failed, in a few words: "Not graded yet", "Could not show your
  /// result".
  final String errorTitle;
  final String? error;
  final ValueChanged<String> onGrade;
  final VoidCallback onSkip;

  /// Open the privacy notice — the notice must be reachable at the moment
  /// consent is taken.
  final VoidCallback onPrivacy;

  @override
  State<PlacementWriting> createState() => _PlacementWritingState();
}

class _PlacementWritingState extends State<PlacementWriting> {
  final TextEditingController _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(_onText);
  }

  /// The count and the button follow the text.
  void _onText() => setState(() {});

  @override
  void dispose() {
    _text
      ..removeListener(_onText)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WritingTask task = widget.task;
    final bool held = widget.grading || widget.skipping || widget.checking;
    final int length = _text.text.trim().length;
    final int shortBy = (task.minChars - length).clamp(0, task.minChars);
    final String? error = widget.error;
    final TextStyle tabularMeta = PlacementLook.meta.copyWith(
      fontFeatures: PlacementLook.tabular,
    );

    return PlacementStack(
      children: <Widget>[
        PlacementHeading(
          kicker: 'Writing · optional',
          title: 'One short piece',
          titleStyle: LandingType.display(28, em: -0.035, height: 1.05),
          leads: const <String>[
            'Your level is already set. This is feedback on how you write, '
                'and it does not change your level.',
          ],
        ),
        PlacementStack(
          gap: 12,
          children: <Widget>[
            Text(task.prompt, style: PlacementLook.read),
            Text(task.hint, style: PlacementLook.meta),
            LandingField(
              // The prompt above is the field's label, as the web's <label>.
              label: task.prompt,
              hideLabel: true,
              controller: _text,
              enabled: !held,
              multiline: true,
              minLines: 8,
              maxLines: 14,
              maxLength: task.maxChars,
              textInputAction: TextInputAction.newline,
              placeholder: 'Write in your own words.',
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                '${_count(length)} / ${_count(task.maxChars)} characters'
                '${shortBy > 0 && length > 0 ? ' · ${_count(shortBy)} more to go' : ''}',
                style: tabularMeta,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        Semantics(
          label: 'Grading your writing',
          container: true,
          child: DecoratedBox(
            decoration: PlacementLook.tile,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Grading sends your text to an AI provider',
                    style: LandingType.body(
                      16,
                      weight: FontWeight.w600,
                      height: 1.4,
                      color: LandingColors.ink88,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'It comes back with what works and what to improve. '
                    '${widget.needsAgreement ? 'Pressing Grade my writing is your agreement.' : 'You agreed to this earlier. You can withdraw it in Settings.'} '
                    'Skip it and your level stays exactly as it is.',
                    style: LandingType.body(
                      14,
                      height: 1.6,
                      color: LandingColors.ink62,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _TextLink(
                    label: 'How we handle your data',
                    onTap: widget.onPrivacy,
                  ),
                ],
              ),
            ),
          ),
        ),
        PlacementStack(
          gap: 12,
          children: <Widget>[
            PrimaryButton(
              label: widget.grading ? 'Grading…' : 'Grade my writing',
              expand: true,
              busy: widget.grading,
              onPressed: held || shortBy > 0
                  ? null
                  : () => widget.onGrade(_text.text),
            ),
            GhostButton(
              label: 'Skip writing',
              expand: true,
              busy: widget.skipping,
              onPressed: held ? null : widget.onSkip,
            ),
            if (widget.grading)
              Text('This takes a few seconds.', style: PlacementLook.meta)
            else if (widget.checking)
              Text('Checking your result…', style: PlacementLook.meta),
          ],
        ),
        // A refusal being checked: its words would only flash before the
        // answer replaced them.
        if (!widget.checking && error != null)
          PlacementErrorLine(title: widget.errorTitle, message: error),
      ],
    );
  }
}

/// The web's `textLink` standing on its own: white, semibold, underlined at
/// white/40, on a 44px row so a thumb can take it.
class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    button: false,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LandingSize.hit),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text(
            label,
            style: LandingType.body(14, weight: FontWeight.w600, height: 1.4)
                .copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: LandingColors.white.withValues(alpha: 0.4),
                ),
          ),
        ),
      ),
    ),
  );
}

String _count(int n) => NumberFormat.decimalPattern().format(n);
