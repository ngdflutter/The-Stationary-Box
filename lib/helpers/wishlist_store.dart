import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/repositories/wishlist_repository.dart';
import 'package:flutter/foundation.dart';

/// The signed-in user's liked products, shared by every screen.
///
/// Product cards, the product page and the Wishlist screen all read and
/// update this one set, so liking a product anywhere shows everywhere.
/// It is loaded once per signed-in user (`/wishlists/{user_id}`).
class WishlistStore {
  WishlistStore._();

  /// Product ids in the wishlist. Listen to rebuild when it changes.
  static final ValueNotifier<Set<int>> likedIds = ValueNotifier(<int>{});

  static int? _loadedForUser;
  static Future<void>? _loading;

  static bool contains(dynamic productId) {
    final id = _toInt(productId);
    return id != null && likedIds.value.contains(id);
  }

  /// Marks a product as liked or not, everywhere.
  static void set(dynamic productId, bool liked) {
    final id = _toInt(productId);
    if (id == null) return;
    final next = Set<int>.of(likedIds.value);
    final changed = liked ? next.add(id) : next.remove(id);
    if (changed) likedIds.value = next;
  }

  /// Loads the wishlist if it hasn't been loaded for this user yet.
  static Future<void> ensureLoaded({bool force = false}) {
    if (is_logged_in.$ != true) {
      clear();
      return Future.value();
    }
    final userId = user_id.$;
    if (!force && _loadedForUser == userId) return Future.value();
    return _loading ??= _load(userId).whenComplete(() => _loading = null);
  }

  static Future<void> _load(int userId) async {
    try {
      final response = await WishListRepository().getUserWishlist();
      final ids = <int>{};
      for (final item in response.wishlist_items ?? []) {
        final id = _toInt(item?.product?.id);
        if (id != null) ids.add(id);
      }
      // Keep likes made while the list was loading.
      if (user_id.$ == userId) {
        likedIds.value = {...ids};
        _loadedForUser = userId;
      }
    } catch (e) {
      debugPrint('Wishlist load failed: $e');
    }
  }

  /// Signed out: forget the old user's likes.
  static void clear() {
    _loadedForUser = null;
    if (likedIds.value.isNotEmpty) likedIds.value = <int>{};
  }

  static int? _toInt(dynamic v) =>
      v is int ? v : (v == null ? null : int.tryParse('$v'));
}
