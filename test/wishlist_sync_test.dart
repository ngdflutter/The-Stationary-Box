import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/helpers/wishlist_store.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  late Set<int> serverLiked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    is_logged_in.$ = true;
    access_token.$ = 'tok';
    user_id.$ = 5;
    WishlistStore.clear();
    serverLiked = {7};
    debugSetApiHttpClient(MockClient((req) async {
      final path = req.url.path;
      final id = int.tryParse(req.url.queryParameters['product_id'] ?? '');
      if (path.endsWith('/wishlists/5')) {
        return http.Response(
            jsonEncode({
              'data': [
                for (final p in serverLiked)
                  {'id': 100 + p, 'product': {'id': p, 'name': 'P$p'}}
              ],
              'success': true,
              'status': 200,
            }),
            200);
      }
      if (path.endsWith('/wishlists-add-product')) {
        serverLiked.add(id!);
        return http.Response(
            jsonEncode({'message': 'Added', 'is_in_wishlist': true}), 200);
      }
      if (path.endsWith('/wishlists-remove-product')) {
        serverLiked.remove(id!);
        return http.Response(
            jsonEncode({'message': 'Removed', 'is_in_wishlist': false}), 200);
      }
      return http.Response('{}', 200);
    }));
  });

  Widget cards() => ResponsiveSizer(
        builder: (context, o, t) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(children: [
              for (final id in [7, 8])
                Expanded(
                  child: SizedBox(
                    height: 330,
                    child: ProductCard(
                        id: id,
                        name: 'Sticker $id',
                        image: '',
                        main_price: '₹50.00',
                        showWishlistButton: true),
                  ),
                ),
            ]),
          ),
        ),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('cards show hearts already liked on the server',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(cards());
    await settle(tester);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget); // id 7
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
  });

  testWidgets('a like made elsewhere (e.g. product page) shows on the card',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(cards());
    await settle(tester);

    WishlistStore.set(8, true); // what the product page does after liking
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));

    WishlistStore.set(7, false);
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
  });

  testWidgets('liking on a card updates the shared wishlist',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(cards());
    await settle(tester);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await settle(tester);
    expect(serverLiked, {7, 8});
    expect(WishlistStore.contains(8), isTrue); // product page reads this
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 3)); // toast timers
  });

  test('signing out forgets the likes', () {
    WishlistStore.set(9, true);
    WishlistStore.clear();
    expect(WishlistStore.contains(9), isFalse);
  });
}
