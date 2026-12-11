import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/ui_elements/paged_product_grid.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class FlashDealProducts extends StatefulWidget {
  FlashDealProducts({Key? key, this.flash_deal_id, this.flash_deal_name})
      : super(key: key);
  int? flash_deal_id;
  String? flash_deal_name;

  @override
  _FlashDealProductsState createState() => _FlashDealProductsState();
}

class _FlashDealProductsState extends State<FlashDealProducts> {
  /// The endpoint returns every product of the deal at once, so searching
  /// filters this list in memory instead of calling the server again.
  List<dynamic>? _all;

  Future<ProductPage> _fetch(int page, String query) async {
    // An empty query means first load, pull-to-refresh or a cleared search:
    // get fresh data. A search reuses what is already downloaded.
    if (_all == null || query.isEmpty) {
      final response = await ProductRepository()
          .getFlashDealProducts(id: widget.flash_deal_id ?? 0);
      _all = List<dynamic>.from(response.products ?? []);
    }
    final needle = query.toLowerCase();
    final items = needle.isEmpty
        ? _all!
        : _all!
            .where((p) =>
                (p.name ?? '').toString().toLowerCase().contains(needle))
            .toList();
    return ProductPage(items, items.length);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.flash_deal_name ?? '';
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          scrolledUnderElevation: 0,
          elevation: 0.0,
          titleSpacing: 0,
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            name.isEmpty ? 'Flash deal' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: PagedProductGrid(
          searchHint: name.isEmpty ? 'Search deal products' : 'Search in $name',
          emptyIcon: Icons.flash_off_rounded,
          emptyTitle: 'No products in this deal',
          emptySubtitle: 'This deal may have ended. Check back soon.',
          fetchPage: _fetch,
        ),
      ),
    );
  }
}
