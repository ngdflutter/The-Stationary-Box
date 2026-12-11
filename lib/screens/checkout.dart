import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/order_list.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/repositories/payment_repository.dart';
import 'package:active_ecommerce_flutter/repositories/cart_repository.dart';
import 'package:active_ecommerce_flutter/data_model/cart_response.dart';
import 'package:active_ecommerce_flutter/data_model/order_create_response.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import '../l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:url_launcher/url_launcher.dart';

class Checkout extends StatefulWidget {
  int? order_id; // only need when making manual payment from order details
  bool?
      manual_payment_from_order_details; // only need when making manual payment from order details
  String? list;

  Checkout(
      {Key? key,
      this.order_id = 0,
      this.manual_payment_from_order_details = false,
      this.list = "both"})
      : super(key: key);

  @override
  _CheckoutState createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  final ScrollController _mainScrollController = ScrollController();
  List<CartResponse> _cartShops = [];
  bool _isCartLoading = true;
  bool _isSummaryLoading = true;
  bool _isPlacingOrder = false;
  bool _orderPlaced = false;
  var _totalString = ". . .";
  var _grandTotalValue = 0.00;
  var _subTotalString = ". . .";
  var _taxString = ". . .";
  var _shippingCostString = ". . .";
  var _discountString = ". . .";

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    /*print("user data");
    print(is_logged_in.$);
    print(access_token.value);
    print(user_id.$);
    print(user_name.$);*/

