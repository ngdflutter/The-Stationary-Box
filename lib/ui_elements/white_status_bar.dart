import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Status bar style used on every screen: white bar, dark icons and text.
const SystemUiOverlayStyle kWhiteStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.white,
  statusBarIconBrightness: Brightness.dark, // Android: dark icons
  statusBarBrightness: Brightness.light, // iOS: dark text
);

/// Wraps the whole app so the status bar is always white with black icons.
///
/// Android 15+ draws apps edge to edge and ignores statusBarColor, and each
/// AppBar / header used to pick its own icon colour from its background. So
/// instead the app paints a white strip of status-bar height itself and lays
/// every screen out below it. The style annotation covers the strip, so no
/// screen's AppBar can switch the icons back to white.
class WhiteStatusBar extends StatelessWidget {
  final Widget child;

  const WhiteStatusBar({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kWhiteStatusBar,
      child: ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: EdgeInsets.only(top: top),
          // Screens below no longer need to leave room for the status bar.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ),
    );
  }
}
