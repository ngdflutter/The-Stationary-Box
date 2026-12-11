import 'dart:async';

import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/repositories/businessseting_repository.dart';
import 'package:active_ecommerce_flutter/screens/shipping_info.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_sections/drawer.dart';
import 'package:flutter/widgets.dart';
import 'package:active_ecommerce_flutter/repositories/cart_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class Cart extends StatefulWidget {
  Cart({Key? key, this.has_bottomnav = false}) : super(key: key);
  bool? has_bottomnav;

  @override
  _CartState createState() => _CartState();
}

class _CartState extends State<Cart> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();
  ScrollController _mainScrollController = ScrollController();
  var _shopList = [];
  bool _isInitial = true;
  var _cartTotal = 0.00;
  var _cartTotalString = ". . .";
  int up = 1;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    /*print("user data");
    print(is_logged_in.$);
    print(access_token.value);
    print(user_id.$);
    print(user_name.$);*/

    WidgetsBinding.instance.addObserver(this);
    if (is_logged_in.$ == true) {
      fetchData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Leaving the cart right after changing a quantity: save it now.
    if (_saveTimer?.isActive ?? false) _saveQuantities(quiet: true);
    _saveTimer?.cancel();
    super.dispose();
    _mainScrollController.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // App sent to the background or closed: save a pending change now.
    if (state != AppLifecycleState.resumed &&
        (_saveTimer?.isActive ?? false)) {
      _saveQuantities();
    }
  }

  //---------------------------------------- saving quantities
  //
  // + and - used to change only the number on screen; the server kept the
  // old quantity until "Update cart" was tapped, so leaving the cart lost the
  // change. Now every change is saved to the server automatically, shortly
  // after the last tap (a few quick taps become one request).

  static const Duration _saveDelay = Duration(milliseconds: 600);
  Timer? _saveTimer;
  bool _saving = false;
  bool _saveAgain = false;

  /// '' (nothing to show), 'saving', 'saved' or 'failed'.
  String _saveState = '';

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(_saveDelay, _saveQuantities);
    if (_saveState != 'saving') _saveState = 'saving';
  }

  Future<void> _saveQuantities({bool quiet = false}) async {
    _saveTimer?.cancel();
    if (_saving) {
      // A save is running: send the latest numbers once it finishes.
      _saveAgain = true;
      return;
    }
    final ids = <dynamic>[];
    final quantities = <dynamic>[];
    for (final shop in _shopList) {
      for (final item in shop.cart_items) {
        ids.add(item.id);
        quantities.add(item.quantity);
      }
    }
    if (ids.isEmpty) return;

    _saving = true;
    if (!quiet && mounted) setState(() => _saveState = 'saving');
    String? error;
    try {
      final response = await CartRepository()
          .getCartProcessResponse(ids.join(','), quantities.join(','));
      if (response.result == false) {
        error = response.message ?? 'Could not save the new quantity.';
      }
    } catch (e) {
      debugPrint('Cart quantity save failed: $e');
      error = 'Could not save the new quantity. Check your connection.';
    }
    _saving = false;

    if (_saveAgain) {
      _saveAgain = false;
      return _saveQuantities(quiet: quiet);
    }
    if (quiet || !mounted) return;
    setState(() => _saveState = error == null ? 'saved' : 'failed');
    if (error != null) {
      ToastComponent.showDialog(error, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      // Show what the server really has.
      await fetchData();
    }
  }

  /// Sends a pending change before going to checkout.
  Future<void> _flushPendingSave() async {
    if (_saveTimer?.isActive ?? false) await _saveQuantities();
    while (_saving) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  int minmumcartvalue = 2000;

  // True when the cart could not be loaded; the page then shows "Try again"
  // instead of shimmer that never ends.
  bool _loadFailed = false;

  /// Loads the cart. Items already on screen stay visible while it reloads.
  Future<void> fetchData() async {
    // Don't let a reload bring back the old quantity of an unsaved change.
    await _flushPendingSave();
    try {
      final cartResponseList =
          await CartRepository().getCartResponseList(user_id.$);
      if (!mounted) return;
      _shopList = cartResponseList
          .where((shop) => (shop.cart_items ?? []).isNotEmpty)
          .toList();
      _loadFailed = false;
    } catch (e) {
      debugPrint('Cart load failed: $e');
      if (!mounted) return;
      // Keep what is already shown; only an empty page becomes an error.
      _loadFailed = _shopList.isEmpty;
      if (!_loadFailed) {
        ToastComponent.showDialog(
            'Could not refresh your cart. Please try again.', context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      }
    }
    _isInitial = false;
    getSetCartTotal();
  }

  void _retryLoad() {
    setState(() {
      _loadFailed = false;
      _isInitial = true;
    });
    fetchData();
  }

  getSetCartTotal() {
    _cartTotal = 0.00;
    if (_shopList.length > 0) {
      _shopList.forEach((shop) {
        if (shop.cart_items.length > 0) {
          shop.cart_items.forEach((cart_item) {
            _cartTotal +=
                (cart_item.price + cart_item.tax) * cart_item.quantity;
            _cartTotalString = "${cart_item.currency_symbol}${_cartTotal}";
          });
        }
      });
    }

    if (mounted) setState(() {});
  }

  double total = 0;
  partialTotalString(index) {
    var partialTotal = 0.00;
    var partialTotalString = "";
    if (_shopList[index].cart_items.length > 0) {
      _shopList[index].cart_items.forEach((cart_item) {
        partialTotal += (cart_item.price + cart_item.tax) * cart_item.quantity;
        //total = partialTotal;
        partialTotalString = "${cart_item.currency_symbol}${partialTotal}";
      });
      total = partialTotal;
    }

    return partialTotalString;
  }

  partialTotal(index) {
    var partialTotal = 0.00;
    //var partialTotalString = "";
    if (_shopList[index].cart_items.length > 0) {
      _shopList[index].cart_items.forEach((cart_item) {
        partialTotal += (cart_item.price + cart_item.tax) * cart_item.quantity;
        //total = partialTotal;
        // partialTotalString = "${cart_item.currency_symbol}${partialTotal}";
      });
      // total = partialTotal;
    }

    return partialTotal;
  }

  onQuantityIncrease(seller_index, item_index) {
    if (_shopList[seller_index].cart_items[item_index].quantity <
        _shopList[seller_index].cart_items[item_index].upper_limit) {
      up = _shopList[seller_index].cart_items[item_index].quantity;
      _shopList[seller_index].cart_items[item_index].quantity =
          up + _shopList[seller_index].cart_items[item_index].lower_limit;
      _scheduleSave();
      getSetCartTotal();
      setState(() {});
    } else {
      ToastComponent.showDialog(
          "${AppLocalizations.of(context)!.cart_screen_cannot_order_more_than} ${_shopList[seller_index].cart_items[item_index].upper_limit} ${AppLocalizations.of(context)!.cart_screen_items_of_this}",
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
    }
  }

  onQuantityDecrease(seller_index, item_index) {
    if (_shopList[seller_index].cart_items[item_index].quantity >
        _shopList[seller_index].cart_items[item_index].lower_limit) {
      up = _shopList[seller_index].cart_items[item_index].quantity;

      _shopList[seller_index].cart_items[item_index].quantity =
          up - _shopList[seller_index].cart_items[item_index].lower_limit;
      _scheduleSave();
      getSetCartTotal();
      setState(() {});
    } else {
      ToastComponent.showDialog(
          "${AppLocalizations.of(context)!.cart_screen_cannot_order_more_than} ${_shopList[seller_index].cart_items[item_index].lower_limit} ${AppLocalizations.of(context)!.cart_screen_items_of_this}",
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
    }
  }

  onPressDelete(cart_id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: EdgeInsets.fromLTRB(6.w, 3.h, 6.w, 1.h),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 15.w,
              height: 15.w,
              decoration: BoxDecoration(
                color: MyTheme.soft_accent_color,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(Icons.delete_outline_rounded,
                  color: MyTheme.accent_color, size: 25.sp),
            ),
            SizedBox(height: 2.h),
            Text('Remove this item?',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700)),
            SizedBox(height: .8.h),
            Text(AppLocalizations.of(context)!.cart_screen_sure_remove_item,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: MyTheme.medium_grey, fontSize: 13.sp, height: 1.4)),
          ],
        ),
        actionsPadding: EdgeInsets.fromLTRB(5.w, 1.h, 5.w, 2.h),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context, rootNavigator: true).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MyTheme.accent_color,
                    side:
                        BorderSide(color: MyTheme.accent_color.withOpacity(.2)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(AppLocalizations.of(context)!.cart_screen_cancel),
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context, rootNavigator: true).pop();
                    confirmDelete(cart_id);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MyTheme.accent_color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child:
                      Text(AppLocalizations.of(context)!.cart_screen_confirm),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Busy states so the buttons can show a spinner and ignore repeated taps.
  String? _cartBusy; // "update" or "checkout" while running
  dynamic _deletingCartId;

  /// Runs a cart button action with its loading state and error handling.
  Future<void> _runCartAction(
      String key, Future<void> Function() action) async {
    if (_cartBusy != null) return;
    setState(() => _cartBusy = key);
    try {
      await action();
    } catch (e) {
      debugPrint('Cart action "$key" failed: $e');
      if (mounted) {
        ToastComponent.showDialog(
            'Something went wrong. Please try again.', context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      }
    } finally {
      if (mounted) setState(() => _cartBusy = null);
    }
  }

  confirmDelete(cart_id) async {
    if (_deletingCartId != null) return;
    setState(() => _deletingCartId = cart_id);
    dynamic cartDeleteResponse;
    try {
      cartDeleteResponse =
          await CartRepository().getCartDeleteResponse(cart_id);
    } catch (e) {
      debugPrint('Cart delete failed: $e');
    } finally {
      if (mounted) setState(() => _deletingCartId = null);
    }
    if (!mounted) return;
    if (cartDeleteResponse == null) {
      ToastComponent.showDialog(
          'Could not remove the item. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (cartDeleteResponse.result == true) {
      ToastComponent.showDialog(cartDeleteResponse.message ?? 'Removed', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      await fetchData();
    } else {
      ToastComponent.showDialog(
          cartDeleteResponse.message ?? 'Could not remove the item.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    }
  }

  onPressUpdate() {
    _runCartAction('update', () async => await process(mode: "update"));
  }

  Future<void> onPressProceedToShipping() async {
    final response = await BusinessSeting().getbusinessseting();
    if (!mounted) return;
    final data = response.data ?? [];
    if (response.success == false || data.length <= 121) {
      ToastComponent.showDialog('Something went wrong', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    final minimum = int.tryParse('${data[121].value}') ?? 0;
    if (minimum > _cartTotal) {
      ToastComponent.showDialog('Minimum order value $minimum', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    await process(mode: "proceed_to_shipping");
  }

  process({mode}) async {
    var cart_ids = [];
    var cart_quantities = [];
    if (_shopList.length > 0) {
      _shopList.forEach((shop) {
        if (shop.cart_items.length > 0) {
          shop.cart_items.forEach((cart_item) {
            cart_ids.add(cart_item.id);
            cart_quantities.add(cart_item.quantity);
          });
        }
      });
    }

    if (cart_ids.length == 0) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.cart_screen_cart_empty, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    var cart_ids_string = cart_ids.join(',').toString();
    var cart_quantities_string = cart_quantities.join(',').toString();

    var cartProcessResponse = await CartRepository()
        .getCartProcessResponse(cart_ids_string, cart_quantities_string);
    if (!mounted) return;

    if (cartProcessResponse.result == false) {
      ToastComponent.showDialog(
          cartProcessResponse.message ?? 'Something went wrong', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    } else {
      if (mode == "update") {
        ToastComponent.showDialog(
            cartProcessResponse.message ?? 'Cart updated', context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
        await fetchData();
      } else if (mode == "proceed_to_shipping") {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return ShippingInfo();
        })).then((value) {
          onPopped(value);
        });
      }
    }
  }

  reset() {
    _shopList = [];
    _isInitial = true;
    _cartTotal = 0.00;
    _cartTotalString = ". . .";

    setState(() {});
  }

  Future<void> _onRefresh() => fetchData();

  onPopped(value) async {
    // Coming back from shipping/checkout: refresh quietly, without
    // flashing the cart back to shimmer.
    await fetchData();
  }

  @override
  Widget build(BuildContext context) {
    //print(widget.has_bottomnav);
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
          key: _scaffoldKey,
          drawer: widget.has_bottomnav == true ? MainDrawer() : null,
          backgroundColor: const Color(0xfff5f7fb),
          appBar: buildAppBar(context),
          body: Stack(
            children: [
              RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: Colors.white,
                onRefresh: _onRefresh,
                displacement: 0,
                child: CustomScrollView(
                  controller: _mainScrollController,
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 0),
                        child: buildCartSellerList(),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                          height: widget.has_bottomnav == true ? 18.h : 15.h),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: buildBottomContainer(),
              )
            ],
          )),
    );
  }

  Widget buildBottomContainer() {
    return Container(
      padding: EdgeInsets.fromLTRB(4.w, 1.5.h, 4.w, 1.5.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.08),
            blurRadius: 18,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 11.w,
                height: 11.w,
                decoration: BoxDecoration(
                  color: MyTheme.soft_accent_color,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.receipt_long_outlined,
                    color: MyTheme.accent_color, size: 20.sp),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context)!.cart_screen_total_amount,
                        style: TextStyle(
                            color: MyTheme.font_grey, fontSize: 13.sp)),
                    SizedBox(height: .3.h),
                    Text(_cartTotalString,
                        style: TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_cartItemCount()} items',
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 12.sp)),
                  if (_saveState.isNotEmpty) ...[
                    SizedBox(height: .4.h),
                    _buildSaveStatus(),
                  ],
                ],
              ),
            ],
          ),
          SizedBox(height: 1.5.h),
          Row(
            children: [
              // Quantities save by themselves, so there is no "Update cart"
              // button any more.
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _shopList.isEmpty || _cartBusy != null
                      ? null
                      : () => _runCartAction('checkout', _handleCheckout),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(0, 6.5.h),
                    backgroundColor: MyTheme.accent_color,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _cartBusy == 'checkout'
                        ? MyTheme.accent_color.withOpacity(.85)
                        : null,
                    disabledForegroundColor:
                        _cartBusy == 'checkout' ? Colors.white : null,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  icon: _cartBusy == 'checkout'
                      ? const ButtonLoader(size: 18)
                      : const Icon(Icons.arrow_forward_rounded),
                  label: Text('Checkout',
                      style: TextStyle(
                          fontSize: 15.sp, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveStatus() {
    final (IconData icon, String text, Color color) = switch (_saveState) {
      'saving' => (Icons.sync_rounded, 'Saving…', MyTheme.medium_grey),
      'failed' => (Icons.error_outline_rounded, 'Not saved',
          const Color(0xffc0392b)),
      _ => (Icons.check_circle_rounded, 'Saved', const Color(0xff1e8e3e)),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(text,
            style: TextStyle(
                color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }

  int _cartItemCount() {
    var count = 0;
    for (final shop in _shopList) {
      for (final item in shop.cart_items) {
        count += (item.quantity as num).toInt();
      }
    }
    return count;
  }

  Future<void> _handleCheckout() async {
    await _flushPendingSave();
    if (!mounted) return;
    final everySellerMeetsMinimum = List.generate(
      _shopList.length,
      (index) => partialTotal(index) >= minmumcartvalue,
    ).every((meetsMinimum) => meetsMinimum);
    if (everySellerMeetsMinimum) {
      await onPressProceedToShipping();
      return;
    }

    final response = await BusinessSeting().getbusinessseting();
    if (response.success == false ||
        response.data == null ||
        response.data!.length <= 121) {
      ToastComponent.showDialog('Something went wrong', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    final minimum = int.tryParse(response.data![121].value) ?? minmumcartvalue;
    if (_cartTotal < minimum) {
      ToastComponent.showDialog('Minimum order value $minimum', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    await process(mode: 'proceed_to_shipping');
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      centerTitle: true,
      leading: widget.has_bottomnav == true
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
              icon: Icon(Icons.menu_rounded, color: MyTheme.accent_color),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            )
          : IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
      title: Text(
        AppLocalizations.of(context)!.cart_screen_shopping_cart,
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildCartSellerList() {
    if (is_logged_in.$ == false) {
      return EmptyState(
        centered: true,
        icon: Icons.lock_outline_rounded,
        title: AppLocalizations.of(context)!.cart_screen_please_log_in,
        subtitle: 'Sign in to view and manage your cart.',
      );
    }
    if (_loadFailed && _shopList.isEmpty) {
      return LoadErrorView(
        centered: true,
        title: 'Couldn’t load your cart',
        onRetry: _retryLoad,
      );
    }
    if (_isInitial && _shopList.isEmpty) {
      return ShimmerHelper()
          .buildListShimmer(item_count: 4, item_height: 110.0);
    }
    if (_shopList.isEmpty) {
      return EmptyState(
        centered: true,
        icon: Icons.shopping_cart_outlined,
        title: AppLocalizations.of(context)!.cart_screen_cart_empty,
        subtitle: 'Your selected stationery will appear here.',
      );
    }
    return Column(
      children: List.generate(_shopList.length, (index) {
        return Padding(
          padding: EdgeInsets.only(bottom: 2.4.h),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(1.w, .5.h, 1.w, 1.2.h),
                child: Row(
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.storefront_outlined,
                          color: MyTheme.accent_color, size: 19.sp),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(_shopList[index].name ?? 'Seller',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700)),
                    ),
                    Text(partialTotalString(index),
                        style: TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              buildCartSellerItemList(index),
            ],
          ),
        );
      }),
    );
  }

  Widget buildCartSellerItemList(int sellerIndex) {
    return Column(
      children:
          List.generate(_shopList[sellerIndex].cart_items.length, (index) {
        return Padding(
          padding: EdgeInsets.only(bottom: 1.2.h),
          child: buildCartSellerItemCard(sellerIndex, index),
        );
      }),
    );
  }

  Widget buildCartSellerItemCard(int sellerIndex, int itemIndex) {
    final item = _shopList[sellerIndex].cart_items[itemIndex];
    final itemTotal = (item.price + item.tax) * item.quantity;

    return Container(
      padding: EdgeInsets.all(3.2.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.10)),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 22.w,
                  height: 22.w,
                  color: const Color(0xfff7f8fb),
                  padding: EdgeInsets.all(1.5.w),
                  child: AppNetworkImage(
                    placeholder: 'assets/placeholder.png',
                    image: AppConfig.BASE_PATH + item.product_thumbnail_image,
                    fit: BoxFit.contain,
                    imageErrorBuilder: (_, __, ___) => Icon(
                      Icons.inventory_2_outlined,
                      color: MyTheme.medium_grey,
                      size: 25.sp,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 3.5.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.product_name ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 16.sp,
                            height: 1.18,
                            fontWeight: FontWeight.w600)),
                    SizedBox(height: .6.h),
                    Text('${item.currency_symbol}${item.price} / unit',
                        style: TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip:
                    AppLocalizations.of(context)!.cart_screen_sure_remove_item,
                onPressed: _deletingCartId != null
                    ? null
                    : () => onPressDelete(item.id),
                icon: _deletingCartId == item.id
                    ? const ButtonLoader(color: Color(0xffd64545), size: 18)
                    : Icon(Icons.delete_outline_rounded,
                        color: const Color(0xffd64545), size: 21.sp),
              ),
            ],
          ),
          SizedBox(height: 1.5.h),
          Divider(height: 1, color: MyTheme.accent_color.withOpacity(.10)),
          SizedBox(height: 1.3.h),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Item total',
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 13.sp)),
                  SizedBox(height: .2.h),
                  Text('${item.currency_symbol}$itemTotal',
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w700)),
                ],
              ),
              const Spacer(),
              _quantityControl(
                icon: Icons.remove_rounded,
                onPressed: () => onQuantityDecrease(sellerIndex, itemIndex),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 3.w),
                child: Text('${item.quantity}',
                    style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700)),
              ),
              _quantityControl(
                icon: Icons.add_rounded,
                onPressed: () => onQuantityIncrease(sellerIndex, itemIndex),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quantityControl(
      {required IconData icon, required VoidCallback onPressed}) {
    return Material(
      color: MyTheme.soft_accent_color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 9.w,
          height: 9.w,
          child: Icon(icon, color: MyTheme.accent_color, size: 17.sp),
        ),
      ),
    );
  }

  Widget _showDialogIMPS(BuildContext context) {
    return Dialog(
      child: Container(
          // margin: EdgeInsets.only(left: wp(2),right: wp(2)),
          height: 100,
          width: MediaQuery.of(context).size.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17.0),
            color: const Color(0xffffffff),
            boxShadow: [
              BoxShadow(
                color: const Color(0x29000000),
                offset: Offset(2, 3),
                blurRadius: 6,
              ),
            ],
          ),
          child: Container(
            margin: EdgeInsets.only(left: 15, right: 15),
            child: Center(
              child: Text(
                'Minimum Order Value Per Seller  is ${"Rs."}2000',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black, fontSize: 20),
              ),
            ),
          )),
    );
  }
}
