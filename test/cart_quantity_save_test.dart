import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screens/cart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  late int serverQuantity;
  late List<String> processBodies;
  late bool processFails;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    is_logged_in.$ = true;
    access_token.$ = 'tok';
    user_id.$ = 5;
    serverQuantity = 1;
    processBodies = [];
    processFails = false;
    debugSetApiHttpClient(MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/carts/process')) {
        processBodies.add(req.body);
        if (processFails) {
          return http.Response(
              jsonEncode({'result': false, 'message': 'Out of stock'}), 200);
        }
        final q = jsonDecode(req.body)['cart_quantities'] as String;
        serverQuantity = int.parse(q);
        return http.Response(
            jsonEncode({'result': true, 'message': 'Cart updated'}), 200);
      }
      if (path.endsWith('/carts/5')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode([
              {
                'name': 'The Stationery Box',
                'owner_id': 1,
                'cart_items': [
                  {
                    'id': 42,
                    'owner_id': 1,
                    'user_id': 5,
                    'product_id': 9,
                    'product_name': 'Liner Colour Pen',
                    'product_thumbnail_image': '',
                    'variation': '',
                    'price': 25,
                    'currency_symbol': '₹',
                    'tax': 0,
                    'shipping_cost': 0,
                    'quantity': serverQuantity,
                    'lower_limit': 1,
                    'upper_limit': 100,
                  }
                ]
              }
            ])),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }
      return http.Response(jsonEncode({'data': []}), 200);
    }));
  });

  Future<void> openCart(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ResponsiveSizer(
      builder: (context, orientation, type) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Cart(),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('quick + taps are saved as one request with the final count',
      (tester) async {
    await openCart(tester);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('UPDATE CART'), findsNothing);

    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('7'), findsOneWidget);
    expect(processBodies, isEmpty); // still waiting for the last tap

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(processBodies.length, 1);
    expect(jsonDecode(processBodies.single),
        {'cart_ids': '42', 'cart_quantities': '7'});
    expect(serverQuantity, 7);
    expect(find.text('Saved'), findsOneWidget);

    // Opening the cart again shows the saved count.
    await close(tester);
    await openCart(tester);
    expect(find.text('7'), findsOneWidget);
    await close(tester);
  });

  testWidgets('leaving the cart right after a tap still saves it',
      (tester) async {
    await openCart(tester);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump(const Duration(milliseconds: 50));
    await close(tester); // gone before the save delay
    expect(serverQuantity, 2);
  });

  testWidgets('failed save shows the reason and the server count',
      (tester) async {
    processFails = true;
    await openCart(tester);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // back to what the server has
    await close(tester);
  });
}
