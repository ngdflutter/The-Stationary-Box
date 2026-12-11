import 'dart:async';

import 'package:active_ecommerce_flutter/helpers/order_filters.dart';
import 'package:active_ecommerce_flutter/repositories/orderdelete_repository.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/screens/cart.dart';
import 'package:active_ecommerce_flutter/screens/order_details.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/order_repository.dart';
import 'package:shimmer/shimmer.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:one_context/one_context.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:responsive_sizer/responsive_sizer.dart';


import 'home.dart';


class PaymentStatus {
  String option_key;
  String name;

  PaymentStatus(this.option_key, this.name);

  static List<PaymentStatus> getPaymentStatusList() {
    return <PaymentStatus>[
      PaymentStatus('', AppLocalizations.of(OneContext().context!)!.order_list_screen_all),
      PaymentStatus('paid', AppLocalizations.of(OneContext().context!)!.order_list_screen_paid),
      PaymentStatus('unpaid', AppLocalizations.of(OneContext().context!)!.order_list_screen_unpaid),
    ];
  }
}

class DeliveryStatus {
  String option_key;
  String name;

  DeliveryStatus(this.option_key, this.name);

  static List<DeliveryStatus> getDeliveryStatusList() {
    return <DeliveryStatus>[
      DeliveryStatus('', AppLocalizations.of(OneContext().context!)!.order_list_screen_all),
      DeliveryStatus('confirmed', AppLocalizations.of(OneContext().context!)!.order_list_screen_confirmed),
      DeliveryStatus('on_delivery', AppLocalizations.of(OneContext().context!)!.order_list_screen_on_delivery),
      DeliveryStatus('delivered', AppLocalizations.of(OneContext().context!)!.order_list_screen_delivered),
    ];
  }
}

class OrderList extends StatefulWidget {
  OrderList({Key? key, this.from_checkout = false}) : super(key: key);
  final bool from_checkout;

  @override
  _OrderListState createState() => _OrderListState();
}

class _OrderListState extends State<OrderList> {
  ScrollController _scrollController = ScrollController();
  ScrollController _xcrollController = ScrollController();

  List<PaymentStatus> _paymentStatusList = PaymentStatus.getPaymentStatusList();
  List<DeliveryStatus> _deliveryStatusList =
      DeliveryStatus.getDeliveryStatusList();

  /// Payment / Delivery status filters at the top of the list. Hidden for
  /// now; with them hidden every order is listed (both filters stay "All").
  static const bool _showStatusFilters = false;

  PaymentStatus? _selectedPaymentStatus;
  DeliveryStatus? _selectedDeliveryStatus;

  List<DropdownMenuItem<PaymentStatus>>? _dropdownPaymentStatusItems;
  List<DropdownMenuItem<DeliveryStatus>>? _dropdownDeliveryStatusItems;

  // Sort / date / amount / payment / order-number filters, applied in the
  // app (see helpers/order_filters.dart).
  OrderFilters _filters = const OrderFilters();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _loadingAll = false;

  //------------------------------------
  List<dynamic> _orderList = [];
  bool _isInitial = true;
  int _page = 1;
  int _totalData = 0;
  bool _showLoadingContainer = false;
  String _defaultPaymentStatusKey = '';
  String _defaultDeliveryStatusKey = '';

  // Load state: a request in flight, the last one failed, and a generation
  // number so a response for an old filter / before a refresh is dropped.
  bool _isLoading = false;
  bool _loadFailed = false;
  int _generation = 0;

  @override
  void initState() {
    init();
    super.initState();

    fetchData();

    // Load the next page a little before the end of the list.
    _xcrollController.addListener(() {
      if (!_xcrollController.hasClients) return;
      final position = _xcrollController.position;
      if (position.pixels < position.maxScrollExtent - 350) return;
      if (_loadFailed || _isInitial) return;
      _loadMore();
    });
  }

  void _loadMore() {
    if (_isLoading || _orderList.length >= _totalData) return;
    _page++;
    setState(() {
      _loadFailed = false;
      _showLoadingContainer = true;
    });
    fetchData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    _xcrollController.dispose();
    super.dispose();
  }

