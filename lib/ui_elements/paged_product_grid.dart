import 'dart:async';

import 'package:active_ecommerce_flutter/helpers/responsive_layout.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shimmer/shimmer.dart';

/// One page of products from any product-list endpoint.
class ProductPage {
  ProductPage(this.items, this.total);

  /// Builds a page from a typical `ProductMiniResponse` (products + meta),
  /// tolerating a missing list or meta.
  factory ProductPage.fromResponse(dynamic response) {
    final List<dynamic> items = List<dynamic>.from(response?.products ?? []);
    int total = items.length;
    try {
      total = response?.meta?.total ?? items.length;
    } catch (_) {
      // Responses without pagination meta: everything came in one page.
    }
    return ProductPage(items, total);
  }

  final List<dynamic> items;
  final int total;
}

typedef ProductPageFetcher = Future<ProductPage> Function(
    int page, String query);

/// A product grid that can't get stuck: shimmer while loading, an error view
/// with "Try again" when a request fails, a clear empty state, safe infinite
/// scrolling, pull-to-refresh from any state, and an optional search box
/// that filters as you type.
class PagedProductGrid extends StatefulWidget {
  const PagedProductGrid({
    Key? key,
    required this.fetchPage,
    this.searchHint,
    this.emptyTitle = 'No products found',
    this.emptySubtitle,
    this.emptyIcon = Icons.shopping_bag_outlined,
    this.showWishlistButton = true,
    this.header,
  }) : super(key: key);

  final ProductPageFetcher fetchPage;

  /// Shows a search box above the grid when set.
  final String? searchHint;
  final String emptyTitle;
  final String? emptySubtitle;
  final IconData emptyIcon;
  final bool showWishlistButton;

  /// Optional widget shown above the products (and the search box).
  final Widget? header;

  @override
  State<PagedProductGrid> createState() => _PagedProductGridState();
}

class _PagedProductGridState extends State<PagedProductGrid> {
  final ScrollController _controller = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  final List<dynamic> _items = [];
  int _nextPage = 1;
  int _total = 0;
  bool _loading = false;
  bool _failed = false;
  bool _loadedOnce = false;
  int _generation = 0;
  String _query = '';

  bool get _hasMore => _items.length < _total;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.pixels < position.maxScrollExtent - 400) return;
    if (_loading || _failed || !_hasMore || !_loadedOnce) return;
    _load();
  }

  /// Loads the next page. A response that arrives after a restart (new
  /// search or refresh) is ignored, so pages are never mixed or duplicated.
  Future<void> _load() async {
    if (_loading) return;
    final generation = _generation;
    final page = _nextPage;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final result = await widget.fetchPage(page, _query);
      if (!mounted || generation != _generation) return;
      setState(() {
        if (page == 1) _items.clear();
        _items.addAll(result.items);
        _total = result.total;
        _nextPage = page + 1;
        _loadedOnce = true;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Product list page $page failed: $e');
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  /// Starts again from page 1, keeping the current products on screen until
  /// the new ones arrive (so the grid does not flash while typing).
  Future<void> _restart() {
    _generation++;
    _nextPage = 1;
    _loading = false;
    _failed = false;
    return _load();
  }

  void _onSearchChanged(String text) {
    setState(() {}); // refresh the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _applySearch(text);
    });
  }

  void _applySearch(String text) {
    _debounce?.cancel();
    final query = text.trim();
    if (query == _query) return;
    _query = query;
    _restart();
  }

  void _clearSearch() {
    _searchController.clear();
    _applySearch('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final delegate = productGridDelegate();
    final padding = EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 1.h);

    Widget body;
    if (_items.isEmpty && !_failed && (_loading || !_loadedOnce)) {
      body = SliverPadding(
        padding: padding,
        sliver: SliverGrid(
          gridDelegate: delegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) => Shimmer.fromColors(
              baseColor: MyTheme.shimmer_base,
              highlightColor: MyTheme.shimmer_highlighted,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            childCount: 8,
          ),
        ),
      );
    } else if (_items.isEmpty && _failed) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: LoadErrorView(
          title: 'Couldn’t load products',
          onRetry: _restart,
        ),
      );
    } else if (_items.isEmpty) {
      final searching = _query.isNotEmpty;
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: searching ? Icons.search_off_rounded : widget.emptyIcon,
          title: searching ? 'No products found' : widget.emptyTitle,
          subtitle: searching
              ? 'Nothing matches “$_query”. Try another word.'
              : widget.emptySubtitle,
          action: searching
              ? OutlinedButton.icon(
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Clear search'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MyTheme.accent_color,
                    side: BorderSide(
                        color: MyTheme.accent_color.withOpacity(.4)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                )
              : null,
        ),
      );
    } else {
      body = SliverPadding(
        padding: padding,
        sliver: SliverGrid(
          gridDelegate: delegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = _items[index];
              return ProductCard(
                id: item.id,
                image: item.thumbnail_image,
                name: item.name,
                main_price: item.main_price,
                stroked_price: item.stroked_price,
                has_discount: item.has_discount,
                showWishlistButton: widget.showWishlistButton,
              );
            },
            childCount: _items.length,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: MyTheme.accent_color,
      onRefresh: _restart,
      child: CustomScrollView(
        controller: _controller,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          if (widget.header != null) SliverToBoxAdapter(child: widget.header),
          if (widget.searchHint != null)
            SliverToBoxAdapter(child: _buildSearchField()),
          // Thin bar while a new search runs over the current results.
          SliverToBoxAdapter(
            child: SizedBox(
              height: 3,
              child: _loading && _nextPage == 1 && _items.isNotEmpty
                  ? LinearProgressIndicator(
                      minHeight: 3,
                      color: MyTheme.accent_color,
                      backgroundColor: MyTheme.soft_accent_color,
                    )
                  : null,
            ),
          ),
          body,
          if (_items.isNotEmpty) SliverToBoxAdapter(child: _buildFooter()),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    final hasText = _searchController.text.isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 0),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffdfe4ee)),
        ),
        alignment: Alignment.center,
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          textAlignVertical: TextAlignVertical.center,
          cursorColor: MyTheme.accent_color,
          onChanged: _onSearchChanged,
          onSubmitted: _applySearch,
          style: TextStyle(color: MyTheme.font_grey, fontSize: 14.sp),
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            hintText: widget.searchHint,
            hintStyle: TextStyle(color: MyTheme.medium_grey, fontSize: 13.5.sp),
            prefixIcon: Icon(Icons.search_rounded,
                color: MyTheme.medium_grey, size: 22),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 44, minHeight: 44),
            suffixIcon: hasText
                ? IconButton(
                    tooltip: 'Clear search',
                    icon: Icon(Icons.close_rounded,
                        color: MyTheme.medium_grey, size: 20),
                    onPressed: _clearSearch,
                  )
                : null,
            suffixIconConstraints:
                const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    Widget child;
    if (_loading && _nextPage > 1) {
      child = SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
            strokeWidth: 2.5, color: MyTheme.accent_color),
      );
    } else if (_failed) {
      child = TextButton.icon(
        onPressed: _load,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Couldn’t load more · Try again'),
        style: TextButton.styleFrom(foregroundColor: MyTheme.accent_color),
      );
    } else if (!_hasMore && _items.length > 6) {
      child = Text(
        'You’ve seen all products',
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
}
