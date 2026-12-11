import 'package:active_ecommerce_flutter/ui_elements/app_network_image.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:flutter_countdown_timer/index.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/screens/flash_deal_products.dart';
import 'package:active_ecommerce_flutter/repositories/flash_deal_repository.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shimmer/shimmer.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';

class FlashDealList extends StatefulWidget {
  @override
  _FlashDealListState createState() => _FlashDealListState();
}

class _FlashDealListState extends State<FlashDealList> {
  /// One countdown controller per deal, created once and disposed with the
  /// screen (they used to be re-created on every rebuild and never disposed).
  final Map<int, CountdownTimerController> _timers = {};
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadDeals();
  }

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.dispose();
    }
    super.dispose();
  }

  Future<List<dynamic>> _loadDeals() async {
    final response = await FlashDealRepository().getFlashDeals();
    return List<dynamic>.from(response.flash_deals ?? []);
  }

  Future<void> _reload() {
    final future = _loadDeals();
    setState(() => _future = future);
    return future.then((_) {}, onError: (_) {});
  }

  DateTime convertTimeStampToDateTime(int timeStamp) {
    var dateToTimeStamp = DateTime.fromMillisecondsSinceEpoch(timeStamp * 1000);
    return dateToTimeStamp;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xfff7f8fc),
        appBar: buildAppBar(context),
        body: RefreshIndicator(
          color: Colors.white,
          backgroundColor: MyTheme.accent_color,
          onRefresh: _reload,
          child: buildFlashDealList(context),
        ),
      ),
    );
  }

  Widget buildFlashDealList(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          Widget sliver;
          if (snapshot.connectionState != ConnectionState.done) {
            sliver = SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: Shimmer.fromColors(
                    baseColor: MyTheme.shimmer_base,
                    highlightColor: MyTheme.shimmer_highlighted,
                    child: Column(
                      children: [
                        Container(
                          height: 110,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 18,
                          width: 160,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 18,
                          width: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                childCount: 5,
              ),
            );
          } else if (snapshot.hasError) {
            debugPrint('Flash deals failed: ${snapshot.error}');
            sliver = SliverFillRemaining(
              hasScrollBody: false,
              child: LoadErrorView(
                title: 'Couldn’t load flash deals',
                onRetry: _reload,
              ),
            );
          } else if ((snapshot.data ?? []).isEmpty) {
            sliver = const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.flash_off_rounded,
                title: 'No flash deals right now',
                subtitle: 'New deals appear here. Pull down to refresh.',
              ),
            );
          } else {
            final deals = snapshot.data!;
            sliver = SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: buildFlashDealListItem(deals, index),
                ),
                childCount: deals.length,
              ),
            );
          }
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              sliver,
            ],
          );
        });
  }

  String timeText(String txt, {default_length = 3}) {
    var blank_zeros = default_length == 3 ? "000" : "00";
    var leading_zeros = "";
    {
      if (default_length == 3 && txt.length == 1) {
        leading_zeros = "00";
      } else if (default_length == 3 && txt.length == 2) {
        leading_zeros = "0";
      } else if (default_length == 2 && txt.length == 1) {
        leading_zeros = "0";
      }
    }

    var newtxt = (txt == "" || txt == null.toString())
        ? blank_zeros
        : txt;

    // print(txt + " " + default_length.toString());
    // print(newtxt);

    if (default_length > txt.length) {
      newtxt = leading_zeros + newtxt;
    }
    //print(newtxt);

    return newtxt;
  }

  CountdownTimerController _timerFor(int key, int? timestamp) {
    return _timers.putIfAbsent(key, () {
      // A deal without an end date counts as already ended.
      final endTime = timestamp == null
          ? DateTime.now().millisecondsSinceEpoch
          : convertTimeStampToDateTime(timestamp).millisecondsSinceEpoch;
      return CountdownTimerController(endTime: endTime);
    });
  }

  Widget buildFlashDealListItem(List<dynamic> deals, int index) {
    final deal = deals[index];
    final int key = deal.id ?? -index - 1;
    final String title = (deal.title ?? '').toString();
    final String banner = (deal.banner ?? '').toString();
    final int? date = deal.date is int ? deal.date : int.tryParse('${deal.date}');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: CountdownTimer(
        controller: _timerFor(key, date),
        widgetBuilder: (_, CurrentRemainingTime? time) {
          return GestureDetector(
            onTap: () {
              if (time == null) {
                ToastComponent.showDialog(
                    AppLocalizations.of(context)!
                        .flash_deal_list_screen_flash_deal_has_ended,
                    context,
                    gravity: ToastGravity.CENTER,
                    duration: Toast.LENGTH_LONG);
              } else {
                Navigator.push(context, MaterialPageRoute(builder: (context) {
                  return FlashDealProducts(
                    flash_deal_id: deal.id,
                    flash_deal_name: title,
                  );
                }));
              }
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xffe3e7f0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    child: SizedBox(
                      width: double.infinity,
                      height: 110,
                      child: banner.isEmpty
                          ? Image.asset('assets/placeholder_rectangle.png',
                              fit: BoxFit.cover)
                          : AppNetworkImage(
                              placeholder: 'assets/placeholder_rectangle.png',
                              image: AppConfig.BASE_PATH + banner,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: MyTheme.dark_grey,
                          fontSize: 16,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: 170,
                      child: Center(
                          child: time == null
                              ? Text(
                                  AppLocalizations.of(context)!
                                      .flash_deal_list_screen_ended,
                                  style: TextStyle(
                                      color: MyTheme.medium_grey,
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w600),
                                )
                              : buildTimerRowRow(time)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Row buildTimerRowRow(CurrentRemainingTime time) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Text(
          timeText(time.days.toString(), default_length: 3),
          style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 16.0,
              fontWeight: FontWeight.w600),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4.0, right: 4.0),
          child: Text(
            ":",
            style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 16.0,
                fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          timeText(time.hours.toString(), default_length: 2),
          style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 16.0,
              fontWeight: FontWeight.w600),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4.0, right: 4.0),
          child: Text(
            ":",
            style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 16.0,
                fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          timeText(time.min.toString(), default_length: 2),
          style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 16.0,
              fontWeight: FontWeight.w600),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4.0, right: 4.0),
          child: Text(
            ":",
            style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 16.0,
                fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          timeText(time.sec.toString(), default_length: 2),
          style: TextStyle(
              color: MyTheme.accent_color,
              fontSize: 16.0,
              fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: Icon(Icons.arrow_back, color: MyTheme.accent_color),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        AppLocalizations.of(context)!.flash_deal_list_flash_deals,
        style: TextStyle(
            fontSize: 17, color: MyTheme.accent_color, fontWeight: FontWeight.w700),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }
}
