import 'package:active_ecommerce_flutter/data_model/category_response.dart';
import 'package:active_ecommerce_flutter/data_model/product_mini_response.dart';
import 'package:active_ecommerce_flutter/data_model/slider_response.dart';
import 'package:active_ecommerce_flutter/repositories/category_repository.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/repositories/sliders_repository.dart';

/// Starts the Home screen's first requests while the splash screen is still
/// showing, instead of waiting for the splash to finish before loading.
///
/// Each prefetched result is handed out once (to the first Home load); pull-
/// to-refresh and later loads always go to the network.
class HomePrefetch {
  static Future<SliderResponse>? _sliders;
  static Future<CategoryResponse>? _categories;
  static Future<ProductMiniResponse>? _products;

  static void start() {
    _sliders ??= _quiet(SlidersRepository().getSliders());
    _categories ??= _quiet(CategoryRepository().getFeturedCategories());
    _products ??=
        _quiet(ProductRepository().getFeaturedProducts(page: 1));
  }

  /// Completes when every prefetch has finished (successfully or not).
  /// `async` so the returned future is genuinely `Future<void>` at runtime,
  /// which keeps `.timeout()` callers type-safe.
  static Future<void> whenDone() async {
    await Future.wait<void>([
      _sliders ?? Future.value(),
      _categories ?? Future.value(),
      _products ?? Future.value(),
    ].map((f) => f.then<void>((_) {}, onError: (_) {})));
  }

  static Future<SliderResponse> sliders() {
    final f = _sliders;
    _sliders = null;
    return f ?? SlidersRepository().getSliders();
  }

  static Future<CategoryResponse> featuredCategories() {
    final f = _categories;
    _categories = null;
    return f ?? CategoryRepository().getFeturedCategories();
  }

  /// Only page 1 is prefetched; other pages always hit the network.
  static Future<ProductMiniResponse> featuredProducts(int page) {
    if (page != 1) return ProductRepository().getFeaturedProducts(page: page);
    final f = _products;
    _products = null;
    return f ?? ProductRepository().getFeaturedProducts(page: 1);
  }

  /// Marks the future's error as handled so an unused failed prefetch does
  /// not surface as an "unhandled exception"; whoever awaits it still gets
  /// the error.
  static Future<T> _quiet<T>(Future<T> future) {
    future.then((_) {}, onError: (_) {});
    return future;
  }
}
