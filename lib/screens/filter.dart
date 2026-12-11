import 'dart:async';
import 'package:active_ecommerce_flutter/helpers/catalog_availability.dart';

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
import 'package:active_ecommerce_flutter/helpers/responsive_layout.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:shimmer/shimmer.dart';
import '../l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:one_context/one_context.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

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
    this.autofocusSearch = false,
  }) : super(key: key);

  final String selected_filter;
  final bool isMainTab;

  /// Open with the keyboard up (when coming from a search box).
  final bool autofocusSearch;

  @override
  _FilterState createState() => _FilterState();
}

/// One page of results from any of the three lists.
class _Page {
  _Page(this.items, this.total);
  final List<dynamic> items;
  final int total;
}

/// A paged list (products, brands or sellers) plus the state the screen needs
/// to show it: first-load shimmer, "loading more", errors, and a generation
/// number so a response that belongs to an older search is ignored.
class _PagedResults {
  final List<dynamic> items = [];
  final ScrollController controller = ScrollController();

  /// The next page to request.
  int page = 1;
  int total = 0;
  bool loading = false;
  bool failed = false;

  /// True once a response arrived for the current query.
  bool loadedOnce = false;
  int generation = 0;

  bool get hasMore => items.length < total;

  /// Page 1 is loading while older results are still on screen.
  bool get isRefreshing => loading && page == 1 && items.isNotEmpty;

  /// Starts again from page 1. Old items stay visible until the new first
  /// page arrives (unless [clear]), so the grid does not flash while typing.
  void restart({bool clear = false}) {
    generation++;
    page = 1;
    loading = false;
    failed = false;
    if (clear) {
      items.clear();
      total = 0;
      loadedOnce = false;
    }
  }
}

class _FilterState extends State<Filter> {
  final _amountValidator = RegExInputFormatter.withRegex(
      '^\$|^(0|([1-9][0-9]{0,}))(\\.[0-9]{0,})?\$');

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  WhichFilter? _selectedFilter;
  String? _givenSelectedFilterOptionKey; // may come from another page
  var _selectedSort = "";

  List<WhichFilter> _which_filter_list = WhichFilter.getWhichFilterList();
  List<DropdownMenuItem<WhichFilter>>? _dropdownWhichFilterItems;
  List<dynamic> _selectedCategories = [];
  List<dynamic> _selectedBrands = [];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();

  //--------------------
  List<dynamic> _filterBrandList = [];
  bool _filteredBrandsCalled = false;
  List<dynamic> _filterCategoryList = [];
  bool _filteredCategoriesCalled = false;

  //----------------------------------------
  // Search runs by itself a short moment after the user stops typing.
  static const Duration _searchDelay = Duration(milliseconds: 400);
  Timer? _searchDebounce;
  String _searchKey = "";

  final _PagedResults _products = _PagedResults();
  final _PagedResults _brands = _PagedResults();
  final _PagedResults _shops = _PagedResults();

  String get _mode => _selectedFilter?.option_key ?? 'product';

  _PagedResults get _current {
    switch (_mode) {
      case 'brands':
        return _brands;
      case 'sellers':
        return _shops;
      default:
        return _products;
    }
  }

  //----------------------------------------

  /// Brands for the filter panel: the same list as the Brands tab (the
  /// server's /filter/brands list is empty), only brands with products.
  fetchFilteredBrands() async {
    try {
      var brands = <dynamic>[];
      try {
        brands = (await BrandRepository().getFilterPageBrands()).brands ?? [];
      } catch (_) {}
      if (brands.isEmpty) brands = await _loadAllBrands('');
      await _showWhileChecking(
        brands,
        CatalogAvailability.brandPath,
        (list) => _filterBrandList = list,
      );
    } catch (e) {
      debugPrint('Filter brands failed: $e');
    }
    _filteredBrandsCalled = true;
    if (mounted) setState(() {});
  }

  fetchFilteredCategories() async {
    try {
      var filteredCategoriesResponse =
          await CategoryRepository().getFilterPageCategories();
      await _showWhileChecking(
        filteredCategoriesResponse.categories ?? [],
        CatalogAvailability.categoryPath,
        (list) => _filterCategoryList = list,
      );
    } catch (e) {
      debugPrint('Filter categories failed: $e');
    }
    _filteredCategoriesCalled = true;
    if (mounted) setState(() {});
  }

