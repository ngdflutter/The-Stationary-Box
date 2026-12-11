import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/helpers/catalog_availability.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/screens/category_products.dart';
import 'package:active_ecommerce_flutter/repositories/category_repository.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shimmer/shimmer.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import '../l10n/app_localizations.dart';

class CategoryList extends StatefulWidget {
  CategoryList(
      {Key? key,
      this.parent_category_id = 0,
      this.parent_category_name = "",
      this.is_base_category = false,
      this.is_top_category = false})
      : super(key: key);

  int? parent_category_id;
  String? parent_category_name;
  bool? is_base_category;
  bool? is_top_category;

  @override
  _CategoryListState createState() => _CategoryListState();
}

class _CategoryListState extends State<CategoryList> {
  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();

  /// Created once (and again on refresh / retry) instead of on every build,
  /// so the list is not downloaded again each time the screen rebuilds.
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadCategories();
  }

  Future<List<dynamic>> _loadCategories() async {
    final response = widget.is_top_category == true
        ? await CategoryRepository().getTopCategories()
        : await CategoryRepository()
            .getCategories(parent_id: widget.parent_category_id);
    // Hide categories with no products.
    return CatalogAvailability.categoriesWithProducts(
        response.categories ?? [], (c) => c.id);
  }

  Future<void> _reload() {
    final future = _loadCategories();
    setState(() => _future = future);
    // Never let the refresh indicator throw: the FutureBuilder shows errors.
    return future.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final showBottom =
        !(widget.is_base_category == true || widget.is_top_category == true);
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: const Color(0xfff7f8fc),
          appBar: buildAppBar(context),
          body: Stack(children: [
            RefreshIndicator(
              color: Colors.white,
              backgroundColor: MyTheme.accent_color,
              onRefresh: _reload,
              child: buildCategoryList(bottomSpace: showBottom ? 90 : 24),
            ),
            if (showBottom)
              Align(
                alignment: Alignment.bottomCenter,
                child: buildBottomContainer(),
              ),
          ])),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      centerTitle: true,
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        getAppBarTitle(),
        style: TextStyle(
            fontSize: 17.sp,
            color: MyTheme.accent_color,
            fontWeight: FontWeight.w700),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  String getAppBarTitle() {
    final parentName = widget.parent_category_name ?? "";
    String name = parentName == ""
        ? (widget.is_top_category == true
            ? AppLocalizations.of(context)!.category_list_screen_top_categories
            : AppLocalizations.of(context)!.category_list_screen_categories)
        : parentName;

    return name;
  }

  SliverGridDelegate get _gridDelegate =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 145,
        crossAxisSpacing: 2.w,
        mainAxisSpacing: 1.2.h,
        childAspectRatio: .82,
      );

  Widget buildCategoryList({double bottomSpace = 24}) {
    return FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          final padding = EdgeInsets.fromLTRB(3.w, 1.h, 3.w, bottomSpace);
          Widget sliver;
          if (snapshot.connectionState != ConnectionState.done) {
            sliver = SliverPadding(
              padding: padding,
              sliver: SliverGrid(
                gridDelegate: _gridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Shimmer.fromColors(
                    baseColor: MyTheme.shimmer_base,
                    highlightColor: MyTheme.shimmer_highlighted,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  childCount: 12,
                ),
              ),
            );
          } else if (snapshot.hasError) {
            debugPrint('Category list failed: ${snapshot.error}');
            sliver = SliverFillRemaining(
              hasScrollBody: false,
              child: LoadErrorView(
                title: 'Couldn’t load categories',
                onRetry: _reload,
              ),
            );
          } else if ((snapshot.data ?? []).isEmpty) {
            sliver = const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.category_outlined,
                title: 'No categories found',
                subtitle: 'Pull down to refresh.',
              ),
            );
          } else {
            final categories = snapshot.data!;
            sliver = SliverPadding(
              padding: padding,
              sliver: SliverGrid(
                gridDelegate: _gridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      buildCategoryItemCard(categories, index),
                  childCount: categories.length,
                ),
              ),
            );
          }
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [sliver],
          );
        });
  }

  Widget buildCategoryItemCard(List<dynamic> categories, int index) {
    final category = categories[index];
    final String name = (category.name ?? '').toString();
    final String banner = (category.banner ?? '').toString();
    return GestureDetector(
      onTap: () {
        if ((category.number_of_children ?? 0) > 0) {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CategoryList(
                        parent_category_id: category.id,
                        parent_category_name: name,
                      )));
        } else {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CategoryProducts(
                        category_id: category.id,
                        category_name: name,
                      )));
        }
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(2.w, 2.w, 2.w, 1.4.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffc4c9d8), width: .8),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xfff0f1f8),
                  child: banner.isEmpty
                      ? Image.asset('assets/placeholder.png',
                          fit: BoxFit.contain)
                      : AppNetworkImage(
                    placeholder: 'assets/placeholder.png',
                    image: AppConfig.BASE_PATH + banner,
                    fit: BoxFit.contain,
                    imageErrorBuilder: (context, error, stackTrace) =>
                        Image.asset('assets/placeholder.png',
                            fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            SizedBox(height: 1.4.h),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: 13.5.sp,
                height: 1.12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Container buildBottomContainer() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
      ),

      height: widget.is_base_category == true ? 0 : 80,
      //color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Container(
                width: (MediaQuery.of(context).size.width - 32),
                height: 40,
                child: MaterialButton(
                  minWidth: MediaQuery.of(context).size.width,
                  //height: 50,
                  color: MyTheme.accent_color,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          const BorderRadius.all(Radius.circular(8.0))),
                  child: Text(
                    AppLocalizations.of(context)!
                            .category_list_screen_all_products_of +
                        " " +
                        (widget.parent_category_name ?? ""),
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                  onPressed: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (context) {
                      return CategoryProducts(
                        category_id: widget.parent_category_id ?? 0,
                        category_name: widget.parent_category_name ?? "",
                      );
                    }));
                  },
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
