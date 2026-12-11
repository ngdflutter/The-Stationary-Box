import 'package:flutter/services.dart';

/// Opens the phone's own share menu (WhatsApp, Messages, Gmail...).
/// Handled in android/.../MainActivity.kt and ios/Runner/AppDelegate.swift.
class NativeShare {
  NativeShare._();

  static const MethodChannel _channel = MethodChannel('thestationerybox/share');

  static Future<void> shareText(String text, {String? subject}) async {
    await _channel.invokeMethod<bool>(
        'shareText', {'text': text, if (subject != null) 'subject': subject});
  }
}
