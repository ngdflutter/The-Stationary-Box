import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/add_address_button.dart';
import 'package:active_ecommerce_flutter/screens/checkout.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:flutter/services.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/repositories/address_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/data_model/city_response.dart';
import 'package:active_ecommerce_flutter/data_model/state_response.dart';
import 'package:active_ecommerce_flutter/data_model/country_response.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:flutter_async_autocomplete/flutter_async_autocomplete.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:one_context/one_context.dart';
import 'package:active_ecommerce_flutter/other_config.dart';
import 'package:active_ecommerce_flutter/screens/map_location.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';

import '../l10n/app_localizations.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class Address extends StatefulWidget {
  Address(
      {Key? key, this.from_shipping_info = false, this.openAddForm = false})
      : super(key: key);
  bool from_shipping_info;

  /// Opens the add-address form straight away and returns to the previous
  /// screen when it closes (used by checkout's "Add a new address").
  final bool openAddForm;
  @override
  _AddressState createState() => _AddressState();
}

class _AddressState extends State<Address> {
  ScrollController _mainScrollController = ScrollController();

  int _default_shipping_address = 0;
  City? _selected_city;
  Country? _selected_country;
  MyState? _selected_state;

  bool _isInitial = true;
  bool _isAddingAddress = false;
  String? _addressLoadError;
  List<dynamic> _shippingAddressList = [];
  List<City> _cityList = [];
  List<Country> _countryList = [];

  //controllers for add purpose
  TextEditingController _addressController = TextEditingController();
  TextEditingController _postalCodeController = TextEditingController();
  TextEditingController _phoneController = TextEditingController();
  TextEditingController _cityController = TextEditingController();
  TextEditingController _stateController = TextEditingController();
  TextEditingController _countryController = TextEditingController();
  TextEditingController _gstnoController = TextEditingController();
  //for update purpose
  List<TextEditingController> _addressControllerListForUpdate = [];
  List<TextEditingController> _postalCodeControllerListForUpdate = [];
  List<TextEditingController> _phoneControllerListForUpdate = [];
  List<TextEditingController> _cityControllerListForUpdate = [];
  List<TextEditingController> _stateControllerListForUpdate = [];
  List<TextEditingController> _countryControllerListForUpdate = [];
  List<TextEditingController> _gstnoControllerListForUpdate = [];