  init() {
    _dropdownPaymentStatusItems =
        buildDropdownPaymentStatusItems(_paymentStatusList);

    _dropdownDeliveryStatusItems =
        buildDropdownDeliveryStatusItems(_deliveryStatusList);

    for (int x = 0; x < _dropdownPaymentStatusItems!.length; x++) {
      if (_dropdownPaymentStatusItems![x].value!.option_key ==
          _defaultPaymentStatusKey) {
        _selectedPaymentStatus = _dropdownPaymentStatusItems![x].value;
      }
    }

    for (int x = 0; x < _dropdownDeliveryStatusItems!.length; x++) {
      if (_dropdownDeliveryStatusItems![x].value!.option_key ==
          _defaultDeliveryStatusKey) {
        _selectedDeliveryStatus = _dropdownDeliveryStatusItems![x].value;
      }
    }
  }

  reset() {
    _generation++;
    _isLoading = false;
    _loadFailed = false;
    _orderList.clear();
    _isInitial = true;
    _page = 1;
    _totalData = 0;
    _showLoadingContainer = false;
  }

  resetFilterKeys() {
    _defaultPaymentStatusKey = '';
    _defaultDeliveryStatusKey = '';

    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    resetFilterKeys();
    for (int x = 0; x < _dropdownPaymentStatusItems!.length; x++) {
      if (_dropdownPaymentStatusItems![x].value!.option_key ==
          _defaultPaymentStatusKey) {
        _selectedPaymentStatus = _dropdownPaymentStatusItems![x].value;
      }
    }

    for (int x = 0; x < _dropdownDeliveryStatusItems!.length; x++) {
      if (_dropdownDeliveryStatusItems![x].value!.option_key ==
          _defaultDeliveryStatusKey) {
        _selectedDeliveryStatus = _dropdownDeliveryStatusItems![x].value;
      }
    }
    setState(() {});
    await fetchData();
    // Filters that need every order: load the rest again after a refresh.
    if (_filters.needsAllOrders) _loadAllPages();
  }

  Future<void> fetchData() async {
    if (_isLoading) return;
    final generation = _generation;
    _isLoading = true;
    _loadFailed = false;
    dynamic orderResponse;
    try {
      orderResponse = await OrderRepository().getOrderList(
          page: _page,
          payment_status: _selectedPaymentStatus?.option_key ?? '',
          delivery_status: _selectedDeliveryStatus?.option_key ?? '');
    } catch (e) {
      debugPrint('Orders load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    _isLoading = false;
    if (orderResponse == null) {
      _loadFailed = true;
      if (_page > 1) _page--;
    } else {
      _orderList.addAll(orderResponse.orders ?? []);
      _totalData = orderResponse.meta?.total ?? _orderList.length;
    }
    _isInitial = false;
    _showLoadingContainer = false;
    setState(() {});
  }

  //---------------------------------------- filters

  void _setFilters(OrderFilters filters) {
    setState(() => _filters = filters);
    if (filters.needsAllOrders) _loadAllPages();
  }

  /// Date, amount and sort filters need every order, not just the pages
  /// scrolled to so far.
  Future<void> _loadAllPages() async {
    if (_loadingAll) return;
    _loadingAll = true;
    final generation = _generation;
    if (mounted) setState(() {});
    try {
      for (var guard = 0; guard < 50; guard++) {
        if (!mounted || generation != _generation || _loadFailed) break;
        if (_isLoading) {
          await Future<void>.delayed(const Duration(milliseconds: 60));
          continue;
        }
        if (_isInitial) {
          await Future<void>.delayed(const Duration(milliseconds: 60));
          continue;
        }
        if (_orderList.length >= _totalData) break;
        _page++;
        await fetchData();
      }
    } finally {
      _loadingAll = false;
      if (mounted) setState(() {});
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _setFilters(_filters.copyWith(search: value));
    });
    setState(() {}); // show / hide the clear button
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _filters = const OrderFilters());
  }

  List<DropdownMenuItem<T>> _options<T>(
          List<T> values, String Function(T) label) =>
      [for (final v in values) DropdownMenuItem<T>(value: v, child: Text(label(v)))];

