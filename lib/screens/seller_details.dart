import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/screens/seller_products.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/list_product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/mini_product_card.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:active_ecommerce_flutter/repositories/shop_repository.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/helpers/responsive_layout.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';

class SellerDetails extends StatefulWidget {
  int? id;

  SellerDetails({Key? key, this.id}) : super(key: key);

  @override
  _SellerDetailsState createState() => _SellerDetailsState();
}

class _SellerDetailsState extends State<SellerDetails> {
  ScrollController _mainScrollController = ScrollController();
  ScrollController _scrollController = ScrollController();

  //init
  int _current_slider = 0;
  List<dynamic> _carouselImageList = [];
  bool _carouselInit = false;
  var _shopDetails = null;

  List<dynamic> _newArrivalProducts = [];
  bool _newArrivalProductInit = false;
  List<dynamic> _topProducts = [];
  bool _topProductInit = false;
  List<dynamic> _featuredProducts = [];
  bool _featuredProductInit = false;

  // Failure flags: a failed section shows "Try again" instead of a shimmer
  // that never ends.
  bool _shopFailed = false;
  bool _newArrivalFailed = false;
  bool _topFailed = false;
  bool _featuredFailed = false;

  /// Bumped on refresh so responses from before the refresh are dropped
  /// (they used to be appended, duplicating products).
  int _generation = 0;

  int get _shopId => widget.id ?? 0;

