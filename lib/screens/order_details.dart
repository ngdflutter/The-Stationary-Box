import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';

import 'package:active_ecommerce_flutter/addon_config.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:active_ecommerce_flutter/repositories/order_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/repositories/refund_request_repository.dart';
import 'package:active_ecommerce_flutter/screens/refund_request.dart';
import 'dart:async';
import 'package:active_ecommerce_flutter/screens/checkout.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderDetails extends StatefulWidget {
  int? id;
  bool? from_notification;
  bool? go_back;

  OrderDetails(
      {Key? key, this.id, this.from_notification = false, this.go_back = true})
      : super(key: key);

  @override
  _OrderDetailsState createState() => _OrderDetailsState();
}

class _OrderDetailsState extends State<OrderDetails> {
  ScrollController _mainScrollController = ScrollController();
  var _steps = ['pending', 'confirmed', 'on_the_way', 'delivered'];

  TextEditingController _refundReasonController = TextEditingController();
  bool _showReasonWarning = false;

  //init
  int _stepIndex = 0;
  var _orderDetails = null;
  List<dynamic> _orderedItemList = [];
  bool _orderItemsInit = false;

  // Load state for the two requests (order summary and its items).
  bool _detailsFailed = false;
  bool _detailsNotFound = false;
  bool _itemsFailed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    fetchAll();
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _refundReasonController.dispose();
    super.dispose();
  }

  Future<void> fetchAll() {
    return Future.wait([fetchOrderDetails(), fetchOrderedItems()]);
  }

  Future<void> fetchOrderDetails() async {
    final generation = _generation;
    dynamic orderDetailsResponse;
    try {
      orderDetailsResponse =
          await OrderRepository().getOrderDetails(id: widget.id ?? 0);
    } catch (e) {
      debugPrint('Order details load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    final List<dynamic> orders = orderDetailsResponse?.detailed_orders ?? [];
    if (orderDetailsResponse == null) {
      _detailsFailed = true;
    } else if (orders.isEmpty) {
      _detailsNotFound = true;
    } else {
      _orderDetails = orders[0];
      final index = _steps.indexOf(_orderDetails.delivery_status ?? '');
      _stepIndex = index < 0 ? 0 : index;
    }
    setState(() {});
  }

  Future<void> fetchOrderedItems() async {
    final generation = _generation;
    dynamic orderItemResponse;
    try {
      orderItemResponse = await OrderRepository().getOrderItems(id: widget.id ?? 0);
    } catch (e) {
      debugPrint('Order items load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    if (orderItemResponse == null) {
      _itemsFailed = true;
    } else {
      _orderedItemList.addAll(orderItemResponse.ordered_items ?? []);
    }
    _orderItemsInit = true;
    setState(() {});
  }

  reset() {
    _generation++;
    _stepIndex = 0;
    _orderDetails = null;
    _detailsFailed = false;
    _detailsNotFound = false;
    _itemsFailed = false;
    _orderedItemList.clear();
    _orderItemsInit = false;
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchAll();
  }

  // Opened from a notification (or after checkout) there is nothing under
  // this screen, so "back" goes to the home screen.
  void _leave() {
    if (widget.from_notification == true || widget.go_back == false) {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => Main()), (route) => false);
    } else {
      Navigator.of(context).pop();
    }
  }

  onPressOfflinePaymentButton() {
    Navigator.push(context, MaterialPageRoute(builder: (context) {
      return Checkout(
        order_id: widget.id,
        list: "offline",
        manual_payment_from_order_details: true,
      );
    })).then((value) {
      onPopped(value);
    });
  }

  onTapAskRefund(item_id, item_name, order_code) {
    return showDialog(
        context: context,
        builder: (BuildContext context) {
          return StatefulBuilder(builder: (context, StateSetter setState) {
            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(horizontal: 10),
              contentPadding: EdgeInsets.only(
                  top: 36.0, left: 36.0, right: 36.0, bottom: 2.0),
              content: Container(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                                AppLocalizations.of(context)!
                                    .order_details_screen_refund_product_name,
                                style: TextStyle(
                                    color: MyTheme.font_grey, fontSize: 12)),
                            Container(
                              width: 225,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Text(item_name,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                    style: TextStyle(
                                        color: MyTheme.font_grey,
                                        fontSize: 13)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                                AppLocalizations.of(context)!
                                    .order_details_screen_refund_order_code,
                                style: TextStyle(
                                    color: MyTheme.font_grey, fontSize: 12)),
                            Padding(
                              padding: const EdgeInsets.only(left: 8.0),
                              child: Text(order_code,
                                  style: TextStyle(
                                      color: MyTheme.font_grey, fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Text(
                                "${AppLocalizations.of(context)!.order_details_screen_refund_reason} *",
                                style: TextStyle(
                                    color: MyTheme.font_grey, fontSize: 12)),
                            _showReasonWarning
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      left: 8.0,
                                    ),
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .order_details_screen_refund_reason_empty_warning,
                                        style: TextStyle(
                                            color: Colors.red, fontSize: 12)),
                                  )
                                : Container(),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 55,
                          child: TextField(
                            controller: _refundReasonController,
                            autofocus: false,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .order_details_screen_refund_enter_reason,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.textfield_grey,
                                      width: 0.5),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(8.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.textfield_grey,
                                      width: 1.0),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(8.0),
                                  ),
                                ),
                                contentPadding: EdgeInsets.only(
                                    left: 8.0, top: 16.0, bottom: 16.0)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: MaterialButton(
                        minWidth: 75,
                        height: 30,
                        color: Color.fromRGBO(253, 253, 253, 1),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(
                                color: MyTheme.light_grey, width: 1.0)),
                        child: Text(
                          AppLocalizations.of(context)!
                              .common_close_in_all_capital,
                          style: TextStyle(
                            color: MyTheme.font_grey,
                          ),
                        ),
                        onPressed: () {
                          _refundReasonController.clear();
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 1,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 28.0),
                      child: MaterialButton(
                        minWidth: 75,
                        height: 30,
                        color: MyTheme.accent_color,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(
                                color: MyTheme.light_grey, width: 1.0)),
                        disabledColor: MyTheme.accent_color.withOpacity(.85),
                        child: LoadingSwap(
                          loading: _isSubmittingRefund,
                          size: 18,
                          child: Text(
                            AppLocalizations.of(context)!.common_submit,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        onPressed: _isSubmittingRefund
                            ? null
                            : () {
                                onPressSubmitRefund(item_id, setState);
                              },
                      ),
                    )
                  ],
                )
              ],
            );
          });
        });
  }

  shoWReasonWarning(setState) {
    setState(() {
      _showReasonWarning = true;
    });
    Timer timer = Timer(Duration(seconds: 2), () {
      setState(() {
        _showReasonWarning = false;
      });
    });
  }

  // True while the refund request is being sent (drives the Submit spinner).
  bool _isSubmittingRefund = false;

  onPressSubmitRefund(item_id, setState) async {
    var reason = _refundReasonController.text.toString();

    if (reason == "") {
      shoWReasonWarning(setState);
      return;
    }

    if (_isSubmittingRefund) return;
    // `setState` here is the dialog's StatefulBuilder setter; the dialog may
    // have been dismissed while the request was running.
    void setSubmitting(bool value) {
      _isSubmittingRefund = value;
      try {
        setState(() {});
      } catch (_) {}
    }

    setSubmitting(true);
    dynamic refundRequestSendResponse;
    try {
      refundRequestSendResponse = await RefundRequestRepository()
          .getRefundRequestSendResponse(id: item_id, reason: reason);
    } catch (e) {
      debugPrint('Refund request failed: $e');
    } finally {
      setSubmitting(false);
    }
    if (!mounted) return;

    if (refundRequestSendResponse == null) {
      ToastComponent.showDialog(
          'Could not send the refund request. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (refundRequestSendResponse.result == false) {
      ToastComponent.showDialog(refundRequestSendResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    Navigator.of(context, rootNavigator: true).pop();
    _refundReasonController.clear();

/*    Scaffold.of(context).showSnackBar(SnackBar(
      content: Text(
        refundRequestSendResponse.message!,
        style: TextStyle(color: MyTheme.font_grey),
      ),
      backgroundColor: MyTheme.soft_accent_color,
      duration: const Duration(seconds: 3),
      action: SnackBarAction(
        label: AppLocalizations.of(context)!.order_details_screen_refund_snackbar_show_request_list,
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) {
            return RefundRequest();
          })).then((value) {
            onPopped(value);
          });
        },
        textColor: MyTheme.accent_color,
        disabledTextColor: Colors.grey,
      ),
    ));*/

    reset();
    fetchAll();
    setState(() {});
  }

  onPopped(value) async {
    if (!mounted) return;
    reset();
    fetchAll();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (widget.from_notification == true || widget.go_back == false) {
          _leave();
          return false;
        }
        return true;
      },
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: MyTheme.soft_accent_color,
          appBar: buildAppBar(context),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                /* Order progress UI temporarily disabled.
                SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: _orderDetails != null
                          ? buildTimeLineTiles()
                          : buildTimeLineShimmer()),
                ),
                */
                SliverList(
                    delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: _orderDetails != null
                        ? buildOrderDetailsTopCard()
                        : _detailsFailed
                            ? LoadErrorView(
                                compact: true,
                                title: 'Couldn’t load this order',
                                onRetry: _onPageRefresh,
                              )
                            : _detailsNotFound
                                ? const EmptyState(
                                    compact: true,
                                    icon: Icons.receipt_long_outlined,
                                    title: 'Order not found',
                                    subtitle:
                                        'This order may have been removed.',
                                  )
                                : ShimmerHelper()
                                    .buildBasicShimmer(height: 150.0),
                  ),
                ])),
                SliverList(
                    delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Row(
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            color: MyTheme.accent_color, size: 22),
                        const SizedBox(width: 10),
                        Text(
                          AppLocalizations.of(context)!
                              .order_details_screen_ordered_product,
                          style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 18,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: !_orderItemsInit
                          ? ShimmerHelper().buildBasicShimmer(height: 100.0)
                          : _orderedItemList.isNotEmpty
                              ? buildOrderdProductList()
                              : _itemsFailed
                                  ? LoadErrorView(
                                      compact: true,
                                      title: 'Couldn’t load the products',
                                      onRetry: () {
                                        setState(() => _orderItemsInit = false);
                                        _itemsFailed = false;
                                        fetchOrderedItems();
                                      },
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 24),
                                      child: Center(
                                        child: Text(
                                          'No products in this order',
                                          style: TextStyle(
                                              color: MyTheme.medium_grey),
                                        ),
                                      ),
                                    )),
                  /* Track Your Order UI temporarily disabled.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Row(
                      children: [
                        Icon(Icons.local_shipping_outlined,
                            color: MyTheme.accent_color, size: 21),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Track Your Order',
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 15,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _launchURL,
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: const Text('Track'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MyTheme.accent_color,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            minimumSize: const Size(110, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                  */
                ])),
                SliverList(
                    delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: buildBottomSection(),
                  )
                ])),
                SliverList(
                    delegate:
                        SliverChildListDelegate([buildPaymentButtonSection()]))
              ],
            ),
          ),
        ),
      ),
    );
  }

  _launchURL() async {
    final url = _orderDetails?.tracking_code?.toString() ?? '';
    var opened = false;
    try {
      opened = url.isNotEmpty && await launch(url);
    } catch (e) {
      debugPrint('Open tracking link failed: $e');
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tracking is not available for this order yet.')));
    }
  }

  Widget buildBottomSection() {
    if (_orderDetails == null) {
      if (_detailsFailed || _detailsNotFound) return const SizedBox.shrink();
      return ShimmerHelper().buildBasicShimmer(height: 120.0);
    }

    Widget amountRow(String label, dynamic value, {bool grandTotal = false}) {
      final amount = (value ?? '-').toString();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: grandTotal ? MyTheme.font_grey : MyTheme.medium_grey,
                      fontSize: grandTotal ? 14 : 13,
                      fontWeight: grandTotal ? FontWeight.w700 : FontWeight.w500)),
            ),
            Text(amount,
                style: TextStyle(
                    color: grandTotal ? MyTheme.accent_color : MyTheme.font_grey,
                    fontSize: grandTotal ? 17 : 14,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_outlined,
                  color: MyTheme.accent_color, size: 21),
              const SizedBox(width: 9),
              Text('Order summary',
                  style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          amountRow(AppLocalizations.of(context)!.order_details_screen_sub_total, _orderDetails.subtotal),
          amountRow(AppLocalizations.of(context)!.order_details_screen_tax, _orderDetails.tax),
          amountRow(AppLocalizations.of(context)!.order_details_screen_shipping_cost, _orderDetails.shipping_cost),
          amountRow(AppLocalizations.of(context)!.order_details_screen_discount, _orderDetails.coupon_discount),
          Divider(color: MyTheme.accent_color.withOpacity(.14)),
          amountRow(AppLocalizations.of(context)!.order_details_screen_grand_total, _orderDetails.grand_total, grandTotal: true),
        ],
      ),
    );
  }

  buildTimeLineShimmer() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: EdgeInsets.all(8.0),
              child: ShimmerHelper().buildBasicShimmer(height: 40, width: 40.0),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: ShimmerHelper().buildBasicShimmer(height: 40, width: 40.0),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: ShimmerHelper().buildBasicShimmer(height: 40, width: 40.0),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: ShimmerHelper().buildBasicShimmer(height: 40, width: 40.0),
            )
          ],
        ),
        Padding(
          padding: EdgeInsets.all(8.0),
          child: ShimmerHelper().buildBasicShimmer(height: 20, width: 250.0),
        )
      ],
    );
  }

  Widget buildTimeLineTiles() {
    final labels = [
      AppLocalizations.of(context)!.order_details_screen_timeline_tile_order_placed,
      AppLocalizations.of(context)!.order_details_screen_timeline_tile_confirmed,
      AppLocalizations.of(context)!.order_details_screen_timeline_tile_on_delivery,
      AppLocalizations.of(context)!.order_details_screen_timeline_tile_delivered,
    ];
    final icons = [
      Icons.receipt_long_outlined,
      Icons.thumb_up_alt_outlined,
      Icons.local_shipping_outlined,
      Icons.task_alt_rounded,
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_shipping_outlined,
                  color: MyTheme.accent_color, size: 22),
              const SizedBox(width: 10),
              Text('Order progress',
                  style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 18),
          ...List.generate(labels.length, (index) {
            final complete = index <= _stepIndex;
            final active = index == _stepIndex;
            return Padding(
              padding: EdgeInsets.only(bottom: index == labels.length - 1 ? 0 : 14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: complete ? MyTheme.accent_color : MyTheme.soft_accent_color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(complete ? Icons.check_rounded : icons[index],
                        size: 18,
                        color: complete ? Colors.white : MyTheme.medium_grey),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(labels[index],
                        style: TextStyle(
                            color: active ? MyTheme.accent_color : MyTheme.font_grey,
                            fontSize: 14,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
                  ),
                  if (active)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: MyTheme.soft_accent_color,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Current',
                          style: TextStyle(
                              color: MyTheme.accent_color,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget buildOrderDetailsTopCard() {
    final address = _orderDetails.shipping_address;
    final addressLines = <String?>[
      address?.name,
      address?.email,
      address?.address,
      address?.city,
      address?.state,
      address?.country,
      address?.postal_code,
      address?.phone,
    ].where((value) => value != null && value.toString().trim().isNotEmpty);

    Widget detail(String label, dynamic rawValue, {bool emphasize = false}) {
      final value = (rawValue ?? '-').toString();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: MyTheme.medium_grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: emphasize ? MyTheme.accent_color : MyTheme.font_grey,
                  fontSize: emphasize ? 15 : 14,
                  fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600)),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: detail('Order code', _orderDetails.code, emphasize: true)),
              const SizedBox(width: 12),
              detail('Total amount', _orderDetails.grand_total, emphasize: true),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: MyTheme.accent_color.withOpacity(.12)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 22,
            runSpacing: 16,
            children: [
              SizedBox(width: 135, child: detail('Order date', _orderDetails.date)),
              SizedBox(width: 135, child: detail('Payment method', _orderDetails.payment_type)),
              SizedBox(width: 135, child: detail('Shipping method', _orderDetails.shipping_type_string)),
              SizedBox(width: 135, child: detail('Delivery status', _orderDetails.delivery_status_string, emphasize: true)),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: MyTheme.accent_color.withOpacity(.12)),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  color: MyTheme.accent_color, size: 20),
              const SizedBox(width: 8),
              Text('Shipping address',
                  style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          ...addressLines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(line.toString(),
                    style: TextStyle(color: MyTheme.medium_grey, fontSize: 13)),
              )),
        ],
      ),
    );
  }

  Widget buildOrderedProductItemsCard(int index) {
    final item = _orderedItemList[index];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.product_name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: MyTheme.soft_accent_color,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${item.quantity} × ${item.variation ?? 'item'}',
                    style: TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
              const Spacer(),
              Text(item.price,
                  style: TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          if (item.refund_section && item.refund_button)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onTapAskRefund(item.id, item.product_name, _orderDetails.code),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text(AppLocalizations.of(context)!.order_details_screen_ask_for_refund),
                style: TextButton.styleFrom(foregroundColor: MyTheme.accent_color),
              ),
            ),
          if (item.refund_section && item.refund_label != '')
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${AppLocalizations.of(context)!.order_details_screen_refund_status}: ${item.refund_label}',
                style: TextStyle(color: getRefundRequestLabelColor(item.refund_request_status)),
              ),
            ),
        ],
      ),
    );
  }

  getRefundRequestLabelColor(status) {
    if (status == 0) {
      return Colors.blue;
    } else if (status == 2) {
      return Colors.orange;
    } else if (status == 1) {
      return Colors.green;
    } else {
      return MyTheme.font_grey;
    }
  }

  buildOrderdProductList() {
    return SingleChildScrollView(
      child: ListView.builder(
        itemCount: _orderedItemList.length,
        scrollDirection: Axis.vertical,
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: buildOrderedProductItemsCard(index),
          );
        },
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: MyTheme.accent_color),
            onPressed: _leave),
      ),
      title: Text(
        AppLocalizations.of(context)!.order_details_screen_order_details,
        style: TextStyle(
            fontSize: 18,
            color: MyTheme.accent_color,
            fontWeight: FontWeight.w700),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  buildPaymentButtonSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _orderDetails != null && _orderDetails.manually_payable == true
              ? MaterialButton(
                  color: MyTheme.soft_accent_color,
                  child: Text(
                    AppLocalizations.of(context)!
                        .order_details_screen_make_offline_payment,
                    style: TextStyle(color: MyTheme.font_grey),
                  ),
                  onPressed: () {
                    onPressOfflinePaymentButton();
                  },
                )
              : Container(),
        ],
      ),
    );
  }

  Container buildPaymentStatusCheckContainer(String payment_status) {
    return Container(
      height: 16,
      width: 16,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.0),
          color: payment_status == "paid" ? Colors.green : Colors.red),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Icon(payment_status == "paid" ? Icons.check : Icons.timer,
            color: Colors.white, size: 10),
      ),
    );
  }
}
