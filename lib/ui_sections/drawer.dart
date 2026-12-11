import 'package:active_ecommerce_flutter/screen_sections/newlogin.dart';
import 'package:active_ecommerce_flutter/ui_elements/user_avatar.dart';
import 'package:active_ecommerce_flutter/screen_sections/newregisterpage.dart';
import 'package:active_ecommerce_flutter/screens/ContactUs.dart';
import 'package:flutter/material.dart';

import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/screens/profile.dart';
import 'package:active_ecommerce_flutter/screens/order_list.dart';
import 'package:active_ecommerce_flutter/screens/wishlist.dart';

// import 'package:active_ecommerce_flutter/screens/wallet.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/helpers/auth_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';

class MainDrawer extends StatefulWidget {
  const MainDrawer({
    Key? key,
  }) : super(key: key);

  @override
  _MainDrawerState createState() => _MainDrawerState();
}

class _MainDrawerState extends State<MainDrawer> {
  static const Color _brandOrange = Color(0xffee7b22);
  static const Color _danger = Color(0xffd64545);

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
    _open(NewLogin());
  }

  /// Closes the drawer first, then opens [page], so the drawer is not left
  /// open underneath the new screen.
  void _open(Widget page) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute(builder: (_) => page));
  }

  void _goHome() {
    // Replace the whole stack with a single Main instead of pushing yet
    // another Main (and reloading all its data) on top of the current one.
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => Main()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = is_logged_in.$ == true;
    final l10n = AppLocalizations.of(context)!;

    return Drawer(
      backgroundColor: const Color(0xfff7f9fc),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          children: [
            loggedIn ? _buildUserHeader(context) : _buildGuestHeader(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                children: [
                  _sectionLabel('MENU'),
                  _drawerTile(Icons.home_rounded, l10n.main_drawer_home,
                      _goHome,
                      selected: true),
                  if (loggedIn) ...[
                    _drawerTile(Icons.person_outline_rounded,
                        l10n.main_drawer_profile,
                        () => _open(Profile(show_back_button: true))),
                    _drawerTile(Icons.receipt_long_outlined,
                        l10n.main_drawer_orders,
                        () => _open(OrderList(from_checkout: false))),
                    _drawerTile(Icons.favorite_border_rounded,
                        l10n.main_drawer_my_wishlist,
                        () => _open(Wishlist())),
                    // Messages hidden for now (no conversations yet):
                    // _drawerTile(Icons.chat_bubble_outline_rounded,
                    //     l10n.main_drawer_messages,
                    //     () => _open(MessengerList())),
                    // Wallet drawer entry temporarily disabled:
                    // _drawerTile(Icons.account_balance_wallet_outlined,
                    //     l10n.main_drawer_wallet, () => _open(Wallet())),
                    const SizedBox(height: 12),
                    _sectionLabel('SUPPORT'),
                    _drawerTile(Icons.support_agent_rounded, 'Contact Us',
                        () => _open(ContactUsScreen())),
                  ] else
                    _guestHint(),
                ],
              ),
            ),
            if (loggedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: _drawerTile(Icons.logout_rounded,
                    l10n.main_drawer_logout, () => onTapLogout(context),
                    danger: true),
              ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- headers

  Widget _headerShell({required Widget child}) {
    final topInset = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topInset + 24, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MyTheme.accent_color, const Color(0xff1f5aa6)],
        ),
        borderRadius:
            const BorderRadius.only(bottomRight: Radius.circular(32)),
      ),
      child: child,
    );
  }

  Widget _buildGuestHeader(BuildContext context) {
    return _headerShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.15),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Image.asset('assets/app_logo_new.png',
                    fit: BoxFit.contain, cacheWidth: 200),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Welcome',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Sign in for the best experience',
                        style: TextStyle(
                            color: Colors.white.withOpacity(.8),
                            fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _headerButton(
                  label: 'Log In',
                  filled: true,
                  onTap: () => _open(NewLogin()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _headerButton(
                  label: 'Register',
                  filled: false,
                  onTap: () => _open(NewRegisterpage()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserHeader(BuildContext context) {
    final name = user_name.of(context).trim().isEmpty
        ? 'Welcome back'
        : user_name.of(context).trim();
    final contact = user_email.$.trim().isNotEmpty
        ? user_email.$.trim()
        : user_phone.$.trim();
    return _headerShell(
      child: Row(
        children: [
          // Profile photo, or initials when there is none.
          UserAvatar(
            size: 64,
            background: Colors.white,
            initialsColor: MyTheme.accent_color,
            border: Border.all(color: _brandOrange, width: 2.5),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800)),
                if (contact.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(contact,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Colors.white.withOpacity(.8), fontSize: 13)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerButton(
      {required String label,
      required bool filled,
      required VoidCallback onTap}) {
    return Material(
      color: filled ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: filled
                ? null
                : Border.all(color: Colors.white.withOpacity(.7), width: 1.3),
          ),
          child: Text(label,
              style: TextStyle(
                  color: filled ? MyTheme.accent_color : Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ body

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: Text(text,
          style: TextStyle(
              color: MyTheme.medium_grey,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2)),
    );
  }

  Widget _guestHint() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _brandOrange.withOpacity(.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.lock_open_rounded,
                color: _brandOrange, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Log in to see your orders and wishlist, '
              'and to check out faster.',
              style: TextStyle(
                  color: MyTheme.font_grey, fontSize: 13.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerTile(IconData icon, String title, VoidCallback onTap,
      {bool selected = false, bool danger = false}) {
    final Color accent = danger ? _danger : MyTheme.accent_color;
    final Color textColor =
        danger ? _danger : (selected ? MyTheme.accent_color : MyTheme.font_grey);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        elevation: selected ? 1 : 0,
        shadowColor: MyTheme.accent_color.withOpacity(.25),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? accent
                        : accent.withOpacity(danger ? .1 : .08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon,
                      color: selected ? Colors.white : accent, size: 21),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                          fontWeight: selected || danger
                              ? FontWeight.w700
                              : FontWeight.w600)),
                ),
                if (!danger)
                  Icon(Icons.chevron_right_rounded,
                      color: selected
                          ? MyTheme.accent_color
                          : MyTheme.medium_grey.withOpacity(.6),
                      size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border:
                    Border.all(color: MyTheme.accent_color.withOpacity(.12)),
              ),
              child: Image.asset('assets/app_logo_new.png',
                  fit: BoxFit.contain, cacheWidth: 160),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('The Stationery Box',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('Your wholesale stationery partner',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.medium_grey,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

}
