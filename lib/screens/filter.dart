import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/screens/seller_details.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/shop_square_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/brand_square_card.dart';
import 'package:active_ecommerce_flutter/ui_sections/drawer.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/repositories/category_repository.dart';
import 'package:active_ecommerce_flutter/repositories/brand_repository.dart';
import 'package:active_ecommerce_flutter/repositories/shop_repository.dart';
import 'package:active_ecommerce_flutter/helpers/reg_ex_inpur_formatter.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/helpers/responsive_layout.dart';
import 'package:active_ecommerce_flutter/repositories/search_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:flutter_async_autocomplete/flutter_async_autocomplete.dart';
import '../l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:one_context/one_context.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../data_model/search_suggestion_response.dart';

class WhichFilter {
  String? option_key;
  String? name;

  WhichFilter(this.option_key, this.name);

  static List<WhichFilter> getWhichFilterList() {
    return <WhichFilter>[
      WhichFilter('product',
          AppLocalizations.of(OneContext().context!)!.filter_screen_product),
      WhichFilter('sellers',
          AppLocalizations.of(OneContext().context!)!.filter_screen_sellers),
      WhichFilter('brands',
          AppLocalizations.of(OneContext().context!)!.filter_screen_brands),
    ];
  }
}

class Filter extends StatefulWidget {
  Filter({
    Key? key,
    this.selected_filter = "product",
    this.isMainTab = false,
  }) : super(key: key);

  final String selected_filter;
  final bool isMainTab;

  @override
  _FilterState createState() => _FilterState();
}

class _FilterState extends State<Filter> {
  final _amountValidator = RegExInputFormatter.withRegex(
      '^\$|^(0|([1-9][0-9]{0,}))(\\.[0-9]{0,})?\$');

  ScrollController _productScrollController = ScrollController();
  ScrollController _brandScrollController = ScrollController();
  ScrollController _shopScrollController = ScrollController();

  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();

  ScrollController? _scrollController;
  WhichFilter? _selectedFilter;
  String? _givenSelectedFilterOptionKey; // may be it can come from another page
  var _selectedSort = "";

  List<WhichFilter> _which_filter_list = WhichFilter.getWhichFilterList();
  List<DropdownMenuItem<WhichFilter>>? _dropdownWhichFilterItems;
  List<dynamic> _selectedCategories = [];
  List<dynamic> _selectedBrands = [];

  final TextEditingController _searchController = new TextEditingController();
  final TextEditingController _minPriceController = new TextEditingController();
  final TextEditingController _maxPriceController = new TextEditingController();

  //--------------------
  List<dynamic> _filterBrandList = [];
  bool _filteredBrandsCalled = false;
  List<dynamic> _filterCategoryList = [];
  bool _filteredCategoriesCalled = false;

  List<dynamic> _searchSuggestionList = [];

  //----------------------------------------
  String _searchKey = "";

  List<dynamic> _productList = [];
  bool _isProductInitial = true;
  int _productPage = 1;
  int _totalProductData = 0;
  bool _showProductLoadingContainer = false;

  List<dynamic> _brandList = [];
  bool _isBrandInitial = true;
  int _brandPage = 1;
  int _totalBrandData = 0;
  bool _showBrandLoadingContainer = false;

  List<dynamic> _shopList = [];
  bool _isShopInitial = true;
  int _shopPage = 1;
  int _totalShopData = 0;
  bool _showShopLoadingContainer = false;

  //----------------------------------------

  fetchFilteredBrands() async {
    var filteredBrandResponse = await BrandRepository().getFilterPageBrands();
    _filterBrandList.addAll(filteredBrandResponse.brands!);
    _filteredBrandsCalled = true;
    setState(() {});
  }

  fetchFilteredCategories() async {
    var filteredCategoriesResponse =
        await CategoryRepository().getFilterPageCategories();
    _filterCategoryList.addAll(filteredCategoriesResponse.categories!);
    _filteredCategoriesCalled = true;
    setState(() {});
  }

  bool _showLoadingContainer = false;

  @override
  void initState() {
    init();
    super.initState();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _productScrollController.dispose();
    _brandScrollController.dispose();
    _shopScrollController.dispose();
    super.dispose();
  }

