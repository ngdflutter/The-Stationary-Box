import 'dart:io';
import 'package:active_ecommerce_flutter/ui_elements/white_status_bar.dart';

import 'package:active_ecommerce_flutter/other_config.dart';
import 'package:active_ecommerce_flutter/repositories/signupotp_repository.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/splash.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_value/shared_value.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'app_config.dart';
import 'package:active_ecommerce_flutter/services/push_notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:one_context/one_context.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import '../l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_flutter/providers/locale_provider.dart';
import 'package:active_ecommerce_flutter/services/navigation_service.dart';
import 'lang_config.dart';

main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    print('Firebase initialized: ${Firebase.app().options.projectId}');
  } catch (e) {
    print('Firebase initialization failed: $e');
  }
  ErrorWidget.builder = (FlutterErrorDetails details) {
    final message = details.exceptionAsString();
    final isImageFailure = message.contains('Invalid image data') ||
        message.contains('ImageCodecException') ||
        message.contains('NetworkImageLoadException') ||
        message.contains('NetworkImage');

    if (isImageFailure) {
      return Image.asset(
        'assets/placeholder.png',
        fit: BoxFit.contain,
      );
    }

    return ErrorWidget.withDetails(error: details.exception is FlutterError
        ? details.exception as FlutterError
        : FlutterError(details.exceptionAsString()));
  };
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Refreshes the signed-in user's details in the background. It must never
  // throw: the server sometimes answers with an HTML page, and a failure here
  // simply keeps the details saved from last time.
  fetch_user() async {
    if ((access_token.$ ?? '').isEmpty) return;
    try {
      final user = await SignupOtpRepository().getUserByTokenResponse();
      if (user.result != true) return;

      is_logged_in.$ = true;
      is_logged_in.save();
      if (user.id != null) {
        user_id.$ = user.id!;
        user_id.save();
      }
      user_name.$ = user.name ?? user_name.$;
      user_name.save();
      user_email.$ = user.email ?? user_email.$;
      user_email.save();
      user_phone.$ = user.phone ?? user_phone.$;
      user_phone.save();
      avatar_original.$ = user.avatar_original ?? avatar_original.$;
      avatar_original.save();
    } catch (e) {
      debugPrint('Could not refresh the signed-in user: $e');
    }
  }

  // SharedValue must be initialised before any saved value is loaded. The
  // loads used to start first, while wrapApp only ran when the first frame
  // was built; whenever a saved value came back before that, writing it
  // threw "SharedValue was not initalized" and the value was lost (for
  // access_token, the user looked signed out after reopening the app).
  final app = SharedValue.wrapApp(MyApp());

  app_language.load();
  app_mobile_language.load();
  app_language_rtl.load();

  access_token.load().whenComplete(() {
    fetch_user();
  });

  // White status bar with dark icons from the very first frame.
  SystemChrome.setSystemUIOverlayStyle(kWhiteStatusBar.copyWith(
    systemNavigationBarDividerColor: Colors.transparent,
  ));

  runApp(
    ResponsiveSizer(
      builder: (context, orientation, screenType) => app,
    ),
  );
}

class MyApp extends StatefulWidget {
  // This widget is the root of your application.

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  PackageInfo _packageInfo = PackageInfo(
    appName: AppConfig.app_name,
    packageName: 'Unknown',
    version: 'Unknown',
    buildNumber: 'Unknown',
  );
  String PLAY_STORE_URL =
      'https://play.google.com/store/apps/details?id=birth.day.bash';

  var two = 10;
  versionCheck(context) async {
    //Get Current installed version of app
    final PackageInfo info = await PackageInfo.fromPlatform();
    double currentVersion =
        double.parse(info.version.trim().replaceAll(".", ""));

    //Get Latest version info from firebase config
    // FirebaseRemoteConfig remoteConfig = await FirebaseRemoteConfig.instance;

    /*   try {
      // Using default duration to force fetching from remote server.
      await remoteConfig.fetch();
      await remoteConfig.fetchAndActivate();
      remoteConfig.getString('force_update_current_version');
      double newVersion = double.parse(remoteConfig
          .getString('force_update_current_version')
          .trim()
          .replaceAll(".", ""));
      if (newVersion > currentVersion) {
        _showVersionDialog(context);
      }
    } catch (exception) {
      // Fetch throttled.
      print(exception);
    } catch (exception) {
      print('Unable to fetch remote config. Cached or default values will be '
          'used');
    }*/
  }

  _launchURL(String url) async {
    if (await canLaunch(url)) {
      await launch(url);
    } else {
      throw 'Could not launch $url';
    }
  }

  @override
  void initState() {
    super.initState();
    try {
      versionCheck(context);
    } catch (e) {
      print(e);
    }
    _initPackageInfo();

    if (OtherConfig.USE_PUSH_NOTIFICATION) {
      Future.delayed(Duration(milliseconds: 100), () async {
        PushNotificationService().initialise();
      });
    }
  }

  Future<void> _initPackageInfo() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    setState(() {
      _packageInfo = info;
      // print(_packageInfo.appName);
      // print(_packageInfo.buildNumber);
      // print(_packageInfo.version);
      // print(_packageInfo.packageName);

      var one = int.parse(_packageInfo.buildNumber);

      if (one < two) {
        print('1212');
      } else {
        print(one);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ],
        child: Consumer<LocaleProvider>(builder: (context, provider, snapshot) {
          return MaterialApp(
            builder: (context, child) =>
                WhiteStatusBar(child: OneContext().builder(context, child)),
            navigatorKey: OneContext().navigator.key,
            title: AppConfig.app_name,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              primaryColor: MyTheme.white,
              visualDensity: VisualDensity.adaptivePlatformDensity,
              // Keep every AppBar's background stable while content scrolls.
              // Individual AppBars can still override this when needed.
              appBarTheme: const AppBarTheme(
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: kWhiteStatusBar,
              ),
              splashFactory: NoSplash.splashFactory,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,
              //accentColor: MyTheme.accent_color,
              /*textTheme: TextTheme(
              bodyText1: TextStyle(),
              bodyText2: TextStyle(fontSize: 12.0),
            )*/
              //
              // the below code is getting fonts from http
              textTheme: GoogleFonts.sourceSans3TextTheme(textTheme).copyWith(
                bodyMedium:
                    GoogleFonts.sourceSans3(textStyle: textTheme.bodyMedium),
                bodyLarge: GoogleFonts.sourceSans3(
                    textStyle: textTheme.bodyLarge, fontSize: 12),
              ),
            ),
            localizationsDelegates: [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              AppLocalizations.delegate,
            ],
            locale: provider.locale,
            supportedLocales: LangConfig().supportedLocales(),
            home: Splash(),
            //home: Main(),
          );
        }));
  }

  _showVersionDialog(context) async {
    await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        String title = "New Update Available";
        String message =
            "There is a newer version of app available please update it now.";
        String btnLabel = "Update Now";
        String btnLabelCancel = "Later";
        return Platform.isIOS
            ? new CupertinoAlertDialog(
                title: Text(title),
                content: Text(message),
                actions: <Widget>[
                  ElevatedButton(
                    child: Text(btnLabel),
                    onPressed: () {},
                  ),
                  ElevatedButton(
                    child: Text(btnLabelCancel),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              )
            : new AlertDialog(
                title: Text(title),
                content: Text(message),
                actions: <Widget>[
                  ElevatedButton(
                    child: Text(btnLabel),
                    onPressed: () => _launchURL(PLAY_STORE_URL),
                  ),
                  ElevatedButton(
                    child: Text(btnLabelCancel),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              );
      },
    );
  }
}