  List<City> _selected_city_list_for_update = [];
  List<MyState> _selected_state_list_for_update = [];
  List<Country> _selected_country_list_for_update = [];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    if (widget.openAddForm) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await buildShowAddFormDialog(context);
        // Saved or closed: go straight back to checkout.
        if (mounted) Navigator.of(context).maybePop(true);
      });
    }

    if (is_logged_in.$ == true) {
      fetchAll();
    }
  }

  fetchAll() {
    fetchShippingAddressList();

    setState(() {});
  }

  fetchShippingAddressList() async {
    if (!mounted) return;
    setState(() {
      _isInitial = true;
      _addressLoadError = null;
      _shippingAddressList.clear();
      _default_shipping_address = 0;
    });
    try {
      final addressResponse = await AddressRepository().getAddressList();
      final addresses = addressResponse.addresses ?? <dynamic>[];
      if (!mounted) return;

      _shippingAddressList = addresses;
      for (final address in _shippingAddressList) {
        if (address.set_default == 1) {
          _default_shipping_address = address.id ?? 0;
        }
        _addressControllerListForUpdate
            .add(TextEditingController(text: address.address));
        _postalCodeControllerListForUpdate
            .add(TextEditingController(text: address.postal_code));
        _phoneControllerListForUpdate
            .add(TextEditingController(text: address.phone));
        _gstnoControllerListForUpdate
            .add(TextEditingController(text: address.gst_no?.toString() ?? ''));
        _countryControllerListForUpdate
            .add(TextEditingController(text: address.country_name));
        _stateControllerListForUpdate
            .add(TextEditingController(text: address.state_name));
        _cityControllerListForUpdate
            .add(TextEditingController(text: address.city_name));
        _selected_country_list_for_update
            .add(Country(id: address.country_id, name: address.country_name));
        _selected_state_list_for_update
            .add(MyState(id: address.state_id, name: address.state_name));
        _selected_city_list_for_update
            .add(City(id: address.city_id, name: address.city_name));
      }
      setState(() => _isInitial = false);
    } catch (error, stackTrace) {
      debugPrint('Address list request failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _addressLoadError = 'Unable to load your saved addresses.';
      });
    }
  }

  reset() {
    _default_shipping_address = 0;
    _shippingAddressList.clear();
    _cityList.clear();
    _countryList.clear();
    _isInitial = true;
    _addressLoadError = null;

    _addressController.clear();
    _postalCodeController.clear();
    _phoneController.clear();
    _gstnoController.clear();

    //update-ables
    _addressControllerListForUpdate.clear();
    _postalCodeControllerListForUpdate.clear();
    _gstnoControllerListForUpdate.clear();
    _phoneControllerListForUpdate.clear();
    _countryControllerListForUpdate.clear();
    _stateControllerListForUpdate.clear();
    _cityControllerListForUpdate.clear();
    _selected_city_list_for_update.clear();
    _selected_state_list_for_update.clear();
    _selected_country_list_for_update.clear();
    setState(() {});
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

  afterDeletingAnAddress() {
    reset();
    fetchAll();
  }

  afterUpdatingAnAddress() {
    reset();
    fetchAll();
  }

  // Busy states so the address actions can show a spinner and ignore
  // repeated taps while their request is running.
  int? _switchingAddressIndex;
  dynamic _deletingAddressId;
  bool _isUpdatingAddress = false;

  onAddressSwitch(index) async {
    if (_switchingAddressIndex != null) return;
    setState(() => _switchingAddressIndex = index);
    dynamic addressMakeDefaultResponse;
    try {
      // Send the id of the address that was tapped. (This used to send the
      // current default's id, so the server's default never changed.)
      addressMakeDefaultResponse = await AddressRepository()
          .getAddressMakeDefaultResponse(_shippingAddressList[index].id);
    } catch (e) {
      debugPrint('Make default address failed: $e');
    } finally {
      if (mounted) setState(() => _switchingAddressIndex = null);
    }
    if (!mounted) return;
    if (addressMakeDefaultResponse == null) {
      ToastComponent.showDialog(
          'Could not set the default address. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (addressMakeDefaultResponse.result == false) {
      ToastComponent.showDialog(addressMakeDefaultResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    ToastComponent.showDialog(addressMakeDefaultResponse.message!, context,
        gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

    setState(() {
      _default_shipping_address = _shippingAddressList[index].id;
    });
  }

  onPressDelete(id) {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          insetPadding: EdgeInsets.symmetric(horizontal: 6.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: MyTheme.accent_color.withOpacity(.1)),
          ),
          titlePadding: EdgeInsets.fromLTRB(5.w, 2.5.h, 5.w, 0),
          contentPadding: EdgeInsets.fromLTRB(5.w, 1.8.h, 5.w, 1.h),
          actionsPadding: EdgeInsets.fromLTRB(5.w, .5.h, 5.w, 2.5.h),
          title: Row(
            children: [
              Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: const Color(0xffffeeee),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: Color(0xffd64545)),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Text(
                  'Remove address?',
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            AppLocalizations.of(context)!
                .address_screen_address_remove_warning,
            style: TextStyle(
              color: MyTheme.medium_grey,
              fontSize: 14.5.sp,
              height: 1.35,
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context, rootNavigator: true).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MyTheme.accent_color,
                      side: BorderSide(
                          color: MyTheme.accent_color.withOpacity(.25)),
                      padding: EdgeInsets.symmetric(vertical: 1.5.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13)),
                    ),
                    child: Text(AppLocalizations.of(context)!
                        .common_cancel_ucfirst),
                  ),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                      confirmDelete(id);
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: Text(AppLocalizations.of(context)!
                        .common_confirm_ucfirst),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffd64545),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 1.5.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ));
  }

  confirmDelete(id) async {
    if (_deletingAddressId != null) return;
    setState(() => _deletingAddressId = id);
    dynamic addressDeleteResponse;
    try {
      addressDeleteResponse =
          await AddressRepository().getAddressDeleteResponse(id);
    } catch (e) {
      debugPrint('Delete address failed: $e');
    } finally {
      if (mounted) setState(() => _deletingAddressId = null);
    }
    if (!mounted) return;
    if (addressDeleteResponse == null) {
      ToastComponent.showDialog(
          'Could not delete the address. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (addressDeleteResponse.result == false) {
      ToastComponent.showDialog(addressDeleteResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    ToastComponent.showDialog(addressDeleteResponse.message!, context,
        gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

    afterDeletingAnAddress();
  }

  onAddressAdd(BuildContext context, StateSetter setModalState) async {
    if (_isAddingAddress) return;

    var address = _addressController.text.toString();
    var postal_code = _postalCodeController.text.toString();
    var phone = _phoneController.text.toString();
    var gst_no = _gstnoController.text.toString();
    if (address == "") {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_address_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_country == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_country_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_state == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_state_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_city == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_city_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    if (postal_code.length > 6) {
      ToastComponent.showDialog("Postal laength is 6 digit long", context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    } else {
      if (postal_code.length < 6) {
        ToastComponent.showDialog("Postal laength is 6 digit long", context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
        return;
      }
    }
    if (phone.length > 10) {
      ToastComponent.showDialog("Mobiler number is 10 digit long", context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    } else {
      if (phone.length < 10) {
        ToastComponent.showDialog("Mobiler number is 10 digit long", context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
        return;
      }
    }

    setModalState(() => _isAddingAddress = true);
    try {
      var addressAddResponse =
          await AddressRepository().getAddressAddResponse(
        address: address,
        country_id: _selected_country!.id,
        state_id: _selected_state!.id,
        city_id: _selected_city!.id,
        postal_code: postal_code,
        phone: phone,
        gst_no: gst_no,
      );

      if (addressAddResponse.result == false) {
        ToastComponent.showDialog(addressAddResponse.message!, context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
        return;
      }

      ToastComponent.showDialog(addressAddResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

      setModalState(() => _isAddingAddress = false);
      Navigator.of(context, rootNavigator: true).pop();
      afterAddingAnAddress();
    } finally {
      if (_isAddingAddress) {
        if (context.mounted) {
          setModalState(() => _isAddingAddress = false);
        } else {
          _isAddingAddress = false;
        }
      }
    }
  }

  onAddressUpdate(context, index, id, [StateSetter? setModalState]) async {
    if (_isUpdatingAddress) return;
    var address = _addressControllerListForUpdate[index].text.toString();
    var postal_code = _postalCodeControllerListForUpdate[index].text.toString();
    var phone = _phoneControllerListForUpdate[index].text.toString();
    var gst_no = _gstnoControllerListForUpdate[index].text.toString();

    if (address == "") {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_address_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_country_list_for_update[index] == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_country_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_state_list_for_update[index] == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_state_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_selected_city_list_for_update[index] == null) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.address_screen_city_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    void setUpdating(bool value) {
      _isUpdatingAddress = value;
      if (setModalState != null && context.mounted) setModalState(() {});
    }

    setUpdating(true);
    dynamic addressUpdateResponse;
    try {
      addressUpdateResponse =
          await AddressRepository().getAddressUpdateResponse(
        id: id,
        address: address,
        country_id: _selected_country_list_for_update[index].id,
        state_id: _selected_state_list_for_update[index].id,
        city_id: _selected_city_list_for_update[index].id,
        postal_code: postal_code,
        phone: phone,
        gst_no: gst_no,
      );
    } catch (e) {
      debugPrint('Update address failed: $e');
    } finally {
      setUpdating(false);
    }
    if (addressUpdateResponse == null) {
      ToastComponent.showDialog(
          'Could not update the address. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (addressUpdateResponse.result == false) {
      ToastComponent.showDialog(addressUpdateResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    ToastComponent.showDialog(addressUpdateResponse.message!, context,
        gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

    Navigator.of(context, rootNavigator: true).pop();
    afterUpdatingAnAddress();
  }

  onSelectCountryDuringAdd(country, setModalState) {
    if (_selected_country != null && country.id == _selected_country!.id) {
      setModalState(() {
        _countryController.text = country.name;
      });
      return;
    }
    _selected_country = country;
    _selected_state = null;
    _selected_city = null;
    setState(() {});

    setModalState(() {
      _countryController.text = country.name;
      _stateController.text = "";
      _cityController.text = "";
    });
  }

  void _onCountryQueryChanged(String query, StateSetter setModalState) {
    if (_selected_country?.name == query) return;
    _selected_country = null;
    _selected_state = null;
    _selected_city = null;
    setModalState(() {
      _stateController.clear();
      _cityController.clear();
    });
  }

  void _onStateQueryChanged(String query, StateSetter setModalState) {
    if (_selected_state?.name == query) return;
    _selected_state = null;
    _selected_city = null;
    setModalState(() => _cityController.clear());
  }

  void _onCityQueryChanged(String query) {
    if (_selected_city?.name != query) _selected_city = null;
  }

  void _onCountryQueryChangedForUpdate(
      int index, String query, StateSetter setModalState) {
    if (_selected_country_list_for_update[index].name == query) return;
    _selected_country_list_for_update[index] = Country();
    _selected_state_list_for_update[index] = MyState();
    _selected_city_list_for_update[index] = City();
    setModalState(() {
      _stateControllerListForUpdate[index].clear();
      _cityControllerListForUpdate[index].clear();
    });
  }

  void _onStateQueryChangedForUpdate(
      int index, String query, StateSetter setModalState) {
    if (_selected_state_list_for_update[index].name == query) return;
    _selected_state_list_for_update[index] = MyState();
    _selected_city_list_for_update[index] = City();
    setModalState(() => _cityControllerListForUpdate[index].clear());
  }

  void _onCityQueryChangedForUpdate(int index, String query) {
    if (_selected_city_list_for_update[index].name != query) {
      _selected_city_list_for_update[index] = City();
    }
  }

  // Suggestion lookups never throw: a failed request just shows no results.
  Future<List<Country>> _loadCountries(String name) async {
    try {
      final response = await AddressRepository().getCountryList(name: name);
      return response.countries ?? <Country>[];
    } catch (error) {
      debugPrint('Country list request failed: $error');
      return [];
    }
  }

  Future<List<City>> _loadCities(int? stateId, String name) async {
    if (stateId == null || stateId <= 0) return [];
    try {
      final response = await AddressRepository()
          .getCityListByState(state_id: stateId, name: name);
      return response.cities ?? <City>[];
    } catch (error) {
      debugPrint('City list request failed: $error');
      return [];
    }
  }

  Future<List<MyState>> _loadStatesForCountry(
      int? countryId, String query) async {
    if (countryId == null || countryId <= 0) return [];
    try {
      final response = await AddressRepository()
          .getStateListByCountry(country_id: countryId, name: query);
      return (response.states ?? <MyState>[])
          .where((state) =>
              state.id != null &&
              (state.name?.trim().isNotEmpty ?? false) &&
              !RegExp(r'^[,.;:\s]+$').hasMatch(state.name!.trim()))
          .toList();
    } catch (error, stackTrace) {
      debugPrint('State list request failed: $error\n$stackTrace');
      return [];
    }
  }

  onSelectStateDuringAdd(state, setModalState) {
    if (_selected_state != null && state.id == _selected_state!.id) {
      setModalState(() {
        _stateController.text = state.name;
      });
      return;
    }
    _selected_state = state;
    _selected_city = null;
    setState(() {});
    setModalState(() {
      _stateController.text = state.name;
      _cityController.text = "";
    });
  }

  onSelectCityDuringAdd(city, setModalState) {
    if (_selected_city != null && city.id == _selected_city!.id) {
      setModalState(() {
        _cityController.text = city.name;
      });
      return;
    }
    _selected_city = city;
    setModalState(() {
      _cityController.text = city.name;
    });
  }

  onSelectCountryDuringUpdate(index, country, setModalState) {
    if (_selected_country_list_for_update[index] != null &&
        country.id == _selected_country_list_for_update[index].id) {
      setModalState(() {
        _countryControllerListForUpdate[index].text = country.name;
      });
      return;
    }
    _selected_country_list_for_update[index] = country;
    _selected_state_list_for_update[index] = MyState();
    _selected_city_list_for_update[index] = City();
    setState(() {});

    setModalState(() {
      _countryControllerListForUpdate[index].text = country.name;
      _stateControllerListForUpdate[index].text = "";
      _cityControllerListForUpdate[index].text = "";
    });
  }

  onSelectStateDuringUpdate(index, state, setModalState) {
    if (_selected_state_list_for_update[index] != null &&
        state.id == _selected_state_list_for_update[index].id) {
      setModalState(() {
        _stateControllerListForUpdate[index].text = state.name;
      });
      return;
    }
    _selected_state_list_for_update[index] = state;
    _selected_city_list_for_update[index] = City();
    setState(() {});
    setModalState(() {
      _stateControllerListForUpdate[index].text = state.name;
      _cityControllerListForUpdate[index].text = "";
    });
  }

  onSelectCityDuringUpdate(index, city, setModalState) {
    if (_selected_city_list_for_update[index] != null &&
        city.id == _selected_city_list_for_update[index].id) {
      setModalState(() {
        _cityControllerListForUpdate[index].text = city.name;
      });
      return;
    }
    _selected_city_list_for_update[index] = city;
    setModalState(() {
      _cityControllerListForUpdate[index].text = city.name;
    });
  }

  @override
  void dispose() {
    super.dispose();
    _mainScrollController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  child: buildAddressList(),
                ),
                SizedBox(height: 2.h),
              ]))
            ],
          ),
        ));
  }

  Future buildShowAddFormDialog(BuildContext context) {
    return showDialog(
        context: context,
        builder: (context) {
          return StatefulBuilder(builder: (BuildContext context,
              StateSetter setModalState /*You can rename this!*/) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22)),
              insetPadding:
                  EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
              titlePadding: EdgeInsets.fromLTRB(5.w, 3.h, 5.w, 1.5.h),
              title: Row(
                children: [
                  Container(
                    width: 13.w,
                    height: 13.w,
                    decoration: BoxDecoration(
                      color: MyTheme.soft_accent_color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.add_location_alt_outlined,
                        color: MyTheme.accent_color, size: 6.w),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Add delivery address',
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w700)),
                        SizedBox(height: .4.h),
                        Text('Enter your location details below',
                            style: TextStyle(
                                color: MyTheme.medium_grey,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ),
                ],
              ),
              contentPadding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 1.h),
              content: Container(
                width: 100.w,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_address} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 55,
                          child: TextField(
                            controller: _addressController,
                            autofocus: false,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_address,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding: EdgeInsets.only(
                                    left: 8.0, top: 16.0, bottom: 16.0)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_country} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) =>
                                _loadCountries(name),
                            controller: _countryController,
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            onChanged: (value) {
                              _onCountryQueryChanged(value, setModalState);
                            },
                            suggestionBuilder: (country) =>
                                _buildAddressSuggestion(
                                    country.name ?? '', Icons.public_rounded),
                            decoration: InputDecoration(
                              hintText: AppLocalizations.of(context)!
                                  .address_screen_enter_country,
                              hintStyle: TextStyle(
                                  fontSize: 12.0,
                                  color: MyTheme.textfield_grey),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                    color:
                                        MyTheme.accent_color.withOpacity(.25),
                                    width: 1),
                                borderRadius: const BorderRadius.all(
                                  const Radius.circular(12.0),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                    color: MyTheme.accent_color, width: 1.2),
                                borderRadius: const BorderRadius.all(
                                  const Radius.circular(12.0),
                                ),
                              ),
                            ),
                            onTapItem: (Country value) {
                              setState(() {
                                onSelectCountryDuringAdd(value, setModalState);
                              });
                            },
                            /*loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_countries,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_country_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },
                            builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {
                                },
                                //autofocus: true,
                                controller: controller,
                                onSubmitted: (txt) {
                                  // keep this blank
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_country,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_state} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) async {
                              return _loadStatesForCountry(
                                  _selected_country?.id, name);
                            },
                            controller: _stateController,
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            suggestionBuilder: (state) =>
                                _buildAddressSuggestion(
                                    state.name ?? '', Icons.map_outlined),
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_state,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                            onChanged: (value) {
                              _onStateQueryChanged(value, setModalState);
                            },
                            onTapItem: (MyState value) {
                              setState(() {
                                onSelectStateDuringAdd(value, setModalState);
                              });
                            },
                            /*loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_states,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /* emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_state_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /* builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {},
                                //autofocus: true,
                                controller: _stateController,
                                onSubmitted: (txt) {
                                  // _searchKey = txt;
                                  // setState(() {});
                                  // _onSearchSubmit();
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_state,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_city} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) =>
                                _loadCities(_selected_state?.id, name),
                            controller: _cityController,
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            onChanged: (value) {
                              _onCityQueryChanged(value);
                            },
                            suggestionBuilder: (city) =>
                                _buildAddressSuggestion(
                                    city.name ?? '', Icons.location_city),
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_city,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                            onTapItem: (City value) {
                              onSelectCityDuringAdd(value, setModalState);
                            },
                            /*emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_city_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /* builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {},
                                //autofocus: true,
                                controller: _cityController,
                                onSubmitted: (txt) {
                                  // keep blank
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_city,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                            /*loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_cities,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            AppLocalizations.of(context)!
                                .address_screen_postal_code,
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller: _postalCodeController,
                            autofocus: false,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_postal_code,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            AppLocalizations.of(context)!.address_screen_phone,
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller: _phoneController,
                            autofocus: false,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_phone,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                          ),
                        ),
                      ),

                      //gstno add
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text('GST NO',
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller: _gstnoController,
                            autofocus: false,
                            decoration: InputDecoration(
                                hintText: 'Enter GST NO.',
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: EdgeInsets.fromLTRB(5.w, .5.h, 5.w, 2.5.h),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isAddingAddress
                            ? null
                            : () => Navigator.of(context, rootNavigator: true)
                                .pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: MyTheme.accent_color,
                          side: BorderSide(
                              color: MyTheme.accent_color.withOpacity(.25)),
                          minimumSize: Size.fromHeight(6.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(AppLocalizations.of(context)!
                            .common_close_in_all_capital),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isAddingAddress
                            ? null
                            : () => onAddressAdd(context, setModalState),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MyTheme.accent_color,
                          foregroundColor: Colors.white,
                          minimumSize: Size.fromHeight(6.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 1,
                        ),
                        icon: _isAddingAddress
                            ? SizedBox(
                                width: 4.w,
                                height: 4.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Icon(Icons.add_location_alt_outlined),
                        label: Text(_isAddingAddress
                            ? 'Adding...'
                            : AppLocalizations.of(context)!
                                .common_add_ucfirst),
                      ),
                    ),
                  ],
                ),
              ],
            );
          });
        });
  }

  Widget _buildAddressSuggestion(String label, IconData icon) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: .35.h),
      child: SizedBox(
        height: 6.5.h,
        child: Row(
          children: [
            Container(
              width: 10.w,
              height: 10.w,
              decoration: BoxDecoration(
                color: MyTheme.soft_accent_color,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: MyTheme.accent_color, size: 5.w),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: MyTheme.medium_grey, size: 3.5.w),
          ],
        ),
      ),
    );
  }

  Future buildShowUpdateFormDialog(BuildContext context, index) {
    return showDialog(
        context: context,
        builder: (context) {
          return StatefulBuilder(builder: (BuildContext context,
              StateSetter setModalState /*You can rename this!*/) {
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
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_address} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 55,
                          child: TextField(
                            controller: _addressControllerListForUpdate[index],
                            autofocus: false,
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_address,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding: EdgeInsets.only(
                                    left: 8.0, top: 16.0, bottom: 16.0)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_country} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) =>
                                _loadCountries(name),
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            suggestionBuilder: (country) =>
                                _buildAddressSuggestion(
                                    country.name ?? '', Icons.public_rounded),
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_country,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                            onChanged: (value) {
                              _onCountryQueryChangedForUpdate(
                                  index, value, setModalState);
                            },
                            controller: _countryControllerListForUpdate[index],
                            onTapItem: (Country value) {
                              onSelectCountryDuringUpdate(
                                  index, value, setModalState);
                            },
                            /*loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_countries,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_country_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {},
                                //autofocus: true,
                                controller:
                                    _countryControllerListForUpdate[index],
                                onSubmitted: (txt) {
                                  // keep this blank
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_country,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_state} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) async {
                              return _loadStatesForCountry(
                                  _selected_country_list_for_update[index].id,
                                  name);
                            },
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            suggestionBuilder: (state) =>
                                _buildAddressSuggestion(
                                    state.name ?? '', Icons.map_outlined),
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_state,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                            controller: _stateControllerListForUpdate[index],
                            onChanged: (value) {
                              _onStateQueryChangedForUpdate(
                                  index, value, setModalState);
                            },
                            onTapItem: (MyState value) {
                              onSelectStateDuringUpdate(
                                  index, value, setModalState);
                            },
                            /*loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_states,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_state_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {},
                                //autofocus: true,
                                controller:
                                    _stateControllerListForUpdate[index],
                                onSubmitted: (txt) {
                                  // _searchKey = txt;
                                  // setState(() {});
                                  // _onSearchSubmit();
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_state,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            "${AppLocalizations.of(context)!.address_screen_city} *",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 50,
                          child: AsyncAutocomplete(
                            asyncSuggestions: (name) => _loadCities(
                                _selected_state_list_for_update[index].id,
                                name),
                            suggestionBackgroundColor: Colors.white,
                            elevation: 8,
                            maxListHeight: 28.h,
                            progressIndicatorBuilder: SizedBox(
                              width: 4.w,
                              height: 4.w,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            suggestionBuilder: (city) =>
                                _buildAddressSuggestion(
                                    city.name ?? '', Icons.location_city),
                            controller: _cityControllerListForUpdate[index],
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_city,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                            onChanged: (value) {
                              _onCityQueryChangedForUpdate(index, value);
                            },
                            onTapItem: (City value) {
                              onSelectCityDuringUpdate(
                                  index, value, setModalState);
                            },
                            /* loadingBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_loading_cities,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /* emptyBuilder: (context) {
                              return Container(
                                height: 50,
                                child: Center(
                                    child: Text(
                                        AppLocalizations.of(context)!
                                            .address_screen_no_city_available,
                                        style: TextStyle(
                                            color: MyTheme.medium_grey))),
                              );
                            },*/
                            /*builder: (context, controller, focusNode) {
                              return TextField(
                                onTap: () {},
                                //autofocus: true,
                                controller: _cityControllerListForUpdate[index],
                                onSubmitted: (txt) {
                                  // keep blank
                                },
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context)!
                                        .address_screen_enter_city,
                                    hintStyle: TextStyle(
                                        fontSize: 12.0,
                                        color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color.withOpacity(.25), width: 1),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                          color: MyTheme.accent_color, width: 1.2),
                                      borderRadius: const BorderRadius.all(
                                        const Radius.circular(12.0),
                                      ),
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(horizontal: 8.0)),
                              );
                            },*/
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            AppLocalizations.of(context)!
                                .address_screen_postal_code,
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller:
                                _postalCodeControllerListForUpdate[index],
                            autofocus: false,
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_postal_code,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                            AppLocalizations.of(context)!.address_screen_phone,
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller: _phoneControllerListForUpdate[index],
                            autofocus: false,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            decoration: InputDecoration(
                                hintText: AppLocalizations.of(context)!
                                    .address_screen_enter_phone,
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
                          ),
                        ),
                      ),

                      //gst update
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text("GST NO",
                            style: TextStyle(
                                color: MyTheme.font_grey, fontSize: 12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          height: 40,
                          child: TextField(
                            controller: _gstnoControllerListForUpdate[index],
                            autofocus: false,
                            decoration: InputDecoration(
                                hintText: 'Enter GST NO',
                                hintStyle: TextStyle(
                                    fontSize: 12.0,
                                    color: MyTheme.textfield_grey),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color:
                                          MyTheme.accent_color.withOpacity(.25),
                                      width: 1),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                      color: MyTheme.accent_color, width: 1.2),
                                  borderRadius: const BorderRadius.all(
                                    const Radius.circular(12.0),
                                  ),
                                ),
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.0)),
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
                          loading: _isUpdatingAddress,
                          size: 18,
                          child: Text(
                            AppLocalizations.of(context)!
                                .common_update_in_all_capital,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        onPressed: _isUpdatingAddress
                            ? null
                            : () {
                                onAddressUpdate(context, index,
                                    _shippingAddressList[index].id,
                                    setModalState);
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
      title: Column(
        children: [
          Text(
            AppLocalizations.of(context)!.address_screen_addresses_of_user,
            style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
          ),
          Text(
            "* ${AppLocalizations.of(context)!.address_screen_addresses_to_make_default}",
            style: TextStyle(fontSize: 10, color: MyTheme.medium_grey),
          ),
        ],
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  buildAddressList() {
    // print("is Initial: ${_isInitial}");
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
              child: buildAddressItemCard(index),
            );
          },
        ),
      );
    } else if (!_isInitial && _shippingAddressList.length == 0) {
      return EmptyState(
        centered: true,
        title: AppLocalizations.of(context)!.common_no_address_added,
        subtitle: 'Add a delivery address to continue with your order.',
        icon: Icons.location_on_outlined,
      );
    }
  }

  Widget buildAddressItemCard(int index) {
    final address = _shippingAddressList[index];
    final isDefault = _default_shipping_address == address.id;
    final city = (address.city_name ?? '').toString().trim();
    final state = (address.state_name ?? '').toString().trim();
    final country = (address.country_name ?? '').toString().trim();
    final postalCode = (address.postal_code ?? '').toString().trim();
    final phone = (address.phone ?? '').toString().trim();
    final gstNo = (address.gst_no ?? '').toString().trim();

    Widget detailChip(IconData icon, String label) {
      if (label.isEmpty) return const SizedBox.shrink();
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: .8.h),
        decoration: BoxDecoration(
          color: isDefault ? Colors.white : MyTheme.soft_accent_color,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 3.5.w, color: MyTheme.accent_color),
            SizedBox(width: 1.5.w),
            Text(label,
                style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    return GestureDetector(
      onDoubleTap: () {
        if (!isDefault) onAddressSwitch(index);
      },
      child: Card(
        color: isDefault ? const Color(0xffedf3fc) : Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: isDefault
                ? MyTheme.accent_color
                : MyTheme.accent_color.withOpacity(.14),
            width: isDefault ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        elevation: 0,
        child: Padding(
          padding: EdgeInsets.all(4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 14.w,
                    height: 14.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    // Spinner while this address is being made the default.
                    child: _switchingAddressIndex == index
                        ? ButtonLoader(color: MyTheme.accent_color, size: 6.w)
                        : Icon(Icons.location_on_outlined,
                            color: MyTheme.accent_color, size: 7.w),
                  ),
                  SizedBox(width: 3.w),
                  Expanded(
                    child: Text(
                      (address.address ?? '').toString().trim(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 15.5.sp,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.h),
              Wrap(
                spacing: 1.5.w,
                runSpacing: 1.h,
                children: [
                  detailChip(Icons.location_city_outlined, city),
                  detailChip(Icons.map_outlined, state),
                  detailChip(Icons.public_outlined, country),
                  detailChip(Icons.markunread_mailbox_outlined, postalCode),
                ],
              ),
              SizedBox(height: .75.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.phone_outlined,
                      size: 4.5.w, color: MyTheme.medium_grey),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: MyTheme.medium_grey, fontSize: 14.sp),
                        ),
                        if (gstNo.isNotEmpty) ...[
                          SizedBox(height: .25.h),
                          Text('GST No.  $gstNo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: MyTheme.medium_grey,
                                  fontSize: 12.5.sp)),
                        ],
                      ],
                    ),
                  ),
                  if (OtherConfig.USE_GOOGLE_MAP)
                    IconButton(
                      tooltip: 'Map',
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints.tightFor(width: 38, height: 38),
                      onPressed: () {
                        Navigator.push(context,
                            MaterialPageRoute(builder: (context) {
                          return MapLocation(address: address);
                        })).then(onPopped);
                      },
                      icon: Icon(Icons.map_outlined,
                          color: MyTheme.accent_color, size: 20),
                    ),
                  IconButton(
                    tooltip: 'Edit address',
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints.tightFor(width: 46, height: 46),
                    onPressed: () => buildShowUpdateFormDialog(context, index),
                    icon: Icon(Icons.edit_outlined,
                        color: MyTheme.accent_color, size: 23),
                  ),
                  IconButton(
                    tooltip: 'Delete address',
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints.tightFor(width: 46, height: 46),
                    onPressed: _deletingAddressId != null
                        ? null
                        : () => onPressDelete(address.id),
                    icon: _deletingAddressId == address.id
                        ? const ButtonLoader(color: Color(0xffd64545), size: 20)
                        : Icon(Icons.delete_outline_rounded,
                            color: const Color(0xffd64545), size: 24),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // "Add a new address" is pinned here so it is always visible, however
  // many addresses there are.
  Widget buildBottomAppBar(BuildContext context) {
    final addButton =
        AddAddressButton(onPressed: () => buildShowAddFormDialog(context));
    if (!widget.from_shipping_info) {
      return SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 1.2.h),
          decoration: _bottomBarDecoration(),
          child: addButton,
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 1.2.h),
        decoration: _bottomBarDecoration(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            addButton,
            SizedBox(height: 1.h),
            SizedBox(
          height: (7.h).clamp(48.0, 60.0).toDouble(),
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: Text(
              AppLocalizations.of(context)!
                  .address_screen_back_to_shipping_info,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: MyTheme.accent_color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
          ),
        ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _bottomBarDecoration() => BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      );
}
