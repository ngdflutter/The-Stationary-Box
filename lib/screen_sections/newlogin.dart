import 'dart:async';

import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import 'package:active_ecommerce_flutter/screen_sections/newregisterpage.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/services/firebase_otp_service.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'newotpscreen.dart';

class NewLogin extends StatefulWidget {
  /// Tests pass a fake; the app uses the real Firebase service.
  final FirebaseOtpService? otpService;

  NewLogin({Key? key, this.otpService}) : super(key: key);

  @override
  _NewLoginState createState() => _NewLoginState();
}

class _NewLoginState extends State<NewLogin> {
  // Stops the spinner if Firebase never answers a send request.
  Timer? _sendTimeout;

  @override
  void dispose() {
    _sendTimeout?.cancel();
    super.dispose();
  }

  final _formKey = GlobalKey<FormState>();
  TextEditingController mobileController = TextEditingController();
  String? mobile;
  bool _isLoading = false;
  late final FirebaseOtpService _otpService =
      widget.otpService ?? FirebaseOtpService();

  onPresslogin(String mobile) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final phone = '+91' + mobile;

    // Firebase normally answers within seconds. If it never calls back
    // (e.g. the security check page was left open), stop the spinner so the
    // button isn't stuck forever.
    _sendTimeout?.cancel();
    _sendTimeout = Timer(const Duration(seconds: 60), () {
      if (!mounted || !_isLoading) return;
      setState(() => _isLoading = false);
      ToastComponent.showDialog(
          'Could not send the OTP. Please check your connection and try '
          'again.',
          context);
    });

    await _otpService.sendOtp(
      phone,
      onCodeSent: () {
        _sendTimeout?.cancel();
        if (!mounted) return;
        setState(() => _isLoading = false);
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return NewOtpScreen(otpService: _otpService, phone: phone);
        }));
      },
      onError: (message) {
        _sendTimeout?.cancel();
        if (!mounted) return;
        setState(() => _isLoading = false);
        ToastComponent.showDialog(message, context);
      },
      onAutoVerified: (backendResult) async {
        _sendTimeout?.cancel();
        // Android instant verification: the OS read the code automatically.
        if (!mounted) return;
        setState(() => _isLoading = false);
        if (backendResult != null &&
            AuthHelper().setUserDataFromMap(backendResult)) {
          // Clear Sign in + OTP from the stack so back can't return there.
          Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => Main()), (route) => false);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        body: SingleChildScrollView(
          child: Column(
            children: [
              AuthHeader(
                  compact: MediaQuery.viewInsetsOf(context).bottom > 0,
                  title: 'Welcome back',
                  subtitle: 'Sign in to continue shopping stationery'),
              Padding(
                padding: EdgeInsets.fromLTRB(6.w, 4.h, 6.w, 3.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sign in with your mobile number',
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 2.h),
                      AuthField(
                        controller: mobileController,
                        label: 'Mobile number',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        validator: (val) {
                          if (val == null || val.isEmpty)
                            return 'Enter mobile number';
                          if (val.length != 10)
                            return 'Enter a valid 10-digit number';
                          return null;
                        },
                      ),
                      SizedBox(height: 2.5.h),
                      AuthPrimaryButton(
                        label: 'Continue',
                        isLoading: _isLoading,
                        onTap: () {
                          final form = _formKey.currentState;
                          if (form != null && form.validate()) {
                            onPresslogin(mobileController.text.trim());
                          }
                        },
                      ),
                      SizedBox(height: 1.5.h),
                      AuthSecondaryButton(
                        label: 'Create a new account',
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => NewRegisterpage())),
                      ),
                      SizedBox(height: 4.h),
                      Center(
                        child: Text('Indian leading stationery B2B portal',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: MyTheme.medium_grey, fontSize: 12.5.sp)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
