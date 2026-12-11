import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/ui_elements/paged_product_grid.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import '../l10n/app_localizations.dart';

class TopSellingProducts extends StatefulWidget {
  @override
  _TopSellingProductsState createState() => _TopSellingProductsState();
}

class _TopSellingProductsState extends State<TopSellingProducts> {
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        appBar: _catalogAppBar(
            context,
            AppLocalizations.of(context)!
                .top_selling_products_screen_top_selling_products),
        body: PagedProductGrid(
          emptyIcon: Icons.trending_up_rounded,
          emptyTitle: AppLocalizations.of(context)!.common_no_data_available,
          // Not paginated: the endpoint returns the whole list at once.
          fetchPage: (page, query) async => ProductPage.fromResponse(
              await ProductRepository().getBestSellingProducts()),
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
