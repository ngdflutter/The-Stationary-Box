import 'package:active_ecommerce_flutter/app_config.dart';

/// Full URL of the user's profile photo, or null when there is none.
/// The server sends either a full URL or a path under the public folder.
String? avatarImageUrl(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty || value == 'null') return null;
  if (value.startsWith('http://') || value.startsWith('https://')) {
    return value;
  }
  final path = value.startsWith('/') ? value.substring(1) : value;
  return AppConfig.BASE_PATH + path;
}

/// "Savan Pipaliya" -> "SP", "Pooja" -> "PO", "" -> "U".
String userInitials(String? name) {
  final parts = (name ?? '').trim().split(RegExp(r'\s+'))
    ..removeWhere((p) => p.isEmpty);
  if (parts.isEmpty) return 'U';
  String first(String v) => String.fromCharCode(v.runes.first);
  if (parts.length == 1) {
    return String.fromCharCodes(parts.first.runes.take(2)).toUpperCase();
  }
  return '${first(parts.first)}${first(parts.last)}'.toUpperCase();
}
