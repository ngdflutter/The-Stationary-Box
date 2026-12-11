import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/ui_elements/paged_product_grid.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import '../l10n/app_localizations.dart';

class SellerProducts extends StatefulWidget {
  SellerProducts({Key? key, this.id, this.shop_name}) : super(key: key);
  int? id;
  String? shop_name;

  @override
  _SellerProductsState createState() => _SellerProductsState();
}

class _SellerProductsState extends State<SellerProducts> {
  @override
  Widget build(BuildContext context) {
    final name = widget.shop_name ?? '';
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        appBar: _catalogAppBar(context, name),
        body: PagedProductGrid(
          searchHint: name.isEmpty ? 'Search products' : 'Search in $name',
          emptyTitle: AppLocalizations.of(context)!.common_no_data_available,
          emptySubtitle: 'This shop has no products right now.',
          fetchPage: (page, query) async => ProductPage.fromResponse(
              await ProductRepository().getShopProducts(
                  id: widget.id ?? 0,
                  page: page,
                  name: Uri.encodeQueryComponent(query))),
        ),
      ),
    );
  }
}

AppBar _catalogAppBar(BuildContext context, String title) {
  return AppBar(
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
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: MyTheme.accent_color,
        fontSize: 17.sp,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
