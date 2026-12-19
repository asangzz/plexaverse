import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';
import '../../../domain/contest_repository.dart';
import 'comment_words.dart';

/// The comment, whole, with its blanks where they fall — so each word is
/// chosen in context. A port of the blanks in the web's `CommentLevel.tsx`.
///
/// A blank is dashed while empty, blue once filled, and after a check green
/// when right or red with "→ the right word" when wrong — the web's
/// `slotBase`: at least 88 × 44, 14px corners, a 2px edge. Tapping a filled
/// blank sends its word back to the bank.
class BlankComment extends StatelessWidget {
  const BlankComment({
    required this.parts,
    required this.words,
    this.verdicts,
    this.onTakeBack,
    super.key,
  });

  final List<CommentPart> parts;

  /// The word in each blank, by slot; null is empty.
  final List<String?> words;

  /// The last submission's verdict for each blank, while it is up.
  final List<CommentBlank>? verdicts;

  /// Null while nothing may move — a verdict is up or a submission is out.
  final ValueChanged<int>? onTakeBack;

  Widget _blank(int slot) {
    final String? word = slot < words.length ? words[slot] : null;
    final CommentBlank? v = verdicts != null && slot < verdicts!.length
        ? verdicts![slot]
        : null;
    return _Blank(
      n: slot + 1,
      word: word,
      look: switch (v) {
        CommentBlank(correct: true) => _Look.right,
        CommentBlank() => _Look.wrong,
        null => word == null ? _Look.empty : _Look.filled,
      },
      answer: v?.answer,
      onTap: onTakeBack == null ? null : () => onTakeBack!(slot),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle style = LandingType.body(
      18,
      height: 2.4,
      color: LandingColors.ink88,
    );
    return Semantics(
      label: 'The comment',
      container: true,
      child: Text.rich(
        TextSpan(
          style: style,
          children: <InlineSpan>[
            for (final CommentPart part in parts)
              switch (part) {
                CommentText(:final String text) => TextSpan(text: text),
                CommentSlot(:final int slot) => WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _blank(slot),
                ),
              },
          ],
        ),
      ),
    );
  }
}

/// The finished comment, its filled words drawn in green over the sentence.
/// A screen reader hears the plain sentence — the one that is copied.
class FinishedComment extends StatelessWidget {
  const FinishedComment({
    required this.parts,
    required this.answers,
    required this.comment,
    super.key,
  });

  final List<CommentPart> parts;
  final List<String> answers;
  final String comment;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: comment,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: LandingType.body(16, height: 2),
          children: <InlineSpan>[
            for (final CommentPart part in parts)
              switch (part) {
                CommentText(:final String text) => TextSpan(text: text),
                CommentSlot(:final int slot) => WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _Blank(
                    n: slot + 1,
                    word: slot < answers.length ? answers[slot] : null,
                    // The server's own answers, so drawn as right.
                    look: _Look.right,
                    fontSize: 16,
                  ),
                ),
              },
          ],
        ),
      ),
    );
  }
}

/// How a blank is drawn. A verdict picks right or wrong, and only the
/// server's reply gives one.
enum _Look { empty, filled, right, wrong }

/// The web's `#00DC82`, a right blank.
const Color _green = LandingColors.live;

/// The comment's blue for a filled blank — the web's `#5761EB`.
const Color _filled = Color(0xFF5761EB);

/// Tailwind's `red-400`, the web's wrong blank.
const Color _red = Color(0xFFF87171);

/// The right word beside a wrong one.
const Color _answer = Color(0xFF8DF0C4);

class _Blank extends StatelessWidget {
  const _Blank({
    required this.n,
    required this.word,
    required this.look,
    this.answer,
    this.onTap,
    this.fontSize = 18,
  });

  /// 1-based, for the label.
  final int n;
  final String? word;
  final _Look look;

  /// The right word, beside a wrong one.
  final String? answer;
  final VoidCallback? onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final String? w = word;
    final (Color border, Color fill) = switch (look) {
      _Look.right => (_green, _green.withValues(alpha: 0.10)),
      _Look.wrong => (
        _red.withValues(alpha: 0.70),
        _red.withValues(alpha: 0.10),
      ),
      _Look.filled => (_filled, _filled.withValues(alpha: 0.15)),
      _Look.empty => (const Color(0x4DFFFFFF), const Color(0x00000000)),
    };
    final String label = switch (look) {
      _Look.right => 'Blank $n: $w, right',
      _Look.wrong => 'Blank $n: $w, wrong, the right word is $answer',
      _Look.filled => 'Blank $n: $w',
      _Look.empty => 'Blank $n',
    };
    final bool graded = look == _Look.right || look == _Look.wrong;
    final TextStyle text = LandingType.body(
      fontSize,
      height: 1.4,
      weight: graded ? FontWeight.w600 : FontWeight.w500,
    );

    Widget box = Container(
      constraints: const BoxConstraints(
        minWidth: 88,
        minHeight: LandingSize.hit,
      ),
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: look == _Look.empty
            ? null
            : Border.all(color: border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Flexible(child: Text(w ?? ' ', style: text)),
          if (look == _Look.wrong && answer != null) ...<Widget>[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '→ $answer',
                style: LandingType.body(
                  13,
                  weight: FontWeight.w700,
                  height: 1.4,
                  color: _answer,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (look == _Look.empty) {
      // Dashed while empty: a gap waiting for a word, not a box holding one.
      box = CustomPaint(
        foregroundPainter: _DashedOutline(color: border, radius: 14),
        child: box,
      );
    }
    final bool canTap = onTap != null && w != null;
    return Semantics(
      button: true,
      enabled: canTap,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canTap ? onTap : null,
        child: box,
      ),
    );
  }
}

/// A 2px dashed rounded outline, inset by the blank's margin.
class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // The container's margin sits inside the painted box; the outline
    // follows the decoration, not the margin.
    final Rect box = Rect.fromLTRB(
      4 + 1,
      4 + 1,
      size.width - 4 - 1,
      size.height - 4 - 1,
    );
    final Path outline = Path()
      ..addRRect(RRect.fromRectAndRadius(box, Radius.circular(radius)));
    const double dash = 5;
    const double space = 4;
    for (final PathMetric metric in outline.computeMetrics()) {
      double at = 0;
      while (at < metric.length) {
        canvas.drawPath(metric.extractPath(at, at + dash), paint);
        at += dash + space;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) =>
      old.color != color || old.radius != radius;
}
