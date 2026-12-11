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
  Main({Key? key, this.go_back = true}) : super(key: key);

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
      isMainTab: true,
    ),
    Cart(has_bottomnav: true),
    Profile()
  ];

  // Home and Brands keep their state, so switching back to them no longer
  // reloads all their data. Cart and Profile are rebuilt on every visit so
  // they always show fresh data (cart contents, counters).
  static const Set<int> _keepAliveTabs = {0, 1};
  final Set<int> _visitedTabs = {0};

  void onTapped(int i) {
    setState(() {
      _currentIndex = i;
      _visitedTabs.add(i);
    });
  }

  Widget _buildBody() {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final i in _keepAliveTabs)
          if (_visitedTabs.contains(i))
            KeyedSubtree(
              key: ValueKey('main-tab-$i'),
              child: Offstage(
                offstage: _currentIndex != i,
                child: TickerMode(
                  enabled: _currentIndex == i,
                  child: _children[i],
                ),
              ),
            ),
        if (!_keepAliveTabs.contains(_currentIndex))
          KeyedSubtree(
            key: ValueKey('main-tab-$_currentIndex'),
            child: _children[_currentIndex],
          ),
      ],
    );
  }

  Widget _buildBottomNavItem({
    required int index,
    required String asset,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    final color =
        isSelected ? Colors.white : const Color.fromRGBO(153, 153, 153, 1);

    return Expanded(
      child: InkWell(
        onTap: () => onTapped(index),
        child: Center(
          child: Container(
            width: 30.w,
            height: 5.h,
            margin: EdgeInsets.symmetric(horizontal: 1.2.w, vertical: 1.h),
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            decoration: BoxDecoration(
              color: isSelected ? MyTheme.accent_color : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(asset, color: color, height: 5.w, width: 5.w),
                SizedBox(width: 2.5.w),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 14.sp,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
        return widget.go_back ?? true;
      },
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          extendBody: false,
          body: _buildBody(),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: MyTheme.light_grey, width: .3.w),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(.08),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 8.h,
                child: Row(
                  children: [
                    _buildBottomNavItem(
                      index: 0,
                      asset: 'assets/home.png',
                      label: AppLocalizations.of(context)!
                          .main_screen_bottom_navigation_home,
                    ),
                    _buildBottomNavItem(
                      index: 1,
                      asset: 'assets/categories.png',
                      label: 'Brands',
                    ),
                    _buildBottomNavItem(
                      index: 2,
                      asset: 'assets/cart.png',
                      label: AppLocalizations.of(context)!
                          .main_screen_bottom_navigation_cart,
                    ),
                    _buildBottomNavItem(
                      index: 3,
                      asset: 'assets/profile.png',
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
    );
  }
}
