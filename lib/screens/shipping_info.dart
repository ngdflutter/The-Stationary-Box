import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/add_address_button.dart';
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

  Future<void> fetchAll() async {
    if (is_logged_in.$ == true) {
      await fetchShippingAddressList();
    }
  }

  /// Loads the saved addresses. Pass [quiet] to keep the current list on
  /// screen while it reloads (pull to refresh, coming back from Address).
  Future<void> fetchShippingAddressList({bool quiet = false}) async {
    if (!mounted) return;
    final previousSelection = _seleted_shipping_address;
    setState(() {
      _addressLoadError = null;
      if (!quiet || _shippingAddressList.isEmpty) {
        _isInitial = true;
        _shippingAddressList.clear();
        _seleted_shipping_address = 0;
      }
    });

    try {
      final addressResponse = await AddressRepository().getAddressList();
      final addresses = addressResponse.addresses ?? <dynamic>[];
      if (!mounted) return;

      _shippingAddressList = addresses;
      _seleted_shipping_address = 0;
      if (_shippingAddressList.isNotEmpty) {
        // Keep the user's choice if that address still exists.
        if (previousSelection != 0 &&
            _shippingAddressList.any((a) => a.id == previousSelection)) {
          _seleted_shipping_address = previousSelection;
        } else {
          _seleted_shipping_address = _shippingAddressList.first.id ?? 0;
          for (final address in _shippingAddressList) {
            if (address.set_default == 1) {
              _seleted_shipping_address = address.id ?? 0;
              break;
            }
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
        // With addresses already showing, a failed refresh is just a toast.
        if (_shippingAddressList.isEmpty) {
          _addressLoadError = 'Unable to load your saved addresses.';
        }
      });
      if (_shippingAddressList.isNotEmpty) {
        ToastComponent.showDialog(
            'Could not refresh your addresses. Please try again.', context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      }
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
    if (is_logged_in.$ != true || _isProceeding) return;
    await fetchShippingAddressList(quiet: true);
  }

  onPopped(value) async {
    if (is_logged_in.$ == true) {
      await fetchShippingAddressList(quiet: true);
    }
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

  bool _isProceeding = false;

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

    if (_isProceeding) return;
    setState(() => _isProceeding = true);
    try {
      final addressUpdateInCartResponse = await AddressRepository()
          .getAddressUpdateInCartResponse(_seleted_shipping_address);
      if (!mounted) return;
      setState(() => _isProceeding = false);

      if (addressUpdateInCartResponse.result != true) {
        ToastComponent.showDialog(
            addressUpdateInCartResponse.message ?? 'Could not update address.',
            context,
            gravity: ToastGravity.CENTER,
            duration: Toast.LENGTH_LONG);
        return;
      }

      // No "Address is saved" toast: it appeared on every checkout and
      // covered the Place my order button. Only failures are shown.

      Navigator.push(context, MaterialPageRoute(builder: (context) {
        return Checkout();
      })).then((value) {
        onPopped(value);
      });
    } catch (error, stackTrace) {
      debugPrint('Address update request failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _isProceeding = false);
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
                  SizedBox(height: 3.h),
                ]))
              ],
            ),
          )),
    );
  }

  /// Address book, to edit or delete addresses.
  void _openAddressPage() {
    Navigator.push(context, MaterialPageRoute(builder: (_) {
      return Address(from_shipping_info: true);
    })).then(onPopped);
  }

  /// Straight to the add-address form; back here when it closes.
  void _addNewAddress() {
    Navigator.push(context, MaterialPageRoute(builder: (_) {
      return Address(from_shipping_info: true, openAddForm: true);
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
        AppLocalizations.of(context)!.shipping_info_screen_address,
        style: TextStyle(
            fontSize: 17.sp,
            color: MyTheme.accent_color,
            fontWeight: FontWeight.w600),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildShippingInfoList() {
    if (is_logged_in.$ == false) {
      return EmptyState(
        centered: true,
        icon: Icons.lock_outline_rounded,
        title: AppLocalizations.of(context)!.common_login_warning,
        subtitle: 'Sign in to choose a delivery address.',
      );
    }
    if (_isInitial && _shippingAddressList.isEmpty) {
      return ShimmerHelper().buildListShimmer(item_count: 3, item_height: 27.w);
    }
    if (_addressLoadError != null) {
      return Column(
        children: [
          EmptyState(
            title: 'Could not load addresses',
            subtitle: _addressLoadError,
            icon: Icons.location_off_outlined,
            compact: true,
          ),
          SizedBox(height: 1.h),
          OutlinedButton.icon(
            onPressed: fetchShippingAddressList,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      );
    }
    if (_shippingAddressList.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: EmptyState(
          icon: Icons.location_on_outlined,
          title: 'No address added yet',
          subtitle: 'Tap "Add a new address" below to add where your '
              'order should be delivered.',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 1.8.h, left: 1.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Choose a delivery address',
                        style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: .5.h),
                    Text('Select where you would like your order delivered.',
                        style: TextStyle(
                            color: MyTheme.medium_grey, fontSize: 12.5.sp)),
                  ],
                ),
              ),
              // Edit or delete addresses.
              TextButton.icon(
                onPressed: _openAddressPage,
                style: TextButton.styleFrom(
                  foregroundColor: MyTheme.accent_color,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Manage',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        ...List.generate(
            _shippingAddressList.length, buildShippingInfoItemCard),
      ],
    );
  }

  Widget buildShippingInfoItemCard(int index) {
    final address = _shippingAddressList[index];
    final isSelected = _seleted_shipping_address == address.id;
    final isDefault = address.set_default == 1;

    return GestureDetector(
      onTap: () {
        if (_seleted_shipping_address != address.id) {
          setState(() {
            _seleted_shipping_address = address.id ?? 0;
          });
          onAddressSwitch();
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 1.6.h),
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xffedf3fc) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? MyTheme.accent_color
                : MyTheme.accent_color.withOpacity(.12),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: MyTheme.accent_color.withOpacity(isSelected ? .08 : .035),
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
                Container(
                  width: 11.w,
                  height: 11.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(Icons.location_on_outlined,
                      color: MyTheme.accent_color, size: 20.sp),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Text(
                    address.address?.trim().isNotEmpty == true
                        ? address.address!
                        : AppLocalizations.of(context)!
                            .shipping_info_screen_address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.25),
                  ),
                ),
                SizedBox(width: 2.w),
                Container(
                  width: 6.w,
                  height: 6.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        isSelected ? MyTheme.accent_color : Colors.transparent,
                    border: Border.all(
                        color: isSelected
                            ? MyTheme.accent_color
                            : MyTheme.medium_grey.withOpacity(.45),
                        width: 1.5),
                  ),
                  child: isSelected
                      ? Icon(Icons.check_rounded,
                          color: Colors.white, size: 14.sp)
                      : null,
                ),
              ],
            ),
            if (isDefault) ...[
              SizedBox(height: 1.h),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 2.5.w, vertical: .5.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('Default address',
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
            SizedBox(height: 1.5.h),
            Wrap(
              spacing: 1.5.w,
              runSpacing: .8.h,
              children: [
                _addressDetailChip(
                    Icons.location_city_outlined, address.city_name ?? ''),
                _addressDetailChip(
                    Icons.map_outlined, address.state_name ?? ''),
                _addressDetailChip(
                    Icons.public_outlined, address.country_name ?? ''),
                if (address.postal_code?.isNotEmpty == true)
                  _addressDetailChip(
                      Icons.markunread_mailbox_outlined, address.postal_code!),
              ],
            ),
            if (address.phone?.isNotEmpty == true) ...[
              SizedBox(height: 1.5.h),
              Row(
                children: [
                  Icon(Icons.phone_outlined,
                      color: MyTheme.medium_grey, size: 15.sp),
                  SizedBox(width: 2.w),
                  Text(address.phone!,
                      style: TextStyle(
                          color: MyTheme.font_grey,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w500)),
                  const Spacer(),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _addressDetailChip(IconData icon, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.5.w, vertical: .8.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: MyTheme.accent_color, size: 13.sp),
          SizedBox(width: 1.5.w),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 50.w),
            child: Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget buildBottomAppBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 1.2.h),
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
            // Always visible, however many addresses there are.
            if (is_logged_in.$ == true && !_isInitial) ...[
              AddAddressButton(onPressed: _addNewAddress),
              SizedBox(height: 1.2.h),
            ],
            Padding(
              padding: EdgeInsets.fromLTRB(1.w, 0, 1.w, 1.h),
              child: Row(
                children: [
                  Icon(Icons.local_shipping_outlined,
                      color: MyTheme.accent_color, size: 16.sp),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Text(
                      _shipping_cost_string == '. . .'
                          ? 'Shipping cost calculated at checkout'
                          : 'Shipping cost',
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 11.5.sp),
                    ),
                  ),
                  if (_shipping_cost_string != '. . .')
                    Text(_shipping_cost_string,
                        style: TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: (7.h).clamp(48.0, 60.0).toDouble(),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _isProceeding
                      ? MyTheme.accent_color.withOpacity(.85)
                      : MyTheme.accent_color.withOpacity(.28),
                  disabledForegroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                onPressed: _isInitial ||
                        _seleted_shipping_address == 0 ||
                        _isProceeding
                    ? null
                    : () => onPressProceed(context),
                label: Text(
                  AppLocalizations.of(context)!
                      .shipping_info_screen_btn_proceed_to_checkout,
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600),
                ),
                icon: _isProceeding
                    ? const ButtonLoader(size: 18)
                    : const Icon(Icons.arrow_forward_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
