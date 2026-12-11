import 'package:active_ecommerce_flutter/ui_elements/button_loader.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'dart:developer';

import 'package:active_ecommerce_flutter/screen_sections/newlogin.dart';
import 'package:active_ecommerce_flutter/screens/cart.dart';
import 'package:active_ecommerce_flutter/screens/common_webview_screen.dart';
import 'package:active_ecommerce_flutter/screens/product_reviews.dart';
import 'package:active_ecommerce_flutter/ui_elements/list_product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/mini_product_card.dart';
import 'package:active_ecommerce_flutter/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/addon_config.dart';
import 'package:carousel_slider/carousel_slider.dart';

import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:expandable/expandable.dart';
import 'dart:ui';
import 'package:flutter_html/flutter_html.dart';
import 'package:active_ecommerce_flutter/repositories/product_repository.dart';
import 'package:active_ecommerce_flutter/repositories/wishlist_repository.dart';
import 'package:active_ecommerce_flutter/repositories/cart_repository.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/helpers/color_helper.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/repositories/chat_repository.dart';
import 'package:active_ecommerce_flutter/screens/chat.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:social_share/social_share.dart';
import 'dart:async';
import 'package:active_ecommerce_flutter/screens/video_description_screen.dart';
import 'package:photo_view/photo_view.dart';
import 'package:active_ecommerce_flutter/screens/brand_products.dart';
import '../l10n/app_localizations.dart';

class ProductDetails extends StatefulWidget {
  int? id;

  ProductDetails({Key? key, this.id}) : super(key: key);

  @override
  _ProductDetailsState createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  bool _showCopied = false;
  String _appbarPriceString = ". . .";
  int _currentImage = 0;
  int stock = 1;
  ScrollController _mainScrollController = ScrollController();
  ScrollController _colorScrollController = ScrollController();
  ScrollController _variantScrollController = ScrollController();
  ScrollController _imageScrollController = ScrollController();
  TextEditingController sellerChatTitleController = TextEditingController();
  TextEditingController sellerChatMessageController = TextEditingController();

  //init values
  bool _isInWishList = false;

  // Busy states for actions that call the API, so their buttons can show a
  // spinner and ignore repeated taps.
  String? _cartAction; // "add_to_cart" or "buy_now" while in progress
  bool _isWishBusy = false;
  final ValueNotifier<bool> _isSendingMessage = ValueNotifier(false);
  var _productDetailsFetched = false;
  var _productDetails = null;
  var _productImageList = [];
  var _colorList = [];
  int _selectedColorIndex = 0;
  var _selectedChoices = [];
  var _choiceString = "";
  var _variant = "";
  var _totalPrice;
  var _singlePrice;
  var _singlePriceString;
  int _quantity = 1;
  int _stock = 0;
  int up = 1;

  List<dynamic> _relatedProducts = [];
  bool _relatedProductInit = false;
  List<dynamic> _topProducts = [];
  bool _topProductInit = false;

  @override
  void initState() {
    fetchAll();
    super.initState();
  }

  @override
  void dispose() {
    _isSendingMessage.dispose();
    _mainScrollController.dispose();
    _variantScrollController.dispose();
    _imageScrollController.dispose();
    _colorScrollController.dispose();
    super.dispose();
  }

  // Set when the product itself could not be loaded and nothing is on screen
  // yet; the page then shows "Try again" instead of shimmer that never ends.
  bool _detailsFailed = false;

  // Increases with every variant request, so a slow older response can't
  // overwrite a newer option the user has already picked.
  int _variantRequest = 0;

  // Null-safe views of the product: every field from the API is nullable, and
  // a missing one must not crash the page.
  int get _minQty {
    final m = _productDetails?.min_qty;
    return (m is int && m > 0) ? m : 1;
  }

  List get _choiceOptions =>
      (_productDetails?.choice_options as List?) ?? const [];

  int get _brandId => (_productDetails?.brand?.id as int?) ?? 0;

  String get _brandName => (_productDetails?.brand?.name ?? '').toString();

  /// Loads everything on the page. Content already on screen stays visible
  /// while it refreshes, so coming back from the cart or pulling to refresh
  /// doesn't flash the whole page back to shimmer.
  Future<void> fetchAll() {
    return Future.wait([
      fetchProductDetails(),
      if (is_logged_in.$ == true) fetchWishListCheckInfo(),
      fetchRelatedProducts(),
      fetchTopProducts(),
    ]);
  }

  void _retryAll() {
    setState(() => _detailsFailed = false);
    fetchAll();
  }

  Future<void> fetchProductDetails() async {
    try {
      final response =
          await ProductRepository().getProductDetails(id: widget.id!);
      if (!mounted) return;
      final products = response.detailed_products ?? [];
      if (products.isEmpty) {
        setState(() => _detailsFailed = true);
        return;
      }
      _productDetails = products[0];
      _detailsFailed = false;
      stock = _productDetails.current_stock ?? 0;
      sellerChatTitleController.text = (_productDetails.name ?? '').toString();
      up = 1;
      _quantity = _minQty;
      setProductDetailValues();
    } catch (e) {
      debugPrint('Product details failed: $e');
      if (!mounted) return;
      setState(() => _detailsFailed = true);
    }
  }

