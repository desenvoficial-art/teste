import 'dart:async';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'config.dart';

class WebViewPreloader {
  static HeadlessInAppWebView? _headless;

  static Future<void> start() async {
    if (_headless != null) return;

    final headless = HeadlessInAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(AppConfig.websiteUrl)),
      initialSettings: AppConfig.webViewSettings(),
    );
    _headless = headless;

    try {
      await headless.run();
    } catch (_) {
      if (identical(_headless, headless)) {
        _headless = null;
      }
    }
  }

  static Future<void> stop() async {
    final headless = _headless;
    if (headless == null) return;
    _headless = null;
    try {
      await headless.dispose();
    } catch (_) {}
  }
}
