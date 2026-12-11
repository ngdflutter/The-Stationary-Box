import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screens/order_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:one_context/one_context.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3)]) {
    testWidgets('Sort, Date, Amount all visible at ${width.toInt()}dp '
        '(text x$scale), no Payment filter', (tester) async {
      SharedPreferences.setMockInitialValues({});
      is_logged_in.$ = true;
      user_id.$ = 5;
      tester.view.physicalSize = Size(width * 2, 1500);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      debugSetApiHttpClient(MockClient((req) async => http.Response.bytes(
          utf8.encode(jsonEncode({
            'data': [
              {
                'id': 1,
                'code': '20261211-16193959',
                'payment_type': 'cash_on_delivery',
                'payment_status': 'unpaid',
                'delivery_status': 'pending',
                'delivery_status_string': 'Order Placed',
                'grand_total': '₹2,099.00',
                'date': '11-12-2026',
                'links': {'details': ''},
              }
            ],
            'links': {},
            'meta': {'total': 1, 'current_page': 1, 'last_page': 1},
          })),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'})));

      await tester.pumpWidget(ResponsiveSizer(
        builder: (context, o, t) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorKey: OneContext().navigator.key,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: OneContext().builder(context, child),
          ),
          home: OrderList(),
        ),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      final screen = tester.view.physicalSize.width / 2;
      for (final label in ['Sort', 'Date', 'Amount']) {
        final f = find.text(label);
        expect(f, findsOneWidget, reason: label);
        final r = tester.getRect(f);
        expect(r.left >= 0 && r.right <= screen, isTrue,
            reason: '$label is on screen');
      }
      expect(find.text('Payment'), findsNothing);
      expect(find.text('20261211-16193959', findRichText: true),
          findsNothing); // shown as "Order …" in the card
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