  Future<void> fetchRelatedProducts() async {
    try {
      final response =
          await ProductRepository().getRelatedProducts(id: widget.id!);
      if (!mounted) return;
      _relatedProducts
        ..clear()
        ..addAll(response.products ?? []);
    } catch (e) {
      debugPrint('Related products failed: $e');
    }
    if (mounted) setState(() => _relatedProductInit = true);
  }

  Future<void> fetchTopProducts() async {
    try {
      final response = await ProductRepository()
          .getTopFromThisSellerProducts(id: widget.id!);
      if (!mounted) return;
      _topProducts
        ..clear()
        ..addAll(response.products ?? []);
    } catch (e) {
      debugPrint('Top seller products failed: $e');
    }
    // This used to never call setState, so its shimmer only went away when
    // something else happened to rebuild the page.
    if (mounted) setState(() => _topProductInit = true);
  }

  setProductDetailValues() {
    if (_productDetails == null) return;
    // Rebuilt from scratch so a refresh doesn't duplicate images or options.
    _productImageList.clear();
    _selectedChoices.clear();
    _colorList.clear();

    _appbarPriceString = (_productDetails.price_high_low ?? '').toString();
    _singlePrice = _productDetails.calculable_price ?? 0;
    _singlePriceString = (_productDetails.main_price ?? '').toString();
    _stock = _productDetails.current_stock ?? 0;
    calculateTotalPrice();

    for (final photo in (_productDetails.photos ?? [])) {
      if (photo.path != null && photo.path.toString().isNotEmpty) {
        _productImageList.add(photo.path);
      }
    }
    final thumb = _productDetails.thumbnail_image;
    if (_productImageList.isEmpty &&
        thumb != null &&
        thumb.toString().isNotEmpty) {
      _productImageList.add(thumb);
    }
    if (_currentImage >= _productImageList.length) _currentImage = 0;

    for (final option in _choiceOptions) {
      final values = (option.options as List?) ?? const [];
      _selectedChoices.add(values.isNotEmpty ? values[0] : '');
    }
    for (final color in ((_productDetails.colors as List?) ?? const [])) {
      _colorList.add(color);
    }
    setChoiceString();

    if (_colorList.isNotEmpty || _choiceOptions.isNotEmpty) {
      fetchAndSetVariantWiseInfo(change_appbar_string: true);
    }
    _productDetailsFetched = true;
    if (mounted) setState(() {});
  }

  setChoiceString() {
    _choiceString = _selectedChoices.join(",").toString();
    if (mounted) setState(() {});
  }

  Future<void> fetchWishListCheckInfo() async {
    try {
      final response = await WishListRepository()
          .isProductInUserWishList(product_id: widget.id);
      if (!mounted) return;
      setState(() => _isInWishList = response.is_in_wishlist ?? false);
    } catch (e) {
      debugPrint('Wishlist check failed: $e');
    }
  }

  Future<void> addToWishList() async {
    final response = await WishListRepository().add(product_id: widget.id);
    _isInWishList = response.is_in_wishlist ?? true;
    if (mounted) setState(() {});
  }

  Future<void> removeFromWishList() async {
    final response = await WishListRepository().remove(product_id: widget.id);
    _isInWishList = response.is_in_wishlist ?? false;
    if (mounted) setState(() {});
  }

  onWishTap() {
    if (is_logged_in.$ == false) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.common_login_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }

    if (_isWishBusy) return; // previous wishlist request still running
    final wasInWishList = _isInWishList;
    setState(() {
      _isWishBusy = true;
      _isInWishList = !wasInWishList; // optimistic update
    });
    (wasInWishList ? removeFromWishList() : addToWishList())
        .catchError((e) {
      debugPrint('Wishlist update failed: $e');
      if (!mounted) return;
      setState(() => _isInWishList = wasInWishList); // roll back
      ToastComponent.showDialog(
          'Could not update your wishlist. Please try again.', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
    }).whenComplete(() {
      if (mounted) setState(() => _isWishBusy = false);
    });
  }

