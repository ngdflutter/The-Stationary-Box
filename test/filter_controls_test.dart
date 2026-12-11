import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/catalog_availability.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screens/filter.dart';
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

  for (final (mode, labels) in [
    ('product', ['Filter', 'Sort']),
    ('brands', ['Brands']),
  ]) {
    testWidgets('$mode list: top buttons are full-height pills',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      CatalogAvailability.debugReset();
      clearApiCache();
      tester.view.physicalSize = const Size(960, 2000); // 320dp phone
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      debugSetApiHttpClient(MockClient((req) async => http.Response(
          '{"data":[],"meta":{"total":0,"current_page":1,"last_page":1},'
          '"success":true,"status":200}',
          200)));
      await tester.pumpWidget(ResponsiveSizer(
        builder: (context, o, t) => MaterialApp(
          navigatorKey: OneContext().navigator.key,
          builder: OneContext().builder,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Filter(selected_filter: mode),
        ),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      for (final label in labels) {
        final button = find
            .ancestor(of: find.text(label).first, matching: find.byType(InkWell))
            .first;
        expect(tester.getSize(button).height, greaterThanOrEqualTo(42),
            reason: '$label button height');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
