import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/cart.dart';
import 'package:active_ecommerce_flutter/screens/category_list.dart';
import 'package:active_ecommerce_flutter/screens/home.dart';
import 'package:active_ecommerce_flutter/screens/profile.dart';
import 'package:active_ecommerce_flutter/screens/filter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class Main extends StatefulWidget {
  Main({Key? key, go_back = true}) : super(key: key);

  bool? go_back;

  @override
  _MainState createState() => _MainState();
}

class _MainState extends State<Main> {
  int _currentIndex = 0;
  var _children = [
    Home(),
    Filter(
      selected_filter: "brands",
    ),
    Home(),
    Cart(has_bottomnav: true),
    Profile()
  ];

  void onTapped(int i) {
    setState(() {
      _currentIndex = i;
    });
  }

  void initState() {
    // TODO: implement initState
    //re appear statusbar in case it was not there in the previous page
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return widget.go_back!;
      },
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          extendBody: true,
          body: _children[_currentIndex],
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          //specify the location of the FAB
          floatingActionButton: Visibility(
            visible: MediaQuery.of(context).viewInsets.bottom ==
                0.0, // if the kyeboard is open then hide, else show
            child: FloatingActionButton(
              backgroundColor: MyTheme.accent_color,
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) {
                  return CategoryList(is_base_category: true);
                }));
              },
              tooltip: "Categories",
              elevation: 8.0,
              child: Image.asset(
                'assets/store.png',
                width: 8.w,
                height: 8.w,
              ),
            ),
          ),
          bottomNavigationBar: BottomAppBar(
            color: Colors.transparent,
            elevation: 0,
            notchMargin: 8,
            shape: const CircularNotchedRectangle(),
            child: SafeArea(
              top: false,
              child: Container(
                height: 11.h,
                margin: EdgeInsets.zero,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: MyTheme.light_grey,
                    width: .3.w,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.10),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  onTap: onTapped,
                  currentIndex: _currentIndex,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  selectedItemColor: MyTheme.accent_color,
                  unselectedItemColor: Color.fromRGBO(153, 153, 153, 1),
                  selectedFontSize: 12.sp,
                  unselectedFontSize: 12.sp,
                  selectedLabelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                  unselectedLabelStyle: const TextStyle(height: 1.1),
                  items: [
                  BottomNavigationBarItem(
                    icon: Padding(
                      padding: EdgeInsets.only(bottom: .5.h),
                      child: Image.asset(
                        "assets/home.png",
                        color: _currentIndex == 0
                            ? Colors.red
                            : Color.fromRGBO(153, 153, 153, 1),
                        height: 5.5.w,
                      ),
                    ),
                    label: AppLocalizations.of(context)!
                        .main_screen_bottom_navigation_home,
                  ),
                  BottomNavigationBarItem(
                    icon: Padding(
                      padding: EdgeInsets.only(bottom: .5.h),
                      child: Image.asset(
                        "assets/categories.png",
                        color: _currentIndex == 1
                            ? Colors.red
                            : Color.fromRGBO(153, 153, 153, 1),
                        height: 5.5.w,
                      ),
                    ),
                    label: "Brands",
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(
                      Icons.circle,
                      color: Colors.transparent,
                    ),
                    label: "",
                  ),
                  BottomNavigationBarItem(
                      icon: Padding(
                        padding: EdgeInsets.only(bottom: .5.h),
                        child: Image.asset(
                          "assets/cart.png",
                          color: _currentIndex == 3
                              ? Colors.red
                              : Color.fromRGBO(153, 153, 153, 1),
                          height: 5.5.w,
                        ),
                      ),
                      label: AppLocalizations.of(context)!
                          .main_screen_bottom_navigation_cart),
                  BottomNavigationBarItem(
                    icon: Padding(
                      padding: EdgeInsets.only(bottom: .5.h),
                      child: Image.asset(
                        "assets/profile.png",
                        color: _currentIndex == 4
                            ? Colors.red
                            : Color.fromRGBO(153, 153, 153, 1),
                        height: 5.5.w,
                      ),
                    ),
                    label: AppLocalizations.of(context)!
                        .main_screen_bottom_navigation_profile,
                  ),
                  ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
