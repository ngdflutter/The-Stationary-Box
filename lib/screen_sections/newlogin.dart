import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/repositories/signupotp_repository.dart';
import 'package:active_ecommerce_flutter/screen_sections/newregisterpage.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'newotpscreen.dart';

class NewLogin extends StatefulWidget {
  @override
  _NewLoginState createState() => _NewLoginState();
}

class _NewLoginState extends State<NewLogin> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController mobileController = TextEditingController();
  String? mobile;
  bool _isLoading = false;

  onPresslogin(String mobile) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      var loginotpResponse =
          await SignupOtpRepository().getverifyloginotpResponse(mobile);
      if (!mounted) return;

      if (loginotpResponse.success == false) {
        ToastComponent.showDialog(loginotpResponse.message!, context);
      } else {
        ToastComponent.showDialog(loginotpResponse.message!, context);
        int intValue = loginotpResponse.userId!;
        String stringValue = intValue.toString();

        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return NewOtpScreen(userid: stringValue);
        }));
      }
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(
            'Could not send the verification code. Please try again.', context);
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
                          if (val == null || val.isEmpty) return 'Enter mobile number';
                          if (val.length != 10) return 'Enter a valid 10-digit number';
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
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => NewRegisterpage())),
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
