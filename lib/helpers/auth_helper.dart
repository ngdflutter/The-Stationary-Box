import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/helpers/wishlist_store.dart';

class AuthHelper {
  /// Saves the login returned by the sign-up OTP check (/auth/verifyLoginOtp).
  /// Returns true when the user is signed in.
  ///
  /// A phone-only account has no email, so the server sends `null` for it.
  /// Saving that null into the (text) email field used to throw right after
  /// "Successfully logged in", leaving the user half signed in on the OTP
  /// screen with "Could not verify the code". Every field now falls back to
  /// an empty value instead.
  bool setUserData(loginResponse) {
    if (loginResponse?.result != true) return false;
    final token = (loginResponse.accessToken ?? '').toString();
    if (token.isEmpty) return false;
    final user = loginResponse.user;
    final id = user?.id;

    access_token.$ = token;
    access_token.save();
    user_id.$ = id is int ? id : int.tryParse('${id ?? ''}') ?? 0;
    user_id.save();
    user_name.$ = (user?.name ?? '').toString();
    user_name.save();
    user_email.$ = (user?.email ?? '').toString();
    user_email.save();
    user_phone.$ = (user?.phone ?? '').toString();
    user_phone.save();
    avatar_original.$ = (user?.avatarOriginal ?? '').toString();
    avatar_original.save();
    // Marked signed in last, once everything else is saved.
    is_logged_in.$ = true;
    is_logged_in.save();
    return true;
  }

  /// Sets the app's auth state from the raw JSON map returned by the
  /// Firebase login endpoint (/api/v2/auth/firebaseLogin). Returns true on success.
  bool setUserDataFromMap(Map<String, dynamic> data) {
    if (data['result'] == true) {
      is_logged_in.$ = true;
      is_logged_in.save();
      access_token.$ = (data['access_token'] ?? "").toString();
      access_token.save();

      final rawUser = data['user'];
      final user =
          rawUser is Map<String, dynamic> ? rawUser : <String, dynamic>{};
      final id = user['id'];
      user_id.$ = id is int ? id : int.tryParse('${id ?? ''}') ?? 0;
      user_id.save();
      user_name.$ = (user['name'] ?? "").toString();
      user_name.save();
      user_email.$ = (user['email'] ?? "").toString();
      user_email.save();
      user_phone.$ = (user['phone'] ?? "").toString();
      user_phone.save();
      avatar_original.$ = (user['avatar_original'] ?? "").toString();
      avatar_original.save();
      return true;
    }
    return false;
  }

  clearUserData() {
      WishlistStore.clear();

      is_logged_in.$ = false;
      is_logged_in.save();
      access_token.$ = "";
      access_token.save();
      user_id.$ = 0;
      user_id.save();
      user_name.$ = "";
      user_name.save();
      user_phone.$ = "";
      user_phone.save();
      avatar_original.$ = "";
      avatar_original.save();
  }
}
