import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class AppConfig {
  static const String appTitle = 'Precificação';
  static const String baseUrl = 'https://minhaloja.americanas.io';
  static const String loginPath = '/login';
  static const String loginUrl = '$baseUrl$loginPath';
  static const String singleTagsPath =
      '/precificacao/etiquetas/imprimir-etiquetas-avulsas';
  static const String websiteUrl = '$baseUrl$singleTagsPath';

  static const Color toolbarColor = Color(0xFFFFFFFF);
  static const Color fabColor = Color(0xFFE60014);

  static const bool useMobileUserAgent = bool.fromEnvironment(
    'USE_MOBILE_UA',
    defaultValue: false,
  );

  static bool get desktopMode => !useMobileUserAgent;

  static const String desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static const String mobileUserAgent =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static String get userAgent =>
      useMobileUserAgent ? mobileUserAgent : desktopUserAgent;

  static InAppWebViewSettings webViewSettings() => InAppWebViewSettings(
    javaScriptEnabled: true,
    useShouldOverrideUrlLoading: true,
    useWideViewPort: true,
    loadWithOverviewMode: true,
    supportZoom: true,
    builtInZoomControls: true,
    displayZoomControls: false,
    thirdPartyCookiesEnabled: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    mediaPlaybackRequiresUserGesture: false,
    allowFileAccess: false,
    allowContentAccess: true,
    mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
    cacheEnabled: true,
    cacheMode: CacheMode.LOAD_CACHE_ELSE_NETWORK,
    rendererPriorityPolicy: RendererPriorityPolicy(
      rendererRequestedPriority: RendererPriority.RENDERER_PRIORITY_IMPORTANT,
      waivedWhenNotVisible: false,
    ),
    userAgent: userAgent,
  );

  static const String eanInputSelector = '[data-testid="single-tag-input-ean"]';
  static const String searchButtonSelector =
      '[data-testid="single-tag-button-search"]';

  static const List<String> allowedDomains = [
    'minhaloja.americanas.io',
    'americanas.io',
    'americanas.com.br',
    'login.windows.net',
    'login.microsoftonline.com',
    'login.microsoft.com',
    'login.live.com',
  ];
}
