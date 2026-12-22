import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every piece of text on screen that is drawn in Flutter's "no Material
/// above this Text" fallback — the debug style with the yellow double
/// underline (WidgetsApp's error text style). On a phone that is the
/// underlined labels the dock showed on menu pages (22 Dec 2026).
List<String> textsWithoutMaterial(WidgetTester tester) {
  final List<String> found = <String>[];
  for (final RenderObject r in tester.allRenderObjects) {
    if (r is! RenderParagraph) continue;
    final TextStyle? style = r.text.style;
    if (style?.decoration == TextDecoration.underline &&
        style?.decorationColor == const Color(0xFFFFFF00) &&
        style?.decorationStyle == TextDecorationStyle.double) {
      found.add(r.text.toPlainText());
    }
  }
  return found;
}