  Widget _buildFilterBar() {
    final f = _filters;
    final shown = _filters.apply(_orderList).length;
    return Container(
      color: const Color(0xfff7f8fc),
      padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, .4.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 46,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(color: MyTheme.font_grey, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search by order number',
                hintStyle: TextStyle(color: MyTheme.medium_grey, fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded,
                    color: MyTheme.medium_grey, size: 21),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: MyTheme.medium_grey, size: 19),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                      color: MyTheme.accent_color.withOpacity(.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                      color: MyTheme.accent_color.withOpacity(.12)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: MyTheme.accent_color),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Sort, Date and Amount share the row equally: always all visible,
          // no sideways scrolling.
          Row(
            children: [
              Expanded(
                child: _filterChip(
                  icon: Icons.swap_vert_rounded,
                  label: _shortSortLabel(f.sort),
                  active: f.sort != OrderSort.newest,
                  onTap: () => _showStatusSheet<OrderSort>(
                    icon: Icons.swap_vert_rounded,
                    title: 'Sort orders',
                    subtitle: 'Choose how your orders are listed',
                    selectedValue: f.sort,
                    items: _options(OrderSort.values, OrderFilters.sortLabel),
                    onChanged: (v) => _setFilters(_filters.copyWith(sort: v)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterChip(
                  icon: Icons.calendar_today_outlined,
                  label: _shortDateLabel(f.dateRange),
                  active: f.dateRange != OrderDateRange.all,
                  onTap: () => _showStatusSheet<OrderDateRange>(
                    icon: Icons.calendar_today_outlined,
                    title: 'Order date',
                    subtitle: 'Show orders placed in this period',
                    selectedValue: f.dateRange,
                    items: _options(
                        OrderDateRange.values, OrderFilters.dateLabel),
                    onChanged: (v) =>
                        _setFilters(_filters.copyWith(dateRange: v)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterChip(
                  icon: Icons.currency_rupee_rounded,
                  label: _shortAmountLabel(f.amountRange),
                  active: f.amountRange != OrderAmountRange.any,
                  onTap: () => _showStatusSheet<OrderAmountRange>(
                    icon: Icons.currency_rupee_rounded,
                    title: 'Order amount',
                    subtitle: 'Show orders within this total',
                    selectedValue: f.amountRange,
                    items: _options(
                        OrderAmountRange.values, OrderFilters.amountLabel),
                    onChanged: (v) =>
                        _setFilters(_filters.copyWith(amountRange: v)),
                  ),
                ),
              ),
            ],
          ),
          if (!f.isDefault && !_isInitial)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _loadingAll
                          ? 'Looking through all your orders…'
                          : f.narrows
                              ? '$shown of $_totalData orders'
                              : OrderFilters.sortLabel(f.sort),
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 12.5),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _clearFilters,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xffc0392b),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Clear',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Short chip labels so three chips fit side by side on small phones; the
  // sheet shows the full wording.
  String _shortSortLabel(OrderSort s) => switch (s) {
        OrderSort.newest => 'Sort',
        OrderSort.oldest => 'Oldest',
        OrderSort.amountHigh => 'Price ↓',
        OrderSort.amountLow => 'Price ↑',
      };

  String _shortDateLabel(OrderDateRange d) => switch (d) {
        OrderDateRange.all => 'Date',
        OrderDateRange.last7Days => '7 days',
        OrderDateRange.last30Days => '30 days',
        OrderDateRange.last3Months => '3 months',
        OrderDateRange.thisYear => 'This year',
      };

  String _shortAmountLabel(OrderAmountRange a) => switch (a) {
        OrderAmountRange.any => 'Amount',
        OrderAmountRange.under1000 => '< ₹1K',
        OrderAmountRange.from1000To5000 => '₹1K–5K',
        OrderAmountRange.from5000To10000 => '₹5K–10K',
        OrderAmountRange.above10000 => '> ₹10K',
      };

  Widget _filterChip({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final fg = active ? Colors.white : MyTheme.accent_color;
    return Material(
      color: active ? MyTheme.accent_color : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
            color: active
                ? MyTheme.accent_color
                : MyTheme.accent_color.withOpacity(.18)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoMatches() {
    return ListView(
      padding: EdgeInsets.fromLTRB(4.w, 8.h, 4.w, 4.h),
      children: [
        const EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'No orders match these filters',
          subtitle: 'Try a different date, amount or order number.',
        ),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            onPressed: _clearFilters,
            icon: const Icon(Icons.close_rounded),
            label: const Text('Clear filters'),
            style: OutlinedButton.styleFrom(
              foregroundColor: MyTheme.accent_color,
              side: BorderSide(color: MyTheme.accent_color.withOpacity(.3)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }

  List<DropdownMenuItem<PaymentStatus>> buildDropdownPaymentStatusItems(
      List _paymentStatusList) {
    List<DropdownMenuItem<PaymentStatus>> items = [];
    for (PaymentStatus item in _paymentStatusList) {
      items.add(
        DropdownMenuItem(
          value: item,
          child: Text(item.name),
        ),
      );
    }
    return items;
  }

  List<DropdownMenuItem<DeliveryStatus>> buildDropdownDeliveryStatusItems(
      List _deliveryStatusList) {
    List<DropdownMenuItem<DeliveryStatus>> items = [];
    for (DeliveryStatus item in _deliveryStatusList) {
      items.add(
        DropdownMenuItem(
          value: item,
          child: Text(item.name),
        ),
      );
    }
    return items;
  }
  onPressedDelete(id) async {
    dynamic response;
    try {
      response = await OrderDeleteRepository().getOrderDeleteResponse(id);
    } catch (e) {
      debugPrint('Order delete failed: $e');
    }
    if (!mounted) return;
    final ok = response != null && response.success != false;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Deleted successfully'
          : 'Could not delete the order. Please try again.'),
    ));
    if (ok) {
      setState(() {
        _orderList.removeWhere((order) => order.id == id);
        if (_totalData > 0) _totalData--;
      });
    }
  }

  // After checkout "back" returns to the home screen instead of the payment
  // screens; otherwise it simply closes the list.
  void _leave() {
    if (widget.from_checkout) {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => Main()), (route) => false);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          if (widget.from_checkout) {
            _leave();
            return false;
          }
          return true;
        },
        child: Directionality(
          textDirection:
              app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
              backgroundColor: const Color(0xfff7f8fc),
              appBar: buildAppBar(context),
              body: Column(
                children: [
                  // Payment / Delivery status filters are hidden for now;
                  // set _showStatusFilters to true to bring them back.
                  if (_showStatusFilters) buildBottomAppBar(context),
                  _buildFilterBar(),
                  Expanded(
                    child: Stack(
                      children: [
                        buildOrderListList(),
                        Align(
                            alignment: Alignment.bottomCenter,
                            child: buildLoadingContainer())
                      ],
                    ),
                  ),
                ],
              )),
        ));
  }

  Widget buildLoadingContainer() {
    if (_loadFailed && _orderList.isNotEmpty) {
      return Container(
        width: double.infinity,
        color: Colors.white,
        child: Center(
          child: TextButton.icon(
            onPressed: _loadMore,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Couldn’t load more · Try again'),
            style: TextButton.styleFrom(foregroundColor: MyTheme.accent_color),
          ),
        ),
      );
    }
    return Container(
      height: _showLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalData == _orderList.length
            ? AppLocalizations.of(context)!.order_list_screen_no_more_orders
            : AppLocalizations.of(context)!.order_list_screen_loading_more_orders),
      ),
    );
  }




  buildBottomAppBar(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 1.4.h),
      child: Row(
        children: [
          Expanded(
            child: _buildStatusFilter<PaymentStatus>(
              icon: Icons.credit_card_rounded,
              label: AppLocalizations.of(context)!.order_list_screen_payment_status,
              value: _selectedPaymentStatus,
              items: _dropdownPaymentStatusItems ?? [],
              onChanged: (selected) {
                setState(() {
                  _selectedPaymentStatus = selected;
                  reset();
                });
                fetchData();
              },
            ),
          ),
          SizedBox(width: 2.5.w),
          Expanded(
            child: _buildStatusFilter<DeliveryStatus>(
              icon: Icons.local_shipping_outlined,
              label: AppLocalizations.of(context)!.order_list_screen_delivery_status,
              value: _selectedDeliveryStatus,
              items: _dropdownDeliveryStatusItems ?? [],
              onChanged: (selected) {
                setState(() {
                  _selectedDeliveryStatus = selected;
                  reset();
                });
                fetchData();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilter<T>({
    required IconData icon,
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 7.h,
      padding: EdgeInsets.symmetric(horizontal: 2.8.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.16)),
      ),
      child: Row(
        children: [
          Icon(icon, color: MyTheme.accent_color, size: 5.2.w),
          SizedBox(width: 2.5.w),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _showStatusSheet<T>(
                icon: icon,
                title: label,
                selectedValue: value,
                items: items,
                onChanged: onChanged,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: MyTheme.medium_grey,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500)),
                        SizedBox(height: .15.h),
                        Text(_selectedStatusName<T>(value, items),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: MyTheme.accent_color, size: 5.w),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _selectedStatusName<T>(
      T? value, List<DropdownMenuItem<T>> items) {
    if (value == null) return '';
    final matches = items.where((item) => item.value == value);
    final selectedItem = matches.isEmpty ? null : matches.first;
    if (selectedItem?.child is Text) {
      return (selectedItem!.child as Text).data ?? '';
    }
    return '';
  }

  Future<void> _showStatusSheet<T>({
    required IconData icon,
    required String title,
    required T? selectedValue,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String subtitle = 'Choose a status to filter your orders',
  }) async {
    final selected = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: 75.h),
          padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 5.w, 2.5.h),
          decoration: const BoxDecoration(
            color: Color(0xfff7f8fc),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 13.w,
                  height: .6.h,
                  decoration: BoxDecoration(
                    color: const Color(0xffc4c9d8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              SizedBox(height: 2.h),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(2.5.w),
                    decoration: BoxDecoration(
                      color: MyTheme.soft_accent_color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon,
                        color: MyTheme.accent_color, size: 6.w),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: .3.h),
                        Text(subtitle,
                            style: TextStyle(
                                color: MyTheme.medium_grey,
                                fontSize: 12.5.sp)),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: items.map((item) {
                      final isSelected = item.value == selectedValue;
                      final itemTitle = item.child is Text
                          ? ((item.child as Text).data ?? '')
                          : '';
                      return Padding(
                        padding: EdgeInsets.only(bottom: 1.h),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.pop(sheetContext, item.value),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 3.w, vertical: 1.5.h),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? MyTheme.soft_accent_color
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? MyTheme.accent_color
                                      : const Color(0xffe1e5ee),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(itemTitle,
                                        style: TextStyle(
                                            color: MyTheme.font_grey,
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: isSelected
                                        ? MyTheme.accent_color
                                        : MyTheme.medium_grey,
                                    size: 6.w,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && selected != selectedValue) onChanged(selected);
  }



  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      centerTitle: true,
      elevation: 0,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: MyTheme.accent_color),
        onPressed: _leave,
      ),
      title: Text(
        AppLocalizations.of(context)!.profile_screen_purchase_history,
        style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: MyTheme.accent_color),
      ),
    );
  }

  buildOrderListList() {
    if (_isInitial && _orderList.length == 0) {
      return SingleChildScrollView(
          child: ListView.builder(
        controller: _scrollController,
        itemCount: 10,
        scrollDirection: Axis.vertical,
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          return Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Shimmer.fromColors(
              baseColor: MyTheme.shimmer_base,
              highlightColor: MyTheme.shimmer_highlighted,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 75,
                  width: double.infinity,
                  color: Colors.white,
                ),
              ),
            ),
          );
        },
      ));
    } else if (_orderList.length > 0) {
      final visible = _filters.apply(_orderList);
      if (visible.isEmpty && !_loadingAll && !_isLoading) {
        return _buildNoMatches();
      }
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        displacement: 0,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          controller: _xcrollController,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(4.w, 1.4.h, 4.w, 3.h),
            itemCount: visible.length,
            scrollDirection: Axis.vertical,
            physics: NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (context) {
                        return OrderDetails(
                          id: visible[index].id,
                        );
                      }));
                    },
                    child: buildOrderListItemCard(visible[index]),
                  ));
            },
          ),
        ),
      );
    }
    // Empty or failed: still pull-to-refresh-able.
    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: Colors.white,
      onRefresh: _onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: _loadFailed
                ? LoadErrorView(
                    centered: true,
                    title: 'Couldn’t load your orders',
                    onRetry: () {
                      setState(reset);
                      fetchData();
                    },
                  )
                : EmptyState(
                    centered: true,
                    icon: Icons.receipt_long_outlined,
                    title:
                        AppLocalizations.of(context)!.common_no_data_available,
                    subtitle: 'Your orders will appear here after checkout.',
                  ),
          ),
        ),
      ),
    );
  }

  Widget buildOrderListItemCard(dynamic order) {
    final deliveryStatus = order.delivery_status_string?.toString() ?? '';

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Order ${order.code ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w700)),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: MyTheme.medium_grey, size: 6.w),
            ],
          ),
          SizedBox(height: 1.2.h),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  color: MyTheme.medium_grey, size: 4.5.w),
              SizedBox(width: 2.w),
              Expanded(
                child: Text(order.date?.toString() ?? '',
                    style: TextStyle(
                        color: MyTheme.medium_grey, fontSize: 13.5.sp)),
              ),
            ],
          ),
          SizedBox(height: 1.4.h),
          Divider(height: 1, color: MyTheme.accent_color.withOpacity(.1)),
          SizedBox(height: 1.4.h),
          Row(
            children: [
              Icon(Icons.local_shipping_outlined,
                  color: MyTheme.accent_color, size: 5.w),
              SizedBox(width: 2.w),
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 2.5.w, vertical: .6.h),
                  decoration: BoxDecoration(
                    color: MyTheme.soft_accent_color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(deliveryStatus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              SizedBox(width: 3.w),
              Text(order.grand_total?.toString() ?? '',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _showDialogIMPS(BuildContext context,id) {

    return Dialog(
        child: Container(
          // margin: EdgeInsets.only(left: wp(2),right: wp(2)),
          height: 190,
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
          child: Stack(
            children: <Widget>[
              Container(
                child: Column(
                  children: <Widget>[
                  Container(
                    margin: EdgeInsets.only(left: 10,top: 10,right: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Container(
                        child: Text('Delete Confirmation',
                          style: TextStyle(color: Colors.black, fontSize: 24),
                        ),
                        ),

                        GestureDetector(
                            onTap: (){
                              Navigator.pop(context);
                            },
                          child:  Container(
                            child: Image.asset("assets/close.png",
                              fit: BoxFit.fill,
                              height: 18,color: Colors.black,),
                          )
                        ),
                      ],
                    ),
                  ),

                 Container(
                   margin: EdgeInsets.only(top: 20),
                   child: Center(
                     child: Text(
                       'Are you sure to delete this?',
                       style: TextStyle(color: Colors.black, fontSize: 20),
                     ),
                   ),
                 ),

                  Container(
                    margin: EdgeInsets.only(top: 30),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        GestureDetector(
                          onTap: (){
                            Navigator.pop(context);
                          },
                          child: Container(
                            margin: EdgeInsets.only(right: 10),
                            height: 50,
                            width: 100,
                            child: Center(
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 20
                                ),
                              ),
                            ),
                          ),
                        ),



                     GestureDetector(
                       onTap: (){
                         Navigator.pop(context);
                         onPressedDelete(id);
                       },
                       child: Container(
                         margin: EdgeInsets.only(left: 10),
                         height: 50,
                         width: 100,
                         decoration: BoxDecoration(
                             color: Colors.red,
                             borderRadius: BorderRadius.circular(10)
                         ),
                         child: Center(
                           child: Text(
                             'Delete',
                             style: TextStyle(
                                 color: Colors.white,
                                 fontSize: 20
                             ),
                           ),
                         ),
                       ),
                     ),


                      ],
                    ),

                  ),

                  ],
                ),
              ),

            ],
          ),
        )
    );

  }

  // showAlertDialog(BuildContext context,id) {
  //
  //   // set up the buttons
  //   Widget cancelButton = TextButton(
  //     child: Text("Cancel"),
  //     onPressed:  () {},
  //   );
  //   Widget continueButton = TextButton(
  //     child: Text("Continue"),
  //     onPressed:  () {},
  //   );
  //
  //   // set up the AlertDialog
  //   AlertDialog alert = AlertDialog(
  //     title: Text("Delete Confirmation"),
  //     content: Text("Are you sure to delete this?"),
  //     actions: [
  //       cancelButton,
  //       continueButton,
  //     ],
  //   );
  //
  //   // show the dialog
  //   showDialog(
  //     context: context,
  //     builder: (BuildContext context) {
  //       return alert;
  //     },
  //   );
  //
  // }



  Container buildPaymentStatusCheckContainer(String payment_status) {
    return Container(
      height: 16,
      width: 16,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.0),
          color: payment_status == "paid" ? Colors.green : Colors.red),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Icon(
            payment_status == "paid" ? Icons.check : Icons.timer,
            color: Colors.white,
            size: 10),
      ),
    );
  }
}
