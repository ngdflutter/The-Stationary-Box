import 'dart:async';
import 'package:active_ecommerce_flutter/ui_elements/white_status_bar.dart';

import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/services/firebase_otp_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/auth_ui.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import 'newlogin.dart';
import 'newotpscreen.dart';

class NewRegisterpage extends StatefulWidget {
  /// Tests pass a fake; the app uses the real Firebase service.
  final FirebaseOtpService? otpService;

  NewRegisterpage({Key? key, this.otpService}) : super(key: key);

  @override
  _NewRegisterpageState createState() => _NewRegisterpageState();
}

class _NewRegisterpageState extends State<NewRegisterpage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final FocusNode _mobileFocus = FocusNode();

  bool _isLoading = false;

  // Same Firebase phone verification as Sign in: Firebase runs its captcha
  // (security) check, then sends the SMS. Sign-up used to ask our own server
  // (/auth/signupOtp) to send the code instead, which had no captcha step
  // and whose SMS was not arriving.
  late final FirebaseOtpService _otpService =
      widget.otpService ?? FirebaseOtpService();

  // Stops the spinner if Firebase never answers.
  Timer? _sendTimeout;

  /// Message from the server (e.g. the number is already registered), shown
  /// in the form instead of a toast that covers the fields.
  String? _serverError;
  bool _numberTaken = false;

  @override
  void dispose() {
    _sendTimeout?.cancel();
    nameController.dispose();
    mobileController.dispose();
    _mobileFocus.dispose();
    super.dispose();
  }

  Future<void> onPressSignUp(String name, String mobile) async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _serverError = null;
      _numberTaken = false;
    });

    final phone = '+91$mobile';
    // The store name is sent with the Firebase sign-in so the account is
    // created with it.
    _otpService.accountName = name;

    _sendTimeout?.cancel();
    _sendTimeout = Timer(const Duration(seconds: 60), () {
      if (!mounted || !_isLoading) return;
      setState(() {
        _isLoading = false;
        _serverError =
            'Could not send the OTP. Please check your connection and try again.';
      });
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
        // Shown in the form, under the fields.
        setState(() {
          _isLoading = false;
          _serverError = message;
        });
      },
      onAutoVerified: (backendResult) async {
        _sendTimeout?.cancel();
        // Android read the SMS by itself: sign in straight away.
        if (!mounted) return;
        setState(() => _isLoading = false);
        if (backendResult != null &&
            AuthHelper().setUserDataFromMap(backendResult)) {
          Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => Main()), (route) => false);
        }
      },
    );
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form != null && form.validate()) {
      onPressSignUp(nameController.text.trim(), mobileController.text.trim());
    }
  }

  void _goToSignIn() {
    // Usually we came here from Sign in, so just go back to it.
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(MaterialPageRoute(builder: (_) => NewLogin()));
    }
  }

  void _clearServerError() {
    if (_serverError != null) {
      setState(() {
        _serverError = null;
        _numberTaken = false;
      });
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
                      title: 'Create your account',
                      subtitle: 'Join our stationery community today'),
                  Padding(
                    padding: EdgeInsets.fromLTRB(5.w, 3.h, 5.w, 3.h),
                    child: _buildFormCard(),
                  ),
                  _buildBenefits(),
                  SizedBox(height: 2.h),
                  _buildSignInLink(),
                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.6.h, 5.w, 2.6.h),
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
      child: AutofillGroup(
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
                    child: Icon(Icons.storefront_rounded,
                        color: MyTheme.accent_color, size: 5.5.w),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tell us about your business',
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 16.5.sp,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: .3.h),
                        Text('It only takes a minute',
                            style: TextStyle(
                                color: MyTheme.medium_grey, fontSize: 13.sp)),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.6.h),
              AuthField(
                controller: nameController,
                label: 'Store name',
                icon: Icons.store_outlined,
                enabled: !_isLoading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.organizationName],
                onFieldSubmitted: (_) => _mobileFocus.requestFocus(),
                validator: (val) {
                  final v = (val ?? '').trim();
                  if (v.isEmpty) return 'Enter your store name';
                  if (v.length < 2) return 'Enter a valid store name';
                  return null;
                },
              ),
              SizedBox(height: 1.8.h),
              AuthField(
                focusNode: _mobileFocus,
                controller: mobileController,
                label: 'Mobile number',
                icon: Icons.phone_iphone_rounded,
                prefixText: '+91  ',
                keyboardType: TextInputType.phone,
                maxLength: 10,
                enabled: !_isLoading,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => _clearServerError(),
                onFieldSubmitted: (_) => _submit(),
                validator: (val) {
                  final v = (val ?? '').trim();
                  if (v.isEmpty) return 'Enter your mobile number';
                  if (v.length != 10) return 'Enter a valid 10-digit number';
                  return null;
                },
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: _serverError == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: EdgeInsets.only(top: 1.6.h),
                        child: _buildErrorBanner(),
                      ),
              ),
              SizedBox(height: 2.4.h),
              AuthPrimaryButton(
                label: 'Create account',
                isLoading: _isLoading,
                onTap: _submit,
              ),
              SizedBox(height: 1.6.h),
              Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 4.2.w, color: MyTheme.medium_grey),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Text(
                      'We’ll send an OTP to verify your mobile number.',
                      style: TextStyle(
                          color: MyTheme.medium_grey,
                          fontSize: 12.5.sp,
                          height: 1.3),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    const red = Color(0xffc23b3b);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(3.5.w, 1.2.h, 2.w, 1.2.h),
      decoration: BoxDecoration(
        color: const Color(0xfffdf0f0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xfff3c9c9)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: red, size: 5.w),
          SizedBox(width: 2.5.w),
          Expanded(
            child: Text(
              _serverError ?? '',
              style: TextStyle(
                  color: red,
                  fontSize: 13.sp,
                  height: 1.3,
                  fontWeight: FontWeight.w600),
            ),
          ),
          if (_numberTaken)
            TextButton(
              onPressed: _goToSignIn,
              style: TextButton.styleFrom(
                foregroundColor: MyTheme.accent_color,
                padding: EdgeInsets.symmetric(horizontal: 2.5.w),
                minimumSize: Size(0, 4.h),
                textStyle:
                    TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w800),
              ),
              child: const Text('Sign in'),
            ),
        ],
      ),
    );
  }

  Widget _buildBenefits() {
    Widget item(IconData icon, String label) => Expanded(
          child: Column(
            children: [
              Container(
                width: 11.w,
                height: 11.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: MyTheme.accent_color.withOpacity(.12)),
                ),
                child: Icon(icon, color: MyTheme.accent_color, size: 5.5.w),
              ),
              SizedBox(height: .8.h),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 12.5.sp,
                      height: 1.25,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 5.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          item(Icons.sell_outlined, 'Wholesale\nprices'),
          item(Icons.local_shipping_outlined, 'Fast\ndelivery'),
          item(Icons.replay_rounded, 'Easy\nreorders'),
        ],
      ),
    );
  }

  Widget _buildSignInLink() {
    // Wrap, not Row: with a large system font on a narrow phone the button
    // drops to the next line instead of overflowing.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Already have an account?',
            style: TextStyle(color: MyTheme.medium_grey, fontSize: 14.sp)),
        TextButton(
          onPressed: _isLoading ? null : _goToSignIn,
          style: TextButton.styleFrom(
            foregroundColor: MyTheme.accent_color,
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800),
          ),
          child: const Text('Sign in'),
        ),
      ],
    );
  }
}