    fetchAll();
  }

  @override
  void dispose() {
    super.dispose();
    _mainScrollController.dispose();
  }

  void fetchAll() {
    if (is_logged_in.$ == true) {
      fetchCartItems();
      fetchSummary();
    } else {
      _isCartLoading = false;
      _isSummaryLoading = false;
    }
  }

  Future<void> fetchCartItems() async {
    try {
      final cartResponseList =
          await CartRepository().getCartResponseList(user_id.$);
      if (!mounted) return;
      _cartShops = cartResponseList;
      _cartLoadFailed = false;
    } catch (error, stackTrace) {
      debugPrint('Checkout cart request failed: $error\n$stackTrace');
      if (!mounted) return;
      // An empty list here used to read as "No items in your cart".
      _cartLoadFailed = _cartShops.isEmpty;
    }
    _isCartLoading = false;
    setState(() {});
  }

  Future<void> fetchSummary() async {
    try {
      final cartSummaryResponse =
          await CartRepository().getCartSummaryResponse();
      if (!mounted) return;
      if (cartSummaryResponse != null) {
        _subTotalString = cartSummaryResponse.sub_total ?? '. . .';
        _taxString = cartSummaryResponse.tax ?? '. . .';
        _shippingCostString = cartSummaryResponse.shipping_cost ?? '. . .';
        _discountString = cartSummaryResponse.discount ?? '. . .';
        _totalString = cartSummaryResponse.grand_total ?? '. . .';
        _grandTotalValue = cartSummaryResponse.grand_total_value ?? 0;
      }
    } catch (error, stackTrace) {
      debugPrint('Checkout summary request failed: $error\n$stackTrace');
    }
    _isSummaryLoading = false;
    if (mounted) setState(() {});
  }

  reset() {
    _orderPlaced = false;
    _isPlacingOrder = false;
    _cartShops = [];
    _isCartLoading = true;
    _isSummaryLoading = true;
    setState(() {});

    reset_summary();
  }

  reset_summary() {
    _totalString = ". . .";
    _grandTotalValue = 0.00;
    _subTotalString = ". . .";
    _taxString = ". . .";
    _shippingCostString = ". . .";
    _discountString = ". . .";
    setState(() {});
  }

  // The cart request failed and there is nothing to show.
  bool _cartLoadFailed = false;

  Future<void> _onRefresh() async {
    if (_isPlacingOrder || _orderPlaced) return;
    // Keep the current items on screen while they reload.
    if (is_logged_in.$ != true) return;
    await Future.wait([fetchCartItems(), fetchSummary()]);
  }

  void _retryCart() {
    setState(() {
      _cartLoadFailed = false;
      _isCartLoading = true;
      _isSummaryLoading = true;
    });
    fetchAll();
  }

  Future<void> onPressPlaceOrderOrProceed() async {
    if (_isPlacingOrder || _orderPlaced) return;
    final items = _cartShops
        .expand((shop) => shop.cart_items ?? const <CartItem>[])
        .toList();
    if (_isCartLoading || items.isEmpty) {
      ToastComponent.showDialog(
          'Your cart is empty or still loading. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    if (widget.manual_payment_from_order_details == true) {
      ToastComponent.showDialog(
          'Payment for existing orders is not available in this checkout.',
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    setState(() => _isPlacingOrder = true);
    late final OrderCreateResponse response;
    try {
      // COD creates the order on the backend without opening a payment gateway.
      response = await PaymentRepository()
          .getOrderCreateResponseFromCod('cash_payment');
    } catch (error, stackTrace) {
      debugPrint('Order placement failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _isPlacingOrder = false);
      // On a timeout the server may still have created the order, so don't
      // invite a blind retry that could place it twice.
      ToastComponent.showDialog(
          error is TimeoutException
              ? 'The connection is slow and we could not confirm your order. '
                  'Please check My Orders before trying again.'
              : 'Could not place your order. Please try again.',
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    if (!mounted) return;
    if (response.result != true) {
      setState(() => _isPlacingOrder = false);
      ToastComponent.showDialog(
          response.message ?? 'Could not place your order. Please try again.',
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    _orderPlaced = true;
    setState(() {});
    final message =
        _buildWhatsAppOrderMessage(items, response.combined_order_id);
    final whatsappUri = Uri.https('wa.me', '/916353802072', {'text': message});
    var opened = false;
    try {
      opened = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (error, stackTrace) {
      debugPrint('WhatsApp launch failed: $error\n$stackTrace');
    }

    if (!mounted) return;
    if (!opened) {
      ToastComponent.showDialog(
          'Order placed, but WhatsApp could not be opened.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) {
      return OrderList(from_checkout: true);
    }));
  }

  String _buildWhatsAppOrderMessage(List<CartItem> items, int? orderId) {
    final buffer = StringBuffer()
      ..writeln('Hello, I have placed an order.')
      ..writeln('Order ID: ${orderId ?? 'N/A'}')
      ..writeln()
      ..writeln('Items:');

    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      final quantity = item.quantity ?? 1;
      final currency = item.currency_symbol ?? '₹';
      final unitPrice = (item.price ?? 0) + (item.tax ?? 0);
      final lineTotal = unitPrice * quantity;
      buffer
        ..writeln('${index + 1}. ${item.product_name ?? 'Product'}')
        ..writeln('   Quantity: $quantity')
        ..writeln('   Amount: $currency${lineTotal.toStringAsFixed(2)}');
      final variation = item.variation?.trim();
      if (variation != null && variation.isNotEmpty) {
        buffer.writeln('   Variant: $variation');
      }
    }

    buffer
      ..writeln()
      ..writeln('Order summary:')
      ..writeln('Subtotal: $_subTotalString')
      ..writeln('Shipping: $_shippingCostString')
      ..writeln('Tax: $_taxString')
      ..writeln('Discount: $_discountString')
      ..writeln('Grand total: $_totalString');
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff5f7fb),
        appBar: buildAppBar(context),
        bottomNavigationBar: buildBottomAppBar(context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: Colors.white,
          onRefresh: _onRefresh,
          child: CustomScrollView(
            controller: _mainScrollController,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildCheckoutItemsSection(),
                    SizedBox(height: 2.h),
                    _buildOrderSummaryCard(),
                    SizedBox(height: 3.h),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderSummaryCard() {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_outlined,
                  color: MyTheme.accent_color, size: 19.sp),
              SizedBox(width: 2.5.w),
              Text('Order summary',
                  style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: 1.5.h),
          _summaryRow(AppLocalizations.of(context)!.checkout_screen_subtotal,
              _subTotalString),
          _summaryRow(
              AppLocalizations.of(context)!.checkout_screen_shipping_cost,
              _shippingCostString),
          _summaryRow(
              AppLocalizations.of(context)!.checkout_screen_tax, _taxString),
          _summaryRow(AppLocalizations.of(context)!.checkout_screen_discount,
              _discountString),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 1.h),
            child: Divider(color: MyTheme.accent_color.withOpacity(.12)),
          ),
          _summaryRow(AppLocalizations.of(context)!.checkout_screen_grand_total,
              _totalString,
              isTotal: true),
        ],
      ),
    );
  }

  Widget _buildCheckoutItemsSection() {
    final items = _cartShops
        .expand((shop) => shop.cart_items ?? const <CartItem>[])
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 1.2.h, left: 1.w),
          child: Row(
            children: [
              Expanded(
                child: Text('Items in your order',
                    style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700)),
              ),
              if (!_isCartLoading && items.isNotEmpty)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 2.5.w, vertical: .5.h),
                  decoration: BoxDecoration(
                    color: MyTheme.soft_accent_color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${items.length} items',
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ),
        if (_isCartLoading)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(5.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 5.5.w,
                  height: 5.5.w,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: MyTheme.accent_color),
                ),
                SizedBox(width: 3.w),
                Text('Loading your items…',
                    style:
                        TextStyle(color: MyTheme.medium_grey, fontSize: 14.sp)),
              ],
            ),
          )
        else if (_cartLoadFailed)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
            ),
            child: LoadErrorView(
              compact: true,
              title: 'Couldn’t load your items',
              onRetry: _retryCart,
            ),
          )
        else if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(5.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
            ),
            child: Row(
              children: [
                Icon(Icons.shopping_bag_outlined,
                    color: MyTheme.accent_color, size: 22.sp),
                SizedBox(width: 3.w),
                Text('No items found in your cart',
                    style:
                        TextStyle(color: MyTheme.medium_grey, fontSize: 14.sp)),
              ],
            ),
          )
        else
          ...items.map(_buildCheckoutItemCard),
      ],
    );
  }

  Widget _buildCheckoutItemCard(CartItem item) {
    final quantity = item.quantity ?? 1;
    final currency = item.currency_symbol ?? '₹';
    final unitPrice = (item.price ?? 0) + (item.tax ?? 0);
    final itemTotal = unitPrice * quantity;
    final imagePath = item.product_thumbnail_image ?? '';
    final imageUrl = imagePath.startsWith('http')
        ? imagePath
        : '${AppConfig.BASE_PATH}$imagePath';

    return Container(
      margin: EdgeInsets.only(bottom: 1.2.h),
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20.w,
            height: 20.w,
            child: imagePath.isEmpty
                ? Icon(Icons.inventory_2_outlined,
                    color: MyTheme.medium_grey, size: 23.sp)
                : AppNetworkImage(
                    placeholder: 'assets/placeholder.png',
                    image: imageUrl,
                    fit: BoxFit.contain,
                    imageErrorBuilder: (_, __, ___) => Icon(
                      Icons.inventory_2_outlined,
                      color: MyTheme.medium_grey,
                      size: 23.sp,
                    ),
                  ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product_name ?? 'Product',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w600)),
                if ((item.variation ?? '').trim().isNotEmpty) ...[
                  SizedBox(height: .3.h),
                  Text(item.variation!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 13.sp)),
                ],
                SizedBox(height: .7.h),
                Text('$currency${unitPrice.toStringAsFixed(2)} × $quantity',
                    style: TextStyle(
                        color: MyTheme.medium_grey, fontSize: 13.5.sp)),
              ],
            ),
          ),
          SizedBox(width: 2.w),
          Text('$currency${itemTotal.toStringAsFixed(2)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: .7.h),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    color: isTotal ? MyTheme.font_grey : MyTheme.medium_grey,
                    fontSize: isTotal ? 15.5.sp : 14.sp,
                    fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500)),
          ),
          Text(value,
              textAlign: TextAlign.end,
              style: TextStyle(
                  color: isTotal ? MyTheme.accent_color : MyTheme.font_grey,
                  fontSize: isTotal ? 17.sp : 14.sp,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        AppLocalizations.of(context)!.checkout_screen_checkout,
        style: TextStyle(
            fontSize: 17.sp,
            color: MyTheme.accent_color,
            fontWeight: FontWeight.w600),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildBottomAppBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(4.w, 1.5.h, 4.w, 1.2.h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: MyTheme.accent_color.withOpacity(.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Spacer(),
                Text(_totalString,
                    style: TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700)),
              ],
            ),
            SizedBox(height: 1.2.h),
            SizedBox(
              width: double.infinity,
              height: (7.h).clamp(48.0, 60.0).toDouble(),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: Colors.white,
                  // While the order is being placed the button stays in full
                  // colour with a spinner, so it reads as "working", not as
                  // "disabled".
                  disabledBackgroundColor: _isPlacingOrder
                      ? MyTheme.accent_color.withOpacity(.85)
                      : MyTheme.accent_color.withOpacity(.3),
                  disabledForegroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                onPressed: _isCartLoading ||
                        _isSummaryLoading ||
                        _isPlacingOrder ||
                        _orderPlaced ||
                        _cartShops.every((shop) =>
                            (shop.cart_items ?? const <CartItem>[]).isEmpty) ||
                        widget.manual_payment_from_order_details == true
                    ? null
                    : onPressPlaceOrderOrProceed,
                icon: _isPlacingOrder
                    ? const ButtonLoader(size: 18)
                    : const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  _isPlacingOrder
                      ? 'Placing order…'
                      : _orderPlaced
                          ? 'Order placed'
                          : AppLocalizations.of(context)!
                              .checkout_screen_place_my_order,
                  style:
                      TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