  init() {
    _givenSelectedFilterOptionKey = widget.selected_filter;

    _dropdownWhichFilterItems =
        buildDropdownWhichFilterItems(_which_filter_list);
    _selectedFilter = _dropdownWhichFilterItems![0].value;

    for (int x = 0; x < _dropdownWhichFilterItems!.length; x++) {
      if (_dropdownWhichFilterItems![x].value!.option_key ==
          _givenSelectedFilterOptionKey) {
        _selectedFilter = _dropdownWhichFilterItems![x].value;
      }
    }

    fetchFilteredCategories();
    fetchFilteredBrands();

    if (_selectedFilter!.option_key == "sellers") {
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      fetchBrandData();
    } else {
      fetchProductData();
    }

    //set scroll listeners

    _productScrollController.addListener(() {
      if (_productScrollController.position.pixels ==
          _productScrollController.position.maxScrollExtent) {
        setState(() {
          _productPage++;
        });
        _showProductLoadingContainer = true;
        fetchProductData();
      }
    });

    _brandScrollController.addListener(() {
      if (_brandScrollController.position.pixels ==
          _brandScrollController.position.maxScrollExtent) {
        setState(() {
          _brandPage++;
        });
        _showBrandLoadingContainer = true;
        fetchBrandData();
      }
    });

    _shopScrollController.addListener(() {
      if (_shopScrollController.position.pixels ==
          _shopScrollController.position.maxScrollExtent) {
        setState(() {
          _shopPage++;
        });
        _showShopLoadingContainer = true;
        fetchShopData();
      }
    });
  }

  fetchProductData() async {
    //print("sc:"+_selectedCategories.join(",").toString());
    //print("sb:"+_selectedBrands.join(",").toString());
    var productResponse = await ProductRepository().getFilteredProducts(
        page: _productPage,
        name: _searchKey,
        sort_key: _selectedSort,
        brands: _selectedBrands.join(",").toString(),
        categories: _selectedCategories.join(",").toString(),
        max: _maxPriceController.text.toString(),
        min: _minPriceController.text.toString());

    _productList.addAll(productResponse.products!);
    _isProductInitial = false;
    _totalProductData = productResponse.meta!.total!;
    _showProductLoadingContainer = false;
    setState(() {});
  }

  resetProductList() {
    _productList.clear();
    _isProductInitial = true;
    _totalProductData = 0;
    _productPage = 1;
    _showProductLoadingContainer = false;
    setState(() {});
  }

  fetchBrandData() async {
    var brandResponse =
        await BrandRepository().getBrands(page: _brandPage, name: _searchKey);
    _brandList.addAll(brandResponse.brands!);
    _isBrandInitial = false;
    _totalBrandData = brandResponse.meta!.total!;
    _showBrandLoadingContainer = false;
    setState(() {});
  }

  resetBrandList() {
    _brandList.clear();
    _isBrandInitial = true;
    _totalBrandData = 0;
    _brandPage = 1;
    _showBrandLoadingContainer = false;
    setState(() {});
  }

  fetchShopData() async {
    var shopResponse =
        await ShopRepository().getShops(page: _shopPage, name: _searchKey);
    _shopList.addAll(shopResponse.shops!);
    _isShopInitial = false;
    _totalShopData = shopResponse.meta!.total!;
    _showShopLoadingContainer = false;
    print("total${_totalShopData}");
    print("lenth${_shopList.length}");
    //print("_shopPage:" + _shopPage.toString());
    //print("_totalShopData:" + _totalShopData.toString());
    setState(() {});
  }

  reset() {
    _searchSuggestionList.clear();
    setState(() {});
  }

  resetShopList() {
    _shopList.clear();
    _isShopInitial = true;
    _totalShopData = 0;
    _shopPage = 1;
    _showShopLoadingContainer = false;
    setState(() {});
  }

  Future<void> _onProductListRefresh() async {
    reset();
    resetProductList();
    fetchProductData();
  }

  Future<void> _onBrandListRefresh() async {
    reset();
    resetBrandList();
    fetchBrandData();
  }

  Future<void> _onShopListRefresh() async {
    reset();
    resetShopList();
    fetchShopData();
  }

  _applyProductFilter() {
    reset();
    resetProductList();
    fetchProductData();
  }

  _onSearchSubmit() {
    reset();
    if (_selectedFilter!.option_key == "sellers") {
      resetShopList();
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      resetBrandList();
      fetchBrandData();
    } else {
      resetProductList();
      fetchProductData();
    }
  }

  _onSortChange() {
    reset();
    resetProductList();
    fetchProductData();
  }

  _onWhichFilterChange() {
    if (_selectedFilter!.option_key == "sellers") {
      resetShopList();
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      resetBrandList();
      fetchBrandData();
    } else {
      resetProductList();
      fetchProductData();
    }
  }

