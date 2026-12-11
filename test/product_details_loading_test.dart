import 'dart:async';

import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screens/product_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  // Narrow, typical and wide phones (logical width in dp).
  for (final width in [320.0, 360.0, 411.0]) {
    testWidgets('loading placeholders fit at ${width.toInt()}dp',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(width * 2, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      // The server never answers, so the page stays on its placeholders.
      final never = Completer<http.Response>();
      debugSetApiHttpClient(MockClient((_) => never.future));

      await tester.pumpWidget(ResponsiveSizer(
        builder: (context, orientation, type) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetails(id: 1),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));

      // Scroll through the whole page so every placeholder gets laid out.
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -400),
            warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 40)); // let timeouts fire
      tester.takeException();
    });
  }
}
