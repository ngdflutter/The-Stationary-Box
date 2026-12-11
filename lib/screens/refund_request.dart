import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/repositories/refund_request_repository.dart';
import 'package:active_ecommerce_flutter/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_flutter/custom/toast_component.dart';
import 'package:active_ecommerce_flutter/screens/wallet.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_flutter/ui_elements/empty_state.dart';

class RefundRequest extends StatefulWidget {
  @override
  _RefundRequestState createState() => _RefundRequestState();
}

class _RefundRequestState extends State<RefundRequest> {
  ScrollController _xcrollController = ScrollController();
  List<dynamic> _list = [];
  List<dynamic> _converted_ids = [];
  bool _isInitial = true;
  int _page = 1;
  int _totalData = 0;
  bool _showLoadingContainer = false;

  // Load state: a request in flight, the last one failed, and a
  // generation number so a response arriving after a refresh is dropped.
  bool _isLoading = false;
  bool _loadFailed = false;
  int _generation = 0;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    fetchData();

    // Load the next page a little before the end of the list.
    _xcrollController.addListener(() {
      if (!_xcrollController.hasClients) return;
      final position = _xcrollController.position;
      if (position.pixels < position.maxScrollExtent - 350) return;
      if (_loadFailed || _isInitial) return;
      _loadMore();
    });
  }

  @override
  void dispose() {
    _xcrollController.dispose();
    super.dispose();
  }

  void _loadMore() {
    if (_isLoading || _list.length >= _totalData) return;
    _page++;
    setState(() {
      _loadFailed = false;
      _showLoadingContainer = true;
    });
    fetchData();
  }

  Future<void> fetchData() async {
    if (_isLoading) return;
    final generation = _generation;
    _isLoading = true;
    _loadFailed = false;
    dynamic response;
    try {
      response = await RefundRequestRepository().getRefundRequestListResponse(page: _page);
    } catch (e) {
      debugPrint('Refund requests load failed: $e');
    }
    if (!mounted || generation != _generation) return;
    _isLoading = false;
    if (response == null) {
      _loadFailed = true;
      if (_page > 1) _page--; // retry asks for the same page again
    } else {
      _list.addAll(response.refund_requests ?? []);
      _totalData = response.meta?.total ?? _list.length;
    }
    _isInitial = false;
    _showLoadingContainer = false;
    setState(() {});
  }

  reset() {
    _generation++;
    _isLoading = false;
    _loadFailed = false;
    _list.clear();
    _converted_ids.clear();
    _isInitial = true;
    _totalData = 0;
    _page = 1;
    _showLoadingContainer = false;
    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    await fetchData();
  }

  onPopped(value) async {
    reset();
    fetchData();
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
                controller: _xcrollController,
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverList(
                    delegate: SliverChildListDelegate([
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: buildList(),
                      ),
                    ]),
                  )
                ],
              ),
            ),
            Align(
                alignment: Alignment.bottomCenter,
                child: buildLoadingContainer())
          ],
        ),
      ),
    );
  }

  Widget buildLoadingContainer() {
    if (_loadFailed && _list.isNotEmpty) {
      return Container(
        width: double.infinity,
        color: Colors.white,
        child: Center(
          child: TextButton.icon(
            onPressed: _loadMore,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Couldn’t load more · Try again'),
            style: TextButton.styleFrom(foregroundColor: MyTheme.accent_color),
          ),
        ),
      );
    }
    return Container(
      height: _showLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalData == _list.length
            ? AppLocalizations.of(context)!.common_no_more_items
            : AppLocalizations.of(context)!.common_loading_more_items),
      ),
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
        AppLocalizations.of(context)!.refund_request_screen_refund_status,
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  buildList() {
    if (_isInitial && _list.length == 0) {
      return SingleChildScrollView(
          child: ShimmerHelper()
              .buildListShimmer(item_count: 10, item_height: 100.0));
    } else if (_list.length > 0) {
      return SingleChildScrollView(
        child: ListView.builder(
          itemCount: _list.length,
          scrollDirection: Axis.vertical,
          padding: EdgeInsets.all(0.0),
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return buildItemCard(index);
          },
        ),
      );
    } else if (_loadFailed) {
      return LoadErrorView(
        centered: true,
        title: 'Couldn’t load refund requests',
        onRetry: _onRefresh,
      );
    } else {
      return EmptyState(
        centered: true,
        icon: Icons.receipt_long_outlined,
        title: AppLocalizations.of(context)!.common_no_data_available,
        subtitle: 'Refund requests will appear here when you create one.',
      );
    }
  }

  buildItemCard(index) {
    return Card(
      shape: RoundedRectangleBorder(
        side: new BorderSide(color: MyTheme.light_grey, width: 1.0),
        borderRadius: BorderRadius.circular(8.0),
      ),
      elevation: 0.0,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
                width: 100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_list[index].date ?? '').toString(),
                      style: TextStyle(
                        color: MyTheme.dark_grey,
                      ),
                    ),
                    SizedBox(
                      height: 10,
                    ),
                    Text(
                      AppLocalizations.of(context)!
                          .refund_request_screen_refund_status,
                      style: TextStyle(
                        color: MyTheme.dark_grey,
                      ),
                    ),
                    Text(
                      (_list[index].refund_label ?? '').toString(),
                      style: TextStyle(
                        color: _list[index].refund_status == 1
                            ? Colors.green
                            : Colors.blue,
                      ),
                    ),
                  ],
                )),
            Spacer(),
            Container(
                width: 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      (_list[index].order_code ?? '').toString(),
                      style: TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 16,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      (_list[index].product_price ?? '').toString(),
                      style: TextStyle(
                        color: MyTheme.accent_color,
                      ),
                    ),
                    Text(
                      (_list[index].product_name ?? '').toString(),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                      ),
                    )
                  ],
                ))
          ],
        ),
      ),
    );
  }
}
