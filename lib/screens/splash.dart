import 'dart:async';
import 'dart:math' as math;

import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/home_prefetch.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

class Splash extends StatefulWidget {
  @override
  _SplashState createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  // The splash stays at least long enough for the logo animation, and at most
  // 3 s; in between it leaves as soon as the Home data has been prefetched.
  static const Duration _minSplash = Duration(milliseconds: 1500);
  static const Duration _maxSplash = Duration(seconds: 3);
  static const Color _brandOrange = Color(0xffee7b22);

  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;

  PackageInfo _packageInfo = PackageInfo(
    appName: AppConfig.app_name,
    packageName: 'Unknown',
    version: '',
    buildNumber: '',
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _logoFade = CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut));
    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack)));
    _taglineFade = CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOut));
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic)));
    _controller.forward();

    // Start loading Home's data now, while the splash is on screen.
    HomePrefetch.start();
    _initPackageInfo();
    _waitThenGo();
  }

  Future<void> _waitThenGo() async {
    // Stay at least _minSplash for the logo animation, and leave as soon as the
    // prefetch is done — but never later than _maxSplash. Whatever happens
    // (prefetch error, timeout, or anything else), always move on to Main so
    // the splash can never trap the user.
    try {
      await Future.wait([
        Future<void>.delayed(_minSplash),
        HomePrefetch.whenDone(),
      ]).timeout(_maxSplash);
    } catch (e) {
      debugPrint('Splash wait finished early: $e');
    }
    _goToMain();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() => _packageInfo = info);
  }

  void _goToMain() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => Main(),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final logoSize = math.min(size.width * 0.62, 280.0);
    final dpr = MediaQuery.of(context).devicePixelRatio;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Draw edge-to-edge: transparent status bar with dark icons, and a
      // navigation bar that blends into the bottom of the gradient.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: MyTheme.soft_accent_color,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, MyTheme.soft_accent_color],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Soft decorative circles for depth.
                Positioned(
                  top: -size.width * 0.35,
                  right: -size.width * 0.25,
                  child: _blob(
                      size.width * 0.8, MyTheme.accent_color.withOpacity(.05)),
                ),
                Positioned(
                  bottom: -size.width * 0.3,
                  left: -size.width * 0.3,
                  child:
                      _blob(size.width * 0.75, _brandOrange.withOpacity(.06)),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      const Spacer(flex: 5),
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Container(
                            width: logoSize,
                            height: logoSize,
                            padding: EdgeInsets.all(logoSize * 0.06),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: MyTheme.accent_color.withOpacity(.12),
                                  blurRadius: 40,
                                  spreadRadius: 4,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/app_logo_new.png',
                              fit: BoxFit.contain,
                              cacheWidth: (logoSize * dpr).round(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      FadeTransition(
                        opacity: _taglineFade,
                        child: SlideTransition(
                          position: _taglineSlide,
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: _brandOrange,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  'Indian leading stationery B2B portal',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: MyTheme.accent_color,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: .3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(flex: 6),
                      FadeTransition(
                        opacity: _taglineFade,
                        child: Column(
                          children: [
                            SizedBox(
                              width: 120,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  minHeight: 4,
                                  backgroundColor:
                                      MyTheme.accent_color.withOpacity(.1),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      MyTheme.accent_color),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _packageInfo.version.isEmpty
                                  ? ''
                                  : 'Version ${_packageInfo.version}',
                              style: TextStyle(
                                color: MyTheme.medium_grey,
                                fontSize: 12,
                                letterSpacing: .4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _blob(double diameter, Color color) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
