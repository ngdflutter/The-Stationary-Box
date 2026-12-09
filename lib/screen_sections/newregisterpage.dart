import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/repositories/signupotp_repository.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import 'newotpscreen.dart';

class NewRegisterpage extends StatefulWidget {
  @override
  _NewRegisterpageState createState() => _NewRegisterpageState();
}

class _NewRegisterpageState extends State<NewRegisterpage> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController nameController = TextEditingController();
  TextEditingController mobileController = TextEditingController();
  String _register_by = "email";

  String? name;
  String? phone;
  bool _isLoading = false;

  onPressSignUp(String name, phone) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      var signupotpResponse =
          await SignupOtpRepository().getSignupOtpResponse(name, phone);
      if (!mounted) return;

      if (signupotpResponse.success == false) {
        ToastComponent.showDialog(signupotpResponse.message!, context);
      } else {
        ToastComponent.showDialog(signupotpResponse.message!, context);
        int intValue = signupotpResponse.userId!;
        String stringValue = intValue.toString();
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return NewOtpScreen(userid: stringValue);
        }));
      }
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(
            'Could not create the account. Please try again.', context);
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
                  title: 'Create your account',
                  subtitle: 'Join our stationery community today'),
              Padding(
                padding: EdgeInsets.fromLTRB(6.w, 4.h, 6.w, 3.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tell us about your business',
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w700)),
                      SizedBox(height: 2.h),
                      AuthField(
                        controller: nameController,
                        label: 'Store name',
                        icon: Icons.storefront_outlined,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Enter store name';
                          if (val.trim().length < 2) return 'Enter a valid store name';
                          return null;
                        },
                      ),
                      SizedBox(height: 1.8.h),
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
                        label: 'Create account',
                        isLoading: _isLoading,
                        onTap: () {
                          final form = _formKey.currentState;
                          if (form != null && form.validate()) {
                            onPressSignUp(nameController.text.trim(),
                                mobileController.text.trim());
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
