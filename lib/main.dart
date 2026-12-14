import 'dart:async';

import 'package:flutter/material.dart';

import 'config.dart';
import 'web_view_screen.dart';
import 'webview_preloader.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(WebViewPreloader.start());
  runApp(const PrecificacaoApp());
}

class PrecificacaoApp extends StatelessWidget {
  const PrecificacaoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: AppConfig.fabColor,
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const WebViewScreen(),
    );
  }
}
