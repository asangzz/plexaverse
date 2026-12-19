import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, TextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/ui/landing/landing_kit.dart';
import '../../application/connections_controller.dart';
import '../../domain/connection_summary.dart';
import 'connection_series_chart.dart';

/// "How many connections do you have now?" — the roadmap's weekly check-in,
/// and since 25 Nov 2026 the ONLY thing the roadmap asks for (the follower
/// card left it, web and app). Drawn to the LandingRoadmap and
/// LandingRoadmapStates boards (the web's `ConnectionCheckpoint` at a phone's
/// width).
///
/// ## Why it stands where the day's missions used to
///
/// The roadmap handed out a day's tasks until the levels' daily path took
/// that job over (web, 12 Nov 2026). What the roadmap keeps is the long view,
/// and for connections the long view is one number a week: connection growth
/// is where the connect and invite levels actually show up.
///
/// ## Why weekly, and no Update button
///
/// Connections move faster than followers ([ConnectionReading.isStale] is a
/// week) and the levels run in weeks. It asks while there is no count for the
/// current week; once this week's count is in, the card shows the count, how
/// it moved and the graph ([ConnectionSeriesChart]) — and nothing to press
/// (owner, 25 Nov 2026). The next ask comes when the reading goes stale.
///
/// A card, never a dialog, and the answer turns into the figure rather than
/// vanishing. "Not now" is a per-device convenience ([ConnectionPromptSnooze]).
/// LinkedIn gives no app a member's connection count, so the number only
/// exists because the user typed it. The copy is the web's, word for word.
class ConnectionCheckpoint extends ConsumerStatefulWidget {
  const ConnectionCheckpoint({super.key});

  @override
  ConsumerState<ConnectionCheckpoint> createState() =>
      _ConnectionCheckpointState();
}

/// Why the number is asked for. Said in every state, because a figure nobody
/// explains is a figure nobody updates.
const String _why =
    'Connection growth is how your connect and invite levels show up over '
    'time.';

const String _whereToFind =
    'Find it on your LinkedIn profile under your name, or in My Network → '
    'Connections.';

const String _question = 'How many connections do you have now?';

/// What [ConnectionActions] says when a save did not land for any reason but
/// the server refusing the number. The card says it in the web's words
/// instead, and offers "Try again"; a refusal is the server's own sentence.
const String _saveFailedFallback = 'Could not save that number.';

class _ConnectionCheckpointState extends ConsumerState<ConnectionCheckpoint> {
  final TextEditingController _draft = TextEditingController();

  /// The question opened from "Add your connection count" (snoozed before
  /// ever answering). A count already in has no Update, as on the web.
  bool _editing = false;

  /// The typed number cannot be a connection count (the web's `invalid`).
  bool _invalid = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _openEditor() {
    _draft.clear();
    ref.read(connectionActionsProvider.notifier).clearError();
    setState(() {
      _invalid = false;
      _editing = true;
    });
  }

  /// "Cancel" closes an opened question; "Not now" puts one away.
  void _dismiss() {
    ref.read(connectionActionsProvider.notifier).clearError();
    if (!_editing) ref.read(connectionPromptSnoozeProvider.notifier).snooze();
    setState(() {
      _invalid = false;
      _editing = false;
    });
  }

  void _changed() {
    if (_invalid) setState(() => _invalid = false);
    ref.read(connectionActionsProvider.notifier).clearError();
  }

  /// An empty or impossible number is answered here, with the range — the
  /// Save is never greyed out (the board), so tapping it always says why.
  Future<void> _save() async {
    if (ref.read(connectionActionsProvider).busy) return;
    if (parseConnectionCount(_draft.text) == null) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _invalid = false);
    final bool saved = await ref
        .read(connectionActionsProvider.notifier)
        .record(_draft.text);
    if (!mounted || !saved) return;
    _draft.clear();
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ConnectionSummary> summary = ref.watch(
      connectionSummaryProvider,
    );
    final AsyncValue<DateTime?> snoozedUntil = ref.watch(
      connectionPromptSnoozeProvider,
    );

    // The card's place held while the first read is in flight, as the web
    // does. A read that FAILED is not nothing: it is treated as no reading,
    // so the question still stands. The snooze resolves within a frame and
    // never errors; waiting for it keeps a snoozed question from flashing up.
    if ((!summary.hasValue && !summary.hasError) || !snoozedUntil.hasValue) {
      return const LandingSkeletonGroup(
        label: 'Loading your connections',
        child: LandingSkeleton(height: 300, radius: 32),
      );
    }

    final ConnectionSummary data = summary.value ?? const ConnectionSummary();
    final ConnectionReading? reading = data.reading;
    final bool stale = reading == null || reading.isStale();
    final bool snoozed = isConnectionPromptSnoozed(snoozedUntil.value);
    final bool asking = _editing || (stale && !snoozed);

