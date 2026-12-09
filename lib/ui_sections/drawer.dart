import 'package:active_ecommerce_flutter/screen_sections/newlogin.dart';
import 'package:active_ecommerce_flutter/screens/ContactUs.dart';
import 'package:active_ecommerce_flutter/screens/change_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/screens/profile.dart';
import 'package:active_ecommerce_flutter/screens/order_list.dart';
import 'package:active_ecommerce_flutter/screens/wishlist.dart';

import 'package:active_ecommerce_flutter/screens/login.dart';
import 'package:active_ecommerce_flutter/screens/messenger_list.dart';
// import 'package:active_ecommerce_flutter/screens/wallet.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class MainDrawer extends StatefulWidget {
  const MainDrawer({
    Key? key,
  }) : super(key: key);

  @override
  _MainDrawerState createState() => _MainDrawerState();
}

class _MainDrawerState extends State<MainDrawer> {
  onTapLogout(context) async {
    AuthHelper().clearUserData();

    /*
    var logoutResponse = await AuthRepository()
            .getLogoutResponse();


    if(logoutResponse.result == true){
         ToastComponent.showDialog(logoutResponse.message, context,
                   gravity: Toast.CENTER, duration: Toast.LENGTH_LONG);
         }
         */
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      return NewLogin();
    }));
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    print(is_logged_in.$);
    print(access_token.$);
    print(user_name.$);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  children: [
                    _drawerTile(Icons.home_outlined,
                        AppLocalizations.of(context)!.main_drawer_home, () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => Main()));
                    }, selected: true),
                    if (is_logged_in.$ == true) ...[
                      _drawerTile(Icons.person_outline,
                          AppLocalizations.of(context)!.main_drawer_profile, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => Profile(show_back_button: true)));
                      }),
                      _drawerTile(Icons.receipt_long_outlined,
                          AppLocalizations.of(context)!.main_drawer_orders, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => OrderList(from_checkout: false)));
                      }),
                      _drawerTile(Icons.favorite_border,
                          AppLocalizations.of(context)!.main_drawer_my_wishlist, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => Wishlist()));
                      }),
                      _drawerTile(Icons.chat_bubble_outline,
                          AppLocalizations.of(context)!.main_drawer_messages, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => MessengerList()));
                      }),
                      // Wallet drawer entry temporarily disabled:
                      // _drawerTile(Icons.account_balance_wallet_outlined,
                      //     AppLocalizations.of(context)!.main_drawer_wallet, () {
                      //   Navigator.push(context,
                      //       MaterialPageRoute(builder: (_) => Wallet()));
                      // }),
                      _drawerTile(Icons.support_agent_outlined, 'Contact Us', () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => ContactUsScreen()));
                      }),
                    ],
                    SizedBox(height: 2.h),
                    Divider(color: const Color(0xffe5e9f2)),
                    SizedBox(height: 1.h),
                    if (is_logged_in.$ == false)
                      _drawerTile(Icons.login_rounded,
                          AppLocalizations.of(context)!.main_drawer_login, () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (_) => NewLogin()));
                      }, accent: true)
                    else
                      _drawerTile(Icons.logout_rounded,
                          AppLocalizations.of(context)!.main_drawer_logout, () {
                        onTapLogout(context);
                      }, accent: true),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(6.w, 0, 6.w, 2.h),
                child: Text('Stationery made simple',
                    style: TextStyle(
                        color: MyTheme.medium_grey, fontSize: 12.sp)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final loggedIn = is_logged_in.$ == true;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(6.w, 3.h, 5.w, 2.5.h),
      decoration: BoxDecoration(
        color: MyTheme.accent_color,
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(28)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 7.w,
            backgroundColor: Colors.white.withOpacity(.16),
            child: Icon(loggedIn ? Icons.person_outline : Icons.storefront,
                color: Colors.white, size: 7.w),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(loggedIn ? (user_name.$ ?? 'Welcome back') : 'Welcome',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800)),
                SizedBox(height: .5.h),
                Text(loggedIn ? 'Manage your account' : 'Not logged in',
                    style: TextStyle(
                        color: Colors.white.withOpacity(.78), fontSize: 12.5.sp)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap,
      {bool selected = false, bool accent = false}) {
    final foreground = accent || selected ? MyTheme.accent_color : MyTheme.font_grey;
    return Padding(
      padding: EdgeInsets.only(bottom: 1.h),
      child: Material(
        color: selected ? MyTheme.soft_accent_color : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.6.h),
            child: Row(
              children: [
                Icon(icon, color: foreground, size: 6.w),
                SizedBox(width: 4.w),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: foreground,
                          fontSize: 15.sp,
                          fontWeight: selected || accent
                              ? FontWeight.w700
                              : FontWeight.w500)),
                ),
                if (selected)
                  Icon(Icons.arrow_forward_ios_rounded,
                      color: MyTheme.accent_color, size: 3.5.w),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
