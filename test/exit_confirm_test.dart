import 'package:active_ecommerce_flutter/helpers/api_client.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:one_context/one_context.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

void main() {
  setUpAll(() => SharedValue.wrapApp(const SizedBox()));

  late List<String> systemCalls;

  Future<void> pumpMain(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    is_logged_in.$ = false;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    debugSetApiHttpClient(MockClient((req) async => http.Response(
        '{"data":[],"success":true,"status":200,"meta":{"total":0}}', 200)));
    systemCalls = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      systemCalls.add(call.method);
      return null;
    });
    await tester.pumpWidget(ResponsiveSizer(
      builder: (context, o, t) => MaterialApp(
        navigatorKey: OneContext().navigator.key,
        builder: OneContext().builder,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Main(),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('back on Home asks first; Stay keeps the app open',
      (tester) async {
    await pumpMain(tester);
    await back(tester);
    expect(find.text('Leaving so soon?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Leaving so soon?'), findsNothing);
    expect(systemCalls, isNot(contains('SystemNavigator.pop')));
    await finish(tester);
  });

  testWidgets('Exit closes the app', (tester) async {
    await pumpMain(tester);
    await back(tester);
    await tester.tap(find.text('Exit'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(systemCalls, contains('SystemNavigator.pop'));
    await finish(tester);
  });

  testWidgets('back on another tab goes to Home, no dialog', (tester) async {
    await pumpMain(tester);
    await tester.tap(find.text('Brands').last);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await back(tester);
    expect(find.text('Leaving so soon?'), findsNothing);
    expect(find.text('THE STATIONERY BOX'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('back with the side menu open just closes the menu',
      (tester) async {
    await pumpMain(tester);
    final scaffold = tester
        .stateList<ScaffoldState>(find.byType(Scaffold))
        .firstWhere((s) => s.hasDrawer);
    scaffold.openDrawer();
    await tester.pump(const Duration(milliseconds: 400));
    expect(scaffold.isDrawerOpen, isTrue);
    await back(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(scaffold.isDrawerOpen, isFalse);
    expect(find.text('Leaving so soon?'), findsNothing);
    await finish(tester);
  });
}
