import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/screens/profile.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  test('counts: two digits, 99+ above 99', () {
    expect(formatProfileCount(0), '00');
    expect(formatProfileCount(null), '00');
    expect(formatProfileCount(7), '07');
    expect(formatProfileCount(99), '99');
    expect(formatProfileCount(100), '99+');
    expect(formatProfileCount(123456), '99+');
  });

  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  for (final scale in [1.0, 1.3]) {
    testWidgets('huge counts fit on a small phone (text scale $scale)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(720, 1280); // 360dp wide
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      is_logged_in.$ = true;
      access_token.$ = 'tok';
      user_id.$ = 5;
      user_name.$ = 'Pooja';
      user_phone.$ = '+919824280833';
      user_email.$ = '';

      debugSetApiHttpClient(MockClient((req) async {
        if (req.url.path.contains('/profile/counters')) {
          return http.Response(
              jsonEncode({
                'cart_item_count': 1500,
                'wishlist_item_count': 120,
                'order_count': 99,
              }),
              200);
        }
        return http.Response(jsonEncode({'data': [], 'success': true}), 200);
      }));

      await tester.pumpWidget(ResponsiveSizer(
        builder: (context, orientation, type) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Profile(),
        ),
      ));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Overflows would have been reported as exceptions by now.
      expect(tester.takeException(), isNull);
      expect(find.text('99+'), findsNWidgets(2)); // cart 1500, wishlist 120
      expect(find.text('99'), findsOneWidget); // orders
      expect(find.text('1500'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
