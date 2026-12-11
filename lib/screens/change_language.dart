import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/repositories/language_repository.dart';
import 'package:active_ecommerce_flutter/repositories/coupon_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/screens/main.dart';
import 'package:active_ecommerce_flutter/providers/locale_provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/helpers/api_client.dart' as api;
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';


class ChangeLanguage extends StatefulWidget {
  ChangeLanguage({Key? key}) : super(key: key);

  @override
  _ChangeLanguageState createState() => _ChangeLanguageState();
}

class _ChangeLanguageState extends State<ChangeLanguage> {
  var _selected_index = 0;
  ScrollController _mainScrollController = ScrollController();
  var _list = [];
  bool _isInitial = true;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    fetchList();
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  bool _loadFailed = false;
  int _generation = 0;

  Future<void> fetchList() async {
    final generation = _generation;
    dynamic languageListResponse;
    try {
      languageListResponse = await LanguageRepository().getLanguageList();
    } catch (e) {
      debugPrint('Language list load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    if (languageListResponse == null) {
      _loadFailed = true;
    } else {
      _list.addAll(languageListResponse.languages ?? []);
      for (var idx = 0; idx < _list.length; idx++) {
        if (_list[idx].code == app_language.$) _selected_index = idx;
      }
    }
    _isInitial = false;
    setState(() {});
  }

  reset() {
    _generation++;
    _loadFailed = false;
    _list.clear();
    _isInitial = true;
    _selected_index = 0;
    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    await fetchList();
  }

  onPopped(value) {
    reset();
    fetchList();
  }

  onCouponRemove() async {
    dynamic couponRemoveResponse;
    try {
      couponRemoveResponse = await CouponRepository().getCouponRemoveResponse();
    } catch (e) {
      debugPrint('Coupon remove failed: $e');
    }
    if (!mounted || couponRemoveResponse == null) return;

    if (couponRemoveResponse.result == false) {
      ToastComponent.showDialog(
          couponRemoveResponse.message ?? 'Something went wrong', context,
          gravity: ToastGravity.CENTER, duration: Toast.LENGTH_LONG);
      return;
    }
  }

  onLanguageItemTap(index) {
    if (index != _selected_index) {
      setState(() {
        _selected_index = index;
      });

      final language = _list[_selected_index];
      final String code = language.code ?? 'en';
      final String mobileCode = language.mobile_app_code ?? code;
      app_language.$ = code;
      app_language.save();
      app_mobile_language.$ = mobileCode;
      app_mobile_language.save();
      app_language_rtl.$ = language.rtl ?? false;
      app_language_rtl.save();

      // Cached catalog responses are in the old language.
      api.clearApiCache();

      Provider.of<LocaleProvider>(context, listen: false).setLocale(mobileCode);

      Navigator.push(context,
          MaterialPageRoute(builder: (context) {
            return Main(go_back: true,);
          }));
    }
  }

  @override
  Widget build(BuildContext context) {
   return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
          backgroundColor: Colors.white,
          appBar: buildAppBar(context),
          body: Stack(
            children: [
              RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: Colors.white,
                onRefresh: _onRefresh,
                displacement: 0,
                child: CustomScrollView(
                  controller: _mainScrollController,
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    SliverList(
                      delegate: SliverChildListDelegate([
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: buildLanguageMethodList(),
                        ),
                      ]),
                    )
                  ],
                ),
              ),
            ],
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
        "${AppLocalizations.of(context)!.change_language_change_language} (${app_language.$}) - (${app_mobile_language.$})",
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  buildLanguageMethodList() {
    if (_isInitial && _list.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildListShimmer(item_count: 5, item_height: 100.0));
    } else if (_list.length > 0) {
      return SingleChildScrollView(
        child: ListView.builder(
          itemCount: _list.length,
          scrollDirection: Axis.vertical,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: buildPaymentMethodItemCard(index),
            );
          },
        ),
      );
    } else if (_loadFailed) {
      return LoadErrorView(
        centered: true,
        title: 'Couldn’t load languages',
        onRetry: _onRefresh,
      );
    } else {
      return Container(
          height: 100,
          child: Center(
              child: Text(
                AppLocalizations.of(context)!.change_language_no_language_is_added,
            style: TextStyle(color: MyTheme.font_grey),
          )));
    }
  }

  GestureDetector buildPaymentMethodItemCard(index) {
    return GestureDetector(
      onTap: () {
        onLanguageItemTap(index);
      },
      child: Stack(
        children: [
          Card(
            shape: RoundedRectangleBorder(
              side: _selected_index == index
                  ? BorderSide(color: MyTheme.accent_color, width: 2.0)
                  : BorderSide(color: MyTheme.light_grey, width: 1.0),
              borderRadius: BorderRadius.circular(8.0),
            ),
            elevation: 0.0,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  Container(
                      width: 50,
                      height: 50,
                      child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child:
                              /*Image.asset(
                          _list[index].image,
                          fit: BoxFit.fitWidth,
                        ),*/
                              AppNetworkImage(
                            placeholder: 'assets/placeholder.png',
                            image: _list[index].image ?? "",
                            fit: BoxFit.fitWidth,
                          ))),
                  Container(
                    width: 150,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(left: 8.0),
                          child: Text(
                            "${_list[index].name} - ${_list[index].code} - ${_list[index].mobile_app_code}",
                            textAlign: TextAlign.left,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            style: TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 14,
                                height: 1.6,
                                fontWeight: FontWeight.w400),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
          ),
          app_language_rtl.$ ?
          Positioned(
            left: 16,
            top: 16,
            child: buildCheckContainer(_selected_index == index),
          ): Positioned(
            right: 16,
            top: 16,
            child: buildCheckContainer(_selected_index == index),
          )
        ],
      ),
    );
  }

  Container buildCheckContainer(bool check) {
    return check
        ? Container(
            height: 16,
            width: 16,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.0), color: Colors.green),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(/*FontAwesome.check*/Icons.check, color: Colors.white, size: 10),
            ),
          )
        : Container();
  }
}
