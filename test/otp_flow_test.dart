// End-to-end tests of the sign-in (Firebase) and Create account (server OTP)
// flows, driven through the real screens. Only the network and Firebase are
// faked, using the exact JSON shapes the live server returns, so these run
// without sending a single SMS.

import 'dart:convert';

import 'package:active_ecommerce_flutter/helpers/api_client.dart' as api;
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/screen_sections/newlogin.dart';
import 'package:active_ecommerce_flutter/screen_sections/newotpscreen.dart';
import 'package:active_ecommerce_flutter/screen_sections/newregisterpage.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/services/firebase_otp_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

/// Records every request and answers from [routes] (path suffix -> reply).
class FakeServer {
  final List<http.Request> requests = [];
  final Map<String, http.Response Function(http.Request)> routes = {};

  http.Client get client => MockClient((request) async {
        requests.add(request);
        for (final entry in routes.entries) {
          if (request.url.path.endsWith(entry.key)) return entry.value(request);
        }
        // Everything else (home screen data after login): an empty list.
        return http.Response(
            jsonEncode({
              'data': [],
              'success': true,
              'result': true,
              'meta': {'total': 0, 'current_page': 1, 'last_page': 1},
            }),
            200,
            headers: {'content-type': 'application/json'});
      });

  List<http.Request> to(String pathSuffix) =>
      requests.where((r) => r.url.path.endsWith(pathSuffix)).toList();
}

http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body), status,
    headers: {'content-type': 'application/json'});

/// Stands in for Firebase: sends "codes" and checks them without SMS.
class FakeOtpService extends FirebaseOtpService {
  FakeOtpService({required this.verifyResult, this.sendErrorCode});

  Map<String, dynamic> Function(String code) verifyResult;

  /// When set, sending fails the way Firebase does with this error code.
  final String? sendErrorCode;
  final List<String> sentTo = [];
  final List<String> verifiedCodes = [];

  @override
  Future<void> sendOtp(
    String phone, {
    required void Function() onCodeSent,
    required void Function(String message) onError,
    void Function(Map<String, dynamic>? backendResult)? onAutoVerified,
  }) async {
    sentTo.add(phone);
    if (sendErrorCode != null) {
      onError(FirebaseOtpService.sendErrorMessage(sendErrorCode!, 'raw'));
      return;
    }
    onCodeSent();
  }

  @override
  Future<Map<String, dynamic>> verifyOtpAndLogin(String smsCode) async {
    verifiedCodes.add(smsCode);
    return verifyResult(smsCode);
  }
}

