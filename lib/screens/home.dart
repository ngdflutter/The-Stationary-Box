import 'dart:io';

import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/screens/filter.dart';
import 'package:active_ecommerce_flutter/screens/flash_deal_list.dart';
import 'package:active_ecommerce_flutter/screens/order_list.dart';
import 'package:active_ecommerce_flutter/screens/todays_deal_products.dart';
import 'package:active_ecommerce_flutter/screens/top_selling_products.dart';
import 'package:active_ecommerce_flutter/screens/category_products.dart';
import 'package:active_ecommerce_flutter/screens/category_list.dart';
import 'package:active_ecommerce_flutter/ui_sections/drawer.dart';
import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:active_ecommerce_flutter/repositories/sliders_repository.dart';
import 'package:active_ecommerce_flutter/repositories/category_repository.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/helpers/responsive_layout.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class Home extends StatefulWidget {
  Home({Key? key, this.title, this.show_back_button = false, go_back = false})
      : super(key: key);

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  String? title;
  bool? show_back_button;
  bool? go_back;

  @override
  _HomeState createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();
  int _current_slider = 0;
  ScrollController? _featuredProductScrollController;
  ScrollController? _categoreScrollController;
  ScrollController _mainScrollController = ScrollController();

  AnimationController? pirated_logo_controller;
  Animation? pirated_logo_animation;

  var _carouselImageList = [];
  var _featuredCategoryList = [];
  var _featuredProductList = [];
  bool _isProductInitial = true;
  bool _isCategoryInitial = true;
  bool _isCarouselInitial = true;
  int _totalProductData = 0;
  int _productPage = 1;
  bool _showProductLoadingContainer = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    // In initState()
    if (AppConfig.purchase_code == "") {
      initPiratedAnimation();
    }

    fetchAll();

    _mainScrollController.addListener(() {
      //print("position: " + _xcrollController.position.pixels.toString());
      //print("max: " + _xcrollController.position.maxScrollExtent.toString());

      if (_mainScrollController.position.pixels ==
          _mainScrollController.position.maxScrollExtent) {
        setState(() {
          _productPage++;
        });
        _showProductLoadingContainer = true;
        fetchFeaturedProducts();
      }
    });
  }

  fetchAll() {
    fetchCarouselImages();
    fetchFeaturedCategories();
    fetchFeaturedProducts();
  }

  fetchCarouselImages() async {
    var carouselResponse = await SlidersRepository().getSliders();
    carouselResponse.sliders!.forEach((slider) {
      final photo = slider.photo?.trim();
      if (photo != null && photo.isNotEmpty) {
        _carouselImageList.add(photo);
      }
    });
    _isCarouselInitial = false;
    setState(() {});
  }

  fetchFeaturedCategories() async {
    var categoryResponse = await CategoryRepository().getFeturedCategories();
    _featuredCategoryList.addAll(categoryResponse.categories!);
    _isCategoryInitial = false;
    setState(() {});
  }

  fetchFeaturedProducts() async {
    var productResponse = await ProductRepository().getFeaturedProducts(
      page: _productPage,
    );

    _featuredProductList.addAll(productResponse.products!);
    _isProductInitial = false;
    _totalProductData = productResponse.meta!.total!;
    _showProductLoadingContainer = false;
    setState(() {});
  }

  reset() {
    _carouselImageList.clear();
    _featuredCategoryList.clear();
    _isCarouselInitial = true;
    _isCategoryInitial = true;

    setState(() {});

    resetProductList();
  }

  Future<void> _onRefresh() async {
    reset();
    fetchAll();
  }

  resetProductList() {
    _featuredProductList.clear();
    _isProductInitial = true;
    _totalProductData = 0;
    _productPage = 1;
    _showProductLoadingContainer = false;
    setState(() {});
  }

  initPiratedAnimation() {
    pirated_logo_controller = AnimationController(
        vsync: this, duration: Duration(milliseconds: 2000));
    pirated_logo_animation = Tween(begin: 40.0, end: 60.0).animate(
        CurvedAnimation(
            curve: Curves.bounceOut, parent: pirated_logo_controller!));

    pirated_logo_controller!.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        pirated_logo_controller!.repeat();
      }
    });

    pirated_logo_controller!.forward();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    pirated_logo_controller?.dispose();
    _mainScrollController.dispose();
  }

  final bool is_top_category = false;

  final int parent_category_id = 0;
  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    //print(MediaQuery.of(context).viewPadding.top);

    return WillPopScope(
      onWillPop: () async {
        return widget.go_back!;
      },
      child: Directionality(
        textDirection:
            app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: const Color(0xfff7f8fc),
            appBar: buildAppBar(statusBarHeight, context),
            drawer: MainDrawer(),
          body: buildModernHomeBody(context),
      ),
      ),
    );
  }

  Widget buildModernHomeBody(BuildContext context) {
    return Stack(
      children: [
        RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: Colors.white,
          onRefresh: _onRefresh,
          child: CustomScrollView(
            controller: _mainScrollController,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4.w, 1.5.h, 4.w, 0),
                  child: _buildHomeIntro(context),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 0),
                  child: buildHomeCarouselSlider(context),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(4.w, 2.2.h, 4.w, 0),
                  child: buildModernMenuRow(context),
                ),
              ),
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  context,
                  title: 'Explore categories',
                  action: 'View all',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => CategoryList(
                            is_base_category: true,
                          ))),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 1.h),
                  child: buildModernCategoryRail(context),
                ),
              ),
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  context,
                  title: AppLocalizations.of(context)!
                      .home_screen_featured_products,
                  action: 'View all',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => Filter(
                            selected_filter: 'product',
                          ))),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 1.h, bottom: 12.h),
                  child: buildHomeFeaturedProducts(context),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: buildProductLoadingContainer(),
        ),
      ],
    );
  }

  Widget _buildHomeIntro(BuildContext context) {
    final name = user_name.$.trim();
    return Container(
      padding: EdgeInsets.fromLTRB(5.w, 2.5.h, 5.w, 2.2.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xffeef4ff), Color(0xffffffff)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
          color: const Color(0xff9eb5d7).withOpacity(.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isEmpty ? 'Welcome back' : 'Welcome, $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.auto_awesome_rounded,
                  color: MyTheme.accent_color, size: 6.w),
            ],
          ),
          SizedBox(height: 1.6.h),
          GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => Filter())),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.6.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MyTheme.light_grey),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded,
                      color: MyTheme.medium_grey, size: 5.5.w),
                  SizedBox(width: 2.5.w),
                  Expanded(
                    child: Text(
                      'Search products, brands or categories',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.medium_grey, fontSize: 12.sp),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context,
      {required String title, required String action, VoidCallback? onTap}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4.w, 2.5.h, 4.w, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onTap != null)
            GestureDetector(
              onTap: onTap,
              child: Text(
                action,
                style: TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildModernCategoryRail(BuildContext context) {
    if (_isCategoryInitial && _featuredCategoryList.isEmpty) {
      return GridView.builder(
        itemCount: 6,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 3.w),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 145,
          crossAxisSpacing: 1.5.w,
          mainAxisSpacing: .8.h,
          childAspectRatio: .82,
        ),
        itemBuilder: (_, __) => ShimmerHelper().buildBasicShimmer(),
      );
    }

    if (_featuredCategoryList.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 3.h),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.home_screen_no_category_found,
            style: TextStyle(color: MyTheme.medium_grey, fontSize: 13.sp),
          ),
        ),
      );
    }

    return GridView.builder(
      itemCount: _featuredCategoryList.length > 6
          ? 6
          : _featuredCategoryList.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 3.w),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 145,
        crossAxisSpacing: 1.5.w,
        mainAxisSpacing: .8.h,
        childAspectRatio: .82,
      ),
      itemBuilder: (context, index) {
        final category = _featuredCategoryList[index];
        return GestureDetector(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => CategoryProducts(
                    category_id: category.id,
                    category_name: category.name,
                  ))),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xffc4c9d8), width: .8),
            ),
            padding: EdgeInsets.fromLTRB(2.w, 2.w, 2.w, 1.4.h),
            child: Column(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      color: const Color(0xfff0f1f8),
                      child: FadeInImage.assetNetwork(
                        placeholder: 'assets/placeholder.png',
                        image: AppConfig.BASE_PATH + category.banner,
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
                  category.name,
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
      },
    );
  }

  buildHomeCategoriesgride(context) {
    if (_isCategoryInitial && _featuredCategoryList.length == 0) {
      return Row(
        children: [
          Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
          Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
          Padding(
              padding: const EdgeInsets.only(right: 0.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
        ],
      );
    } else if (_featuredCategoryList.length > 0) {
      return GridView.builder(
          itemCount: _featuredCategoryList.length,
          controller: _categoreScrollController,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 0,
              mainAxisSpacing: 0,
              childAspectRatio: 1),
          padding: EdgeInsets.symmetric(horizontal: 1.w, vertical: .5.h),
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return Padding(
              padding: EdgeInsets.zero,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) {
                    return CategoryProducts(
                      category_id: _featuredCategoryList[index].id,
                      category_name: _featuredCategoryList[index].name,
                    );
                  }));
                  // Navigator.push(context, MaterialPageRoute(builder: (context) {
                  //   return CategoryProducts(
                  //     category_id: _featuredCategoryList[index].id,
                  //     category_name: _featuredCategoryList[index].name,
                  //   );
                  // }));
                },
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: MyTheme.light_grey, width: 0.4.w),
                    borderRadius: BorderRadius.circular(18.0),
                  ),
                  elevation: 1.5,
                  shadowColor: Colors.black.withOpacity(.08),
                  child: Column(
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          color: const Color(0xfffdfdfd),
                          child: FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: AppConfig.BASE_PATH +
                                _featuredCategoryList[index].banner,
                            fit: BoxFit.cover,
                            imageErrorBuilder: (context, error, stackTrace) =>
                                Image.asset('assets/placeholder.png',
                                    fit: BoxFit.contain),
                          ),
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                            horizontal: 1.w, vertical: .8.h),
                        decoration: const BoxDecoration(
                          color: const Color(0xffeef3fb),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(18),
                          ),
                        ),
                        child: Text(
                          _featuredCategoryList[index].name,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 12.sp,
                            height: 1.15,
                            color: MyTheme.font_grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          });
    }
  }

  buildHomeFeaturedProducts(context) {
    if (_isProductInitial && _featuredProductList.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper().buildProductGridShimmer(
              scontroller: _featuredProductScrollController));
    } else if (_featuredProductList.length > 0) {
      //snapshot.hasData

      return GridView.builder(
        // 2
        //addAutomaticKeepAlives: true,
        itemCount: _featuredProductList.length,
        controller: _featuredProductScrollController,
        gridDelegate: productGridDelegate(),
        padding: EdgeInsets.all(8),
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          // 3
          return ProductCard(
              id: _featuredProductList[index].id,
              image: _featuredProductList[index].thumbnail_image,
              name: _featuredProductList[index].name,
              main_price: _featuredProductList[index].main_price,
              stroked_price: _featuredProductList[index].stroked_price,
              has_discount: _featuredProductList[index].has_discount);
        },
      );
    } else if (_totalProductData == 0) {
      return EmptyState(
        compact: true,
        icon: Icons.auto_awesome_mosaic_outlined,
        title: AppLocalizations.of(context)!.common_no_product_is_available,
        subtitle: 'New stationery picks will appear here soon.',
      );
    } else {
      return Container(); // should never be happening
    }
  }

  buildHomeFeaturedCategories(context) {
    if (_isCategoryInitial && _featuredCategoryList.length == 0) {
      return Row(
        children: [
          Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
          Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
          Padding(
              padding: const EdgeInsets.only(right: 0.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
        ],
      );
    } else if (_featuredCategoryList.length > 0) {
      //snapshot.hasData
      return ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _featuredCategoryList.length,
          itemExtent: 120,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) {
                    return CategoryList(
                      parent_category_id: _featuredCategoryList[index].id,
                      parent_category_name: _featuredCategoryList[index].name,
                    );
                  }));
                  // Navigator.push(context, MaterialPageRoute(builder: (context) {
                  //   return CategoryProducts(
                  //     category_id: _featuredCategoryList[index].id,
                  //     category_name: _featuredCategoryList[index].name,
                  //   );
                  // }));
                },
                child: Card(
                  clipBehavior: Clip.antiAliasWithSaveLayer,
                  shape: RoundedRectangleBorder(
                    side: new BorderSide(color: MyTheme.light_grey, width: 1.0),
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  elevation: 0.0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                          //width: 100,
                          height: 100,
                          child: ClipRRect(
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(16),
                                  bottom: Radius.zero),
                              child: FadeInImage.assetNetwork(
                                placeholder: 'assets/placeholder.png',
                                image: AppConfig.BASE_PATH +
                                    _featuredCategoryList[index].banner,
                                fit: BoxFit.cover,
                              ))),
                      Padding(
                        padding: EdgeInsets.fromLTRB(8, 8, 8, 4),
                        child: Container(
                          height: 32,
                          child: Text(
                            _featuredCategoryList[index].name,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            style: TextStyle(
                                fontSize: 11, color: MyTheme.font_grey),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          });
    } else if (!_isCategoryInitial && _featuredCategoryList.length == 0) {
      return Container(
          height: 100,
          child: Center(
              child: Text(
            AppLocalizations.of(context)!.home_screen_no_category_found,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    } else {
      // should not be happening
      return Container(
        height: 100,
      );
    }
  }

  Widget buildModernMenuRow(BuildContext context) {
    final shortcuts = <Map<String, dynamic>>[
      {
        'label': 'Categories',
        'icon': Icons.grid_view_rounded,
        'iconColor': MyTheme.accent_color,
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => CategoryList(
                  is_base_category: true,
                ))),
      },
      {
        'label': 'Products',
        'icon': Icons.lightbulb_outline_rounded,
        'iconColor': const Color(0xff5b2808),
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => Filter(selected_filter: 'product'))),
      },
      {
        'label': 'My orders',
        'icon': Icons.workspace_premium_outlined,
        'iconColor': const Color(0xff56617f),
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => OrderList(from_checkout: false))),
      },
      {
        'label': 'WhatsApp',
        'icon': Icons.chat_bubble_outline_rounded,
        'iconColor': const Color(0xff075b35),
        'iconBackground': const Color(0xffe2f4eb),
        'onTap': () => launch(
            'https://wa.me/919099003535?text=Hello,How can i help you?'),
      },
    ];

    return Row(
      children: shortcuts.asMap().entries.map((entry) {
        final shortcut = entry.value;
        return Expanded(
          child: GestureDetector(
            onTap: shortcut['onTap'] as VoidCallback,
            child: Container(
              margin: EdgeInsets.only(right: entry.key == shortcuts.length - 1 ? 0 : 2.w),
              padding: EdgeInsets.symmetric(horizontal: 1.w, vertical: 1.2.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xffc4c9d8), width: .8),
              ),
              child: Column(
                children: [
                  Container(
                    width: 14.w,
                    height: 14.w,
                    decoration: BoxDecoration(
                      color: shortcut['iconBackground'] ?? const Color(0xfff1f1f9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      shortcut['icon'] as IconData,
                      color: shortcut['iconColor'] as Color,
                      size: 7.w,
                    ),
                  ),
                  SizedBox(height: 1.4.h),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      shortcut['label'] as String,
                      maxLines: 1,
                      style: TextStyle(
                        color: const Color(0xff20212a),
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  buildHomeMenuRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) {
              return CategoryList(
                is_base_category: true,
              );
            }));
          },
          child: Container(
            height: 110,
            width: MediaQuery.of(context).size.width / 5 - 4,
            child: Column(
              children: [
                Container(
                    height: 57,
                    width: 57,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: MyTheme.light_grey, width: 1)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Image.asset("assets/top_categories.png"),
                    )),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    AppLocalizations.of(context)!.home_screen_top_categories,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Color.fromRGBO(132, 132, 132, 1),
                        fontWeight: FontWeight.w300),
                  ),
                )
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) {
              return Filter(
                selected_filter: "product",
              );
            }));
          },
          child: Container(
            height: 110,
            width: MediaQuery.of(context).size.width / 5 - 4,
            child: Column(
              children: [
                Container(
                    height: 57,
                    width: 57,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: MyTheme.light_grey, width: 1)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Image.asset("assets/brands.png"),
                    )),
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text("All Product",
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Color.fromRGBO(132, 132, 132, 1),
                            fontWeight: FontWeight.w300))),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: () {
            // Navigator.push(context, MaterialPageRoute(builder: (context) {
            //   return TopSellingProducts();
            // }));
            Navigator.push(context, MaterialPageRoute(builder: (context) {
              return OrderList(from_checkout: false);
            }));
          },
          child: Container(
            height: 110,
            width: MediaQuery.of(context).size.width / 5 - 4,
            child: Column(
              children: [
                Container(
                    height: 57,
                    width: 57,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: MyTheme.light_grey, width: 1)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Image.asset("assets/top_sellers.png"),
                    )),
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text("My Order",
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Color.fromRGBO(132, 132, 132, 1),
                            fontWeight: FontWeight.w300))),
              ],
            ),
          ),
        ),
        // GestureDetector(
        //   onTap: () {
        //     Navigator.push(context, MaterialPageRoute(builder: (context) {
        //       return Filter(
        //         selected_filter: "product",
        //       );
        //     }));
        //   },
        //   child: Container(
        //     height: 100,
        //     width: MediaQuery.of(context).size.width / 5 - 4,
        //     child: Column(
        //       children: [
        //         Container(
        //             height: 57,
        //             width: 57,
        //             decoration: BoxDecoration(
        //                 shape: BoxShape.circle,
        //                 border:
        //                     Border.all(color: MyTheme.light_grey, width: 1)),
        //             child: Padding(
        //               padding: const EdgeInsets.all(16.0),
        //               child: Image.asset("assets/todays_deal.png"),
        //             )),
        //         Padding(
        //             padding: const EdgeInsets.only(top: 8),
        //             child: Text("All Product",
        //                 textAlign: TextAlign.center,
        //                 style: TextStyle(
        //                     color: Color.fromRGBO(132, 132, 132, 1),
        //                     fontWeight: FontWeight.w300))),
        //       ],
        //     ),
        //   ),
        // ),
        GestureDetector(
          onTap: () async {
            // Navigator.push(context, MaterialPageRoute(builder: (context) {
            //   return FlashDealList();
            // }));
            // openwhatsapp();
            await launch(
                "https://wa.me/${919099003535}?text=Hello,How can i help you?");
          },
          child: Container(
            height: 110,
            width: MediaQuery.of(context).size.width / 5 - 4,
            child: Column(
              children: [
                Container(
                    height: 57,
                    width: 57,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: MyTheme.light_grey, width: 1)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Image.asset("assets/whatsappicon.png"),
                    )),
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text("Whatsapp Support",
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Color.fromRGBO(132, 132, 132, 1),
                            fontWeight: FontWeight.w300))),
              ],
            ),
          ),
        )
      ],
    );
  }

  buildHomeCarouselSlider(context) {
    if (_isCarouselInitial && _carouselImageList.length == 0) {
      return Padding(
        padding: const EdgeInsets.only(left: 5.0, right: 5.0),
        child: Shimmer.fromColors(
          baseColor: MyTheme.shimmer_base,
          highlightColor: MyTheme.shimmer_highlighted,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 120,
              width: double.infinity,
              color: Colors.white,
            ),
          ),
        ),
      );
    } else if (_carouselImageList.length > 0) {
      return Column(
        children: [
          CarouselSlider(
            options: CarouselOptions(
            aspectRatio: 2.35,
            viewportFraction: 1,
            initialPage: 0,
            enableInfiniteScroll: true,
            reverse: false,
            autoPlay: true,
            autoPlayInterval: Duration(seconds: 5),
            autoPlayAnimationDuration: Duration(milliseconds: 1000),
            autoPlayCurve: Curves.easeInCubic,
            enlargeCenterPage: true,
            scrollDirection: Axis.horizontal,
            onPageChanged: (index, reason) {
              setState(() {
                _current_slider = index;
              });
            }),
            items: _carouselImageList.map((i) {
              return Builder(
                builder: (BuildContext context) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder_rectangle.png',
                      image: i.toString().startsWith('http')
                          ? i.toString()
                          : AppConfig.BASE_PATH + i.toString(),
                      fit: BoxFit.cover,
                      imageErrorBuilder: (context, error, stackTrace) =>
                          Image.asset('assets/placeholder_rectangle.png',
                              fit: BoxFit.cover),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          SizedBox(height: 1.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _carouselImageList.asMap().entries.map((entry) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: _current_slider == entry.key ? 18 : 7,
                height: 7,
                margin: EdgeInsets.symmetric(horizontal: .7.w),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: _current_slider == entry.key
                      ? MyTheme.accent_color
                      : MyTheme.textfield_grey,
                ),
              );
            }).toList(),
          ),
        ],
      );
    } else if (!_isCarouselInitial && _carouselImageList.length == 0) {
      return Container(
          height: 100,
          child: Center(
              child: Text(
            AppLocalizations.of(context)!.home_screen_no_carousel_image_found,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    } else {
      // should not be happening
      return Container(
        height: 100,
      );
    }
  }

  AppBar buildAppBar(double statusBarHeight, BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.menu_rounded, color: MyTheme.accent_color, size: 7.w),
        onPressed: () => _scaffoldKey.currentState!.openDrawer(),
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE STATIONERY BOX',
            style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: .8,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.notifications_none_rounded,
              color: MyTheme.font_grey, size: 6.w),
          onPressed: () => ToastComponent.showDialog(
            AppLocalizations.of(context)!.common_coming_soon,
            context,
            gravity: ToastGravity.CENTER,
            duration: Toast.LENGTH_LONG,
          ),
        ),
      ],
    );
  }

  buildHomeSearchBox(BuildContext context) {
    return TextField(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return Filter();
        }));
      },
      autofocus: false,
      decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.home_screen_search,
          hintStyle: TextStyle(fontSize: 12.0, color: MyTheme.textfield_grey),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: MyTheme.textfield_grey, width: 0.5),
            borderRadius: const BorderRadius.all(
              const Radius.circular(16.0),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: MyTheme.textfield_grey, width: 1.0),
            borderRadius: const BorderRadius.all(
              const Radius.circular(16.0),
            ),
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.search,
              color: MyTheme.textfield_grey,
              size: 20,
            ),
          ),
          contentPadding: EdgeInsets.all(0.0)),
    );
  }

  Widget buildProductLoadingContainer() => const SizedBox.shrink();
}
