import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:active_ecommerce_flutter/helpers/wishlist_store.dart';
import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/repositories/wishlist_repository.dart';
import 'package:active_ecommerce_flutter/screens/product_details.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class Wishlist extends StatefulWidget {
  @override
  _WishlistState createState() => _WishlistState();
}

class _WishlistState extends State<Wishlist> {
  ScrollController _mainScrollController = ScrollController();

  //init
  bool _wishlistInit = true;
  List<dynamic> _wishlistItems = [];

  @override
  void initState() {
    if (is_logged_in.$ == true) {
      fetchWishlistItems();
    }

    super.initState();
    WishlistStore.likedIds.addListener(_onWishlistChanged);
  }

  @override
  void dispose() {
    WishlistStore.likedIds.removeListener(_onWishlistChanged);
    _mainScrollController.dispose();
    super.dispose();
  }

  Set<int> _listedProductIds() => {
        for (final item in _wishlistItems)
          if (item.product?.id is int) item.product!.id as int,
      };

  /// Liked or unliked on another screen: reload so this list matches.
  void _onWishlistChanged() {
    if (!mounted || _wishlistInit) return;
    if (!setEquals(_listedProductIds(), WishlistStore.likedIds.value)) {
      reset();
      fetchWishlistItems();
    }
  }

  bool _loadFailed = false;
  int _generation = 0;

  Future<void> fetchWishlistItems() async {
    final generation = _generation;
    dynamic wishlistResponse;
    try {
      wishlistResponse = await WishListRepository().getUserWishlist();
    } catch (e) {
      debugPrint('Wishlist load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    if (wishlistResponse == null) {
      _loadFailed = true;
    } else {
      _wishlistItems.addAll(wishlistResponse.wishlist_items ?? []);
      // This list is the freshest copy: share it with every screen.
      WishlistStore.likedIds.value = _listedProductIds();
    }
    _wishlistInit = false;
    setState(() {});
  }

  reset() {
    _generation++;
    _loadFailed = false;
    _wishlistInit = true;
    _wishlistItems.clear();
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    if (is_logged_in.$ != true) return;
    reset();
    await fetchWishlistItems();
  }

  // Id of the wishlist item being removed, so its button can show a spinner.
  dynamic _removingWishlistId;

  Future<void> _onPressRemove(index) async {
    if (_removingWishlistId != null) return;
    var wishlist_id = _wishlistItems[index].id;
    final productId = _wishlistItems[index].product?.id;
    setState(() => _removingWishlistId = wishlist_id);

    dynamic wishlistDeleteResponse;
    try {
      wishlistDeleteResponse =
          await WishListRepository().delete(wishlist_id: wishlist_id);
    } catch (e) {
      debugPrint('Wishlist remove failed: $e');
    } finally {
      if (mounted) setState(() => _removingWishlistId = null);
    }
    if (!mounted) return;

    if (wishlistDeleteResponse == null) {
      ToastComponent.showDialog(
          'Could not remove the item. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    // Remove from the list only once the server confirmed it.
    if (wishlistDeleteResponse.result == true) {
      setState(() =>
          _wishlistItems.removeWhere((item) => item.id == wishlist_id));
      WishlistStore.set(productId, false);
      ToastComponent.showDialog(
          wishlistDeleteResponse.message ?? 'Removed from wishlist', context,
          gravity: ToastGravity.TOP, duration: Toast.LENGTH_SHORT);
    } else if (wishlistDeleteResponse.message != null) {
      ToastComponent.showDialog(wishlistDeleteResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
          backgroundColor: MyTheme.soft_accent_color,
          appBar: buildAppBar(context),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              slivers: [buildWishlist()],
            ),
          )),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        AppLocalizations.of(context)!.wishlist_screen_my_wishlist,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.accent_color,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildWishlist() {
    if (is_logged_in.$ == false) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          centered: true,
          icon: Icons.favorite_border_rounded,
          title: AppLocalizations.of(context)!.wishlist_screen_login_warning,
        ),
      );
    } else if (_wishlistInit == true && _wishlistItems.length == 0) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 2.h),
          child: ShimmerHelper().buildListShimmer(item_count: 5),
        ),
      );
    } else if (_wishlistItems.length > 0) {
      return SliverPadding(
        padding: EdgeInsets.fromLTRB(4.w, 1.5.h, 4.w, 2.5.h),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: EdgeInsets.only(bottom: 1.4.h),
              child: buildWishListItem(index),
            ),
            childCount: _wishlistItems.length,
          ),
        ),
      );
    } else if (_loadFailed) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: LoadErrorView(
          centered: true,
          title: 'Couldn’t load your wishlist',
          onRetry: _onPageRefresh,
        ),
      );
    } else {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          centered: true,
          icon: Icons.favorite_border_rounded,
          title: AppLocalizations.of(context)!.common_no_item_is_available,
          subtitle: 'Save products here to find them quickly later.',
        ),
      );
    }
  }

  Widget buildWishListItem(int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return ProductDetails(
            id: _wishlistItems[index].product?.id,
          );
        }));
      },
      child: Container(
        padding: EdgeInsets.all(3.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MyTheme.accent_color.withOpacity(.12)),
          boxShadow: [
            BoxShadow(
              color: MyTheme.accent_color.withOpacity(.04),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Container(
                width: 25.w,
                height: 25.w,
                color: const Color(0xfff5f7fc),
                padding: EdgeInsets.all(1.5.w),
                child: AppNetworkImage(
                  placeholder: 'assets/placeholder.png',
                  image: AppConfig.BASE_PATH +
                      (_wishlistItems[index].product?.thumbnail_image ?? ""),
                  fit: BoxFit.contain,
                  imageErrorBuilder: (_, __, ___) => Icon(
                    Icons.inventory_2_outlined,
                    color: MyTheme.medium_grey,
                    size: 10.w,
                  ),
                ),
              ),
            ),
            SizedBox(width: 3.5.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _wishlistItems[index].product?.name ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 16.sp,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    _wishlistItems[index].product?.base_price ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 1.w),
            Material(
              color: const Color(0xffffeeee),
              shape: const CircleBorder(),
              child: IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: AppLocalizations.of(context)!.cart_screen_sure_remove_item,
                icon: _removingWishlistId == _wishlistItems[index].id
                    ? const ButtonLoader(color: Color(0xffd64545), size: 18)
                    : const Icon(Icons.delete_outline_rounded,
                        color: Color(0xffd64545)),
                onPressed: _removingWishlistId != null
                    ? null
                    : () => _onPressRemove(index),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