  /// Shows [items] straight away (minus ones already known to be empty),
  /// then drops the empty ones once each has been checked.
  Future<void> _showWhileChecking(List<dynamic> items,
      String Function(dynamic id) pathOf, void Function(List<dynamic>) assign) async {
    String? path(dynamic x) => x.id == null ? null : pathOf(x.id);
    final quick = await CatalogAvailability.knownWithProducts(items, path);
    if (!mounted) return;
    setState(() => assign(List<dynamic>.of(quick)));
    final checked = await CatalogAvailability.withProducts(items, path);
    if (!mounted) return;
    if (checked.length != quick.length) {
      setState(() => assign(List<dynamic>.of(checked)));
    }
  }

  /// Every brand, all pages (there are few).
  Future<List<dynamic>> _loadAllBrands(String name) async {
    final all = <dynamic>[];
    for (var p = 1; p <= 30; p++) {
      final response = await BrandRepository().getBrands(page: p, name: name);
      final items = response.brands ?? [];
      all.addAll(items);
      final total = response.meta?.total ?? all.length;
      final lastPage = response.meta?.lastPage;
      if (items.isEmpty ||
          all.length >= total ||
          (lastPage != null && p >= lastPage)) break;
    }
    return all;
  }

  @override
  void initState() {
    super.initState();
    init();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _products.controller.dispose();
    _brands.controller.dispose();
    _shops.controller.dispose();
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

    _fetch(_current);

    // Load the next page a little before the user reaches the bottom.
    for (final list in [_products, _brands, _shops]) {
      list.controller.addListener(() {
        if (!list.controller.hasClients) return;
        final position = list.controller.position;
        if (position.pixels < position.maxScrollExtent - 400) return;
        if (list.loading || list.failed || !list.hasMore) return;
        _fetch(list);
      });
    }
  }

  //---------------------------------------- loading

  Future<_Page> _requestProducts(int page) async {
    final response = await ProductRepository().getFilteredProducts(
        page: page,
        name: _searchKey,
        sort_key: _selectedSort,
        brands: _selectedBrands.join(","),
        categories: _selectedCategories.join(","),
        max: _maxPriceController.text.trim(),
        min: _minPriceController.text.trim());
    final items = response.products ?? [];
    return _Page(items, response.meta?.total ?? items.length);
  }

  /// All brands that have products, in one go. Empty brands are hidden, so
  /// the server's pages can't be shown as they arrive: every page is read
  /// (there are few brands) and checked, and the count shown is what's left.
  Future<_Page> _requestBrands(int page) async {
    final all = await _loadAllBrands(_searchKey);
    final withProducts =
        await CatalogAvailability.brandsWithProducts(all, (b) => b.id);
    return _Page(withProducts, withProducts.length);
  }

  Future<_Page> _requestShops(int page) async {
    final response =
        await ShopRepository().getShops(page: page, name: _searchKey);
    final items = response.shops ?? [];
    return _Page(items, response.meta?.total ?? items.length);
  }

  /// Loads the next page of [list]. A response that arrives after the list
  /// was restarted (a newer search, filter or refresh) is dropped.
  Future<void> _fetch(_PagedResults list) async {
    if (list.loading) return;
    final generation = list.generation;
    final page = list.page;
    final request = identical(list, _brands)
        ? _requestBrands
        : identical(list, _shops)
            ? _requestShops
            : _requestProducts;

    list.loading = true;
    list.failed = false;
    if (mounted) setState(() {});

    try {
      final result = await request(page);
      if (!mounted || generation != list.generation) return;
      setState(() {
        if (page == 1) list.items.clear();
        list.items.addAll(result.items);
        list.total = result.total;
        list.page = page + 1;
        list.loadedOnce = true;
        list.loading = false;
      });
      if (page == 1 &&
          list.controller.hasClients &&
          list.controller.offset > 0) {
        list.controller.jumpTo(0);
      }
    } catch (e) {
      debugPrint('Filter "$_mode" page $page failed: $e');
      if (!mounted || generation != list.generation) return;
      setState(() {
        list.loading = false;
        list.failed = true;
      });
    }
  }

  /// Starts [list] again from page 1 with the current search and filters.
  Future<void> _reload(_PagedResults list, {bool clear = false}) {
    list.restart(clear: clear);
    return _fetch(list);
  }

  // Kept for the existing callers in this file.
  fetchProductData() => _fetch(_products);
  fetchBrandData() => _fetch(_brands);
  fetchShopData() => _fetch(_shops);

  Future<void> _onProductListRefresh() => _reload(_products);
  Future<void> _onBrandListRefresh() => _reload(_brands);
  Future<void> _onShopListRefresh() => _reload(_shops);