    if (asking) {
      final ConnectionSave save = ref.watch(connectionActionsProvider);
      final String? failure = save.error;
      return _Ask(
        draft: _draft,
        placeholder: reading == null ? 'e.g. 480' : _grouped(reading.count),
        editing: _editing,
        busy: save.busy,
        invalid: _invalid,
        failure: failure,
        refused: failure != null && failure != _saveFailedFallback,
        onChanged: _changed,
        onSave: _save,
        onDismiss: _dismiss,
      );
    }
    if (reading == null) return _AddCount(onAdd: _openEditor);
    return _Progress(
      reading: reading,
      growth: data.growth,
      history: data.history,
    );
  }
}

/// The question: the title with "Not now", why, the field beside a white
/// Save, where to find the number, and when "Not now" asks again. A failed
/// save keeps the number and shows only the question, the field and the
/// alert (LandingRoadmapStates "Could not save").
class _Ask extends StatelessWidget {
  const _Ask({
    required this.draft,
    required this.placeholder,
    required this.editing,
    required this.busy,
    required this.invalid,
    required this.failure,
    required this.refused,
    required this.onChanged,
    required this.onSave,
    required this.onDismiss,
  });

  final TextEditingController draft;
  final String placeholder;
  final bool editing;
  final bool busy;
  final bool invalid;
  final String? failure;
  final bool refused;
  final VoidCallback onChanged;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final bool failed = !invalid && failure != null;
    final String? alert = invalid
        ? connectionRangeMessage
        : failed
        ? (refused
              ? failure!
              : 'Could not save that. Your number is still here.')
        : null;
    final String saveLabel = busy
        ? 'Saving…'
        : failed && !refused
        ? 'Try again'
        : 'Save';

    return LandingPanel(
      child: Semantics(
        container: true,
        label: 'Connections check-in',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        _question,
                        style: LandingType.display(20, em: -0.02, height: 1.2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // On the title line, like a close control, pulled up and
                  // out so its 44px hit area lines up with the words.
                  Transform.translate(
                    offset: const Offset(8, -10),
                    child: _TextButton(
                      label: editing ? 'Cancel' : 'Not now',
                      onTap: onDismiss,
                    ),
                  ),
                ],
              ),
              if (!failed) ...<Widget>[
                const SizedBox(height: 12),
                Text('$_why One number a week is enough.', style: _note),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _CountField(
                      controller: draft,
                      placeholder: placeholder,
                      error: alert != null,
                      busy: busy,
                      onChanged: onChanged,
                      onSubmitted: onSave,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Solid white even with the field empty (the board): an
                  // empty Save is answered with the alert.
                  PrimaryButton(
                    label: saveLabel,
                    size: LandingButtonSize.lg,
                    onPressed: () {
                      if (!busy) onSave();
                    },
                  ),
                ],
              ),
              if (alert != null) ...<Widget>[
                const SizedBox(height: 12),
                _Alert(alert),
              ],
              if (!failed) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _whereToFind,
                  style: LandingType.body(
                    13,
                    height: 1.65,
                    color: LandingColors.ink62,
                  ),
                ),
              ],
              if (alert == null && !editing) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  'Not now asks again in '
                  '${ConnectionPromptSnooze.length.inDays} days.',
                  style: LandingType.mono(
                    12,
                    lineHeight: 18,
                    color: LandingColors.ink55,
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

/// The count field (the board's): 52px, a glass fill and line, a red 2px edge
/// while something is wrong. Digits only, so "1,240" pasted from LinkedIn
/// lands as 1240 instead of a number the Save cannot read.
class _CountField extends StatelessWidget {
  const _CountField({
    required this.controller,
    required this.placeholder,
    required this.error,
    required this.busy,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String placeholder;
  final bool error;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: error ? 17 : 18),
      decoration: BoxDecoration(
        color: LandingColors.glass,
        borderRadius: BorderRadius.circular(LandingSize.fieldRadius),
        border: Border.all(
          color: error ? LandingColors.red : LandingColors.glassLine,
          width: error ? 2 : 1,
        ),
      ),
      child: Semantics(
        label: _question,
        child: TextField(
          controller: controller,
          readOnly: busy,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          textInputAction: TextInputAction.done,
          cursorColor: LandingColors.white,
          style: LandingType.body(16, height: 1.25),
          onChanged: (_) => onChanged(),
          onSubmitted: (_) {
            if (!busy) onSubmitted();
          },
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            hintText: placeholder,
            hintStyle: LandingType.body(
              16,
              height: 1.25,
              color: LandingColors.ink55,
            ),
          ),
        ),
      ),
    );
  }
}

/// A red alert mark and the sentence, said at once to a screen reader.
class _Alert extends StatelessWidget {
  const _Alert(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Row(
      children: <Widget>[
        const LandingIcon(
          LandingIcons.alert,
          size: 16,
          color: LandingColors.red,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(message, style: LandingType.body(14, height: 1.5)),
        ),
      ],
    ),
  );
}

/// "Not now" / "Cancel": words only, in a 44px hit area.
class _TextButton extends StatelessWidget {
  const _TextButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LandingPressable(
    onTap: onTap,
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: LandingSize.hit),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      child: Text(
        label,
        style: LandingType.body(
          15,
          weight: FontWeight.w600,
          height: 1.2,
          color: pressed ? LandingColors.white : LandingColors.ink62,
        ),
      ),
    ),
  );
}

