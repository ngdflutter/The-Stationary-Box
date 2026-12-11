import 'package:flutter/material.dart';
import 'package:active_ecommerce_flutter/my_theme.dart';
import '../custom/legacy_webview.dart';
import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';
import '../l10n/app_localizations.dart';
import 'package:active_ecommerce_flutter/ui_elements/load_error_view.dart';


class CommonWebviewScreen extends StatefulWidget {
  String? url;
  String? page_name;

  CommonWebviewScreen({Key? key, this.url = "", this.page_name = ""})
      : super(key: key);

  @override
  _CommonWebviewScreenState createState() => _CommonWebviewScreenState();
}

class _CommonWebviewScreenState extends State<CommonWebviewScreen> {
  WebViewController? _webViewController;

  // A thin progress bar shows until the page finishes; a main-page error
  // shows a retry view instead of a blank screen.
  bool _isLoading = true;
  bool _loadFailed = false;

  void _load() {
    final url = widget.url ?? '';
    if (url.trim().isEmpty) {
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    _webViewController?.loadUrl(url).catchError((Object e) {
      debugPrint('Webview load failed: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$ ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: buildAppBar(context),
        body: buildBody(),
      ),
    );
  }

  buildBody() {
    return Stack(
      children: [
        SizedBox.expand(
          child: WebView(
            debuggingEnabled: false,
            javascriptMode: JavascriptMode.unrestricted,
            onWebViewCreated: (controller) {
              _webViewController = controller;
              // Called from the web view's initState: start after this frame.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _load();
              });
            },
            onWebResourceError: (error) {
              if (error.isForMainFrame == false || !mounted) return;
              setState(() {
                _isLoading = false;
                _loadFailed = true;
              });
            },
            onPageFinished: (page) {
              if (mounted && _isLoading) setState(() => _isLoading = false);
            },
          ),
        ),
        if (_isLoading && !_loadFailed)
          LinearProgressIndicator(
            minHeight: 3,
            color: MyTheme.accent_color,
            backgroundColor: MyTheme.soft_accent_color,
          ),
        if (_loadFailed)
          Positioned.fill(
            child: Container(
              color: Colors.white,
              child: LoadErrorView(
                centered: true,
                title: 'Couldn’t open this page',
                onRetry: _load,
              ),
            ),
          ),
      ],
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
        widget.page_name ?? '',
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }
}