  Future<void> fetchAndSetVariantWiseInfo(
      {bool change_appbar_string = true}) async {
    final request = ++_variantRequest;
    final colorString = _colorList.isNotEmpty
        ? _colorList[_selectedColorIndex].toString().replaceAll("#", "")
        : "";
    try {
      final variant = await ProductRepository().getVariantWiseInfo(
          id: widget.id!, color: colorString, variants: _choiceString);
      if (!mounted || request != _variantRequest) return;

      _singlePrice = variant.price ?? _singlePrice;
      _stock = variant.stock ?? 0;
      if (_stock > 0 && _quantity > _stock) _quantity = _stock;
      _variant = variant.variant ?? '';
      _singlePriceString = variant.price_string ?? _singlePriceString;
      if (change_appbar_string) {
        _appbarPriceString = "$_variant $_singlePriceString";
      }

      // Show the photo that belongs to this option, if there is one.
      final photos = (_productDetails?.photos as List?) ?? const [];
      if ((variant.image ?? '') != '') {
        for (var i = 0; i < photos.length; i++) {
          if (photos[i].variant == _variant && i < _productImageList.length) {
            _currentImage = i;
          }
        }
      }
      calculateTotalPrice();
    } catch (e) {
      debugPrint('Variant info failed: $e');
      if (!mounted || request != _variantRequest) return;
      ToastComponent.showDialog(
          'Could not update the price for this option. Please try again.',
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
    }
  }

  Future<void> _onPageRefresh() => fetchAll();

  calculateTotalPrice() {
    if (_productDetails == null) return;
    if (_quantity == 1) _quantity = _minQty;
    final num price = _singlePrice is num
        ? _singlePrice
        : (num.tryParse('$_singlePrice') ?? 0);
    _totalPrice = price * _quantity;
    if (mounted) setState(() {});
  }

  /// 75.0 → "75", 12.5 → "12.50".
  String _formatAmount(dynamic value) {
    final num n = value is num ? value : (num.tryParse('$value') ?? 0);
    return n == n.truncate() ? n.toInt().toString() : n.toStringAsFixed(2);
  }

  _onVariantChange(_choice_options_index, value) {
    _selectedChoices[_choice_options_index] = value;
    setChoiceString();
    setState(() {});
    fetchAndSetVariantWiseInfo();
  }

  _onColorChange(index) {
    _selectedColorIndex = index;
    setState(() {});
    fetchAndSetVariantWiseInfo();
  }

  onPressAddToCart(context, snackbar) {
    print("onPressAddToCart");
    addToCart(mode: "add_to_cart", context: context, snackbar: snackbar);
  }

  onPressBuyNow(context) {
    addToCart(mode: "buy_now", context: context);
  }

  addToCart({mode, context = null, snackbar = null}) async {
    if (is_logged_in.$ == false) {
      Navigator.push(context, MaterialPageRoute(builder: (context) {
        return NewLogin();
      }));
      ToastComponent.showDialog(
          AppLocalizations.of(context)!.common_login_warning, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);

      return;
    }

    // print(widget.id);
    // print(_variant);
    // print(user_id.$);
    // print(_quantity);

    if (_cartAction != null) return; // a cart request is already running
    setState(() => _cartAction = mode);
    dynamic cartAddResponse;
    try {
      cartAddResponse = await CartRepository()
          .getCartAddResponse(widget.id!, _variant, user_id.$, _quantity);
    } catch (e) {
      debugPrint('Add to cart failed: $e');
      if (mounted) {
        setState(() => _cartAction = null);
        ToastComponent.showDialog(
            'Could not add to cart. Please try again.', context,
            gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _cartAction = null);

    if (cartAddResponse.result == false) {
      ToastComponent.showDialog(cartAddResponse.message!, context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    } else {
      if (mode == "add_to_cart") {
        if (snackbar != null && context != null) {
          //Scaffold.of(context).showSnackBar(snackbar);
          ScaffoldMessenger.of(context).showSnackBar(snackbar);
        }
        fetchAll();
      } else if (mode == 'buy_now') {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return Cart(has_bottomnav: false);
        })).then((value) {
          onPopped(value);
        });
      }
    }
  }

  onPopped(value) async {
    fetchAll();
  }

  onCopyTap(setState) {
    setState(() {
      _showCopied = true;
    });
    Timer timer = Timer(Duration(seconds: 3), () {
      setState(() {
        _showCopied = false;
      });
    });
  }

  onPressShare(context) {
    if (_productDetails == null) return null;
    return showDialog(
        context: context,
        builder: (BuildContext context) {
          return StatefulBuilder(builder: (context, StateSetter setState) {
            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(horizontal: 10),
              contentPadding: EdgeInsets.only(
                  top: 36.0, left: 36.0, right: 36.0, bottom: 2.0),
              content: Container(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: MaterialButton(
                          minWidth: 75,
                          height: 26,
                          color: Color.fromRGBO(253, 253, 253, 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              side:
                                  BorderSide(color: Colors.black, width: 1.0)),
                          child: Text(
                            AppLocalizations.of(context)!
                                .product_details_screen_copy_product_link,
                            style: TextStyle(
                              color: MyTheme.medium_grey,
                            ),
                          ),
                          onPressed: () {
                            onCopyTap(setState);
                            // SocialShare.copyToClipboard(_productDetails.link);
                          },
                        ),
                      ),
                      _showCopied
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Text(
                                AppLocalizations.of(context)!.common_copied,
                                style: TextStyle(
                                    color: MyTheme.medium_grey, fontSize: 12),
                              ),
                            )
                          : Container(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: MaterialButton(
                          minWidth: 75,
                          height: 26,
                          color: Colors.blue,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              side:
                                  BorderSide(color: Colors.black, width: 1.0)),
                          child: Text(
                            AppLocalizations.of(context)!
                                .product_details_screen_share_options,
                            style: TextStyle(color: Colors.white),
                          ),
                          onPressed: () {
                            SocialShare.shareOptions(
                                (_productDetails?.link ?? '').toString());
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Padding(
                      padding: app_language_rtl.$
                          ? EdgeInsets.only(left: 8.0)
                          : EdgeInsets.only(right: 8.0),
                      child: MaterialButton(
                        minWidth: 75,
                        height: 30,
                        color: Color.fromRGBO(253, 253, 253, 1),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(
                                color: MyTheme.font_grey, width: 1.0)),
                        child: Text(
                          "CLOSE",
                          style: TextStyle(
                            color: MyTheme.font_grey,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                    ),
                  ],
                )
              ],
            );
          });
        });
  }

