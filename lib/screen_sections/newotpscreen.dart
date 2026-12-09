import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import 'package:active_ecommerce_flutter/repositories/profile_repository.dart';
import 'package:active_ecommerce_flutter/repositories/signupotp_repository.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../other_config.dart';

class NewOtpScreen extends StatefulWidget {
  String? userid;

  NewOtpScreen({Key? key, this.userid}) : super(key: key);

  @override
  _NewOtpScreenState createState() => _NewOtpScreenState();
}

class _NewOtpScreenState extends State<NewOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController otpController = TextEditingController();
  bool _isLoading = false;

  onPressOtp(String otp) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final loginResponse = await SignupOtpRepository()
          .getverifyotpResponse(widget.userid!, otp);
      if (!mounted) return;

      if (loginResponse.result == false) {
        ToastComponent.showDialog(loginResponse.message!, context);
        return;
      }

      ToastComponent.showDialog(loginResponse.message!, context);
      AuthHelper().setUserData(loginResponse);

      if (OtherConfig.USE_PUSH_NOTIFICATION) {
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
      }

      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Main()));
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(
            'Could not verify the code. Please try again.', context);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
              const AuthHeader(
                  title: 'Verify your number',
                  subtitle: 'Enter the one-time password sent to your mobile'),
              Padding(
                padding: EdgeInsets.fromLTRB(6.w, 4.h, 6.w, 3.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Almost there',
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 1.h),
                      Text('Use the 6-digit code to securely continue.',
                          style: TextStyle(
                              color: MyTheme.medium_grey, fontSize: 13.5.sp)),
                      SizedBox(height: 2.5.h),
                      AuthField(
                        controller: otpController,
                        label: '6-digit OTP',
                        icon: Icons.lock_outline,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.start,
                        validator: (val) {
                          if (val == null || val.isEmpty) return 'Enter OTP';
                          if (val.length != 6) return 'Enter the 6-digit OTP';
                          return null;
                        },
                      ),
                      SizedBox(height: 2.5.h),
                      AuthPrimaryButton(
                        label: 'Verify and continue',
                        isLoading: _isLoading,
                        onTap: () {
                          if (_formKey.currentState!.validate()) {
                            onPressOtp(otpController.text);
                          }
                        },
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
