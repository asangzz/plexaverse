import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plexaverse/features/settings/presentation/widgets/billing_focus.dart';

void main() {
  test('a notice’s section word names the card', () {
    expect(BillingFocus.parse('debit'), BillingFocus.debit);
    expect(BillingFocus.parse('#invoices'), BillingFocus.invoices);
    expect(BillingFocus.parse('GST'), BillingFocus.gst);
    expect(BillingFocus.parse('billing'), isNull);
    expect(BillingFocus.parse(null), isNull);
  });

  testWidgets('the card a notice was about is marked and scrolled to', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // One child, as Plan & billing's list holds the whole section.
          body: ListView(
            children: <Widget>[
              Column(
                children: <Widget>[
                  const SizedBox(height: 2000),
                  const BillingNoticeAnchor(active: false, child: Text('Plan')),
                  const BillingNoticeAnchor(
                    active: true,
                    child: Text('Invoices'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('From your notice'), findsOneWidget);
    // Scrolled to: the marked card is on screen.
    expect(tester.getTopLeft(find.text('Invoices')).dy, lessThan(800));
  });
}