  onTapSellerChat() {
    return showDialog(
        context: context,
        builder: (_) => Directionality(
              textDirection:
                  app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
              child: AlertDialog(
                insetPadding: EdgeInsets.symmetric(horizontal: 10),
                contentPadding: EdgeInsets.only(
                    top: 36.0, left: 36.0, right: 36.0, bottom: 2.0),
                content: Container(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                              AppLocalizations.of(context)!
                                  .product_details_screen_seller_chat_title,
                              style: TextStyle(
                                  color: MyTheme.font_grey, fontSize: 12)),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: Container(
                            height: 40,
                            child: TextField(
                              controller: sellerChatTitleController,
                              autofocus: false,
                              decoration: InputDecoration(
                                  hintText: AppLocalizations.of(context)!
                                      .product_details_screen_seller_chat_enter_title,
                                  hintStyle: TextStyle(
                                      fontSize: 12.0,
                                      color: MyTheme.textfield_grey),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                        color: MyTheme.textfield_grey,
                                        width: 0.5),
                                    borderRadius: const BorderRadius.all(
                                      const Radius.circular(8.0),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                        color: MyTheme.textfield_grey,
                                        width: 1.0),
                                    borderRadius: const BorderRadius.all(
                                      const Radius.circular(8.0),
                                    ),
                                  ),
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 8.0)),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                              "${AppLocalizations.of(context)!.product_details_screen_seller_chat_messasge} *",
                              style: TextStyle(
                                  color: MyTheme.font_grey, fontSize: 12)),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: Container(
                            height: 55,
                            child: TextField(
                              controller: sellerChatMessageController,
                              autofocus: false,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              decoration: InputDecoration(
                                  hintText: AppLocalizations.of(context)!
                                      .product_details_screen_seller_chat_enter_messasge,
                                  hintStyle: TextStyle(
                                      fontSize: 12.0,
                                      color: MyTheme.textfield_grey),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                        color: MyTheme.textfield_grey,
                                        width: 0.5),
                                    borderRadius: const BorderRadius.all(
                                      const Radius.circular(8.0),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderSide: BorderSide(
                                        color: MyTheme.textfield_grey,
                                        width: 1.0),
                                    borderRadius: const BorderRadius.all(
                                      const Radius.circular(8.0),
                                    ),
                                  ),
                                  contentPadding: EdgeInsets.only(
                                      right: 16.0,
                                      left: 8.0,
                                      top: 16.0,
                                      bottom: 16.0)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: MaterialButton(
                          minWidth: 75,
                          height: 30,
                          color: Color.fromRGBO(253, 253, 253, 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              side: BorderSide(
                                  color: MyTheme.light_grey, width: 1.0)),
                          child: Text(
                            AppLocalizations.of(context)!
                                .common_close_in_all_capital,
                            style: TextStyle(
                              color: MyTheme.font_grey,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                        ),
                      ),
                      SizedBox(
                        width: 1,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28.0),
                        // ValueListenableBuilder because the page's setState
                        // does not rebuild this dialog.
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _isSendingMessage,
                          builder: (context, sending, _) => MaterialButton(
                            minWidth: 75,
                            height: 30,
                            color: MyTheme.accent_color,
                            disabledColor:
                                MyTheme.accent_color.withOpacity(.85),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.0),
                                side: BorderSide(
                                    color: MyTheme.light_grey, width: 1.0)),
                            child: LoadingSwap(
                              loading: sending,
                              size: 18,
                              child: Text(
                                AppLocalizations.of(context)!
                                    .common_send_in_all_capital,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            onPressed: sending
                                ? null
                                : () {
                                    onPressSendMessage();
                                  },
                          ),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ));
  }

  onPressSendMessage() async {
    var title = sellerChatTitleController.text.toString();
    var message = sellerChatMessageController.text.toString();

    if (title == "" || message == "") {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!
              .product_details_screen_seller_chat_title_message_empty_warning,
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    if (_isSendingMessage.value) return;
    _isSendingMessage.value = true;
    dynamic conversationCreateResponse;
    try {
      conversationCreateResponse = await ChatRepository()
          .getCreateConversationResponse(
              product_id: widget.id, title: title, message: message);
    } catch (e) {
      debugPrint('Create conversation failed: $e');
      conversationCreateResponse = null;
    } finally {
      _isSendingMessage.value = false;
    }
    if (!mounted) return;

    if (conversationCreateResponse == null ||
        conversationCreateResponse.result == false) {
      ToastComponent.showDialog(
          AppLocalizations.of(context)!
              .product_details_screen_seller_chat_creation_unable_warning,
          context,
          gravity: ToastGravity.CENTER,
          duration: Toast.LENGTH_LONG);
      return;
    }

    Navigator.of(context, rootNavigator: true).pop();
    sellerChatTitleController.clear();
    sellerChatMessageController.clear();
    setState(() {});

    Navigator.push(context, MaterialPageRoute(builder: (context) {
      return Chat(
        conversation_id: conversationCreateResponse.conversation_id,
        messenger_name: conversationCreateResponse.shop_name,
        messenger_title: conversationCreateResponse.title,
        messenger_image: conversationCreateResponse.shop_logo,
      );
      ;
    })).then((value) {
      onPopped(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    final SnackBar _addedToCartSnackbar = SnackBar(
      content: Text(
        AppLocalizations.of(context)!
            .product_details_screen_snackbar_added_to_cart,
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: MyTheme.accent_color,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      action: SnackBarAction(
        label: AppLocalizations.of(context)!
            .product_details_screen_snackbar_show_cart,
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) {
            return Cart(has_bottomnav: false);
          })).then((value) {
            onPopped(value);
          });
        },
        textColor: Colors.white,
        disabledTextColor: Colors.grey,
      ),
    );

    final bool loaded = _productDetails != null;
    final bool hasVariants = loaded &&
        (_choiceOptions.length > 0 || _colorList.length > 0);

    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        // No buy buttons until the product has loaded.
        bottomNavigationBar: loaded
            ? buildBottomAppBar(context, _addedToCartSnackbar)
            : null,
        backgroundColor: MyTheme.soft_accent_color,
        appBar: buildAppBar(statusBarHeight, context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: Colors.white,
          onRefresh: _onPageRefresh,
          child: ListView(
            controller: _mainScrollController,
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.fromLTRB(4.w, 1.2.h, 4.w, 2.h),
            children: (!loaded && _detailsFailed)
                ? [
                    SizedBox(height: 10.h),
                    LoadErrorView(
                      title: 'Couldn’t load this product',
                      onRetry: _retryAll,
                    ),
                  ]
                : [
              buildProductImageSection(),
              SizedBox(height: 1.6.h),
              loaded
                  ? _buildHeaderCard()
                  : ShimmerHelper().buildBasicShimmer(height: 120.0),
              if (hasVariants) ...[
                SizedBox(height: 1.2.h),
                _buildVariantsCard(),
              ],
              if (loaded && AddonConfig.club_point_addon_installed) ...[
                SizedBox(height: 1.2.h),
                buildProductInfoCard(child: buildClubPointRow()),
              ],
              SizedBox(height: 1.2.h),
              loaded
                  ? buildProductInfoCard(
                      child: Row(
                        children: [
                          Expanded(child: buildTotalPriceRow()),
                          SizedBox(width: 3.w),
                          buildQuantityRow(),
                        ],
                      ),
                    )
                  : ShimmerHelper().buildBasicShimmer(height: 68.0),
              SizedBox(height: 1.2.h),
              loaded
                  ? buildProductInfoCard(child: buildSellerRow(context))
                  : ShimmerHelper().buildBasicShimmer(height: 50.0),
              SizedBox(height: 2.h),
              _buildSectionLabel(AppLocalizations.of(context)!
                  .product_details_screen_description),
              SizedBox(height: .8.h),
              loaded
                  ? buildProductInfoCard(child: buildExpandableDescription())
                  : ShimmerHelper().buildBasicShimmer(height: 60.0),
              SizedBox(height: 2.h),
              _buildSectionLabel(AppLocalizations.of(context)!
                  .product_details_screen_products_may_like),
              SizedBox(height: 1.h),
              buildProductsMayLikeList(),
              SizedBox(height: 2.h),
              _buildSectionLabel(AppLocalizations.of(context)!
                  .top_selling_products_screen_top_selling_products),
              SizedBox(height: 1.h),
              buildTopSellingProductList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: MyTheme.font_grey,
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildHeaderCard() {
    final bool hasDiscount = _productDetails.has_discount == true;
    final bool hasBrand = _brandId > 0;
    return buildProductInfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  (_productDetails.name ?? '').toString(),
                  style: TextStyle(
                    fontSize: 16.5.sp,
                    height: 1.3,
                    color: MyTheme.font_grey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 2.w),
              buildRatingAndWishButtonRow(),
            ],
          ),
          SizedBox(height: 1.2.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  (_singlePriceString ?? _productDetails.main_price).toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (hasDiscount) ...[
                SizedBox(width: 2.5.w),
                Padding(
                  padding: EdgeInsets.only(bottom: .5.h),
                  child: Text(
                    _productDetails.stroked_price.toString(),
                    style: TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: MyTheme.medium_grey,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 1.2.h),
          Row(
            children: [
              _buildStockPill(),
              if (hasBrand) ...[
                SizedBox(width: 2.w),
                Expanded(child: _buildBrandChip()),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStockPill() {
    final bool out = _stock <= 0;
    final bool low = !out && _stock <= 5;
    final Color c = out
        ? const Color(0xffd64545)
        : (low ? const Color(0xffe08a1e) : const Color(0xff2e9e5b));
    final String label =
        out ? 'Out of stock' : (low ? 'Only $_stock left' : 'In stock');
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: .55.h),
      decoration: BoxDecoration(
        color: c.withOpacity(.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(out ? Icons.remove_circle_outline : Icons.check_circle_outline,
              size: 15, color: c),
          SizedBox(width: 1.5.w),
          Text(label,
              style: TextStyle(
                  color: c, fontSize: 12.sp, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildBrandChip() {
    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) {
          return BrandProducts(
            id: _brandId,
            brand_name: _brandName,
          );
        }));
      },
      borderRadius: BorderRadius.circular(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              _brandName.toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 16, color: MyTheme.accent_color),
        ],
      ),
    );
  }

  Widget _buildVariantsCard() {
    final bool hasChoices = _choiceOptions.length > 0;
    final bool hasColors = _colorList.length > 0;
    return buildProductInfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasChoices) buildChoiceOptionList(),
          if (hasColors) ...[
            if (hasChoices) SizedBox(height: .4.h),
            buildColorRow(),
          ],
        ],
      ),
    );
  }

  Widget buildProductInfoCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.2.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.accent_color.withOpacity(.1)),
      ),
      child: child,
    );
  }

  Row buildSellerRow(BuildContext context) {
    //print("sl:" + AppConfig.BASE_PATH + _productDetails.shop_logo);
    return Row(
      children: [
        _productDetails.added_by == "admin"
            ? Container()
            : Padding(
                padding: app_language_rtl.$
                    ? EdgeInsets.only(left: 8.0)
                    : EdgeInsets.only(right: 8.0),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2.0),
                    border: Border.all(
                        color: Color.fromRGBO(112, 112, 112, .3), width: 0.5),
                    //shape: BoxShape.rectangle,
                  ),
                  child: AppNetworkImage(
                    placeholder: 'assets/placeholder.png',
                    image: AppConfig.BASE_PATH + (_productDetails.shop_logo ?? ''),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppLocalizations.of(context)!.product_details_screen_seller,
                  style: TextStyle(
                    color: Color.fromRGBO(153, 153, 153, 1),
                  )),
              Text(
                (_productDetails.shop_name ?? '').toString(),
                style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w600),
              )
            ],
          ),
        ),
        Spacer(),
        Container(
            child: Row(
          children: [
            InkWell(
              onTap: () {
                if (is_logged_in.$ == false) {
                  ToastComponent.showDialog("You need to log in", context,
                      gravity: ToastGravity.CENTER,
                      duration: Toast.LENGTH_LONG);
                  return;
                }

                onTapSellerChat();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Text(
                  AppLocalizations.of(context)!
                      .product_details_screen_chat_with_seller,
                  style: TextStyle(
                      decoration: TextDecoration.underline,
                      color: MyTheme.accent_color,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
            Icon(Icons.message_outlined,
                size: 18, color: MyTheme.accent_color)
          ],
        ))
      ],
    );
  }

  Widget buildTotalPriceRow() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)!.product_details_screen_total_price,
          style: TextStyle(
            color: MyTheme.medium_grey,
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: .3.h),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${_productDetails.currency_symbol ?? ''} ${_formatAmount(_totalPrice)}',
            style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildQuantityRow() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          AppLocalizations.of(context)!.product_details_screen_quantity,
          style: TextStyle(
            color: MyTheme.medium_grey,
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: .3.h),
        Container(
          height: 36,
          width: 108,
          decoration: BoxDecoration(
            color: const Color(0xffe8eef8),
            border: Border.all(
              color: MyTheme.accent_color.withOpacity(.15),
              width: 1,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              buildQuantityDownButton(),
              Text(
                _quantity.toString(),
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: MyTheme.accent_color,
                ),
              ),
              buildQuantityUpButton(),
            ],
          ),
        ),
      ],
    );
  }

  Padding buildVariantShimmers() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16.0,
        0.0,
        8.0,
        0.0,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                )
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                ),
                Padding(
                  padding: app_language_rtl.$
                      ? EdgeInsets.only(left: 8.0)
                      : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper()
                      .buildBasicShimmer(height: 30.0, width: 60),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  buildChoiceOptionList() {
    return ListView.builder(
      itemCount: _choiceOptions.length,
      scrollDirection: Axis.vertical,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: buildChoiceOpiton(_choiceOptions, index),
        );
      },
    );
  }

  buildChoiceOpiton(choice_options, choice_options_index) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              choice_options[choice_options_index].title.toString(),
              style: TextStyle(
                  color: MyTheme.medium_grey,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 42,
              child: ListView.builder(
                itemCount: choice_options[choice_options_index].options.length,
                scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return buildChoiceItem(
                      choice_options[choice_options_index].options[index],
                      choice_options_index,
                      index);
                },
              ),
            ),
          )
        ],
      ),
    );
  }

  buildChoiceItem(option, choice_options_index, index) {
    final bool selected = _selectedChoices[choice_options_index] == option;
    return Padding(
      padding: EdgeInsets.only(right: 2.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          _onVariantChange(choice_options_index, option);
        },
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          decoration: BoxDecoration(
            color: selected ? MyTheme.accent_color : Colors.white,
            border: Border.all(
                color:
                    selected ? MyTheme.accent_color : const Color(0xffd3d9e6),
                width: 1.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            option.toString(),
            style: TextStyle(
                color: selected ? Colors.white : MyTheme.font_grey,
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  buildColorRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              AppLocalizations.of(context)!.product_details_screen_color,
              style: TextStyle(
                  color: MyTheme.medium_grey,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 42,
              child: ListView.builder(
                itemCount: _colorList.length,
                scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                itemBuilder: (context, index) => buildColorItem(index),
              ),
            ),
          )
        ],
      ),
    );
  }

  buildColorItem(index) {
    final bool selected = _selectedColorIndex == index;
    return Padding(
      padding: EdgeInsets.only(right: 2.w),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          _onColorChange(index);
        },
        child: Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            border: Border.all(
                color: selected ? MyTheme.accent_color : Colors.transparent,
                width: 2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                    color: const Color.fromRGBO(222, 222, 222, 1), width: 1),
                borderRadius: BorderRadius.circular(16.0),
                color: ColorHelper.getColorFromColorCode(_colorList[index]),
              ),
              child: selected ? buildColorCheckerContainer() : Container(),
            ),
          ),
        ),
      ),
    );
  }

  buildColorCheckerContainer() {
    return Padding(
        padding: const EdgeInsets.all(3),
        child: /*Icon(FontAwesome.check, color: Colors.white, size: 16),*/
            Image.asset(
          "assets/white_tick.png",
          width: 16,
          height: 16,
        ));
  }

  Row buildClubPointRow() {
    return Row(
      children: [
        Padding(
          padding: app_language_rtl.$
              ? EdgeInsets.only(left: 8.0)
              : EdgeInsets.only(right: 8.0),
          child: Container(
            width: 75,
            child: Text(
              AppLocalizations.of(context)!.product_details_screen_club_point,
              style: TextStyle(color: Color.fromRGBO(153, 153, 153, 1)),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
              border: Border.all(color: MyTheme.golden, width: 1),
              borderRadius: BorderRadius.circular(16.0),
              color: Color.fromRGBO(253, 235, 212, 1)),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
            child: Text(
              _productDetails.earn_point.toString(),
              style: TextStyle(color: MyTheme.golden, fontSize: 12.0),
            ),
          ),
        )
      ],
    );
  }

  AppBar buildAppBar(double statusBarHeight, BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 0,
      leadingWidth: 15.w,
      leading: _circleIconButton(
          Icons.arrow_back_rounded, () => Navigator.of(context).pop()),
      actions: [
        _circleIconButton(Icons.share_outlined, () => onPressShare(context)),
        SizedBox(width: 3.w),
      ],
    );
  }

  Widget _circleIconButton(IconData icon, VoidCallback onTap) {
    return Padding(
      padding: EdgeInsets.only(left: 3.w),
      child: Material(
        color: MyTheme.soft_accent_color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: MyTheme.accent_color, size: 20),
          ),
        ),
      ),
    );
  }

  Widget buildBottomAppBar(BuildContext context, _addedToCartSnackbar) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withOpacity(.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 1.h),
          child: _stock <= 0
              ? Container(
                  height: 6.5.h,
                  decoration: BoxDecoration(
                    color: MyTheme.medium_grey.withOpacity(.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Out of Stock',
                    style: TextStyle(
                        color: MyTheme.medium_grey,
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700),
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 6.5.h,
                        child: ElevatedButton(
                          onPressed: _cartAction != null
                              ? null
                              : () => onPressAddToCart(
                                  context, _addedToCartSnackbar),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MyTheme.soft_accent_color,
                            foregroundColor: MyTheme.accent_color,
                            disabledBackgroundColor: MyTheme.soft_accent_color,
                            disabledForegroundColor:
                                MyTheme.accent_color.withOpacity(.5),
                            elevation: 0,
                            padding: EdgeInsets.symmetric(horizontal: 2.w),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                  color: MyTheme.accent_color.withOpacity(.3)),
                            ),
                            textStyle: TextStyle(
                                fontSize: 14.5.sp, fontWeight: FontWeight.w700),
                          ),
                          child: _cartAction == 'add_to_cart'
                              ? ButtonLoader(color: MyTheme.accent_color)
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.add_shopping_cart_rounded,
                                        size: 18),
                                    SizedBox(width: 2.w),
                                    Flexible(
                                      child: Text(
                                        AppLocalizations.of(context)!
                                            .product_details_screen_button_add_to_cart,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: SizedBox(
                        height: 6.5.h,
                        child: ElevatedButton(
                          onPressed: _cartAction != null
                              ? null
                              : () => onPressBuyNow(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MyTheme.accent_color,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                MyTheme.accent_color.withOpacity(.85),
                            disabledForegroundColor: Colors.white70,
                            elevation: 2,
                            padding: EdgeInsets.symmetric(horizontal: 2.w),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            textStyle: TextStyle(
                                fontSize: 14.5.sp, fontWeight: FontWeight.w700),
                          ),
                          child: _cartAction == 'buy_now'
                              ? const ButtonLoader()
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.bolt_rounded, size: 19),
                                    SizedBox(width: 2.w),
                                    Flexible(
                                      child: Text(
                                        AppLocalizations.of(context)!
                                            .product_details_screen_button_buy_now,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget buildRatingAndWishButtonRow() {
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: MyTheme.soft_accent_color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _isWishBusy ? null : onWishTap,
          child: Padding(
            padding: EdgeInsets.all(3.w),
            child: LoadingSwap(
              loading: _isWishBusy,
              color: MyTheme.accent_color,
              size: 5.w,
              child: Icon(
                _isInWishList
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: MyTheme.accent_color,
                size: 6.w,
              ),
            ),
          ),
        ),
      ),
    );
  }

  ExpandableNotifier buildExpandableDescription() {
    return ExpandableNotifier(
        child: ScrollOnExpand(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expandable(
            collapsed: Container(
                height: 50, child: Html(data: (_productDetails.description ?? '').toString())),
            expanded: Container(child: Html(data: (_productDetails.description ?? '').toString())),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Builder(
                builder: (context) {
                  var controller = ExpandableController.of(context);
                  return TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: MyTheme.font_grey,
                      padding: EdgeInsets.symmetric(
                          horizontal: 2.w, vertical: 1.h),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      !controller!.expanded
                          ? AppLocalizations.of(context)!.common_view_more
                          : AppLocalizations.of(context)!.common_show_less,
                      style: TextStyle(
                          color: MyTheme.font_grey, fontSize: 14.sp),
                    ),
                    onPressed: () {
                      controller.toggle();
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ));
  }

  buildTopSellingProductList() {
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
                      .product_details_screen_no_top_selling_product,
                  style: TextStyle(color: MyTheme.font_grey))));
    }
  }

  buildProductsMayLikeList() {
    if (_relatedProductInit == false && _relatedProducts.length == 0) {
      return Row(
        children: [
          Padding(
              padding: app_language_rtl.$
                  ? EdgeInsets.only(left: 8.0)
                  : EdgeInsets.only(right: 8.0),
              child: ShimmerHelper().buildBasicShimmer(
                  height: 120.0,
                  width: (MediaQuery.of(context).size.width - 32) / 3)),
          Padding(
              padding: app_language_rtl.$
                  ? EdgeInsets.only(left: 8.0)
                  : EdgeInsets.only(right: 8.0),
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
    } else if (_relatedProducts.length > 0) {
      return SingleChildScrollView(
        child: SizedBox(
          height: (46.w + 10.h).clamp(230.0, 340.0).toDouble(),
          child: ListView.builder(
            itemCount: _relatedProducts.length,
            scrollDirection: Axis.horizontal,
            itemExtent: 46.w,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(right: 2.w),
                child: ProductCard(
                    id: _relatedProducts[index].id,
                    image: _relatedProducts[index].thumbnail_image,
                    name: _relatedProducts[index].name,
                    main_price: _relatedProducts[index].main_price,
                    stroked_price: _relatedProducts[index].stroked_price,
                    has_discount: _relatedProducts[index].has_discount),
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
            AppLocalizations.of(context)!
                .product_details_screen_no_related_product,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    }
  }

  buildQuantityUpButton() => SizedBox(
        width: 36,
        child: IconButton(
            icon: Icon(Icons.add, size: 16, color: MyTheme.dark_grey),
            onPressed: () {
              // if (_quantity < _stock) {
              //     up++;
              // //  _quantity++;
              //   _quantity= up * _minQty;
              //   setState(() {});
              //   calculateTotalPrice();
              // }

              final next = (up + 1) * _minQty;
              // Don't let the quantity go past what is in stock.
              if (_stock > 0 && next > _stock) {
                ToastComponent.showDialog(
                    'Only $_stock available', context,
                    gravity: ToastGravity.CENTER,
                    duration: Toast.LENGTH_SHORT);
                return;
              }
              up++;
              _quantity = next;
              calculateTotalPrice();
            }),
      );

  buildQuantityDownButton() => SizedBox(
      width: 36,
      child: IconButton(
          icon: Icon(Icons.remove, size: 16, color: MyTheme.dark_grey),
          onPressed: () {
            if (up > 1) {
              up--;
              _quantity = (up * _minQty).toInt();
              setState(() {});
              calculateTotalPrice();
            }
          }));

  openPhotoDialog(BuildContext context, path) => showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            child: Container(
                child: Stack(
              children: [
                PhotoView(
                  enableRotation: true,
                  heroAttributes: const PhotoViewHeroAttributes(tag: "someTag"),
                  imageProvider: NetworkImage(path),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    decoration: ShapeDecoration(
                      color: MyTheme.medium_grey_50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(25),
                          bottomRight: Radius.circular(25),
                          topRight: Radius.circular(25),
                          topLeft: Radius.circular(25),
                        ),
                      ),
                    ),
                    width: 40,
                    height: 40,
                    child: IconButton(
                      icon: Icon(Icons.clear, color: MyTheme.white),
                      onPressed: () {
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                    ),
                  ),
                ),
              ],
            )),
          );
        },
      );

  buildProductImageSection() {
    if (_productDetails == null) {
      return ShimmerHelper().buildBasicShimmer(
          height: (MediaQuery.sizeOf(context).height * .26)
              .clamp(180.0, 280.0)
              .toDouble());
    }
    final hasImage = _productImageList.isNotEmpty;
    final imagePath = hasImage ? _productImageList[_currentImage] : null;

    return Column(
      children: [
        GestureDetector(
          onTap: hasImage
              ? () => openPhotoDialog(
                  context, AppConfig.BASE_PATH + imagePath.toString())
              : null,
          child: Container(
            width: double.infinity,
          height: (MediaQuery.sizeOf(context).height * .26)
                .clamp(180.0, 280.0)
                .toDouble(),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: MyTheme.accent_color.withOpacity(.12), width: 1),
            ),
            padding: EdgeInsets.all(3.w),
            child: hasImage
                ? AppNetworkImage(
                    placeholder: 'assets/placeholder_rectangle.png',
                    image: AppConfig.BASE_PATH + imagePath.toString(),
                    fit: BoxFit.contain,
                    imageErrorBuilder: (context, error, stackTrace) =>
                        Image.asset('assets/placeholder_rectangle.png',
                            fit: BoxFit.contain),
                  )
                : Image.asset('assets/placeholder_rectangle.png',
                    fit: BoxFit.contain),
          ),
        ),
        if (_productImageList.length > 1) ...[
          SizedBox(height: .8.h),
          SizedBox(
            height: 5.5.h,
            child: ListView.separated(
              controller: _imageScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: _productImageList.length,
              separatorBuilder: (_, __) => SizedBox(width: 2.w),
              itemBuilder: (context, index) {
                final selected = _currentImage == index;
                return GestureDetector(
                  onTap: () => setState(() => _currentImage = index),
                  child: Container(
                    width: 8.h,
                    padding: EdgeInsets.all(1.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? MyTheme.accent_color
                            : const Color(0xffc4c9d8),
                        width: selected ? 1.5 : .8,
                      ),
                    ),
                    child: AppNetworkImage(
                      placeholder: 'assets/placeholder.png',
                      image: AppConfig.BASE_PATH +
                          _productImageList[index].toString(),
                      fit: BoxFit.contain,
                      imageErrorBuilder: (context, error, stackTrace) =>
                          Image.asset('assets/placeholder.png',
                              fit: BoxFit.contain),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
