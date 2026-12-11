import 'package:active_ecommerce_flutter/screens/ContactUs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('support hours: Mon–Sat 11 AM to 7 PM', () {
    // 14 Dec 2026 is a Monday, 20 Dec 2026 a Sunday.
    expect(SupportContact.isOpen(DateTime(2026, 12, 14, 10, 59)), isFalse);
    expect(SupportContact.isOpen(DateTime(2026, 12, 14, 11, 0)), isTrue);
    expect(SupportContact.isOpen(DateTime(2026, 12, 19, 18, 59)), isTrue);
    expect(SupportContact.isOpen(DateTime(2026, 12, 19, 19, 0)), isFalse);
    expect(SupportContact.isOpen(DateTime(2026, 12, 20, 13, 0)), isFalse);
  });

  test('call and WhatsApp use the one support number', () {
    expect(SupportContact.callUri().toString(), 'tel:+919099003535');
    expect(SupportContact.whatsAppUri().host, 'wa.me');
    expect(SupportContact.whatsAppUri().path, '/919099003535');
  });

  for (final scale in [1.0, 1.4]) {
    testWidgets('fits a narrow phone, no email (text scale $scale)',
        (tester) async {
      tester.view.physicalSize = const Size(640, 1400); // 320dp wide
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: ContactUsScreen(now: DateTime(2026, 12, 20, 13)), // Sunday
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('+91 90990 03535'), findsOneWidget);
      expect(find.text('Closed now'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
      expect(find.textContaining('Mail'), findsNothing);
    });
  }
}
