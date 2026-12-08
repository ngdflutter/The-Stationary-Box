import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
class ToastComponent {
  static showDialog(String msg, context, {duration = 0, gravity = 0}) {
    Fluttertoast.showToast(
     msg: msg,
      toastLength: duration != 0 ? duration : Toast.LENGTH_SHORT,
        gravity: gravity != 0 ? gravity : ToastGravity.BOTTOM,
        backgroundColor: MyTheme.accent_color,
        textColor: MyTheme.white,
        // border: Border(
        //     top: BorderSide(
        //       color: Color.fromRGBO(203, 209, 209, 1),
        //     ),bottom:BorderSide(
        //   color: Color.fromRGBO(203, 209, 209, 1),
        // ),right: BorderSide(
        //   color: Color.fromRGBO(203, 209, 209, 1),
        // ),left: BorderSide(
        //   color: Color.fromRGBO(203, 209, 209, 1),
        // )),
        //backgroundRadius: 6
    );
  }
}