  _applyProductFilter() => _reload(_products);

  _onSearchSubmit() => _reload(_current);

  _onSortChange() => _reload(_products);

  _onWhichFilterChange() => _reload(_current);

  //---------------------------------------- search

  void _onSearchChanged(String text) {
    setState(() {}); // refresh the clear button
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchDelay, () => _applySearch(text));
  }

  void _applySearch(String text) {
    _searchDebounce?.cancel();
    final key = text.trim();
    if (key == _searchKey) return;
    _searchKey = key;
    _onSearchSubmit();
  }

  void _clearSearch() {
    _searchController.clear();
    _applySearch('');
    setState(() {});
  }

  String get _searchHint {
    switch (_mode) {
      case 'brands':
        return 'Search brands';
      case 'sellers':
        return 'Search sellers';
      default:
        return 'Search products';
    }
  }

  bool get _hasActiveProductFilters =>
      _selectedCategories.isNotEmpty ||
      _selectedBrands.isNotEmpty ||
      _minPriceController.text.trim().isNotEmpty ||
      _maxPriceController.text.trim().isNotEmpty;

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

  //--------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        drawer: widget.isMainTab ? const MainDrawer() : null,
        endDrawer: buildFilterDrawer(),
        key: _scaffoldKey,
        backgroundColor: const Color(0xfff7f8fc),
        appBar: buildAppBar(context),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: _mode == 'product'
              ? buildProductList()
              : (_mode == 'brands' ? buildBrandList() : buildShopList()),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    final refreshing = _current.isRefreshing;
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      leadingWidth: 0,
      titleSpacing: 0,
      title: buildTopAppbar(context),
      // A non-empty actions list stops the AppBar from auto-adding its own
      // end-drawer (filter) button, which duplicated the left menu icon and
      // the bottom "Filter" button. The filter panel is opened from the
      // bottom toolbar instead.
      actions: const [SizedBox.shrink()],
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(6.6.h + 3),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(3.w, 0, 3.w, 1.h),
              child: buildBottomAppBar(context),
            ),
            // Thin bar while a new search runs over the current results.
            SizedBox(
              height: 3,
              child: refreshing
                  ? LinearProgressIndicator(
                      minHeight: 3,
                      color: MyTheme.accent_color,
                      backgroundColor: MyTheme.soft_accent_color,
                    )
                  : Divider(
                      height: 3,
                      thickness: 1,
                      color: const Color(0xffe8ecf3),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBottomAppBar(BuildContext context) {
    final productMode = _mode == 'product';
    final modeIcon = _mode == 'brands'
        ? Icons.sell_outlined
        : _mode == 'sellers'
            ? Icons.storefront_outlined
            : Icons.inventory_2_outlined;

    // Every control fills the row's full height (they used to shrink to
    // their text and look thin).
    return SizedBox(
      height: 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: productMode ? 1 : 3,
            child: _buildFilterControl(
              icon: modeIcon,
              label: _selectedFilter?.name ?? 'Product',
              trailing: Icons.expand_more_rounded,
              highlighted: true,
              onTap: () async {
                FocusScope.of(context).unfocus();
                final selected = await showModalBottomSheet<WhichFilter>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _buildFilterTypeSheet(context),
                );
                if (selected != null &&
                    selected.option_key != _selectedFilter?.option_key) {
                  setState(() => _selectedFilter = selected);
                  _onWhichFilterChange();
                }
              },
            ),
          ),
          if (productMode) ...[
            SizedBox(width: 2.w),
            Expanded(
              child: _buildFilterControl(
                icon: Icons.tune_rounded,
                label: AppLocalizations.of(context)!.filter_screen_filter,
                showDot: _hasActiveProductFilters,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  _scaffoldKey.currentState!.openEndDrawer();
                },
              ),
            ),
            SizedBox(width: 2.w),
            Expanded(
              child: _buildFilterControl(
                icon: Icons.swap_vert_rounded,
                label: 'Sort',
                showDot: _selectedSort.isNotEmpty,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  _showSortDialog();
                },
              ),
            ),
          ] else ...[
            SizedBox(width: 3.w),
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  _resultSummary(
                      _current, _mode == 'brands' ? 'brand' : 'seller'),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.medium_grey,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "24 brands", "3 results for “pen”", or empty while nothing is loaded.
  String _resultSummary(_PagedResults list, String noun) {
    if (!list.loadedOnce || list.failed && list.items.isEmpty) return '';
    final total = list.total;
    if (_searchKey.isNotEmpty) {
      return '$total ${total == 1 ? 'result' : 'results'} for “$_searchKey”';
    }
    return '$total ${total == 1 ? noun : '${noun}s'}';
  }

  Widget _buildFilterControl({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    IconData? trailing,
    bool highlighted = false,
    bool showDot = false,
  }) {
    return Material(
      color: highlighted ? MyTheme.soft_accent_color : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 2.5.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: highlighted
                  ? MyTheme.accent_color.withOpacity(.25)
                  : const Color(0xffdfe4ee),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: MyTheme.accent_color, size: 5.w),
                  if (showDot)
                    Positioned(
                      right: -3,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xffee7b22),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 1.5.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: highlighted ? MyTheme.accent_color : MyTheme.font_grey,
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null) ...[
                SizedBox(width: .5.w),
                Icon(trailing, color: MyTheme.accent_color, size: 5.w),
              ],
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
                    : item.option_key == 'sellers'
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

  Widget buildTopAppbar(BuildContext context) {
    return Row(children: <Widget>[
      widget.isMainTab
          ? Builder(
              builder: (context) => IconButton(
                tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
                icon: Icon(Icons.menu_rounded, color: MyTheme.accent_color),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            )
          : IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
      Expanded(child: _buildSearchField()),
      SizedBox(width: 3.w),
    ]);
  }

  Widget _buildSearchField() {
    final hasText = _searchController.text.isNotEmpty;
    final searching = _current.loading && _current.page == 1 && hasText;

    Widget? suffix;
    if (searching) {
      suffix = Padding(
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
              strokeWidth: 2.2, color: MyTheme.accent_color),
        ),
      );
    } else if (hasText) {
      suffix = IconButton(
        tooltip: 'Clear search',
        icon: Icon(Icons.close_rounded, color: MyTheme.medium_grey, size: 20),
        onPressed: _clearSearch,
      );
    }

    return AnimatedBuilder(
      animation: _searchFocusNode,
      builder: (context, _) {
        final focused = _searchFocusNode.hasFocus;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 46,
          decoration: BoxDecoration(
            color: focused ? Colors.white : const Color(0xfff1f4f9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: focused
                  ? MyTheme.accent_color.withOpacity(.55)
                  : Colors.transparent,
              width: 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            autofocus: widget.autofocusSearch,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            cursorColor: MyTheme.accent_color,
            onChanged: _onSearchChanged,
            onSubmitted: _applySearch,
            style: TextStyle(
              color: MyTheme.font_grey,
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: _searchHint,
              hintStyle: TextStyle(
                color: MyTheme.medium_grey,
                fontSize: 14.sp,
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Icon(Icons.search_rounded,
                  color: focused ? MyTheme.accent_color : MyTheme.medium_grey,
                  size: 22),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 44, minHeight: 44),
              suffixIcon: suffix,
              suffixIconConstraints:
                  const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterListLoading() => Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2.4, color: MyTheme.accent_color),
          ),
        ),
      );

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
                      !_filteredCategoriesCalled &&
                              _filterCategoryList.isEmpty
                          ? _buildFilterListLoading()
                          : _filterCategoryList.isEmpty
                          ? EmptyState(
                              compact: true,
                              icon: Icons.category_outlined,
                              title: AppLocalizations.of(context)!
                                  .common_no_category_is_available)
                          : buildFilterCategoryList(),
                      SizedBox(height: 1.h),
                      _buildFilterSectionTitle('Brands', Icons.sell_outlined,
                          count: _selectedBrands.length),
                      !_filteredBrandsCalled && _filterBrandList.isEmpty
                          ? _buildFilterListLoading()
                          : _filterBrandList.isEmpty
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

  Widget buildProductList() {
    return _buildResults(
      list: _products,
      noun: 'product',
      onRefresh: _onProductListRefresh,
      delegate: productGridDelegate(),
      padding: EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 2.h),
      emptyIcon: Icons.filter_alt_off_outlined,
      emptyTitle: AppLocalizations.of(context)!.common_no_product_is_available,
      emptySubtitle: 'Try changing your filters to discover more products.',
      itemBuilder: (item) => ProductCard(
          id: item.id,
          image: item.thumbnail_image,
          name: item.name,
          main_price: item.main_price,
          stroked_price: item.stroked_price,
          has_discount: item.has_discount),
    );
  }

  Widget buildBrandList() {
    return _buildResults(
      list: _brands,
      noun: 'brand',
      onRefresh: _onBrandListRefresh,
      delegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 100.w >= 600 ? 5 : 3,
        crossAxisSpacing: 3.w,
        mainAxisSpacing: 3.w,
        childAspectRatio: .8,
      ),
      padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 2.h),
      emptyIcon: Icons.sell_outlined,
      emptyTitle: AppLocalizations.of(context)!.common_no_brand_is_available,
      itemBuilder: (item) => BrandSquareCard(
        id: item.id,
        image: item.logo,
        name: item.name,
      ),
    );
  }

  Widget buildShopList() {
    return _buildResults(
      list: _shops,
      noun: 'seller',
      onRefresh: _onShopListRefresh,
      delegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 3.w,
          mainAxisSpacing: 3.w,
          childAspectRatio: 1),
      padding: EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 2.h),
      emptyIcon: Icons.storefront_outlined,
      emptyTitle: AppLocalizations.of(context)!.common_no_shop_is_available,
      itemBuilder: (item) => GestureDetector(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) {
            return SellerDetails();
          }));
        },
        child: ShopSquareCard(
          id: item.id,
          image: item.logo,
          name: item.name,
        ),
      ),
    );
  }

  /// Shared view for the three result grids: shimmer on first load, error
  /// and empty states with an action, a lazily built grid, and a footer
  /// for "loading more" / "that's all".
  Widget _buildResults({
    required _PagedResults list,
    required String noun,
    required Future<void> Function() onRefresh,
    required SliverGridDelegate delegate,
    required EdgeInsets padding,
    required IconData emptyIcon,
    required String emptyTitle,
    String? emptySubtitle,
    required Widget Function(dynamic item) itemBuilder,
  }) {
    // First load (or a new search that had nothing on screen): shimmer.
    if (list.items.isEmpty && !list.failed && (list.loading || !list.loadedOnce)) {
      return _buildGridShimmer(delegate, padding);
    }

    Widget body;
    if (list.items.isEmpty) {
      final searching = _searchKey.isNotEmpty;
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: list.failed
            ? EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'Couldn’t load ${noun}s',
                subtitle: 'Check your internet connection and try again.',
                action: _buildStateButton(
                    'Try again', Icons.refresh_rounded, () => _reload(list)),
              )
            : EmptyState(
                icon: searching ? Icons.search_off_rounded : emptyIcon,
                title: searching ? 'No ${noun}s found' : emptyTitle,
                subtitle: searching
                    ? 'Nothing matches “$_searchKey”. Try another name or check the spelling.'
                    : emptySubtitle,
                action: searching
                    ? _buildStateButton(
                        'Clear search', Icons.close_rounded, _clearSearch)
                    : null,
              ),
      );
    } else {
      body = SliverPadding(
        padding: padding,
        sliver: SliverGrid(
          gridDelegate: delegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) => itemBuilder(list.items[index]),
            childCount: list.items.length,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: MyTheme.accent_color,
      onRefresh: onRefresh,
      child: CustomScrollView(
        controller: list.controller,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          if (_mode == 'product' && list.items.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(4.w, 1.6.h, 4.w, 0),
                child: Text(
                  _resultSummary(list, noun),
                  style: TextStyle(
                    color: MyTheme.medium_grey,
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          body,
          if (list.items.isNotEmpty)
            SliverToBoxAdapter(child: _buildListFooter(list, noun)),
        ],
      ),
    );
  }

  Widget _buildListFooter(_PagedResults list, String noun) {
    Widget child;
    if (list.loading && list.page > 1) {
      child = SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
            strokeWidth: 2.5, color: MyTheme.accent_color),
      );
    } else if (list.failed) {
      child = TextButton.icon(
        onPressed: () => _fetch(list),
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Couldn’t load more. Tap to retry'),
        style: TextButton.styleFrom(foregroundColor: MyTheme.accent_color),
      );
    } else if (!list.hasMore && list.items.length > 6) {
      child = Text(
        'You’ve seen all ${noun}s',
        style: TextStyle(color: MyTheme.medium_grey, fontSize: 12.5.sp),
      );
    } else {
      child = const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(top: .5.h, bottom: 4.h),
      child: Center(child: child),
    );
  }

  Widget _buildStateButton(String label, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: MyTheme.accent_color,
        side: BorderSide(color: MyTheme.accent_color.withOpacity(.4)),
        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.2.h),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildGridShimmer(SliverGridDelegate delegate, EdgeInsets padding) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding.copyWith(top: padding.top + 1.h),
      gridDelegate: delegate,
      itemCount: 12,
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: MyTheme.shimmer_base,
        highlightColor: MyTheme.shimmer_highlighted,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
