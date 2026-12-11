import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

/// Navy header shared by Sign in, Create account and OTP: the app logo on a
/// round white badge, a title and a short line under it.
class AuthHeader extends StatelessWidget {
  const AuthHeader(
      {Key? key,
      required this.title,
      required this.subtitle,
      this.compact = false})
      : super(key: key);

  final String title;
  final String subtitle;

  /// Smaller logo, used while the keyboard is open so the form stays in
  /// view. Pages read this above their Scaffold, which hides the keyboard
  /// inset from its body.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final canPop = Navigator.of(context).canPop();
    // Smaller logo while the keyboard is open, so the form stays in view.
    final keyboardOpen = compact;
    final logoSize = keyboardOpen ? 20.w : 30.w;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff1a4d94), Color(0xff123c78), Color(0xff0c2b58)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        child: Stack(
          children: [
            // Soft decorative circles.
            Positioned(
              top: -12.w,
              right: -10.w,
              child: _Bubble(size: 42.w, opacity: .07),
            ),
            Positioned(
              bottom: -14.w,
              left: -12.w,
              child: _Bubble(size: 38.w, opacity: .06),
            ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.fromLTRB(6.w, topInset + 2.5.h, 6.w, 4.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      width: logoSize,
                      height: logoSize,
                      padding: EdgeInsets.all(keyboardOpen ? 1.5.w : 2.2.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.white.withOpacity(.35), width: 5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(.22),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/app_logo_new.png',
                        fit: BoxFit.contain,
                        cacheWidth: 400,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    SizedBox(height: keyboardOpen ? 1.6.h : 2.4.h),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22.sp,
                            letterSpacing: .2,
                            fontWeight: FontWeight.w800)),
                    SizedBox(height: .7.h),
                    Text(subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withOpacity(.8),
                            fontSize: 13.5.sp,
                            height: 1.35)),
                  ],
                ),
              ),
            ),
            if (canPop)
              Positioned(
                top: topInset + .6.h,
                left: 2.w,
                child: Material(
                  color: Colors.white.withOpacity(.14),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.opacity, this.color});

  final double size;
  final double opacity;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (color ?? Colors.white).withOpacity(opacity),
      ),
    );
  }
}

class AuthField extends StatelessWidget {
  const AuthField({
    Key? key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.keyboardType,
    this.maxLength,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.prefixText,
    this.textInputAction,
    this.onChanged,
    this.onFieldSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.enabled = true,
    this.focusNode,
  }) : super(key: key);

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final int? maxLength;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      textAlign: textAlign,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      enabled: enabled,
      focusNode: focusNode,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      cursorColor: MyTheme.accent_color,
      style: TextStyle(color: MyTheme.font_grey, fontSize: 15.sp),
      validator: validator,
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        labelStyle: TextStyle(color: MyTheme.medium_grey, fontSize: 14.sp),
        prefixIcon: Icon(icon, color: MyTheme.accent_color, size: 5.5.w),
        prefixText: prefixText,
        prefixStyle: TextStyle(
            color: MyTheme.font_grey,
            fontSize: 15.sp,
            fontWeight: FontWeight.w600),
        errorStyle:
            TextStyle(fontSize: 12.5.sp, color: const Color(0xffd14343)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffd9dfeb)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: MyTheme.accent_color, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffe6e9f0)),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffe8a0a0)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffd14343), width: 1.5),
        ),
      ),
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    Key? key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
  }) : super(key: key);

  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.5.h,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: MyTheme.accent_color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 5.w,
                height: 5.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(label,
                style:
                    TextStyle(fontSize: 15.5.sp, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class AuthSecondaryButton extends StatelessWidget {
  const AuthSecondaryButton(
      {Key? key, required this.label, required this.onTap})
      : super(key: key);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 6.5.h,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: MyTheme.accent_color,
          side: BorderSide(color: MyTheme.accent_color),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
