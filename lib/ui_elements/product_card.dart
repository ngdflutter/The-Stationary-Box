import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/helpers/wishlist_store.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/screens/product_details.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/repositories/wishlist_repository.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../l10n/app_localizations.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class ProductCard extends StatefulWidget {
  int? id;
  String? image;
  String? name;
  String? main_price;
  String? stroked_price;
  bool? has_discount;
  bool showWishlistButton;

  ProductCard(
      {Key? key,
      this.id,
      this.image,
      this.name,
      this.main_price,
      this.stroked_price,
      this.has_discount,
      this.showWishlistButton = false})
      : super(key: key);

  @override
  _ProductCardState createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  // Liked or not comes from the shared WishlistStore, so the heart matches
  // the product page and the Wishlist screen.
  bool get _isWishlisted => WishlistStore.contains(widget.id);
  bool _wishlistBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.showWishlistButton) WishlistStore.ensureLoaded();
  }

  Future<void> _toggleWishlist() async {
    if (_wishlistBusy) return;
    if (!is_logged_in.$) {
      ToastComponent.showDialog(
        AppLocalizations.of(context)!.common_login_warning,
        context,
        gravity: ToastGravity.CENTER,
        duration: Toast.LENGTH_LONG,
      );
      return;
    }

    setState(() => _wishlistBusy = true);
    try {
      final wasLiked = _isWishlisted;
      final response = wasLiked
          ? await WishListRepository().remove(product_id: widget.id)
          : await WishListRepository().add(product_id: widget.id);
      WishlistStore.set(widget.id, response.is_in_wishlist ?? !wasLiked);
      if (!mounted) return;
      setState(() => _wishlistBusy = false);
      if (response.message?.isNotEmpty == true) {
        ToastComponent.showDialog(
          response.message!,
          context,
          gravity: ToastGravity.BOTTOM,
          duration: Toast.LENGTH_SHORT,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _wishlistBusy = false);
      ToastComponent.showDialog(
        'Could not update wishlist. Please try again.',
        context,
        gravity: ToastGravity.BOTTOM,
        duration: Toast.LENGTH_SHORT,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return ProductDetails(
            id: widget.id,
          );
        }));
      },
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: const Color(0xffc4c9d8), width: 0.3.w),
          borderRadius: BorderRadius.circular(14.0),
        ),
        elevation: 0,
        shadowColor: Colors.transparent,
        child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 1.08,
                child: Container(
                  color: const Color(0xfff0f1f8),
                  padding: EdgeInsets.all(1.w),
                  child: AppNetworkImage(
                    placeholder: 'assets/placeholder.png',
                    image: AppConfig.BASE_PATH + (widget.image ?? ''),
                    fit: BoxFit.contain,
                    imageErrorBuilder: (context, error, stackTrace) =>
                        Image.asset('assets/placeholder.png',
                            fit: BoxFit.contain),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: const Color(0xffeef3fb),
                  padding: EdgeInsets.fromLTRB(3.w, 1.2.h, 3.w, 1.h),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      (widget.name ?? ''),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 14.sp,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: .4.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (widget.main_price ?? ''),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                                style: TextStyle(
                                  color: MyTheme.accent_color,
                                  fontSize: 15.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if ((widget.has_discount ?? false))
                                Text(
                                  (widget.stroked_price ?? ''),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                    color: MyTheme.medium_grey,
                                    fontSize: 12.sp,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (widget.showWishlistButton)
                          Material(
                            color: const Color(0xffe8eef8),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _wishlistBusy ? null : _toggleWishlist,
                              child: SizedBox(
                                width: 9.w,
                                height: 9.w,
                                child: Center(
                                  child: _wishlistBusy
                                      ? SizedBox(
                                          width: 4.w,
                                          height: 4.w,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: MyTheme.accent_color,
                                          ),
                                        )
                                      : ValueListenableBuilder<Set<int>>(
                                          valueListenable:
                                              WishlistStore.likedIds,
                                          builder: (context, _, __) => Icon(
                                            _isWishlisted
                                                ? Icons.favorite_rounded
                                                : Icons
                                                    .favorite_border_rounded,
                                            color: MyTheme.accent_color,
                                            size: 5.w,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ]),
      ),
    );
  }
}
