import 'dart:ui';

import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:package_info/package_info.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';

class Splash extends StatefulWidget {
  @override
  _SplashState createState() => _SplashState();
}

class _SplashState extends State<Splash> {


  PackageInfo _packageInfo = PackageInfo(
    appName: AppConfig.app_name,
    packageName: 'Unknown',
    version: 'Unknown',
    buildNumber: 'Unknown',
  );

  @override
  void initState() {
    //on Splash Screen hide statusbar
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.bottom]);
    super.initState();
    _initPackageInfo();
  }

  @override
  void dispose() {
    //before going to other screen show statusbar
    SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);
    super.dispose();
  }

  Future<void> _initPackageInfo() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    setState(() {
      _packageInfo = info;
    });
  }

  Future<Widget> loadFromFuture() async {

    // <fetch data from server. ex. login>

    return Future.value( Main());

  }

  @override
  Widget build(BuildContext context) {
    return CustomSplashScreen(
      //comment this
      seconds: 3,


      //comment this
      navigateAfterSeconds: Main(),


      //navigateAfterFuture: loadFromFuture(), //uncomment this
      title: Text(
        "V " + _packageInfo.version,
        style: TextStyle(
            fontWeight: FontWeight.bold, fontSize: 14.0, color: Colors.black),
      ),
      useLoader: false,
      loadingText: Text('',
        style: TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 13.0,
          color: Colors.black,
        ),
      ),
      image: Image.asset("assets/splash_screen_logo.png",
      fit: BoxFit.fill,
      ),
      backgroundImage:
          Image.asset("assets/splash_login_registration_background_image.png"),
      backgroundColor:  Colors.white,
      photoSize: 100.0,
      backgroundPhotoSize: 140.0,
    );
  }
}

class CustomSplashScreen extends StatefulWidget {
  /// Seconds to navigate after for time based navigation
   int? seconds;

  /// App title, shown in the middle of screen in case of no image available
   Text? title;

  /// Page background color
   Color? backgroundColor;

  /// Style for the laodertext
   TextStyle? styleTextUnderTheLoader;

  /// The page where you want to navigate if you have chosen time based navigation
   dynamic navigateAfterSeconds;

  /// Main image size
   double? photoSize;

   double? backgroundPhotoSize;

  /// Triggered if the user clicks the screen
   dynamic onClick;

  /// Loader color
   Color? loaderColor;

  /// Main image mainly used for logos and like that
   Image? image;

   Image? backgroundImage;

  /// Loading text, default: "Loading"
   Text? loadingText;

  ///  Background image for the entire screen
   ImageProvider? imageBackground;

  /// Background gradient for the entire screen
   Gradient? gradientBackground;

  /// Whether to display a loader or not
   bool? useLoader;

  /// Custom page route if you have a custom transition you want to play
   Route? pageRoute;

  /// RouteSettings name for pushing a route with custom name (if left out in MaterialApp route names) to navigator stack (Contribution by Ramis Mustafa)
   String? routeName;

  /// expects a function that returns a future, when this future is returned it will navigate
   Future<dynamic>? navigateAfterFuture;

  /// Use one of the provided factory constructors instead of.
  @protected
  CustomSplashScreen({
    this.loaderColor,
    this.navigateAfterFuture,
    this.seconds,
    this.photoSize,
    this.backgroundPhotoSize,
    this.pageRoute,
    this.onClick,
    this.navigateAfterSeconds,
    this.title = const Text(''),
    this.backgroundColor = Colors.white,
    this.styleTextUnderTheLoader = const TextStyle(
        fontSize: 18.0, fontWeight: FontWeight.bold, color: Colors.black),
    this.image,
    this.backgroundImage,
    this.loadingText = const Text(""),
    this.imageBackground,
    this.gradientBackground,
    this.useLoader = true,
    this.routeName,
  });

  factory CustomSplashScreen.timer(
          {int? seconds,
          Color? loaderColor,
          Color? backgroundColor,
          double? photoSize,
          Text? loadingText,
          Image? image,
          Route? pageRoute,
          dynamic onClick,
          dynamic navigateAfterSeconds,
          Text? title,
          TextStyle? styleTextUnderTheLoader,
          ImageProvider? imageBackground,
          Gradient? gradientBackground,
          bool? useLoader,
          String? routeName}) =>
      CustomSplashScreen(
        loaderColor: loaderColor!,
        seconds: seconds!,
        photoSize: photoSize!,
        loadingText: loadingText!,
        backgroundColor: backgroundColor!,
        image: image!,
        pageRoute: pageRoute!,
        onClick: onClick,
        navigateAfterSeconds: navigateAfterSeconds,
        title: title!,
        styleTextUnderTheLoader: styleTextUnderTheLoader!,
        imageBackground: imageBackground!,
        gradientBackground: gradientBackground!,
        useLoader: useLoader!,
        routeName: routeName!,
      );

