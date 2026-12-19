import 'package:flutter/material.dart';

import '../../../../../core/ui/landing/landing_kit.dart';

/// The words waiting to fill the blanks: the answers and three that fit
/// nowhere, in the server's order — shuffled once for the day, so a re-read
/// shows the same bank. A port of the web's word bank: 44px pills, white/16
/// edge on white/6.
///
/// A word in a blank stays in its place here, dimmed and struck through, so
/// the bank never reflows under the learner's thumb.
class WordBank extends StatelessWidget {
  const WordBank({
    required this.bank,
    required this.used,
    required this.onPick,
    super.key,
  });

  final List<String> bank;

  /// The indexes already in a blank.
  final Set<int> used;

  /// Null while nothing may move — a verdict is up or a submission is out.
  final ValueChanged<int>? onPick;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Word bank',
      container: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (int i = 0; i < bank.length; i++)
              _Chip(
                word: bank[i],
                used: used.contains(i),
                onTap: onPick == null || used.contains(i)
                    ? null
                    : () => onPick!(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.word, required this.used, required this.onTap});

  final String word;
  final bool used;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: word,
      excludeSemantics: true,
      child: LandingPressable(
        onTap: onTap,
        isButton: false,
        builder: (BuildContext context, bool pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: LandingSize.hit),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: used
                ? const Color(0x00000000)
                : (pressed ? LandingColors.ghostHover : LandingColors.glass),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: used ? LandingColors.hairline : LandingColors.ghostLine,
            ),
          ),
          child: Text(
            word,
            style:
                LandingType.body(
                  16,
                  weight: FontWeight.w600,
                  height: 1.4,
                  color: used ? const Color(0x59FFFFFF) : LandingColors.white,
                ).copyWith(
                  decoration: used ? TextDecoration.lineThrough : null,
                  decorationColor: const Color(0x4DFFFFFF),
                ),
          ),
        ),
      ),
    );
  }
}
