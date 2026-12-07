import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart' as webview;

enum JavascriptMode { unrestricted, disabled }

class WebViewController {
  WebViewController._(this._controller);

  final webview.WebViewController _controller;

  Future<void> loadUrl(String url) =>
      _controller.loadRequest(Uri.parse(url));

  Future<void> loadHtmlString(String html) =>
      _controller.loadHtmlString(html);

  Future<String> evaluateJavascript(String script) async =>
      (await _controller.runJavaScriptReturningResult(script)).toString();
}

class WebView extends StatefulWidget {
  const WebView({
    super.key,
    this.debuggingEnabled = false,
    this.javascriptMode = JavascriptMode.disabled,
    this.onWebViewCreated,
    this.onWebResourceError,
    this.onPageFinished,
  });

  final bool debuggingEnabled;
  final JavascriptMode javascriptMode;
  final ValueChanged<WebViewController>? onWebViewCreated;
  final ValueChanged<webview.WebResourceError>? onWebResourceError;
  final ValueChanged<String>? onPageFinished;

  @override
  State<WebView> createState() => _WebViewState();
}

class _WebViewState extends State<WebView> {
  late final webview.WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = webview.WebViewController()
      ..setJavaScriptMode(
        widget.javascriptMode == JavascriptMode.unrestricted
            ? webview.JavaScriptMode.unrestricted
            : webview.JavaScriptMode.disabled,
      )
      ..setNavigationDelegate(
        webview.NavigationDelegate(
          onPageFinished: widget.onPageFinished,
          onWebResourceError: widget.onWebResourceError,
        ),
      );
    widget.onWebViewCreated?.call(WebViewController._(_controller));
  }

  @override
  Widget build(BuildContext context) =>
      webview.WebViewWidget(controller: _controller);
}
