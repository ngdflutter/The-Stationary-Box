import 'package:active_ecommerce_flutter/repositories/orderdelete_repository.dart';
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

  PaymentStatus? _selectedPaymentStatus;
  DeliveryStatus? _selectedDeliveryStatus;

  List<DropdownMenuItem<PaymentStatus>>? _dropdownPaymentStatusItems;
  List<DropdownMenuItem<DeliveryStatus>>? _dropdownDeliveryStatusItems;

  //------------------------------------
  List<dynamic> _orderList = [];
  bool _isInitial = true;
  int _page = 1;
  int _totalData = 0;
  bool _showLoadingContainer = false;
  String _defaultPaymentStatusKey = '';
  String _defaultDeliveryStatusKey = '';

  @override
  void initState() {
    init();
    super.initState();

    fetchData();

    _xcrollController.addListener(() {
      //print("position: " + _xcrollController.position.pixels.toString());
      //print("max: " + _xcrollController.position.maxScrollExtent.toString());

      if (_xcrollController.position.pixels ==
          _xcrollController.position.maxScrollExtent) {
        setState(() {
          _page++;
        });
        _showLoadingContainer = true;
        fetchData();
      }
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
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
    fetchData();
  }

  fetchData() async {
    var orderResponse = await OrderRepository().getOrderList(
        page: _page,
        payment_status: _selectedPaymentStatus!.option_key,
        delivery_status: _selectedDeliveryStatus!.option_key);
    //print("or:"+orderResponse.toJson().toString());
    _orderList.addAll(orderResponse.orders!);
    _isInitial = false;
    _totalData = orderResponse.meta!.total!;
    _showLoadingContainer = false;
    setState(() {});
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
  onPressedDelete(id) async{
    var OrderDeleteResponse = await OrderDeleteRepository()
        .getOrderDeleteResponse( id);

    if (OrderDeleteResponse.success == false) {
     print("jaydip1");
     final snackBar = SnackBar(
       content: const Text('Something! Went Wrong!'),
       // action: SnackBarAction(
       //   label: 'Undo',
       //   onPressed: () {
       //     // Some code to undo the change.
       //   },
       // ),
     );

     // Find the ScaffoldMessenger in the widget tree
     // and use it to show a SnackBar.
     ScaffoldMessenger.of(context).showSnackBar(snackBar);

    } else {
      print("jaydip2");
      final snackBar = SnackBar(
        content: const Text('Deleted successfully'),
      );

      ScaffoldMessenger.of(context).showSnackBar(snackBar);

      //push norification ends

      setState(() {

        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return Home();
        }));
      });


    }


  }



  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async{
          if (widget.from_checkout) {
            Navigator.push(context, MaterialPageRoute(builder: (context) {
              return Main();
            }));
          }
          return false;
        },
        child: Directionality(
          textDirection:
              app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
              backgroundColor: const Color(0xfff7f8fc),
              appBar: buildAppBar(context),
              body: Stack(
                children: [
                  buildOrderListList(),
                  Align(
                      alignment: Alignment.bottomCenter,
                      child: buildLoadingContainer())
                ],
              )),
        ));
  }

  Container buildLoadingContainer() {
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
                setState(() => _selectedPaymentStatus = selected);
                reset();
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
                setState(() => _selectedDeliveryStatus = selected);
                reset();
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
      height: 6.2.h,
      padding: EdgeInsets.symmetric(horizontal: 2.5.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xffdce2ed)),
      ),
      child: Row(
        children: [
          Icon(icon, color: MyTheme.accent_color, size: 5.w),
          SizedBox(width: 2.w),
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
                    child: Text(
                      _selectedStatusName<T>(value, items),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.font_grey,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700),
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
                        Text('Choose a status to filter your orders',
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



  buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: Size.fromHeight(17.h),
      child: AppBar(
          centerTitle: false,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          automaticallyImplyLeading: false,
          actions: [
            new Container(),
          ],
          elevation: 0.0,
          titleSpacing: 0,
          flexibleSpace: Padding(
            padding: EdgeInsets.fromLTRB(0, 1.h, 0, 0),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top > 30 ? 2.h : .5.h),
                  child: buildTopAppBarContainer(),
                ),
                buildBottomAppBar(context)
              ],
            ),
          )),
    );
  }

  Container buildTopAppBarContainer() {
    return Container(
      child: Row(
        children: [
          Builder(
            builder: (context) => IconButton(
              icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
              onPressed: () {
                if (widget.from_checkout) {
                  Navigator.push(context, MaterialPageRoute(builder: (context) {
                    return Main();
                  }));
                } else {
                  return Navigator.of(context).pop();
                }
              },
            ),
          ),
          Text(
            AppLocalizations.of(context)!.profile_screen_purchase_history,
            style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
          ),
        ],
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
            padding: const EdgeInsets.all(8.0),
            itemCount: _orderList.length,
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
                          id: _orderList[index].id,
                        );
                      }));
                    },
                    child: buildOrderListItemCard(index),
                  ));
            },
          ),
        ),
      );
    } else if (_totalData == 0) {
      return EmptyState(
        compact: true,
        icon: Icons.receipt_long_outlined,
        title: AppLocalizations.of(context)!.common_no_data_available,
        subtitle: 'Your orders will appear here after checkout.',
      );
    } else {
      return Container(); // should never be happening
    }
  }

  Card buildOrderListItemCard(int index) {
    return Card(
      shape: RoundedRectangleBorder(
        side: new BorderSide(color: MyTheme.light_grey, width: 1.0),
        borderRadius: BorderRadius.circular(8.0),
      ),
      elevation: 0.0,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                _orderList[index].code,
                style: TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Row(
                children: [
                  Padding(
                    padding: app_language_rtl.$
                        ? const EdgeInsets.only(left: 8.0)
                        : const EdgeInsets.only(right: 8.0),
                    child: Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: MyTheme.font_grey,
                    ),
                  ),
                  Text(_orderList[index].date,
                      style: TextStyle(color: MyTheme.font_grey, fontSize: 13)),
                  Spacer(),
                  Text(
                    _orderList[index].grand_total,
                    style: TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 14,
                        fontWeight: FontWeight.w600),
                  )
                ],
              ),
            ),

            Row(
              children: [
                Padding(
                  padding: app_language_rtl.$
                      ? const EdgeInsets.only(left: 8.0)
                      : const EdgeInsets.only(right: 8.0),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    size: 16,
                    color: MyTheme.font_grey,
                  ),
                ),
                Text(
                  "${AppLocalizations.of(context)!.order_list_screen_delivery_status} -",
                  style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
                ),
                Text(
                  _orderList[index].delivery_status_string,
                  style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
                ),
                Spacer(),
                // Padding(
                //     padding: app_language_rtl.$
                //         ? const EdgeInsets.only(right: 8.0)
                //         : const EdgeInsets.only(left: 8.0),
                //     child: GestureDetector(
                //      onTap: () async {
                //        String url = 'https://demo.thestationerybox.in/api/v2/invoice/${_orderList[index].id}';
                //        print(url);
                //
                //        if (!await launch(url)) throw 'Could not launch $url';
                //      },
                //      child:    Container(
                //        height: 30,
                //        decoration: BoxDecoration(
                //          color: Colors.red,
                //          borderRadius: BorderRadius.circular(15),
                //
                //        ),
                //        child: Image.asset("assets/download.png",
                //          fit: BoxFit.fill,
                //          height: 15,color: Colors.white,),
                //
                //        )
                //        )
                //
                //
                //
                //
                //
                //
                // )
              ],
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 4.0,top: 7),
              child: Row(
                children: [

                  //
                  // Padding(
                  //   padding: app_language_rtl.$
                  //       ? const EdgeInsets.only(left: 8.0)
                  //       : const EdgeInsets.only(right: 8.0),
                  //   child: Icon(
                  //     Icons.credit_card,
                  //     size: 16,
                  //     color: MyTheme.font_grey,
                  //   ),
                  // ),
                  // Text(
                  //   "${AppLocalizations.of(context).order_list_screen_payment_status} - ",
                  //   style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
                  // ),
                  // Text(
                  //   _orderList[index].payment_status_string,
                  //   style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
                  // ),
                  // Padding(
                  //   padding: app_language_rtl.$
                  //       ? const EdgeInsets.only(right: 8.0)
                  //       : const EdgeInsets.only(left: 8.0),
                  //   child: buildPaymentStatusCheckContainer(
                  //       _orderList[index].payment_status),
                  // ),

                   Spacer(),
                  //  Padding(
                  //     padding: app_language_rtl.$
                  //         ? const EdgeInsets.only(right: 8.0)
                  //         : const EdgeInsets.only(left: 8.0),
                  //     child: GestureDetector(
                  //
                  //         onTap: (){
                  //           showDialog(
                  //               context: context,
                  //               builder: (BuildContext context) =>_showDialogIMPS(context,_orderList[index].id));
                  //         },
                  //         child:
                  //         Container(
                  //           height: 30,
                  //
                  //           child: Image.asset("assets/delete.png",
                  //               height: 18),
                  //
                  //         )
                  //     )
                  //
                  //
                  //
                  // )



                ],
              ),
            ),


          ],
        ),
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
