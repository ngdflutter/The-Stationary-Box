import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Drop-in replacement for `FadeInImage.assetNetwork` (same parameter names)
/// that keeps downloaded images in a disk cache.
///
/// `FadeInImage.assetNetwork` only caches in memory, so every product,
/// category and brand image was downloaded again on each app launch and
/// after the in-memory cache evicted it.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    Key? key,
    required this.placeholder,
    required this.image,
    this.fit,
    this.imageErrorBuilder,
  }) : super(key: key);

  /// Asset path shown while loading and, by default, on error.
  final String placeholder;

  /// Full image URL.
  final String image;
  final BoxFit? fit;
  final ImageErrorWidgetBuilder? imageErrorBuilder;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: image,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 200),
      fadeOutDuration: const Duration(milliseconds: 100),
      placeholder: (context, url) => Image.asset(placeholder, fit: fit),
      errorWidget: (context, url, error) => imageErrorBuilder != null
          ? imageErrorBuilder!(context, error, null)
          : Image.asset(placeholder, fit: fit),
    );
  }
}
