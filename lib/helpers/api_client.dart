// Shared HTTP client for every API call in the app.
//
// The repositories used to call the top-level `http.get/post/delete`, which
// open a brand-new connection for every request (DNS + TCP + TLS handshake,
// ~0.6–0.7 s against the API server) and then throw it away. Measured on the
// live API, a reused connection brings a typical request from ~1.0 s down to
// ~0.35 s.
//
// Every request is also bounded by a timeout, so a slow or silent server can
// never leave a screen waiting forever: the call fails with a
// TimeoutException that the screen turns into a "Try again" message.
//
// Public catalog GETs (sliders, categories, brands, product lists) are kept
// for a short time, and identical requests that are already in flight are
// shared, so moving between screens does not download the same data twice.
// Anything sent with an Authorization header (cart, wishlist, orders,
// profile...) is never cached.
//
// Repositories import this file with `as http`, so call sites stay
// `http.get(...)`, `http.post(...)`, `http.delete(...)`.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

export 'package:http/http.dart' show Response, ClientException;

/// Longest a single GET attempt may take.
const Duration _getTimeout = Duration(seconds: 15);

/// POST/DELETE may do more work on the server (placing an order, uploading).
const Duration _writeTimeout = Duration(seconds: 30);

/// How long a public catalog response is reused.
const Duration _cacheTtl = Duration(seconds: 90);
const int _cacheMaxEntries = 120;

http.Client _client = IOClient(
  HttpClient()
    // Fail fast when the network is unreachable instead of hanging.
    ..connectionTimeout = const Duration(seconds: 10)
    // The API server (Apache) closes idle keep-alive connections after ~5 s.
    // Drop ours a little earlier so we never reuse a socket it already closed.
    ..idleTimeout = const Duration(seconds: 4),
);

/// Path fragments of public, rarely-changing catalog endpoints. Product
/// details, variant price and stock are deliberately not here.
const List<String> _cacheablePaths = [
  '/sliders',
  '/categories',
  '/sub-categories',
  '/brands',
  '/filter/',
  '/products/featured',
  '/products/best-seller',
  '/products/todays-deal',
  '/products/category/',
  '/products/brand/',
  '/products/related/',
  '/products/top-from-seller/',
  '/flash-deals',
  '/shops',
  '/business-settings',
];

class _CacheEntry {
  _CacheEntry(this.response) : storedAt = DateTime.now();
  final http.Response response;
  final DateTime storedAt;
  bool get isFresh => DateTime.now().difference(storedAt) < _cacheTtl;
}

final Map<String, _CacheEntry> _cache = {};
final Map<String, Future<http.Response>> _inFlight = {};

bool _isCacheable(Uri url, Map<String, String>? headers) {
  if (headers != null &&
      headers.keys.any((k) => k.toLowerCase() == 'authorization')) {
    return false;
  }
  final path = url.path;
  return _cacheablePaths.any(path.contains);
}

String _cacheKey(Uri url, Map<String, String>? headers) =>
    '${headers?['App-Language'] ?? ''}|$url';

/// Forgets every cached response (e.g. after the language changes).
void clearApiCache() => _cache.clear();

/// Tests only: route every request through [client] (a fake server).
@visibleForTesting
void debugSetApiHttpClient(http.Client client) {
  _client = client;
  _cache.clear();
  _inFlight.clear();
}

Future<http.Response> _getOnce(Uri url, Map<String, String>? headers) =>
    _client.get(url, headers: headers).timeout(_getTimeout);

/// GET is idempotent, so it is retried once if a pooled connection turns out
/// to have been closed by the server between requests. A timeout is not
/// retried: that would double the wait.
Future<http.Response> _getWithRetry(Uri url, Map<String, String>? headers) async {
  try {
    return await _getOnce(url, headers);
  } on TimeoutException {
    rethrow;
  } on http.ClientException {
    return _getOnce(url, headers);
  } on SocketException {
    return _getOnce(url, headers);
  } on HttpException {
    return _getOnce(url, headers);
  }
}

Future<http.Response> get(Uri url, {Map<String, String>? headers}) {
  if (!_isCacheable(url, headers)) return _getWithRetry(url, headers);

  final key = _cacheKey(url, headers);
  final cached = _cache[key];
  if (cached != null && cached.isFresh) return Future.value(cached.response);

  // Share an identical request that is already running.
  final running = _inFlight[key];
  if (running != null) return running;

  final request = _getWithRetry(url, headers).then((response) {
    if (response.statusCode == 200) {
      if (_cache.length >= _cacheMaxEntries) {
        _cache.remove(_cache.keys.first); // oldest entry
      }
      _cache[key] = _CacheEntry(response);
    }
    return response;
  }).whenComplete(() {
    // Block body on purpose: `=> _inFlight.remove(key)` would return this
    // very future, and whenComplete would then wait on itself forever.
    _inFlight.remove(key);
  });

  _inFlight[key] = request;
  return request;
}

// POST/DELETE are not retried automatically: repeating them could, for
// example, place the same order twice.
Future<http.Response> post(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    _client
        .post(url, headers: headers, body: body, encoding: encoding)
        .timeout(_writeTimeout);

Future<http.Response> delete(Uri url,
        {Map<String, String>? headers, Object? body, Encoding? encoding}) =>
    _client
        .delete(url, headers: headers, body: body, encoding: encoding)
        .timeout(_writeTimeout);