  factory CustomSplashScreen.network(
          { Future<dynamic>? navigateAfterFuture,
          Color? loaderColor,
          Color? backgroundColor,
          double? photoSize,
          double? backgroundPhotoSize,
          Text? loadingText,
          Image? image,
          Route? pageRoute,
          dynamic onClick,
          dynamic navigateAfterSeconds,
          Text? title,
          TextStyle? styleTextUnderTheLoader,
          ImageProvider? imageBackground,
          Gradient? gradientBackground,
          bool? useLoader,
          String? routeName}) =>
      CustomSplashScreen(
        loaderColor: loaderColor!,
        navigateAfterFuture: navigateAfterFuture!,
        photoSize: photoSize!,
        backgroundPhotoSize: backgroundPhotoSize!,
        loadingText: loadingText!,
        backgroundColor: backgroundColor!,
        image: image!,
        pageRoute: pageRoute!,
        onClick: onClick,
        navigateAfterSeconds: navigateAfterSeconds,
        title: title!,
        styleTextUnderTheLoader: styleTextUnderTheLoader!,
        imageBackground: imageBackground!,
        gradientBackground: gradientBackground!,
        useLoader: useLoader!,
        routeName: routeName!,
      );

  @override
  _CustomSplashScreenState createState() => _CustomSplashScreenState();
}

class _CustomSplashScreenState extends State<CustomSplashScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.routeName != null &&
        widget.routeName is String &&
        "${widget.routeName![0]}" != "/") {
      throw ArgumentError(
          "widget.routeName must be a String beginning with forward slash (/)");
    }
    if (widget.navigateAfterFuture == null) {
      Timer(Duration(seconds: widget.seconds!), () {
        if (widget.navigateAfterSeconds is String) {
          // It's fairly safe to assume this is using the in-built material
          // named route component
          Navigator.of(context)
              .pushReplacementNamed(widget.navigateAfterSeconds);
        } else if (widget.navigateAfterSeconds is Widget) {
          Navigator.of(context).pushReplacement(widget.pageRoute != null
              ? widget.pageRoute!
              : MaterialPageRoute(
                  settings: widget.routeName != null
                      ? RouteSettings(name: "${widget.routeName}")
                      : null,
                  builder: (BuildContext context) =>
                      widget.navigateAfterSeconds));
        } else {
          throw ArgumentError(
              'widget.navigateAfterSeconds must either be a String or Widget');
        }
      });
    } else {
      widget.navigateAfterFuture!.then((navigateTo) {
        if (navigateTo is String) {
          // It's fairly safe to assume this is using the in-built material
          // named route component
          Navigator.of(context).pushReplacementNamed(navigateTo);
        } else if (navigateTo is Widget) {
          Navigator.of(context).pushReplacement(widget.pageRoute != null
              ? widget.pageRoute!
              : MaterialPageRoute(
                  settings: widget.routeName != null
                      ? RouteSettings(name: "${widget.routeName}")
                      : null,
                  builder: (BuildContext context) => navigateTo));
        } else {
          throw ArgumentError(
              'widget.navigateAfterFuture must either be a String or Widget');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: InkWell(
          onTap: widget.onClick,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  image: widget.imageBackground == null
                      ? null
                      : DecorationImage(
                          fit: BoxFit.cover,
                          image: widget.imageBackground!,
                        ),
                  gradient: widget.gradientBackground,
                  color: widget.backgroundColor,
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    backgroundColor: Colors.transparent,
                    child: Hero(
                      tag: "backgroundImageInSplash",
                      child: Container(child: widget.backgroundImage),
                    ),
                    radius: widget.backgroundPhotoSize,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 120.0),
                    child: Container(
                        width: double.infinity,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 60.0),
                              child: CircleAvatar(
                                backgroundColor: Colors.transparent,
                                child: Hero(
                                  tag: "splashscreenImage",
                                  child: Container(child: widget.image),
                                ),
                                radius: widget.photoSize,
                              ),
                            ),
                            widget.title!,
                            Padding(
                              padding: const EdgeInsets.only(top: 10.0),
                            ),
                            widget.loadingText!
                          ],
                        )),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
