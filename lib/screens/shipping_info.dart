import 'package:active_ecommerce_flutter/screens/checkout.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/repositories/address_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/data_model/city_response.dart';
import 'package:active_ecommerce_flutter/data_model/country_response.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/screens/address.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import '../l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class ShippingInfo extends StatefulWidget {
  int? owner_id;

  ShippingInfo({Key? key, this.owner_id}) : super(key: key);

  @override
  _ShippingInfoState createState() => _ShippingInfoState();
}

class _ShippingInfoState extends State<ShippingInfo> {
  ScrollController _mainScrollController = ScrollController();

  int _seleted_shipping_address = 0;

  bool _isInitial = true;
  String? _addressLoadError;
  List<dynamic> _shippingAddressList = [];
  List<City> _cityList = [];
  List<Country> _countryList = [];

  String _shipping_cost_string = ". . .";

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    /*print("user data");
    print(is_logged_in.$);
    print(access_token.value);
    print(user_id.$);
    print(user_name.$);*/
    print("=======OWNER_ID====${widget.owner_id}");

    if (is_logged_in.$ == true) {
      fetchAll();
    }
  }

  fetchAll() {
    if (is_logged_in.$ == true) {
      fetchShippingAddressList();
    }
    setState(() {});
  }

  fetchShippingAddressList() async {
    if (!mounted) return;
    setState(() {
      _isInitial = true;
      _addressLoadError = null;
      _shippingAddressList.clear();
      _seleted_shipping_address = 0;
    });

    try {
      final addressResponse = await AddressRepository().getAddressList();
      final addresses = addressResponse.addresses ?? <dynamic>[];
      if (!mounted) return;

      _shippingAddressList = addresses;
      if (_shippingAddressList.isNotEmpty) {
        _seleted_shipping_address = _shippingAddressList.first.id ?? 0;
        for (final address in _shippingAddressList) {
          if (address.set_default == 1) {
            _seleted_shipping_address = address.id ?? 0;
            break;
          }
        }
      }
      setState(() => _isInitial = false);

      if (_seleted_shipping_address != 0) {
        await getSetShippingCost();
      }
    } catch (error, stackTrace) {
      debugPrint('Shipping address request failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _addressLoadError = 'Unable to load your saved addresses.';
      });
    }
  }

  Future<void> getSetShippingCost() async {
    if (_seleted_shipping_address == 0) return;
    try {
      final shippingCostResponse = await AddressRepository()
          .getShippingCostResponse(user_id.$, _seleted_shipping_address);
      if (!mounted) return;
      if (shippingCostResponse.result == true) {
        setState(() {
          _shipping_cost_string = shippingCostResponse.value_string ?? '. . .';
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Shipping cost request failed: $error\n$stackTrace');
    }
  }

  reset() {
    _shippingAddressList.clear();
    _cityList.clear();
    _countryList.clear();
    _shipping_cost_string = ". . .";
    _addressLoadError = null;
    _isInitial = true;
  }

  Future<void> _onRefresh() async {
    reset();
    if (is_logged_in.$ == true) {
      fetchAll();
    }
  }

  onPopped(value) async {
    reset();
    fetchAll();
  }

  afterAddingAnAddress() {
    reset();
    fetchAll();
  }

  onAddressSwitch() async {
    _shipping_cost_string = ". . .";
    setState(() {});
    getSetShippingCost();
  }

  Future<void> onPressProceed(BuildContext context) async {
    if (_seleted_shipping_address == 0) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!
              .shipping_info_screen_address_choice_warning,
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    try {
      final addressUpdateInCartResponse = await AddressRepository()
          .getAddressUpdateInCartResponse(_seleted_shipping_address);
      if (!mounted) return;

      if (addressUpdateInCartResponse.result != true) {
        ToastComponent.showDialog(
            addressUpdateInCartResponse.message ?? 'Could not update address.',
            context,
            gravity: ToastGravity.CENTER,
            duration: Toast.LENGTH_LONG);
        return;
      }

      ToastComponent.showDialog(
          addressUpdateInCartResponse.message ?? 'Address updated.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

      Navigator.push(context, MaterialPageRoute(builder: (context) {
        return Checkout();
      })).then((value) {
        onPopped(value);
      });
    } catch (error, stackTrace) {
      debugPrint('Address update request failed: $error\n$stackTrace');
      if (!mounted) return;
      ToastComponent.showDialog(
          'Could not continue. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    }
  }

  @override
  void dispose() {
    super.dispose();
    _mainScrollController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
          backgroundColor: Colors.white,
          appBar: buildAppBar(context),
          bottomNavigationBar: buildBottomAppBar(context),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onRefresh,
            displacement: 0,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverList(
                    delegate: SliverChildListDelegate([
                  Padding(
                    padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 0),
                    child: buildShippingInfoList(),
                  ),
                  if (is_logged_in.$ == true && !_isInitial)
                    Padding(
                      padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 3.h),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openAddressPage,
                          icon: Icon(Icons.location_on_outlined,
                              color: MyTheme.accent_color),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: MyTheme.accent_color,
                            side: BorderSide(
                                color: MyTheme.accent_color.withOpacity(.28)),
                            padding: EdgeInsets.symmetric(
                                horizontal: 4.w, vertical: 1.5.h),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          label: Text(
                            AppLocalizations.of(context)!
                                .shipping_info_screen_go_to_address,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14.sp),
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: 3.h),
                ]))
              ],
            ),
          )),
    );
  }

  void _openAddressPage() {
    Navigator.push(context, MaterialPageRoute(builder: (_) {
      return Address(from_shipping_info: true);
    })).then(onPopped);
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        _shipping_cost_string == '. . .'
            ? AppLocalizations.of(context)!.shipping_info_screen_shipping_cost
            : '${AppLocalizations.of(context)!.shipping_info_screen_shipping_cost}  $_shipping_cost_string',
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  buildShippingInfoList() {
    if (is_logged_in.$ == false) {
      return Container(
          height: 100,
          child: Center(
              child: Text(
            AppLocalizations.of(context)!.common_login_warning,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    } else if (_isInitial && _shippingAddressList.isEmpty) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildListShimmer(item_count: 5, item_height: 100.0));
    } else if (_addressLoadError != null) {
      return Container(
        margin: EdgeInsets.only(top: 4.h),
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
        decoration: BoxDecoration(
          color: MyTheme.soft_accent_color.withOpacity(.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              title: 'Could not load addresses',
              subtitle: _addressLoadError,
              icon: Icons.location_off_outlined,
              compact: true,
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: fetchShippingAddressList,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry loading addresses'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 1.5.h),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      );
    } else if (_shippingAddressList.length > 0) {
      return SingleChildScrollView(
        child: ListView.builder(
          itemCount: _shippingAddressList.length,
          scrollDirection: Axis.vertical,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: buildShippingInfoItemCard(index),
            );
          },
        ),
      );
    } else if (!_isInitial && _shippingAddressList.length == 0) {
      return Container(
          height: 100,
          child: Center(
              child: Text(
            AppLocalizations.of(context)!.common_no_address_added,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    }
  }

  GestureDetector buildShippingInfoItemCard(index) {
    return GestureDetector(
      onTap: () {
        if (_seleted_shipping_address != _shippingAddressList[index].id) {
          setState(() {
            _seleted_shipping_address = _shippingAddressList[index].id;
          });
          onAddressSwitch();
        }
      },
      child: Card(
        shape: RoundedRectangleBorder(
          side: _seleted_shipping_address == _shippingAddressList[index].id
              ? BorderSide(color: MyTheme.accent_color, width: 2.0)
              : BorderSide(color: MyTheme.light_grey, width: 1.0),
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!
                            .shipping_info_screen_address,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 175,
                      child: Text(
                        _shippingAddressList[index].address,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    Spacer(),
                    buildShippingOptionsCheckContainer(
                        _seleted_shipping_address ==
                            _shippingAddressList[index].id)
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!.shipping_info_screen_city,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 200,
                      child: Text(
                        _shippingAddressList[index].city_name,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!
                            .shipping_info_screen_state,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 200,
                      child: Text(
                        _shippingAddressList[index].state_name,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!
                            .shipping_info_screen_country,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 200,
                      child: Text(
                        _shippingAddressList[index].country_name,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!
                            .order_details_screen_postal_code,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 200,
                      child: Text(
                        _shippingAddressList[index].postal_code,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 75,
                      child: Text(
                        AppLocalizations.of(context)!
                            .shipping_info_screen_phone,
                        style: TextStyle(
                          color: MyTheme.grey_153,
                        ),
                      ),
                    ),
                    Container(
                      width: 200,
                      child: Text(
                        _shippingAddressList[index].phone,
                        maxLines: 2,
                        style: TextStyle(
                            color: MyTheme.dark_grey,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Container buildShippingOptionsCheckContainer(bool check) {
    return check
        ? Container(
            height: 16,
            width: 16,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0), color: Colors.green),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(Icons.check, color: Colors.white, size: 10),
            ),
          )
        : Container();
  }

  Widget buildBottomAppBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 1.2.h),
        color: MyTheme.soft_accent_color,
        child: SizedBox(
          height: (7.h).clamp(48.0, 60.0).toDouble(),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: MyTheme.accent_color,
              foregroundColor: Colors.white,
              disabledBackgroundColor: MyTheme.accent_color.withOpacity(.28),
              disabledForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            onPressed: _isInitial || _seleted_shipping_address == 0
                ? null
                : () => onPressProceed(context),
            child: Text(
              AppLocalizations.of(context)!
                  .shipping_info_screen_btn_proceed_to_checkout,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
