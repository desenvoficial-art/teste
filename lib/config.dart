import 'package:flutter/material.dart';

class AppConfig {
  static const String appTitle = 'Precificação';
  static const String websiteUrl = 'https://minhaloja.americanas.io';

  static const Color toolbarColor = Color(0xFFFFFFFF);
  static const Color fabColor = Color(0xFFE60014);

  static const bool desktopMode = true;
  static const String desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static const String eanInputSelector =
      '[data-testid="single-tag-input-ean"]';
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
