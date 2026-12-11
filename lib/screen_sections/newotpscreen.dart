import 'dart:async';
import 'package:active_ecommerce_flutter/ui_elements/white_status_bar.dart';

import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import 'package:active_ecommerce_flutter/repositories/profile_repository.dart';
import 'package:active_ecommerce_flutter/repositories/signupotp_repository.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/services/firebase_otp_service.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../other_config.dart';

class NewOtpScreen extends StatefulWidget {
  String? userid;

  /// When provided, the screen verifies the code through Firebase phone auth
  /// (SMS OTP) instead of the backend OTP endpoint. Used by the login flow.
  final FirebaseOtpService? otpService;

  /// The number the code was sent to, shown masked on the screen.
  final String? phone;

  /// How long a code may be used after it was sent.
  final Duration otpValidity;

  NewOtpScreen(
      {Key? key,
      this.userid,
      this.otpService,
      this.phone,
      this.otpValidity = const Duration(minutes: 15)})
      : super(key: key);

  @override
  _NewOtpScreenState createState() => _NewOtpScreenState();
}

class _NewOtpScreenState extends State<NewOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController otpController = TextEditingController();
  bool _isLoading = false;

  // Times are measured from a clock, not by counting ticks, so the countdown
  // stays right even if the app was in the background.
  DateTime _sentAt = DateTime.now();
  Timer? _ticker;

  bool get _isFirebaseFlow => widget.otpService != null;

  Duration get _elapsed => DateTime.now().difference(_sentAt);
  Duration get _timeLeft {
    final left = widget.otpValidity - _elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  bool get _isExpired => _timeLeft == Duration.zero;
  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    otpController.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {});
      if (_isExpired) timer.cancel();
    });
  }

  String _format(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String get _maskedPhone {
    final digits = (widget.phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10) return 'your mobile number';
    final local = digits.substring(digits.length - 10);
    return '+91 ${local.substring(0, 2)}••••••${local.substring(8)}';
  }

  Future<void> onPressOtp(String otp) async {
    if (_isLoading) return;
    if (_isExpired) {
      ToastComponent.showDialog(
          'This code has expired. Please request a new one.', context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      if (_isFirebaseFlow) {
        await _verifyFirebaseOtp(otp);
      } else {
        await _verifyBackendOtp(otp);
      }
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(
            'Could not verify the code. Please try again.', context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyFirebaseOtp(String otp) async {
    final result = await widget.otpService!.verifyOtpAndLogin(otp);
    if (!mounted) return;

    if (result['result'] != true) {
      debugPrint('OTP_RESULT FAIL: ${result['message']}');
      // The real reason: wrong code, expired code, server error, etc.
      ToastComponent.showDialog(
          (result['message'] ?? 'Could not sign you in. Please try again.')
              .toString(),
          context);
      return;
    }

    final ok = AuthHelper().setUserDataFromMap(result);
    if (!ok) {
      debugPrint('OTP_RESULT FAIL: could not save login');
      ToastComponent.showDialog('Login failed. Please try again.', context);
      return;
    }
    debugPrint('OTP_RESULT OK: signed in, user id set=${user_id.$ != 0}');

    await _registerDeviceToken();

    if (!mounted) return;
    // Clear Sign in / Create account + OTP so back can't return there.
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => Main()), (route) => false);
  }

  Future<void> _verifyBackendOtp(String otp) async {
    final userId = widget.userid;
    if (userId == null || userId.isEmpty) {
      ToastComponent.showDialog(
          'Something went wrong. Please sign up again.', context);
      return;
    }
    final loginResponse =
        await SignupOtpRepository().getverifyotpResponse(userId, otp);
    if (!mounted) return;

    if (loginResponse.result != true) {
      ToastComponent.showDialog(
          loginResponse.message ?? 'Invalid or expired OTP. Please try again.',
          context);
      return;
    }

    if (!AuthHelper().setUserData(loginResponse)) {
      debugPrint('OTP_RESULT FAIL: sign-up login could not be saved');
      AuthHelper().clearUserData();
      ToastComponent.showDialog(
          'Could not sign you in. Please try again.', context);
      return;
    }
    debugPrint('OTP_RESULT OK: sign-up login saved');
    // Shown only now that the user really is signed in.
    ToastComponent.showDialog(
        loginResponse.message ?? 'Successfully logged in', context);

    await _registerDeviceToken();

    if (!mounted) return;
    // Clear Sign in / Create account + OTP so back can't return there.
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => Main()), (route) => false);
  }

  Future<void> _registerDeviceToken() async {
    if (!OtherConfig.USE_PUSH_NOTIFICATION) return;
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      final fcmToken = await fcm.getToken();
      if (fcmToken != null && is_logged_in.$ == true) {
        await ProfileRepository().getDeviceTokenUpdateResponse(fcmToken);
      }
    } catch (e) {
      // Notifications are optional; never block signing in on them.
      debugPrint('Device token update failed: $e');
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      onPressOtp(otpController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: kWhiteStatusBar,
        child: Scaffold(
          backgroundColor: const Color(0xfff4f6fb),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  AuthHeader(
                      compact: MediaQuery.viewInsetsOf(context).bottom > 0,
                      title: 'Verify your number',
                      subtitle:
                          'Enter the one-time password sent to your mobile'),
                  Padding(
                    padding: EdgeInsets.fromLTRB(5.w, 3.h, 5.w, 3.h),
                    child: _buildCard(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.6.h, 5.w, 2.2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration: BoxDecoration(
                    color: MyTheme.soft_accent_color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.sms_outlined,
                      color: MyTheme.accent_color, size: 5.5.w),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Almost there',
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 16.5.sp,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: .3.h),
                      Text('Code sent to $_maskedPhone',
                          style: TextStyle(
                              color: MyTheme.medium_grey, fontSize: 13.sp)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 2.6.h),
            AuthField(
              controller: otpController,
              label: '6-digit OTP',
              icon: Icons.lock_outline,
              keyboardType: TextInputType.number,
              maxLength: 6,
              enabled: !_isLoading && !_isExpired,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onFieldSubmitted: (_) => _submit(),
              validator: (val) {
                final v = (val ?? '').trim();
                if (v.isEmpty) return 'Enter the OTP';
                if (v.length != 6) return 'Enter the 6-digit OTP';
                return null;
              },
            ),
            SizedBox(height: 1.6.h),
            _buildExpiryRow(),
            SizedBox(height: 2.2.h),
            AuthPrimaryButton(
              label:
                  _isExpired ? 'Go back and try again' : 'Verify and continue',
              isLoading: _isLoading,
              onTap:
                  _isExpired ? () => Navigator.of(context).maybePop() : _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpiryRow() {
    final left = _timeLeft;
    final Color color;
    final Color background;
    final String text;
    final IconData icon;
    if (_isExpired) {
      color = const Color(0xffc23b3b);
      background = const Color(0xfffdf0f0);
      text = 'This code has expired. Go back to get a new one.';
      icon = Icons.timer_off_outlined;
    } else if (left.inMinutes < 2) {
      color = const Color(0xffc46a12);
      background = const Color(0xfffff4e8);
      text = 'Code expires in ${_format(left)}';
      icon = Icons.timer_outlined;
    } else {
      color = MyTheme.accent_color;
      background = MyTheme.soft_accent_color;
      text = 'Code expires in ${_format(left)}';
      icon = Icons.timer_outlined;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 4.8.w, color: color),
          SizedBox(width: 2.5.w),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: color,
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
  }
}
