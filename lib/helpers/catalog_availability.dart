import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/api_client.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hides brands and categories that have no products.
///
/// The server lists every brand and category, including empty ones, and does
/// not say how many products each has. So the app asks each one's product
/// list (`/products/brand/{id}`, `/products/category/{id}`) whether it has
/// any. Answers are remembered on the phone, so after the first check lists
/// show straight away and are quietly re-checked in the background.
///
/// When a check fails (no internet, server error) the item is kept: it is
/// better to show an empty brand than to hide one that has products.
class CatalogAvailability {
  CatalogAvailability._();

  static const _prefsKey = 'catalog_has_products_v1';

  /// How long an answer is trusted before it is checked again.
  static const freshFor = Duration(minutes: 10);

  /// Checks run at the same time (each takes about a second).
  static const _parallel = 16;

  static final Map<String, _Answer> _answers = {};
  static final Map<String, Future<bool>> _inFlight = {};
  static Future<void>? _loaded;
  static Timer? _saveTimer;

  static String brandPath(dynamic id) => '/products/brand/$id';
  static String categoryPath(dynamic id) => '/products/category/$id';

  /// Brands with at least one product, in the original order.
  static Future<List<T>> brandsWithProducts<T>(
          Iterable<T> brands, dynamic Function(T) idOf) =>
      withProducts(brands, (b) {
        final id = idOf(b);
        return id == null ? null : brandPath(id);
      });

  /// Categories with at least one product, in the original order.
  static Future<List<T>> categoriesWithProducts<T>(
          Iterable<T> categories, dynamic Function(T) idOf) =>
      withProducts(categories, (c) {
        final id = idOf(c);
        return id == null ? null : categoryPath(id);
      });

  /// Keeps the [items] whose product list ([pathOf]) is not empty.
  ///
  /// Waits only for items never checked before; answers that are merely old
  /// are used as they are and refreshed in the background.
  static Future<List<T>> withProducts<T>(
      Iterable<T> items, String? Function(T) pathOf) async {
    await _load();
    final list = items.toList();
    final paths = list.map(pathOf).toList();

    final unknown = <String>{};
    final stale = <String>{};
    for (final path in paths) {
      if (path == null) continue;
      final answer = _answers[path];
      if (answer == null) {
        unknown.add(path);
      } else if (!answer.isFresh) {
        stale.add(path);
      }
    }

    if (unknown.isNotEmpty) await _checkAll(unknown);
    if (stale.isNotEmpty) unawaited(_checkAll(stale));

    return [
      for (var i = 0; i < list.length; i++)
        if (paths[i] == null || (_answers[paths[i]]?.hasProducts ?? true))
          list[i],
    ];
  }

  /// Without waiting for the network: drops only the [items] already known
  /// to be empty. Use it to show a list at once, then refine it with
  /// [withProducts].
  static Future<List<T>> knownWithProducts<T>(
      Iterable<T> items, String? Function(T) pathOf) async {
    await _load();
    return [
      for (final item in items)
        if (_answers[pathOf(item) ?? '']?.hasProducts != false) item,
    ];
  }

  /// Forgets every answer (e.g. after changing language).
  static Future<void> clear() async {
    _answers.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  static Future<void> _checkAll(Set<String> paths) async {
    final queue = paths.toList();
    var next = 0;
    Future<void> worker() async {
      while (next < queue.length) {
        final path = queue[next++];
        await _check(path);
      }
    }

    await Future.wait(
        List.generate(math.min(_parallel, queue.length), (_) => worker()));
    _scheduleSave();
  }

  static Future<bool> _check(String path) {
    return _inFlight[path] ??= _ask(path).whenComplete(() {
      _inFlight.remove(path);
    });
  }

  static Future<bool> _ask(String path) async {
    try {
      final response =
          await http.get(Uri.parse('${AppConfig.BASE_URL}$path'));
      final hasProducts = parseHasProducts(response.statusCode, response.body);
      if (hasProducts == null) return _answers[path]?.hasProducts ?? true;
      _answers[path] = _Answer(hasProducts, DateTime.now());
      return hasProducts;
    } catch (e) {
      debugPrint('Product check $path failed: $e');
      return _answers[path]?.hasProducts ?? true;
    }
  }

  /// true / false from a product-list reply, or null when the reply can't
  /// be trusted (an error page), in which case nothing is hidden.
  @visibleForTesting
  static bool? parseHasProducts(int statusCode, String body) {
    if (statusCode != 200) return null;
    try {
      final json = jsonDecode(body);
      if (json is! Map) return null;
      final meta = json['meta'];
      final total = meta is Map ? meta['total'] : null;
      if (total is num) return total > 0;
      final data = json['data'];
      if (data is List) return data.isNotEmpty;
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _load() => _loaded ??= () async {
        try {
          final prefs = await SharedPreferences.getInstance();
          final raw = prefs.getString(_prefsKey);
          if (raw == null) return;
          final map = jsonDecode(raw) as Map<String, dynamic>;
          map.forEach((path, value) {
            if (value is List && value.length == 2) {
              _answers.putIfAbsent(
                  path,
                  () => _Answer(value[0] == true,
                      DateTime.fromMillisecondsSinceEpoch(value[1] as int)));
            }
          });
        } catch (e) {
          debugPrint('Could not read saved product checks: $e');
        }
      }();

  static void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            _prefsKey,
            jsonEncode({
              for (final e in _answers.entries)
                e.key: [e.value.hasProducts, e.value.at.millisecondsSinceEpoch],
            }));
      } catch (e) {
        debugPrint('Could not save product checks: $e');
      }
    });
  }

  @visibleForTesting
  static void debugReset() {
    _answers.clear();
    _inFlight.clear();
    _loaded = null;
    _saveTimer?.cancel();
  }
}

class _Answer {
  _Answer(this.hasProducts, this.at);
  final bool hasProducts;
  final DateTime at;
  bool get isFresh => DateTime.now().difference(at) < CatalogAvailability.freshFor;
}
