import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class ToastComponent {
  static void showDialog(String msg, BuildContext context,
      {duration = 0, gravity = 0}) {
    final toast = FToast()..init(context);
    // Keep every app toast in a consistent bottom position, even when older
    // call sites still pass CENTER or TOP.
    const toastGravity = ToastGravity.BOTTOM;
    final toastDuration = duration == Toast.LENGTH_LONG
        ? const Duration(seconds: 4)
        : const Duration(seconds: 2);

    toast.showToast(
      gravity: toastGravity,
      toastDuration: toastDuration,
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: 86.w),
          margin: EdgeInsets.symmetric(horizontal: 5.w),
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.1.h),
          decoration: BoxDecoration(
            color: MyTheme.accent_color,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Text(
            msg,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MyTheme.white,
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