  @override
  void initState() {
    super.initState();
    fetchAll();
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchAll() {
    return Future.wait([
      fetchProductDetails(),
      fetchNewArrivalProducts(),
      fetchTopProducts(),
      fetchFeaturedProducts(),
    ]);
  }

  bool _isCurrent(int generation) => mounted && generation == _generation;

  Future<void> fetchProductDetails() async {
    final generation = _generation;
    try {
      final shopDetailsResponse =
          await ShopRepository().getShopInfo(id: _shopId);
      if (!_isCurrent(generation)) return;
      final shops = shopDetailsResponse.shops ?? [];
      setState(() {
        _shopDetails = shops.isNotEmpty ? shops[0] : null;
        _carouselImageList = List<dynamic>.from(
            (_shopDetails?.sliders ?? []).where(
                (s) => s != null && s.toString().isNotEmpty));
        _carouselInit = true;
        // No shop in the response: show the error view, not a shimmer.
        _shopFailed = _shopDetails == null;
      });
    } catch (e) {
      debugPrint('Shop info failed: $e');
      if (!_isCurrent(generation)) return;
      setState(() {
        _carouselInit = true;
        _shopFailed = true;
      });
    }
  }

  Future<void> fetchNewArrivalProducts() async {
    final generation = _generation;
    try {
      final response =
          await ShopRepository().getNewFromThisSellerProducts(id: _shopId);
      if (!_isCurrent(generation)) return;
      setState(() {
        _newArrivalProducts = List<dynamic>.from(response.products ?? []);
        _newArrivalProductInit = true;
        _newArrivalFailed = false;
      });
    } catch (e) {
      debugPrint('Shop new arrivals failed: $e');
      if (!_isCurrent(generation)) return;
      setState(() {
        _newArrivalProductInit = true;
        _newArrivalFailed = true;
      });
    }
  }

  Future<void> fetchTopProducts() async {
    final generation = _generation;
    try {
      final response =
          await ShopRepository().getTopFromThisSellerProducts(id: _shopId);
      if (!_isCurrent(generation)) return;
      setState(() {
        _topProducts = List<dynamic>.from(response.products ?? []);
        _topProductInit = true;
        _topFailed = false;
      });
    } catch (e) {
      debugPrint('Shop top products failed: $e');
      if (!_isCurrent(generation)) return;
      setState(() {
        _topProductInit = true;
        _topFailed = true;
      });
    }
  }

  Future<void> fetchFeaturedProducts() async {
    final generation = _generation;
    try {
      final response = await ShopRepository()
          .getfeaturedFromThisSellerProducts(id: _shopId);
      if (!_isCurrent(generation)) return;
      setState(() {
        _featuredProducts = List<dynamic>.from(response.products ?? []);
        _featuredProductInit = true;
        _featuredFailed = false;
      });
    } catch (e) {
      debugPrint('Shop featured products failed: $e');
      if (!_isCurrent(generation)) return;
      setState(() {
        _featuredProductInit = true;
        _featuredFailed = true;
      });
    }
  }

  void reset() {
    _generation++;
    _shopDetails = null;
    _carouselImageList = [];
    _carouselInit = false;
    _current_slider = 0;
    _newArrivalProducts = [];
    _topProducts = [];
    _featuredProducts = [];
    _topProductInit = false;
    _newArrivalProductInit = false;
    _featuredProductInit = false;
    _shopFailed = false;
    _newArrivalFailed = false;
    _topFailed = false;
    _featuredFailed = false;
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchAll();
  }

  void _retrySection(void Function() clear, Future<void> Function() fetch) {
    setState(clear);
    fetch();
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
            color: Colors.white,
            backgroundColor: MyTheme.accent_color,
            onRefresh: _onPageRefresh,
            child: _shopFailed
                ? CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: LoadErrorView(
                          title: 'Couldn’t load this shop',
                          onRetry: _onPageRefresh,
                        ),
                      ),
                    ],
                  )
                : CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        0.0,
                      ),
                      child: buildCarouselSlider(context),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        0.0,
                      ),
                      child: Text(
                        AppLocalizations.of(context)!
                            .seller_details_screen_new_arrivals,
                        style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        8.0,
                        16.0,
                        0.0,
                        0.0,
                      ),
                      child: buildNewArrivalList(),
                    )
                  ]),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        0.0,
                      ),
                      child: Text(
                        AppLocalizations.of(context)!
                            .seller_details_screen_no_top_selling_products,
                        style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        0.0,
                      ),
                      child: buildTopSellingProductList(),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16.0,
                        16.0,
                        16.0,
                        0.0,
                      ),
                      child: Text(
                        AppLocalizations.of(context)!
                            .seller_details_screen_featured_products,
                        style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(
                          16.0,
                          16.0,
                          16.0,
                          0.0,
                        ),
                        child: buildfeaturedProductList())
                  ]),
                )
              ],
            ),
          )),
    );
  }

  buildfeaturedProductList() {
    if (_featuredFailed) {
      return LoadErrorView(
        compact: true,
        onRetry: () => _retrySection(() {
          _featuredFailed = false;
          _featuredProductInit = false;
        }, fetchFeaturedProducts),
      );
    }
    if (_featuredProductInit == false && _featuredProducts.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildProductGridShimmer(scontroller: _scrollController));
    } else if (_featuredProducts.length > 0) {
      return GridView.builder(
        // 2
        //addAutomaticKeepAlives: true,
        itemCount: _featuredProducts.length,
        //controller: _scrollController,
        gridDelegate: productGridDelegate(),
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          // 3
          return ProductCard(
              id: _featuredProducts[index].id,
              image: _featuredProducts[index].thumbnail_image,
              name: _featuredProducts[index].name,
              main_price: _featuredProducts[index].main_price,
              stroked_price: _featuredProducts[index].stroked_price,
              has_discount: _featuredProducts[index].has_discount);
        },
      );
    } else {
      return Container(
          height: 100,
          child: Center(
              child: Text(
                  AppLocalizations.of(context)!
                      .seller_details_screen_no_featured_porducts,
                  style: TextStyle(color: MyTheme.font_grey))));
    }
  }

  buildCarouselSlider(context) {
    if (_shopDetails == null) {
      return ShimmerHelper().buildBasicShimmer(
        height: 190.0,
      );
    } else if (_carouselImageList.length > 0) {
      return CarouselSlider(
        options: CarouselOptions(
            aspectRatio: 3.2,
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
              if (!mounted) return;
              setState(() {
                _current_slider = index;
              });
            }),
        items: _carouselImageList.map((i) {
          return Builder(
            builder: (BuildContext context) {
              return Stack(
                children: <Widget>[
                  Container(
                      width: double.infinity,
                      margin: EdgeInsets.symmetric(horizontal: 5.0),
                      child: ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                          child: AppNetworkImage(
                            placeholder: 'assets/placeholder_rectangle.png',
                            image: AppConfig.BASE_PATH + i.toString(),
                            fit: BoxFit.fill,
                          ))),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_carouselImageList.length,
                          (index) {
                        return Container(
                          width: 7.0,
                          height: 7.0,
                          margin: EdgeInsets.symmetric(
                              vertical: 10.0, horizontal: 4.0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _current_slider == index
                                ? MyTheme.white
                                : Color.fromRGBO(112, 112, 112, .3),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              );
            },
          );
        }).toList(),
      );
    } else {
      return Container();
    }
  }

  BottomAppBar buildBottomAppBar(BuildContext context) {
    return BottomAppBar(
      child: Container(
        color: Colors.transparent,
        height: 50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _shopDetails != null
                ? buildShowProductsButton(context)
                : Container()
          ],
        ),
      ),
    );
  }

  buildShowProductsButton(BuildContext context) {
    return MaterialButton(
        minWidth: MediaQuery.of(context).size.width,
      height: 50,
      color: MyTheme.accent_color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0.0),
      ),
      child: Text(
        AppLocalizations.of(context)!
            .seller_details_screen_btn_view_all_products,
        style: TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      onPressed: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return SellerProducts(
            id: _shopDetails?.id,
            shop_name: _shopDetails?.name ?? '',
          );
        }));
      },
    );
  }

  buildTopSellingProductList() {
    if (_topFailed) {
      return LoadErrorView(
        compact: true,
        onRetry: () => _retrySection(() {
          _topFailed = false;
          _topProductInit = false;
        }, fetchTopProducts),
      );
    }
    if (_topProductInit == false && _topProducts.length == 0) {
      return Column(
        children: [
          Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                height: 75.0,
              )),
          Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                height: 75.0,
              )),
          Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                height: 75.0,
              )),
        ],
      );
    } else if (_topProducts.length > 0) {
      return SingleChildScrollView(
        child: ListView.builder(
          itemCount: _topProducts.length,
          scrollDirection: Axis.vertical,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 3.0),
              child: ListProductCard(
                  id: _topProducts[index].id,
                  image: _topProducts[index].thumbnail_image,
                  name: _topProducts[index].name,
                  main_price: _topProducts[index].main_price,
                  stroked_price: _topProducts[index].stroked_price,
                  has_discount: _topProducts[index].has_discount),
            );
          },
        ),
      );
    } else {
      return Container(
          height: 100,
          child: Center(
              child: Text(
                  AppLocalizations.of(context)!
                      .seller_details_screen_no_top_selling_products,
                  style: TextStyle(color: MyTheme.font_grey))));
    }
  }

  buildNewArrivalList() {
    if (_newArrivalFailed) {
      return Padding(
        padding: const EdgeInsets.only(right: 8.0),
        child: LoadErrorView(
          compact: true,
          onRetry: () => _retrySection(() {
            _newArrivalFailed = false;
            _newArrivalProductInit = false;
          }, fetchNewArrivalProducts),
        ),
      );
    }
    if (_newArrivalProductInit == false && _newArrivalProducts.length == 0) {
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
    } else if (_newArrivalProducts.length > 0) {
      return SingleChildScrollView(
        child: SizedBox(
          height: 175,
          child: ListView.builder(
            itemCount: _newArrivalProducts.length,
            scrollDirection: Axis.horizontal,
            itemExtent: 120,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 3.0),
                child: MiniProductCard(
                  id: _newArrivalProducts[index].id,
                  image: _newArrivalProducts[index].thumbnail_image,
                  name: _newArrivalProducts[index].name,
                  main_price: _newArrivalProducts[index].main_price,
                  stroked_price: _newArrivalProducts[index].stroked_price,
                  has_discount: _newArrivalProducts[index].has_discount,
                ),
              );
            },
          ),
        ),
      );
    } else {
      return Container(
          height: 100,
          child: Center(
              child: Text(
            AppLocalizations.of(context)!.seller_details_screen_no_new_arrival,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    }
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      toolbarHeight: 75,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Container(
        child: SizedBox(
            width: double.infinity,
            child: _shopDetails != null
                ? buildAppbarShopDetails()
                : _shopFailed
                    ? const SizedBox.shrink()
                    : Row(
                    children: [
                      ShimmerHelper()
                          .buildBasicShimmer(height: 60.0, width: 60.0),
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShimmerHelper()
                                .buildBasicShimmer(height: 25.0, width: 150.0),
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: ShimmerHelper().buildBasicShimmer(
                                  height: 20.0, width: 100.0),
                            ),
                          ],
                        ),
                      )
                    ],
                  )),
      ),
      elevation: 0.0,
      titleSpacing: 0,
      actions: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 0.0),
          child: IconButton(
            icon: Icon(Icons.location_on, color: MyTheme.dark_grey),
            onPressed: () {
              if (_shopDetails == null) return;
              showDialog(
                  context: context,
                  builder: (_) => Directionality(
                        textDirection: app_language_rtl.$
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        child: AlertDialog(
                          contentPadding: EdgeInsets.only(
                              top: 16.0, left: 2.0, right: 2.0, bottom: 2.0),
                          content: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8.0, horizontal: 16.0),
                            child: Text(
                              (_shopDetails?.address ?? '').toString(),
                              maxLines: 3,
                              style: TextStyle(
                                  color: MyTheme.font_grey, fontSize: 14),
                            ),
                          ),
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
                      ));
            },
          ),
        ),
      ],
    );
  }

  buildAppbarShopDetails() {
    return Row(mainAxisAlignment: MainAxisAlignment.start, children: <Widget>[
      Container(
        width: 60,
        height: 60,
        margin: EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border:
              Border.all(color: Color.fromRGBO(112, 112, 112, .3), width: .5),
          //shape: BoxShape.rectangle,
        ),
        child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: AppNetworkImage(
              placeholder: 'assets/placeholder.png',
              image: AppConfig.BASE_PATH + (_shopDetails.logo ?? '').toString(),
              fit: BoxFit.cover,
            )),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Text(
                (_shopDetails.name ?? '').toString(),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
                style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 14,
                    height: 1.6,
                    fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: buildRatingWithCountRow(),
            ),
          ],
        ),
      ),
    ]);
  }

  Row buildRatingWithCountRow() {
    return Row(
      children: [
        RatingBar(
          itemSize: 14.0,
          ignoreGestures: true,
          initialRating:
              (double.tryParse('${_shopDetails?.rating}') ?? 0).clamp(0, 5),
          direction: Axis.horizontal,
          allowHalfRating: true,
          itemCount: 5,
          ratingWidget: RatingWidget(
            full: Icon(Icons.star, color: Colors.amber),
            half: Icon(Icons.star, color: Colors.amber),
            empty: Icon(Icons.star, color: Color.fromRGBO(224, 224, 225, 1)),
          ),
          itemPadding: EdgeInsets.only(right: 4.0),
          onRatingUpdate: (rating) {},
        ),
      ],
    );
  }
}
