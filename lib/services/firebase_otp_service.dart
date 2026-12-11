// firebase_otp_service.dart
//
// Phone-only OTP login for Active eCommerce Flutter app.
// Flow: sendOtp(phone) -> user gets real SMS -> verifyOtpAndLogin(code)
//        -> Firebase ID token -> POST /api/v2/firebaseLogin -> app access_token.
//
// Place at: lib/services/firebase_otp_service.dart
// Requires: firebase_core, firebase_auth, http  (see FIREBASE_OTP_HANDOVER.md)

import 'dart:async';
import 'dart:convert';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:active_ecommerce_flutter/helpers/api_client.dart' as http;

class FirebaseOtpService {
  // Resolved lazily: touching FirebaseAuth.instance while no [DEFAULT] app
  // exists throws, and doing that in a field initializer crashed the whole
  // login route (red error screen). Now it only runs inside guarded methods.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Makes sure the default Firebase app exists before any auth call.
  Future<void> _ensureFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  }

  // The server's route is /api/v2/auth/firebaseLogin. It used to point at
  // /api/v2/firebaseLogin (no "auth/"), which the server answers with
  // 405 "method not allowed", so no one could finish signing in.
  static const String backendUrl = '${AppConfig.BASE_URL}/auth/firebaseLogin';

  String? _verificationId;
  int? _resendToken;

  // The Firebase user signed in for the current code request. Kept so a
  // retry after a server error doesn't re-submit an already-used code.
  // Cleared whenever a new code is sent, so it can't leak to another number.
  User? _verifiedUser;

  /// Name for a new account (the store name from Create account). Sent to
  /// the server with the Firebase sign-in; Sign in leaves it empty.
  String? accountName;

  /// Step 1 — send the OTP SMS.
  /// [phone] must be E.164, e.g. "+919876543210".
  /// [onCodeSent] is called when the SMS has been dispatched (open the OTP screen there).
  /// [onError] is called with a readable message on failure.
  /// [onAutoVerified] (Android only) fires if the OS auto-reads the code; if you
  /// pass it, it already returns the backend result map.
  Future<void> sendOtp(
    String phone, {
    required void Function() onCodeSent,
    required void Function(String message) onError,
    void Function(Map<String, dynamic>? backendResult)? onAutoVerified,
  }) async {
    try {
      await _ensureFirebase();
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Android instant/auto verification.
          if (onAutoVerified != null) {
            try {
              onAutoVerified(await _signInAndCallBackend(credential));
            } catch (e) {
              // The user can still type the code by hand.
              debugPrint('Auto verification failed: $e');
            }
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('OTP_STEP send failed: ${e.code} ${e.message}');
          onError(sendErrorMessage(e.code, e.message));
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _verifiedUser = null;
          debugPrint('OTP_STEP code sent by Firebase');
          onCodeSent();
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      onError('Could not send OTP: $e');
    }
  }

  /// Why Firebase refused to send the SMS, in words the user can act on.
  @visibleForTesting
  static String sendErrorMessage(String code, String? firebaseMessage) {
    switch (code) {
      case 'quota-exceeded':
        // Firebase's free (Spark) plan allows a small number of SMS per day
        // for the whole app; it resets the next day.
        return 'Today\'s OTP limit for the app has been reached. '
            'Please try again tomorrow.';
      case 'too-many-requests':
        return 'Too many OTP requests from this phone. '
            'Please wait a while and try again.';
      case 'invalid-phone-number':
        return 'This mobile number is not valid. Please check it.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'web-context-cancelled':
      case 'web-context-already-presented':
        return 'The security check was closed. Please tap Continue again.';
      case 'captcha-check-failed':
      case 'missing-client-identifier':
      case 'app-not-authorized':
      case 'invalid-app-credential':
        return 'This app version could not be verified by Firebase. '
            'Please update the app or contact support.';
      default:
        return firebaseMessage ?? 'Could not send the OTP ($code).';
    }
  }

  /// Step 2 — user typed the 6-digit [smsCode]. Verifies with Firebase and
  /// logs into the backend.
  ///
  /// Always returns a map: the backend JSON on success (`result: true`), or
  /// `{result: false, message: ...}` saying what actually went wrong, so the
  /// screen no longer shows "Invalid or expired OTP" for every failure.
  Future<Map<String, dynamic>> verifyOtpAndLogin(String smsCode) async {
    if (_verificationId == null) {
      return _failure('The code session was lost. Please go back and request '
          'a new code.');
    }
    try {
      await _ensureFirebase();
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
      return await _signInAndCallBackend(credential);
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase OTP verify failed: ${e.code} ${e.message}');
      switch (e.code) {
        case 'invalid-verification-code':
          return _failure('That code is incorrect. Please check the SMS and '
              'try again.');
        case 'session-expired':
        case 'code-expired':
          return _failure('This code has expired. Please go back and request '
              'a new one.');
        case 'too-many-requests':
          return _failure('Too many attempts. Please wait a few minutes and '
              'try again.');
        case 'network-request-failed':
          return _failure('No internet connection. Please try again.');
        default:
          return _failure(e.message ?? 'Verification failed (${e.code}).');
      }
    } on TimeoutException {
      return _failure('The server is taking too long. Please try again.');
    } catch (e) {
      debugPrint('OTP login failed: $e');
      return _failure('Could not sign you in. Please try again.');
    }
  }

  static Map<String, dynamic> _failure(String message) =>
      {'result': false, 'message': message};

  /// Signs in to Firebase with [credential], gets the ID token, and exchanges
  /// it with the Laravel backend for the app's own access_token.
  Future<Map<String, dynamic>> _signInAndCallBackend(
      PhoneAuthCredential credential) async {
    // If Firebase already accepted this code but the server step failed,
    // reuse that sign-in: entering the same code again would be rejected.
    var user = _verifiedUser;
    if (user == null) {
      final userCred = await _auth.signInWithCredential(credential);
      user = userCred.user;
      _verifiedUser = user;
      debugPrint('OTP_STEP Firebase accepted the code');
    }
    final idToken = await user?.getIdToken();
    if (idToken == null) {
      return _failure('Could not confirm your number. Please try again.');
    }

    final res = await http.post(
      Uri.parse(backendUrl),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'id_token': idToken,
        'name': (accountName ?? '').trim().isNotEmpty
            ? accountName!.trim()
            : (user?.displayName ?? 'User'),
      }),
    );

    return parseBackendLogin(res.statusCode, res.body);
  }

  /// Turns the server's reply into the map the screens use. Anything that
  /// isn't a JSON object (an HTML error page, 405, 500...) becomes a clear
  /// "Server error (code)" failure instead of a crash.
  @visibleForTesting
  static Map<String, dynamic> parseBackendLogin(int statusCode, String body) {
    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}
    if (data == null) {
      debugPrint('OTP_STEP server login: HTTP $statusCode, not JSON');
      return _failure('Server error ($statusCode). Please try again '
          'in a moment.');
    }
    debugPrint('OTP_STEP server login: HTTP $statusCode '
        'result=${data['result']} message=${data['message']} '
        'token=${(data['access_token'] ?? '').toString().isNotEmpty}');
    if (data['result'] == true &&
        (data['access_token'] ?? '').toString().isEmpty) {
      return _failure('The server did not return a login token. '
          'Please try again.');
    }
    if (data['result'] != true && data['message'] == null) {
      return _failure('Could not sign you in (server code $statusCode).');
    }
    return data;
  }

  /// Optional helper to resend; just call sendOtp again with the same phone.
  Future<void> signOut() => _auth.signOut();
}