/// Snoozed before ever answering: one ghost pill and why, rather than nothing.
class _AddCount extends StatelessWidget {
  const _AddCount({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => LandingPanel(
    child: Semantics(
      container: true,
      label: 'Connections',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GhostButton(label: 'Add your connection count', onPressed: onAdd),
            const SizedBox(height: 12),
            Text(_why, style: _note),
          ],
        ),
      ),
    ),
  );
}

/// What the number bought: the count, the graph and how it moved — and no
/// Update button (owner, 25 Nov 2026).
class _Progress extends StatelessWidget {
  const _Progress({
    required this.reading,
    required this.growth,
    required this.history,
  });

  final ConnectionReading reading;
  final ConnectionGrowth? growth;
  final List<ConnectionReading> history;

  @override
  Widget build(BuildContext context) {
    final ConnectionGrowth? g = growth;
    final bool hasGrowth = g != null && g.readings > 1;

    return LandingPanel(
      child: Semantics(
        container: true,
        label: 'Connections',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 10,
                children: <Widget>[
                  Text(
                    _grouped(reading.count),
                    style: LandingType.display(44, em: -0.04, height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      'connections',
                      style: LandingType.body(
                        17,
                        height: 1.2,
                        color: LandingColors.ink62,
                      ),
                    ),
                  ),
                ],
              ),
              // Spaced by time; draws nothing with fewer than two readings.
              if (history.length >= 2) ...<Widget>[
                const SizedBox(height: 12),
                ConnectionSeriesChart(readings: history),
              ],
              const SizedBox(height: 12),
              if (hasGrowth)
                Text.rich(
                  _movement(g),
                  style: LandingType.body(
                    16,
                    height: 1.7,
                    color: LandingColors.ink62,
                  ),
                )
              else ...<Widget>[
                Text(
                  'Last updated ${_weekdayDate(reading.measuredAt)}',
                  style: LandingType.mono(
                    13,
                    lineHeight: 18,
                    color: LandingColors.ink62,
                  ),
                ),
                const SizedBox(height: 12),
                CustomPaint(
                  painter: const _DashedBox(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Text(
                      'First reading — growth shows from next week.',
                      style: LandingType.body(
                        15,
                        height: 1.6,
                        color: LandingColors.ink88,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(_why, style: _note),
            ],
          ),
        ),
      ),
    );
  }

  /// "+12 this week · +40 since 1 Oct", or when it was last updated.
  TextSpan _movement(ConnectionGrowth g) {
    // Null when the latest reading is a week old or more: nothing was
    // measured this week, so say when it was, not "no change".
    final int? week = g.week;
    final TextSpan lead = week == null
        ? TextSpan(text: 'Last updated ${_shortDate(reading.measuredAt)}')
        : TextSpan(
            text: week == 0
                ? 'No change this week'
                : '${_signed(week)} this week',
            // A rise in white; a drop or no change said plainly.
            style: week > 0
                ? const TextStyle(
                    color: LandingColors.white,
                    fontWeight: FontWeight.w700,
                  )
                : const TextStyle(
                    color: LandingColors.ink88,
                    fontWeight: FontWeight.w600,
                  ),
          );

    return TextSpan(
      children: <InlineSpan>[
        lead,
        const TextSpan(text: ' · '),
        TextSpan(
          text:
              '${g.sinceFirst == 0 ? 'no change' : _signed(g.sinceFirst)} '
              'since ${_shortDate(g.firstMeasuredAt)}',
        ),
      ],
    );
  }
}

/// A 1px dashed ghost-line box with 20px corners (CSS `border-dashed`).
class _DashedBox extends CustomPainter {
  const _DashedBox();

  @override
  void paint(Canvas canvas, Size size) {
    final Path outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(20),
        ),
      );
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = LandingColors.ghostLine;
    for (final PathMetric m in outline.computeMetrics()) {
      for (double d = 0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, d + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => false;
}

final TextStyle _note = LandingType.body(
  14,
  height: 1.7,
  color: LandingColors.ink62,
);

/// `1,240` — grouped as the web's `toLocaleString('en-US')` groups it.
String _grouped(int n) => NumberFormat.decimalPattern('en_US').format(n);

/// `+12` / `−3`, with a real minus sign, as the web writes it.
String _signed(int n) {
  if (n > 0) return '+${_grouped(n)}';
  if (n < 0) return '−${_grouped(n.abs())}';
  return '0';
}

/// `12 Nov`, in the device's time zone — the web's `en-GB` day and short
/// month. An unreadable date says nothing rather than something wrong.
String _shortDate(String iso) {
  final DateTime? at = DateTime.tryParse(iso);
  if (at == null) return '';
  return DateFormat('d MMM', 'en_US').format(at.toLocal());
}

/// `Tue 24 Nov` — the web's `en-GB` weekday, day and short month.
String _weekdayDate(String iso) {
  final DateTime? at = DateTime.tryParse(iso);
  if (at == null) return '';
  return DateFormat('EEE d MMM', 'en_US').format(at.toLocal());
}
