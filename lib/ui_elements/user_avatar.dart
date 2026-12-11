import 'dart:async';
import 'dart:io';

import 'package:active_ecommerce_flutter/helpers/avatar.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// The signed-in user's round avatar: their profile photo when they have
/// one, otherwise their initials. Rebuilds by itself when the photo or name
/// changes, so every screen shows the same thing.
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    Key? key,
    required this.size,
    this.background,
    this.initialsColor = Colors.white,
    this.border,
    this.shadow = false,
    this.localFile,
  }) : super(key: key);

  final double size;
  final Color? background;
  final Color initialsColor;
  final BoxBorder? border;
  final bool shadow;

  /// A photo just picked on this phone, shown while it uploads.
  final File? localFile;

  /// Tests replace the network photo loader (it needs the phone's cache).
  @visibleForTesting
  static Widget Function(String url, Widget fallback)? debugPhotoBuilder;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  // Follow photo and name changes made on any screen.
  late final List<StreamSubscription> _subs = [
    avatar_original.stream.listen((_) => _changed()),
    user_name.stream.listen((_) => _changed()),
  ];

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _subs;
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final localFile = widget.localFile;
    final url = avatarImageUrl(avatar_original.of(context));
    final initials = Center(
      child: Text(
        userInitials(user_name.of(context)),
        style: TextStyle(
          color: widget.initialsColor,
          fontSize: size * .34,
          fontWeight: FontWeight.w800,
          letterSpacing: .5,
        ),
      ),
    );

    Widget content;
    if (localFile != null) {
      content = Image.file(localFile, fit: BoxFit.cover);
    } else if (url != null && UserAvatar.debugPhotoBuilder != null) {
      content = UserAvatar.debugPhotoBuilder!(url, initials);
    } else if (url != null) {
      content = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, __) => initials,
        errorWidget: (_, __, ___) => initials,
      );
    } else {
      content = initials;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: widget.background ?? MyTheme.accent_color,
        shape: BoxShape.circle,
        border: widget.border,
        boxShadow: widget.shadow
            ? [
                BoxShadow(
                  color: MyTheme.accent_color.withOpacity(.18),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipOval(child: SizedBox.expand(child: content)),
    );
  }
}
