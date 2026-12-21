import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/compose/domain/company_poster_style.dart';
import 'package:plexaverse/features/compose/presentation/widgets/company_poster_style_picker.dart';

void main() {
  test('the nine styles are the web’s ids, in its order', () {
    expect(companyPosterStyles.map((CompanyPosterStyle s) => s.id), <String>[
      'professional',
      'product',
      'offer',
      'launch',
      'minimal',
      'bold',
      'illustration',
      'anime',
      'pixel',
    ]);
  });

  testWidgets(
    'picking a style says what it looks like; picking it again clears it',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1200) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      String? value;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (BuildContext context, StateSetter set) =>
                  CompanyPosterStylePicker(
                    value: value,
                    onChanged: (String? v) => set(() => value = v),
                  ),
            ),
          ),
        ),
      );
      expect(find.text('Poster style'), findsOneWidget);
      expect(
        find.text('Your page’s saved style. Pick another for this poster.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Anime'));
      await tester.pump();
      expect(value, 'anime');
      expect(find.text('Anime-style characters and scenes.'), findsOneWidget);
      await tester.tap(find.text('Anime'));
      await tester.pump();
      expect(value, isNull);
    },
  );
}