  List<DropdownMenuItem<WhichFilter>> buildDropdownWhichFilterItems(
      List which_filter_list) {
    List<DropdownMenuItem<WhichFilter>> items = [];
    for (WhichFilter which_filter_item in which_filter_list) {
      items.add(
        DropdownMenuItem(
          value: which_filter_item,
          child: Text(which_filter_item.name!),
        ),
      );
    }
    return items;
  }

  // Container buildProductLoadingContainer() {
  //   return Container(
  //     height: _showProductLoadingContainer ? 36 : 0,
  //     width: double.infinity,
  //     color: Colors.white,
  //     child: Center(
  //       child: Text(_totalProductData == _productList.length
  //           ? AppLocalizations.of(context).common_no_more_products
  //           : AppLocalizations.of(context).common_loading_more_products),
  //     ),
  //   );
  // }
  Widget buildProductLoadingContainer() => const SizedBox.shrink();

  Container buildBrandLoadingContainer() {
    return Container(
      height: _showBrandLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalBrandData == _brandList.length
            ? AppLocalizations.of(context)!.common_no_more_brands
            : AppLocalizations.of(context)!.common_loading_more_brands),
      ),
    );
  }

  Container buildShopLoadingContainer() {
    return Container(
      height: _showShopLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalShopData == _shopList.length
            ? AppLocalizations.of(context)!.common_no_more_shops
            : AppLocalizations.of(context)!.common_loading_more_shops),
      ),
    );
  }

  //--------------------

  @override
  Widget build(BuildContext context) {
    /*print(_appBar.preferredSize.height.toString()+" Appbar height");
    print(kToolbarHeight.toString()+" kToolbarHeight height");
    print(MediaQuery.of(context).padding.top.toString() +" MediaQuery.of(context).padding.top");*/
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        drawer: widget.isMainTab ? const MainDrawer() : null,
        endDrawer: buildFilterDrawer(),
        key: _scaffoldKey,
        backgroundColor: const Color(0xfff7f8fc),
        body: Stack(clipBehavior: Clip.none, children: [
          _selectedFilter!.option_key == 'product'
              ? buildProductList()
              : (_selectedFilter!.option_key == 'brands'
                  ? buildBrandList()
                  : buildShopList()),
          Positioned(
            top: 0.0,
            left: 0.0,
            right: 0.0,
            child: buildAppBar(context),
          ),
          Align(
              alignment: Alignment.bottomCenter,
              child: _selectedFilter!.option_key == 'product'
                  ? buildProductLoadingContainer()
                  : (_selectedFilter!.option_key == 'brands'
                      ? buildBrandLoadingContainer()
                      : buildShopLoadingContainer()))
        ]),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          new Container(),
        ],
        centerTitle: false,
        flexibleSpace: Padding(
          padding: EdgeInsets.fromLTRB(0, 1.h, 0, .5.h),
          child: Column(
            children: [buildTopAppbar(context), buildBottomAppBar(context)],
          ),
        ));
  }

  Row buildBottomAppBar(BuildContext context) {
    final productMode = _selectedFilter?.option_key == 'product';
    return Row(
      children: [
        Expanded(
          child: _buildFilterControl(
            icon: Icons.category_outlined,
            label: _selectedFilter?.name ?? 'Product',
            onTap: () async {
              final selected = await showModalBottomSheet<WhichFilter>(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => _buildFilterTypeSheet(context),
              );
              if (selected != null) {
                setState(() => _selectedFilter = selected);
                _onWhichFilterChange();
              }
            },
          ),
        ),
        Expanded(
          child: _buildFilterControl(
            icon: Icons.tune_rounded,
            label: AppLocalizations.of(context)!.filter_screen_filter,
            enabled: productMode,
            onTap: productMode
                ? () => _scaffoldKey.currentState!.openEndDrawer()
                : null,
          ),
        ),
        Expanded(
          child: _buildFilterControl(
            icon: Icons.swap_vert_rounded,
            label: 'Sort',
            enabled: productMode,
            onTap: productMode ? _showSortDialog : null,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterControl({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool enabled = true,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: .8.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 6.5.h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xffc4c9d8), width: .7),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: enabled ? MyTheme.accent_color : MyTheme.medium_grey,
                  size: 5.w),
              SizedBox(width: 1.5.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? MyTheme.font_grey : MyTheme.medium_grey,
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTypeSheet(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 5.w, 2.5.h),
        decoration: const BoxDecoration(
          color: Color(0xfff7f8fc),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSheetHandle(),
            SizedBox(height: 2.2.h),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(2.5.w),
                  decoration: BoxDecoration(
                    color: MyTheme.soft_accent_color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.explore_outlined,
                      color: MyTheme.accent_color, size: 6.w),
                ),
                SizedBox(width: 3.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Browse by',
                        style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w800,
                            color: MyTheme.font_grey)),
                    SizedBox(height: .3.h),
                    Text('Choose what you want to explore',
                        style: TextStyle(
                            fontSize: 12.5.sp, color: MyTheme.medium_grey)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 2.h),
            ..._which_filter_list.map((item) {
              final selected = item.option_key == _selectedFilter?.option_key;
              return _buildSheetChoiceRow(
                icon: item.option_key == 'product'
                    ? Icons.inventory_2_outlined
                    : item.option_key == 'seller'
                        ? Icons.storefront_outlined
                        : Icons.sell_outlined,
                title: item.name!,
                selected: selected,
                onTap: () => Navigator.pop(context, item),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSheetHandle() {
    return Center(
      child: Container(
        width: 13.w,
        height: .6.h,
        decoration: BoxDecoration(
          color: const Color(0xffc4c9d8),
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  Widget _buildSheetChoiceRow({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 1.2.h),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.5.h),
            decoration: BoxDecoration(
              color: selected ? MyTheme.soft_accent_color : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    selected ? MyTheme.accent_color : const Color(0xffe1e5ee),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration: BoxDecoration(
                    color: selected
                        ? MyTheme.accent_color
                        : MyTheme.soft_accent_color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon,
                      size: 5.w,
                      color: selected ? Colors.white : MyTheme.accent_color),
                ),
                SizedBox(width: 3.w),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          fontSize: 15.5.sp,
                          fontWeight: FontWeight.w700,
                          color: MyTheme.font_grey)),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? MyTheme.accent_color : MyTheme.medium_grey,
                  size: 6.w,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSortDialog() {
    if (_selectedFilter!.option_key != "product") {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.filter_screen_filter_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 5.w, 2.5.h),
          decoration: const BoxDecoration(
            color: Color(0xfff7f8fc),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 86.h),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSheetHandle(),
                    SizedBox(height: 2.2.h),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(2.5.w),
                          decoration: BoxDecoration(
                            color: MyTheme.soft_accent_color,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.sort_rounded,
                              color: MyTheme.accent_color, size: 6.w),
                        ),
                        SizedBox(width: 3.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                AppLocalizations.of(context)!
                                    .filter_screen_sort_products_by,
                                style: TextStyle(
                                    fontSize: 19.sp,
                                    fontWeight: FontWeight.w800,
                                    color: MyTheme.font_grey)),
                            SizedBox(height: .3.h),
                            Text('Find products in the order you prefer',
                                style: TextStyle(
                                    fontSize: 12.5.sp,
                                    color: MyTheme.medium_grey)),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    ...[
                      ['', AppLocalizations.of(context)!.filter_screen_default],
                      [
                        'price_high_to_low',
                        AppLocalizations.of(context)!
                            .filter_screen_price_high_to_low
                      ],
                      [
                        'price_low_to_high',
                        AppLocalizations.of(context)!
                            .filter_screen_price_low_to_high
                      ],
                      [
                        'new_arrival',
                        AppLocalizations.of(context)!
                            .filter_screen_price_new_arrival
                      ],
                      [
                        'popularity',
                        AppLocalizations.of(context)!.filter_screen_popularity
                      ],
                      [
                        'top_rated',
                        AppLocalizations.of(context)!.filter_screen_top_rated
                      ],
                    ].map((option) {
                      final selected = _selectedSort == option[0];
                      return _buildSheetChoiceRow(
                        icon: option[0].isEmpty
                            ? Icons.auto_awesome_outlined
                            : option[0] == 'price_high_to_low'
                                ? Icons.trending_down
                                : option[0] == 'price_low_to_high'
                                    ? Icons.trending_up
                                    : option[0] == 'new_arrival'
                                        ? Icons.fiber_new_outlined
                                        : option[0] == 'popularity'
                                            ? Icons
                                                .local_fire_department_outlined
                                            : Icons.star_border_rounded,
                        title: option[1],
                        selected: selected,
                        onTap: () {
                          setState(() => _selectedSort = option[0]);
                          setSheetState(() {});
                          _onSortChange();
                          Navigator.pop(context);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /* Legacy controls retained below for reference.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.symmetric(
                  vertical: BorderSide(color: MyTheme.light_grey, width: .5),
                  horizontal: BorderSide(color: MyTheme.light_grey, width: 1))),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          height: 36,
          width: MediaQuery.of(context).size.width * .33,
          child: new DropdownButton<WhichFilter>(
            icon: Padding(
              padding: app_language_rtl.$
                  ? const EdgeInsets.only(right: 16.0)
                  : const EdgeInsets.only(left: 16.0),
              child: Icon(Icons.expand_more, color: Colors.black54),
            ),
            hint: Text(
              AppLocalizations.of(context)!.filter_screen_products,
              style: TextStyle(
                color: Colors.black,
                fontSize: 13,
              ),
            ),
            iconSize: 14,
            underline: SizedBox(),
            value: _selectedFilter,
            items: _dropdownWhichFilterItems,
            onChanged: (WhichFilter? selectedFilter) {
              setState(() {
                _selectedFilter = selectedFilter;
              });

              _onWhichFilterChange();
            },
          ),
        ),
        GestureDetector(
          onTap: () {
            _selectedFilter!.option_key == "product"
                ? _scaffoldKey.currentState!.openEndDrawer()
                : ToastComponent.showDialog(
                    AppLocalizations.of(context)!.filter_screen_sort_warning,
                    context,
                    gravity: ToastGravity.CENTER,
                    duration: Toast.LENGTH_LONG);
          },
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white,
                border: Border.symmetric(
                    vertical: BorderSide(color: MyTheme.light_grey, width: .5),
                    horizontal:
                        BorderSide(color: MyTheme.light_grey, width: 1))),
            height: 36,
            width: MediaQuery.of(context).size.width * .33,
            child: Center(
                child: Container(
              width: 50,
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt_outlined,
                    size: 13,
                  ),
                  SizedBox(width: 2),
                  Text(
                    AppLocalizations.of(context)!.filter_screen_filter,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )),
          ),
        ),
        GestureDetector(
          onTap: () {
            _selectedFilter!.option_key == "product"
                ? showDialog(
                    context: context,
                    builder: (_) => Directionality(
                          textDirection: app_language_rtl.$
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          child: AlertDialog(
                            contentPadding: EdgeInsets.only(
                                top: 16.0, left: 2.0, right: 2.0, bottom: 2.0),
                            content: StatefulBuilder(builder:
                                (BuildContext context, StateSetter setState) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0),
                                      child: Text(
                                        AppLocalizations.of(context)!
                                            .filter_screen_sort_products_by,
                                      )),
                                  RadioListTile(
                                    dense: true,
                                    value: "",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_default),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "price_high_to_low",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_price_high_to_low),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "price_low_to_high",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_price_low_to_high),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "new_arrival",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_price_new_arrival),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "popularity",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_popularity),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "top_rated",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context)!
                                        .filter_screen_top_rated),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSort = value!;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                ],
                              );
                            }),
                            actions: [
                              ElevatedButton(
                                child: Text(
                                  AppLocalizations.of(context)!
                                      .common_close_in_all_capital,
                                  style: TextStyle(color: MyTheme.medium_grey),
                                ),
                                onPressed: () {
                                  Navigator.of(context, rootNavigator: true)
                                      .pop();
                                },
                              ),
                            ],
                          ),
                        ))
                : ToastComponent.showDialog(
                    AppLocalizations.of(context)!.filter_screen_filter_warning,
                    context,
                    gravity: ToastGravity.CENTER,
                    duration: Toast.LENGTH_LONG);
          },
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white,
                border: Border.symmetric(
                    vertical: BorderSide(color: MyTheme.light_grey, width: .5),
                    horizontal:
                        BorderSide(color: MyTheme.light_grey, width: 1))),
            height: 36,
            width: MediaQuery.of(context).size.width * .33,
            child: Center(
                child: Container(
              width: 50,
              child: Row(
                children: [
                  Icon(
                    Icons.swap_vert,
                    size: 13,
                  ),
                  SizedBox(width: 2),
                  Text(
                    "Sort",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )),
          ),
        )
      ],
    ); */

  Row buildTopAppbar(BuildContext context) {
    return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          widget.isMainTab
              ? Builder(
                  builder: (context) => IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).openAppDrawerTooltip,
                    icon: Icon(Icons.menu_rounded, color: MyTheme.accent_color),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                )
              : IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
          Container(
            width: MediaQuery.of(context).size.width * .6,
            child: Container(
              child: Padding(
                  padding: MediaQuery.of(context).viewPadding.top >
                          30 //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                      ? const EdgeInsets.symmetric(
                          vertical: 36.0, horizontal: 0.0)
                      : const EdgeInsets.symmetric(
                          vertical: 14.0, horizontal: 0.0),
                  child: AsyncAutocomplete(
                    asyncSuggestions: (pattern) async {
                      //return await BackendService.getSuggestions(pattern);
                      var suggestions = await SearchRepository()
                          .getSearchSuggestionListResponse(
                              query_key: pattern,
                              type: _selectedFilter!.option_key);
                      //print(suggestions.toString());
                      return suggestions;
                    },
                    /*loadingBuilder: (context) {
                      return Container(
                        height: 50,
                        child: Center(
                            child: Text(
                                AppLocalizations.of(context)!
                                    .filter_screen_loading_suggestions,
                                style: TextStyle(color: MyTheme.medium_grey))),
                      );
                    },*/
                    suggestionBuilder: (suggestion) {
                      //print(suggestion.toString());
                      var subtitle =
                          "${AppLocalizations.of(context)!.filter_screen_searched_for} ${suggestion.count} ${AppLocalizations.of(context)!.filter_screen_times}";
                      if (suggestion.type != "search") {
                        subtitle =
                            "${suggestion.type_string} ${AppLocalizations.of(context)!.filter_screen_found}";
                      }
                      return ListTile(
                        dense: true,
                        title: Text(
                          suggestion.query!,
                          style: TextStyle(
                              color: suggestion.type != "search"
                                  ? MyTheme.accent_color
                                  : MyTheme.font_grey),
                        ),
                        subtitle: Text(subtitle,
                            style: TextStyle(
                                color: suggestion.type != "search"
                                    ? MyTheme.font_grey
                                    : MyTheme.medium_grey)),
                      );
                    },
                    decoration: InputDecoration(
                        hintText: AppLocalizations.of(context)!
                            .filter_screen_search_here,
                        hintStyle: TextStyle(
                            fontSize: 12.0, color: MyTheme.textfield_grey),
                        enabledBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: MyTheme.white, width: 0.0),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: MyTheme.white, width: 0.0),
                        ),
                        contentPadding: EdgeInsets.all(0.0)),
                    controller: _searchController,
                    onChanged: (value) {},
                    onSubmitted: (txt) {
                      _searchKey = txt;
                      setState(() {});
                      _onSearchSubmit();
                    },
                    /*emptyBuilder: (context) {
                      return Container(
                        height: 50,
                        child: Center(
                            child: Text(
                                AppLocalizations.of(context)!
                                    .filter_screen_no_suggestion_available,
                                style: TextStyle(color: MyTheme.medium_grey))),
                      );
                    },*/
                    /*builder: (context, controller, focusNode) {
                      return TextField(
                        onTap: () {},
                        //autofocus: true,
                        controller: _searchController,
                        onSubmitted: (txt) {
                          _searchKey = txt;
                          setState(() {});
                          _onSearchSubmit();
                        },
                        decoration: InputDecoration(
                            hintText: AppLocalizations.of(context)!
                                .filter_screen_search_here,
                            hintStyle: TextStyle(
                                fontSize: 12.0, color: MyTheme.textfield_grey),
                            enabledBorder: OutlineInputBorder(
                              borderSide:
                                  BorderSide(color: MyTheme.white, width: 0.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide:
                                  BorderSide(color: MyTheme.white, width: 0.0),
                            ),
                            contentPadding: EdgeInsets.all(0.0)),
                      );
                    },*/
                    onTapItem: (SearchSuggestionResponse value) {
                      _searchController.text = value.query!;
                      _searchKey = value.query!;
                      setState(() {});
                      _onSearchSubmit();
                    },
                  )),
            ),
          ),
          IconButton(
              icon: Icon(Icons.search, color: MyTheme.dark_grey),
              onPressed: () {
                _searchKey = _searchController.text.toString();
                setState(() {});
                _onSearchSubmit();
              }),
        ]);
  }

  buildFilterDrawer() {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Drawer(
        child: SafeArea(
          child: Container(
            color: const Color(0xfff7f8fc),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(5.w, 1.5.h, 3.w, 1.h),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(2.5.w),
                        decoration: BoxDecoration(
                          color: const Color(0xffe8eef8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.tune_rounded,
                            color: MyTheme.accent_color, size: 6.w),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Refine results',
                                style: TextStyle(
                                    color: MyTheme.font_grey,
                                    fontSize: 19.sp,
                                    fontWeight: FontWeight.w800)),
                            Text('Choose one category or brand',
                                style: TextStyle(
                                    color: MyTheme.medium_grey,
                                    fontSize: 11.5.sp)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded,
                            color: MyTheme.accent_color, size: 6.w),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    children: [
                      _buildFilterSectionTitle(
                          'Price range', Icons.payments_outlined),
                      Container(
                        padding: EdgeInsets.all(3.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xffc4c9d8), width: .7),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                child: _buildPriceField(
                                    _minPriceController,
                                    AppLocalizations.of(context)!
                                        .filter_screen_minimum)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 2.w),
                              child: Text('–',
                                  style: TextStyle(
                                      color: MyTheme.medium_grey,
                                      fontSize: 16.sp)),
                            ),
                            Expanded(
                                child: _buildPriceField(
                                    _maxPriceController,
                                    AppLocalizations.of(context)!
                                        .filter_screen_maximum)),
                          ],
                        ),
                      ),
                      SizedBox(height: 2.h),
                      _buildFilterSectionTitle(
                          'Categories', Icons.category_outlined,
                          count: _selectedCategories.length),
                      _filterCategoryList.isEmpty
                          ? EmptyState(
                              compact: true,
                              icon: Icons.category_outlined,
                              title: AppLocalizations.of(context)!
                                  .common_no_category_is_available)
                          : buildFilterCategoryList(),
                      SizedBox(height: 1.h),
                      _buildFilterSectionTitle('Brands', Icons.sell_outlined,
                          count: _selectedBrands.length),
                      _filterBrandList.isEmpty
                          ? EmptyState(
                              compact: true,
                              icon: Icons.sell_outlined,
                              title: AppLocalizations.of(context)!
                                  .common_no_brand_is_available)
                          : buildFilterBrandsList(),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 1.5.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: MyTheme.accent_color,
                            side: BorderSide(color: MyTheme.accent_color),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: EdgeInsets.symmetric(vertical: 1.5.h),
                          ),
                          onPressed: () {
                            _minPriceController.clear();
                            _maxPriceController.clear();
                            setState(() {
                              _selectedCategories.clear();
                              _selectedBrands.clear();
                            });
                          },
                          child: Text(AppLocalizations.of(context)!
                              .common_clear_in_all_capital),
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MyTheme.accent_color,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: EdgeInsets.symmetric(vertical: 1.5.h),
                          ),
                          onPressed: () {
                            final min = double.tryParse(
                                _minPriceController.text.toString());
                            final max = double.tryParse(
                                _maxPriceController.text.toString());
                            if (min != null && max != null && min > max) {
                              ToastComponent.showDialog(
                                  AppLocalizations.of(context)!
                                      .filter_screen_min_max_warning,
                                  context,
                                  gravity: ToastGravity.CENTER,
                                  duration: Toast.LENGTH_LONG);
                              return;
                            }
                            _applyProductFilter();
                            Navigator.of(context).pop();
                          },
                          child: const Text('APPLY'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSectionTitle(String title, IconData icon,
      {int count = 0}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 1.h),
      child: Row(
        children: [
          Icon(icon, color: MyTheme.accent_color, size: 5.w),
          SizedBox(width: 2.w),
          Text(title,
              style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700)),
          if (count > 1) ...[
            SizedBox(width: 1.5.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 1.8.w, vertical: .3.h),
              decoration: BoxDecoration(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(10)),
              child: Text('$count',
                  style: TextStyle(color: Colors.white, fontSize: 10.sp)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [_amountValidator],
      style: TextStyle(color: MyTheme.font_grey, fontSize: 14.sp),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: MyTheme.textfield_grey, fontSize: 14.sp),
        contentPadding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xffc4c9d8)),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: MyTheme.accent_color, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  ListView buildFilterBrandsList() {
    return ListView(
      padding: EdgeInsets.only(top: 16.0, bottom: 16.0),
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterBrandList
            .map(
              (brand) => Material(
                color: Colors.transparent,
                child: RadioListTile<dynamic>(
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: MyTheme.accent_color,
                  dense: true,
                  title: Text(brand.name),
                  value: brand.id,
                  groupValue:
                      _selectedBrands.isNotEmpty ? _selectedBrands.first : null,
                  onChanged: (value) {
                    setState(() {
                      _selectedBrands
                        ..clear()
                        ..add(value);
                    });
                  },
                ),
              ),
            )
            .toList()
      ],
    );
  }

  ListView buildFilterCategoryList() {
    return ListView(
      padding: EdgeInsets.only(top: 16.0, bottom: 16.0),
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterCategoryList
            .map(
              (category) => Material(
                color: Colors.transparent,
                child: RadioListTile<dynamic>(
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: MyTheme.accent_color,
                  dense: true,
                  title: Text(category.name),
                  value: category.id,
                  groupValue: _selectedCategories.isNotEmpty
                      ? _selectedCategories.first
                      : null,
                  onChanged: (value) {
                    setState(() {
                      _selectedCategories
                        ..clear()
                        ..add(value);
                    });
                  },
                ),
              ),
            )
            .toList()
      ],
    );
  }

  Container buildProductList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildProductScrollableList(),
          )
        ],
      ),
    );
  }

  buildProductScrollableList() {
    if (_isProductInitial && _productList.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildProductGridShimmer(scontroller: _scrollController));
    } else if (_productList.length > 0) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onProductListRefresh,
        child: SingleChildScrollView(
          controller: _productScrollController,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(
                  height:
                      MediaQuery.of(context).viewPadding.top > 40 ? 180 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              GridView.builder(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _productList.length,
                controller: _scrollController,
                gridDelegate: productGridDelegate(),
                padding: EdgeInsets.all(16),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return ProductCard(
                      id: _productList[index].id,
                      image: _productList[index].thumbnail_image,
                      name: _productList[index].name,
                      main_price: _productList[index].main_price,
                      stroked_price: _productList[index].stroked_price,
                      has_discount: _productList[index].has_discount);
                },
              )
            ],
          ),
        ),
      );
    } else if (_totalProductData == 0) {
      return EmptyState(
        centered: true,
        icon: Icons.filter_alt_off_outlined,
        title: AppLocalizations.of(context)!.common_no_product_is_available,
        subtitle: 'Try changing your filters to discover more products.',
      );
    } else {
      return Container(); // should never be happening
    }
  }

  Container buildBrandList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildBrandScrollableList(),
          )
        ],
      ),
    );
  }

  buildBrandScrollableList() {
    if (_isBrandInitial && _brandList.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildSquareGridShimmer(scontroller: _scrollController));
    } else if (_brandList.length > 0) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onBrandListRefresh,
        child: SingleChildScrollView(
          controller: _brandScrollController,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(
                  height:
                      MediaQuery.of(context).viewPadding.top > 40 ? 180 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              GridView.builder(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _brandList.length,
                controller: _scrollController,
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 150,
                  crossAxisSpacing: 2.w,
                  mainAxisSpacing: 2.w,
                  mainAxisExtent: 38.w,
                ),
                padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return BrandSquareCard(
                    id: _brandList[index].id,
                    image: _brandList[index].logo,
                    name: _brandList[index].name,
                  );
                },
              )
            ],
          ),
        ),
      );
    } else if (_totalBrandData == 0) {
      return EmptyState(
        centered: true,
        icon: Icons.sell_outlined,
        title: AppLocalizations.of(context)!.common_no_brand_is_available,
      );
    } else {
      return Container(); // should never be happening
    }
  }

  Container buildShopList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildShopScrollableList(),
          )
        ],
      ),
    );
  }

  buildShopScrollableList() {
    if (_isShopInitial && _shopList.length == 0) {
      return SingleChildScrollView(
          controller: _scrollController,
          child: ShimmerHelper()
              .buildSquareGridShimmer(scontroller: _scrollController));
    } else if (_shopList.length > 0) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onShopListRefresh,
        child: SingleChildScrollView(
          controller: _shopScrollController,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(
                  height:
                      MediaQuery.of(context).viewPadding.top > 40 ? 180 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              GridView.builder(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _shopList.length,
                controller: _scrollController,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1),
                padding: EdgeInsets.all(8),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (context) {
                        return SellerDetails();
                      }));
                    },
                    child: ShopSquareCard(
                      id: _shopList[index].id,
                      image: _shopList[index].logo,
                      name: _shopList[index].name,
                    ),
                  );
                },
              )
            ],
          ),
        ),
      );
    } else if (_totalShopData == 0) {
      return EmptyState(
        centered: true,
        icon: Icons.storefront_outlined,
        title: AppLocalizations.of(context)!.common_no_shop_is_available,
      );
    } else {
      return Container(); // should never be happening
    }
  }
}
