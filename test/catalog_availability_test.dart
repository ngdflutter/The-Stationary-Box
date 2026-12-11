import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/catalog_availability.dart';
import 'package:active_ecommerce_flutter/helpers/html_entities.dart';
import 'package:active_ecommerce_flutter/data_model/category_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Live server reply shapes: paginated product lists with meta.total.
  http.Response products(int total) => http.Response(
      jsonEncode({
        'data': List.generate(total.clamp(0, 10), (i) => {'id': i}),
        'meta': {'total': total},
      }),
      200);

  late List<String> asked;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CatalogAvailability.debugReset();
    clearApiCache();
    asked = [];
    debugSetApiHttpClient(MockClient((req) async {
      asked.add(req.url.path);
      if (req.url.path.endsWith('/products/brand/3')) return products(0);
      if (req.url.path.endsWith('/products/brand/8')) return products(7);
      if (req.url.path.endsWith('/products/brand/14')) return products(16);
      if (req.url.path.endsWith('/products/brand/99')) {
        return http.Response('<html>Server Error</html>', 500);
      }
      return products(0);
    }));
  });

  test('empty brands are hidden, order kept', () async {
    final kept = await CatalogAvailability.brandsWithProducts(
        [3, 8, 10, 14], (id) => id);
    expect(kept, [8, 14]);
  });

  test('a failed check never hides a brand', () async {
    final kept =
        await CatalogAvailability.brandsWithProducts([99, 3], (id) => id);
    expect(kept, [99]);
  });

  test('answers are remembered: second time needs no network', () async {
    await CatalogAvailability.brandsWithProducts([3, 8], (id) => id);
    await Future<void>.delayed(const Duration(seconds: 1)); // saved
    asked.clear();
    CatalogAvailability.debugReset(); // as if the app was reopened
    final kept =
        await CatalogAvailability.brandsWithProducts([3, 8], (id) => id);
    expect(kept, [8]);
    expect(asked, isEmpty);
  });

  test('reply parsing', () {
    expect(CatalogAvailability.parseHasProducts(200, '{"data":[],"meta":{"total":0}}'), false);
    expect(CatalogAvailability.parseHasProducts(200, '{"data":[{}],"meta":{"total":5}}'), true);
    expect(CatalogAvailability.parseHasProducts(200, '{"data":[]}'), false);
    expect(CatalogAvailability.parseHasProducts(500, 'x'), isNull);
    expect(CatalogAvailability.parseHasProducts(200, '<html>'), isNull);
  });

  test('a list can show at once, before every item is checked', () async {
    String path(int id) => CatalogAvailability.brandPath(id);
    // Nothing known yet: everything shows straight away, no network.
    expect(await CatalogAvailability.knownWithProducts([3, 8], path), [3, 8]);
    expect(asked, isEmpty);
    await CatalogAvailability.withProducts([3, 8], path);
    // Now brand 3 is known to be empty.
    expect(await CatalogAvailability.knownWithProducts([3, 8], path), [8]);
  });

  test('HTML-escaped names are shown as plain text', () {
    expect(decodeHtmlEntities('PIN &amp; CLIP'), 'PIN & CLIP');
    expect(decodeHtmlEntities('GLUE GUN &amp; STICK'), 'GLUE GUN & STICK');
    expect(decodeHtmlEntities('A &#38; B &quot;C&quot;'), 'A & B "C"');
    expect(decodeHtmlEntities('Plain'), 'Plain');
    expect(Category.fromJson({'id': 1, 'name': 'PIN &amp; CLIP', 'links': {'products': '', 'sub_categories': ''}}).name,
        'PIN & CLIP');
  });
}