Widget app(Widget home) => ResponsiveSizer(
      // SharedValue.wrapApp can only be mounted once per process, so it is
      // initialised once in setUpAll instead of in every test's tree.
      builder: (context, orientation, screenType) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void resetSession() {
  is_logged_in.$ = false;
  access_token.$ = '';
  user_id.$ = 0;
  user_name.$ = '';
  user_email.$ = '';
  user_phone.$ = '';
  avatar_original.$ = '';
}

/// Lets toasts expire and disposes the screens so no timer is left running.
Future<void> finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

/// A 360x800 phone screen, like the test devices.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text).last;
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeServer server;

  setUpAll(() {
    // Same as the app's runApp(SharedValue.wrapApp(...)).
    SharedValue.wrapApp(const SizedBox());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    resetSession();
    server = FakeServer();
    api.debugSetApiHttpClient(server.client);
  });

  // The live server's reply to a correct sign-up code, for a phone-only
  // account: no email and no avatar (null). This is what used to crash.
  Map<String, dynamic> signupVerified() => {
        'result': true,
        'message': 'Successfully logged in',
        'access_token': 'tok_signup_123',
        'token_type': 'Bearer',
        'expires_at': null,
        'user': {
          'id': 123,
          'type': 'customer',
          'name': 'Raj Stores',
          'email': null,
          'avatar': null,
          'avatar_original': null,
          'phone': '9876543210',
        },
      };

  // The live firebaseLogin endpoint's success reply shape.
  Map<String, dynamic> firebaseSignupOk() => {
        'result': true,
        'message': 'Successfully logged in',
        'access_token': 'tok_new_77',
        'user': {
          'id': 77,
          'name': 'Raj Stores',
          'email': null, // phone-only account
          'phone': '+919876543210',
          'avatar_original': null,
        },
      };

  group('Create account (Firebase OTP + captcha, same as Sign in)', () {
    Future<FakeOtpService> fillAndSubmit(WidgetTester tester,
        {Map<String, dynamic> Function(String)? result,
        String? sendErrorCode}) async {
      final service = FakeOtpService(
          verifyResult: result ?? (_) => firebaseSignupOk(),
          sendErrorCode: sendErrorCode);
      usePhoneScreen(tester);
      await tester.pumpWidget(app(NewRegisterpage(otpService: service)));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField).at(0), 'Raj Stores');
      await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
      await tapText(tester, 'Create account');
      await settle(tester);
      return service;
    }

    testWidgets('sends the OTP through Firebase and signs the new user in',
        (tester) async {
      final service = await fillAndSubmit(tester);

      // Firebase (with its captcha check) sent the code, not our server.
      expect(service.sentTo, ['+919876543210']);
      expect(server.to('/auth/signupOtp'), isEmpty);
      // The store name goes to the server with the Firebase sign-in.
      expect(service.accountName, 'Raj Stores');

      expect(find.text('Verify your number'), findsOneWidget);
      expect(find.textContaining('Code expires in 1'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '123456');
      await tapText(tester, 'Verify and continue');
      await settle(tester);

      expect(service.verifiedCodes, ['123456']);
      expect(is_logged_in.$, isTrue);
      expect(access_token.$, 'tok_new_77');
      expect(user_id.$, 77);
      expect(user_name.$, 'Raj Stores');
      expect(user_email.$, '');
      expect(find.byType(Main), findsOneWidget);
      expect(find.byType(NewOtpScreen), findsNothing);
      expect(find.byType(NewRegisterpage), findsNothing);

      await finish(tester);
    });

    testWidgets('wrong code shows the reason and stays', (tester) async {
      await fillAndSubmit(tester,
          result: (_) => {
                'result': false,
                'message':
                    'That code is incorrect. Please check the SMS and try again.',
              });
      await tester.enterText(find.byType(TextFormField), '000000');
      await tapText(tester, 'Verify and continue');
      await settle(tester);

      expect(
          find.text(
              'That code is incorrect. Please check the SMS and try again.'),
          findsOneWidget);
      expect(is_logged_in.$, isFalse);
      expect(find.text('Verify your number'), findsOneWidget);

      await finish(tester);
    });

    testWidgets('Firebase refuses to send: reason shown in the form',
        (tester) async {
      await fillAndSubmit(tester, sendErrorCode: 'quota-exceeded');

      expect(find.textContaining('OTP limit for the app has been reached'),
          findsOneWidget);
      expect(find.text('Verify your number'), findsNothing);
      expect(find.text('Create account'), findsWidgets); // not stuck loading

      await finish(tester);
    });

    testWidgets('double tap on Verify checks the code only once',
        (tester) async {
      final service = await fillAndSubmit(tester);
      await tester.enterText(find.byType(TextFormField), '123456');
      await tapText(tester, 'Verify and continue');
      await tester.tap(find.text('Verify and continue'), warnIfMissed: false);
      await settle(tester);

      expect(service.verifiedCodes.length, 1);
      expect(is_logged_in.$, isTrue);

      await finish(tester);
    });
  });

  group('Server OTP screen (older accounts)', () {
    Future<void> openServerOtp(WidgetTester tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(
          app(NewOtpScreen(userid: '123', phone: '9876543210')));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField), '123456');
      await tapText(tester, 'Verify and continue');
      await settle(tester);
    }

    testWidgets('correct code with no email signs in', (tester) async {
      server.routes['/auth/verifyLoginOtp'] = (_) => json(signupVerified());
      await openServerOtp(tester);

      expect(jsonDecode(server.to('/auth/verifyLoginOtp').single.body),
          {'user_id': '123', 'otp': '123456'});
      expect(is_logged_in.$, isTrue);
      expect(user_email.$, '');
      expect(find.text('Successfully logged in'), findsOneWidget);
      expect(find.byType(Main), findsOneWidget);

      await finish(tester);
    });

    testWidgets('wrong code (user: null) shows the server message',
        (tester) async {
      server.routes['/auth/verifyLoginOtp'] = (_) => json(
          {'result': false, 'message': 'Invalid OTP.', 'user': null}, 404);
      await openServerOtp(tester);

      expect(find.text('Invalid OTP.'), findsOneWidget);
      expect(is_logged_in.$, isFalse);

      await finish(tester);
    });

    testWidgets('server error page: no crash, no half sign-in',
        (tester) async {
      server.routes['/auth/verifyLoginOtp'] = (_) =>
          http.Response('<!DOCTYPE html><html>Server Error</html>', 500);
      await openServerOtp(tester);

      expect(find.text('Could not verify the code. Please try again.'),
          findsOneWidget);
      expect(is_logged_in.$, isFalse);

      await finish(tester);
    });
  });

  group('Sign in (Firebase OTP)', () {
    // The live firebaseLogin endpoint's success reply shape.
    Map<String, dynamic> firebaseOk() => {
          'result': true,
          'message': 'Successfully logged in',
          'access_token': 'tok_fb_55',
          'user': {
            'id': '55', // sometimes a string; must still work
            'name': null,
            'email': null,
            'phone': '+919876543210',
            'avatar_original': null,
          },
        };

    Future<FakeOtpService> openOtp(WidgetTester tester,
        Map<String, dynamic> Function(String) result) async {
      final service = FakeOtpService(verifyResult: result);
      usePhoneScreen(tester);
      await tester.pumpWidget(app(NewLogin(otpService: service)));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField), '9876543210');
      await tapText(tester, 'Continue');
      await settle(tester);
      return service;
    }

    testWidgets('correct code signs in and opens Home', (tester) async {
      final service = await openOtp(tester, (_) => firebaseOk());

      expect(service.sentTo, ['+919876543210']);
      expect(find.text('Verify your number'), findsOneWidget);
      expect(find.textContaining('+91 98'), findsOneWidget); // masked number

      await tester.enterText(find.byType(TextFormField), '654321');
      await tapText(tester, 'Verify and continue');
      await settle(tester);

      expect(service.verifiedCodes, ['654321']);
      expect(is_logged_in.$, isTrue);
      expect(access_token.$, 'tok_fb_55');
      expect(user_id.$, 55);
      expect(user_email.$, '');
      expect(find.byType(Main), findsOneWidget);
      expect(find.byType(NewOtpScreen), findsNothing);
      expect(find.byType(NewLogin), findsNothing);

      await finish(tester);
    });

    testWidgets('wrong code shows the real reason and stays', (tester) async {
      await openOtp(
          tester,
          (_) => {
                'result': false,
                'message':
                    'That code is incorrect. Please check the SMS and try again.',
              });

      await tester.enterText(find.byType(TextFormField), '111111');
      await tapText(tester, 'Verify and continue');
      await settle(tester);

      expect(
          find.text(
              'That code is incorrect. Please check the SMS and try again.'),
          findsOneWidget);
      expect(find.text('Invalid or expired OTP. Please try again.'),
          findsNothing);
      expect(is_logged_in.$, isFalse);
      expect(find.text('Verify your number'), findsOneWidget);

      await finish(tester);
    });

    testWidgets('code older than the limit is refused without a request',
        (tester) async {
      final service = FakeOtpService(verifyResult: (_) => firebaseOk());
      usePhoneScreen(tester);
      await tester.pumpWidget(app(NewOtpScreen(
        otpService: service,
        phone: '+919876543210',
        otpValidity: const Duration(seconds: 1),
      )));
      await settle(tester);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1500)));
      await tester.pump(const Duration(seconds: 1));

      expect(find.textContaining('This code has expired'), findsOneWidget);
      expect(find.text('Go back and try again'), findsOneWidget);
      expect(service.verifiedCodes, isEmpty);
      expect(is_logged_in.$, isFalse);

      await finish(tester);
    });
  });

  group('Sending the OTP', () {
    testWidgets('daily SMS limit reached: clear message, no OTP screen',
        (tester) async {
      final service = FakeOtpService(
          verifyResult: (_) => {}, sendErrorCode: 'quota-exceeded');
      usePhoneScreen(tester);
      await tester.pumpWidget(app(NewLogin(otpService: service)));
      await settle(tester);
      await tester.enterText(find.byType(TextFormField), '9876543210');
      await tapText(tester, 'Continue');
      await settle(tester);

      expect(find.textContaining('OTP limit for the app has been reached'),
          findsOneWidget);
      expect(find.text('Verify your number'), findsNothing);
      // Button usable again, not stuck on a spinner.
      expect(find.text('Continue'), findsOneWidget);

      await finish(tester);
    });

    test('every Firebase send error has a clear message', () {
      for (final code in [
        'quota-exceeded',
        'too-many-requests',
        'invalid-phone-number',
        'network-request-failed',
        'web-context-cancelled',
        'app-not-authorized',
      ]) {
        final m = FirebaseOtpService.sendErrorMessage(code, null);
        expect(m, isNot(contains(code)), reason: code);
      }
    });
  });

  group('Firebase server step', () {
    test('uses the real endpoint path', () {
      expect(FirebaseOtpService.backendUrl,
          'https://dev.thestationerybox.logicstree.com/api/v2/auth/firebaseLogin');
    });

    test('old wrong-path reply (HTML 405) becomes a clear server error', () {
      final r = FirebaseOtpService.parseBackendLogin(
          405, '<!DOCTYPE html><html>Method Not Allowed</html>');
      expect(r['result'], false);
      expect(r['message'], contains('Server error (405)'));
    });

    test('rejected token passes the server message through', () {
      final r = FirebaseOtpService.parseBackendLogin(401,
          '{"result":false,"message":"Invalid or expired Firebase token","user":null}');
      expect(r['result'], false);
      expect(r['message'], 'Invalid or expired Firebase token');
    });

    test('success without a token is treated as a failure', () {
      final r = FirebaseOtpService.parseBackendLogin(
          200, '{"result":true,"message":"ok","user":{"id":1}}');
      expect(r['result'], false);
    });

    test('success with a token is passed through', () {
      final r = FirebaseOtpService.parseBackendLogin(200,
          '{"result":true,"message":"Successfully logged in","access_token":"abc","user":{"id":1}}');
      expect(r['result'], true);
      expect(r['access_token'], 'abc');
    });
  });
}
