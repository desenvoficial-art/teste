import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

import 'barcode_scanner_page.dart';
import 'config.dart';
import 'download_service.dart';
import 'pdf_viewer_page.dart';

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  static const String _desktopViewportScript = '''
(function() {
  var attempts = 0;
  function apply() {
    var head = document.head || document.getElementsByTagName('head')[0];
    if (!head) {
      if (attempts++ < 40) {
        setTimeout(apply, 25);
      }
      return;
    }
    var meta = document.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = document.createElement('meta');
      meta.setAttribute('name', 'viewport');
      head.appendChild(meta);
    }
    meta.setAttribute('content', 'width=1280, user-scalable=yes');
  }
  apply();
})();
''';

  static const String _tokenCaptureScript = '''
(function() {
  try {
    var hash = window.location.hash || '';
    var search = window.location.search || '';
    var hashQuery = hash.charAt(0) === '#' ? hash.substring(1) : hash;
    var token = null;
    if (hashQuery) {
      try {
        var params = new URLSearchParams(hashQuery);
        token = params.get('token') || params.get('newToken');
      } catch (e) {}
      if (!token) {
        var match = hashQuery.match(/(?:^|[?&])(?:token|newToken)=([^&]+)/);
        if (match) {
          try { token = decodeURIComponent(match[1]); } catch (e) { token = match[1]; }
        }
      }
    }
    if (!token && search) {
      try {
        var searchParams = new URLSearchParams(search);
        token = searchParams.get('token') || searchParams.get('newToken');
      } catch (e) {}
    }
    if (token) {
      if (token.indexOf('Bearer ') === 0) {
        token = token.substring(7).trim();
      }
      if (token.length > 50) {
        sessionStorage.setItem('token', token);
      }
    }
  } catch (e) {}
})();
''';

  InAppWebViewController? _controller;
  String _title = AppConfig.appTitle;
  bool _loading = true;
  bool _viewportInjected = false;
  bool _waitingLoginRedirect = true;
  bool _finishingLogin = false;
  String? _capturedToken;
  String? _lastMainUrl;
  Timer? _tokenRetryTimer;
  int _tokenRetryAttempts = 0;
  int _progress = 0;
  final Map<String, BlobBuffer> _blobBuffers = {};

  late final PullToRefreshController _pullToRefreshController =
      PullToRefreshController(
        settings: PullToRefreshSettings(
          color: AppConfig.fabColor,
          backgroundColor: Colors.white,
        ),
        onRefresh: () async {
          if (Platform.isAndroid) {
            await _controller?.reload();
            await _pullToRefreshController.endRefreshing();
          }
        },
      );

  String? _extractTokenFromUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return null;

    String? token =
        uri.queryParameters['token'] ?? uri.queryParameters['newToken'];
    if (token == null && uri.fragment.isNotEmpty) {
      final fragment = uri.fragment;
      final queryIndex = fragment.indexOf('?');
      final queryPart = queryIndex >= 0
          ? fragment.substring(queryIndex + 1)
          : fragment;
      if (queryPart.isNotEmpty) {
        try {
          final params = Uri.splitQueryString(queryPart);
          token = params['token'] ?? params['newToken'];
        } catch (_) {}
      }
      if (token == null) {
        final match = RegExp(
          r'(?:^|[?&])(?:newToken|token)=([^&]+)',
        ).firstMatch(fragment);
        if (match != null) {
          token = _decode(match.group(1)!);
        }
      }
    }
    if (token == null) {
      final match = RegExp(
        r'[?#&](?:newToken|token)=([^&]+)',
      ).firstMatch(rawUrl);
      if (match != null) {
        token = _decode(match.group(1)!);
      }
    }

    token = token?.trim();
    if (token != null && token.toLowerCase().startsWith('bearer ')) {
      token = token.substring(7).trim();
    }
    if (token == null || token.length <= 50) return null;
    return token;
  }

  String _decode(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  void _captureTokenFromUrl(String? rawUrl) {
    final token = _extractTokenFromUrl(rawUrl);
    if (token == null) return;
    _capturedToken = token;
    _tokenRetryAttempts = 0;
  }

  String _cleanJsString(dynamic result) {
    if (result == null) return '';
    var text = result.toString().trim();
    if (text == 'null' || text == 'undefined') return '';
    if (text.length >= 2 && text.startsWith('"') && text.endsWith('"')) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is String) return decoded.trim();
      } catch (_) {
        text = text.substring(1, text.length - 1);
      }
    }
    return text.replaceAll('"', '').trim();
  }

  Future<String?> _readStoredToken(InAppWebViewController controller) async {
    try {
      final result = await controller.evaluateJavascript(
        source:
            "(()=>{try{return sessionStorage.getItem('token')||sessionStorage.getItem('newToken')||localStorage.getItem('token')||localStorage.getItem('newToken')||'';}catch(e){return '';}})()",
      );
      final value = _cleanJsString(result);
      if (value.length > 50) return value;
    } catch (_) {}

    try {
      final result = await controller.evaluateJavascript(
        source:
            "(()=>{try{return document.cookie||'';}catch(e){return '';}})()",
      );
      final cookies = _cleanJsString(result);
      for (final part in cookies.split(';')) {
        final index = part.indexOf('=');
        if (index <= 0) continue;
        final name = part.substring(0, index).trim();
        final value = part.substring(index + 1).trim();
        if ((name == 'newToken' || name == 'token' || name == 'rc-newToken') &&
            value.length > 50) {
          return value;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<bool> _storeTokenInSession(
    InAppWebViewController controller,
    String token,
  ) async {
    final jsToken = jsonEncode(token);
    try {
      final result = await controller.evaluateJavascript(
        source:
            "(()=>{try{sessionStorage.setItem('token',$jsToken);return sessionStorage.getItem('token')||'';}catch(e){return '';}})()",
      );
      return _cleanJsString(result) == token;
    } catch (_) {
      return false;
    }
  }

  void _noteNavigation(String? rawUrl) {
    if (rawUrl == null) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    if (uri.host.toLowerCase() != 'minhaloja.americanas.io') return;
    _lastMainUrl = rawUrl;
    final path = uri.path.toLowerCase();
    if (path == AppConfig.loginPath ||
        path.startsWith('${AppConfig.loginPath}/')) {
      _waitingLoginRedirect = true;
      _tokenRetryTimer?.cancel();
      _tokenRetryAttempts = 0;
    }
  }

  void _scheduleTokenRetry(InAppWebViewController controller) {
    if (_tokenRetryAttempts >= 20) return;
    _tokenRetryAttempts++;
    _tokenRetryTimer?.cancel();
    _tokenRetryTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted || !_waitingLoginRedirect || _finishingLogin) return;
      unawaited(_tryFinishLogin(controller, _lastMainUrl));
    });
  }

  Future<void> _tryFinishLogin(
    InAppWebViewController controller,
    String? rawUrl,
  ) async {
    if (_finishingLogin || !_waitingLoginRedirect || rawUrl == null) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    if (uri.host.toLowerCase() != 'minhaloja.americanas.io') return;

    final path = uri.path.toLowerCase();
    if (path == AppConfig.loginPath ||
        path.startsWith('${AppConfig.loginPath}/')) {
      _waitingLoginRedirect = true;
      return;
    }

    _captureTokenFromUrl(rawUrl);
    final pathIsTarget = path == AppConfig.singleTagsPath.toLowerCase();
    var token = _capturedToken ?? await _readStoredToken(controller);
    if (token == null) {
      _scheduleTokenRetry(controller);
      return;
    }

    _capturedToken = token;
    _finishingLogin = true;
    _tokenRetryTimer?.cancel();
    final stored = await _storeTokenInSession(controller, token);
    if (!mounted) return;
    if (!stored) {
      _finishingLogin = false;
      _scheduleTokenRetry(controller);
      return;
    }

    _waitingLoginRedirect = false;
    _tokenRetryAttempts = 0;
    if (!pathIsTarget) {
      await controller.loadUrl(
        urlRequest: URLRequest(url: WebUri(AppConfig.websiteUrl)),
      );
    }
    _finishingLogin = false;
  }

  @override
  void dispose() {
    _tokenRetryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        final controller = _controller;
        if (controller != null && await controller.canGoBack()) {
          await controller.goBack();
        } else {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: AppConfig.toolbarColor,
          foregroundColor: Colors.black,
          elevation: 0,
          title: Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis),
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          bottom: _loading
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(
                    value: _progress <= 0 ? null : _progress / 100,
                    color: AppConfig.fabColor,
                    backgroundColor: Colors.white,
                  ),
                )
              : null,
        ),
        floatingActionButton: AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: FloatingActionButton(
            backgroundColor: Colors.white,
            foregroundColor: AppConfig.fabColor,
            onPressed: _openScanner,
            child: const Icon(Icons.qr_code_scanner, color: AppConfig.fabColor),
          ),
        ),
        body: InAppWebView(
          key: const ValueKey('precificacaoWebView'),
          initialUrlRequest: URLRequest(url: WebUri(AppConfig.ssoUrl)),
          initialSettings: AppConfig.webViewSettings(),
          initialUserScripts: UnmodifiableListView([
            UserScript(
              source: _tokenCaptureScript,
              injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
              forMainFrameOnly: true,
            ),
          ]),
          pullToRefreshController: _pullToRefreshController,
          onWebViewCreated: (controller) {
            _controller = controller;
            controller.addJavaScriptHandler(
              handlerName: 'blobDownload',
              callback: (args) {
                if (args.length < 4) {
                  return;
                }
                final id = args[0].toString();
                final chunk = args[1] as String? ?? "";
                final isLast = args[2] == true;
                final mime = (args.length > 3 ? (args[3] as String? ?? "") : "")
                    .toLowerCase();
                final buffer = _blobBuffers[id];
                if (buffer == null) {
                  return;
                }
                buffer.base64.write(chunk);
                if (isLast) {
                  _blobBuffers.remove(id);
                  _handleCompletedBlob(buffer, mime);
                }
              },
            );
          },
          onLoadStart: (controller, url) {
            _viewportInjected = false;
            final rawUrl = url?.toString();
            _captureTokenFromUrl(rawUrl);
            _noteNavigation(rawUrl);
            if (!mounted) return;
            setState(() {
              _progress = 0;
              _loading = true;
            });
          },
          onLoadStop: (controller, url) async {
            await _pullToRefreshController.endRefreshing();
            final rawUrl = url?.toString();
            _captureTokenFromUrl(rawUrl);
            _noteNavigation(rawUrl);
            await _tryFinishLogin(controller, rawUrl);
          },
          onUpdateVisitedHistory: (controller, url, isReload) {
            final rawUrl = url?.toString();
            _captureTokenFromUrl(rawUrl);
            _noteNavigation(rawUrl);
            unawaited(_tryFinishLogin(controller, rawUrl));
          },
          onProgressChanged: (controller, progress) async {
            if (AppConfig.desktopMode && !_viewportInjected && progress >= 20) {
              _viewportInjected = true;
              try {
                await controller.evaluateJavascript(
                  source: _desktopViewportScript,
                );
              } catch (_) {
                _viewportInjected = false;
              }
            }

            final loading = progress < 100;
            final changedEnough =
                progress == 100 ||
                progress == 0 ||
                (progress - _progress).abs() >= 5 ||
                loading != _loading;
            if (changedEnough && mounted) {
              setState(() {
                _progress = progress;
                _loading = loading;
              });
            }
            if (progress >= 100) {
              _pullToRefreshController.endRefreshing();
            }
          },
          onTitleChanged: (controller, title) {
            final value = title?.trim();
            if (value != null && value.isNotEmpty) {
              setState(() => _title = value);
            }
          },
          shouldOverrideUrlLoading: (controller, action) async {
            final uri = action.request.url;
            if (uri == null) {
              return NavigationActionPolicy.ALLOW;
            }
            final rawUrl = uri.toString();
            _captureTokenFromUrl(rawUrl);
            _noteNavigation(rawUrl);
            final scheme = uri.scheme.toLowerCase();
            if (_isPdfUrl(uri.toString())) {
              await _openPdf(uri.toString());
              return NavigationActionPolicy.CANCEL;
            }
            if (scheme == "blob") {
              await _startBlobDownload(uri.toString());
              return NavigationActionPolicy.CANCEL;
            }
            if (scheme != "http" && scheme != "https") {
              await _openExternal(uri.toString());
              return NavigationActionPolicy.CANCEL;
            }
            final host = uri.host.toLowerCase();
            final allowed = AppConfig.allowedDomains.any(
              (domain) => host == domain || host.endsWith(".$domain"),
            );
            if (!allowed) {
              await _openExternal(uri.toString());
              return NavigationActionPolicy.CANCEL;
            }
            return NavigationActionPolicy.ALLOW;
          },
          onDownloadStartRequest: (controller, request) async {
            final url = request.url.toString();
            final fileName = request.suggestedFilename ?? "";
            final mimeType = request.mimeType ?? "";
            final isPdf =
                mimeType.toLowerCase().contains("pdf") ||
                fileName.toLowerCase().endsWith(".pdf") ||
                _isPdfUrl(url);
            if (isPdf) {
              await _openPdf(
                url,
                userAgent: request.userAgent,
                fileName: fileName.isNotEmpty ? fileName : null,
              );
              return;
            }
            await DownloadService.handle(context, controller, request);
          },
        ),
      ),
    );
  }

  bool _isPdfUrl(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? "";
    return path.endsWith(".pdf");
  }

  String _fileNameFromUrl(String url) {
    try {
      final segments = Uri.parse(url).pathSegments;
      if (segments.isNotEmpty && segments.last.isNotEmpty) {
        return Uri.decodeComponent(segments.last);
      }
    } catch (_) {}
    return "documento.pdf";
  }

  Future<void> _openPdf(
    String url, {
    String? userAgent,
    String? fileName,
  }) async {
    final scheme = Uri.tryParse(url)?.scheme.toLowerCase() ?? "";
    if (scheme == "blob") {
      await _startBlobDownload(url, fileName: fileName);
      return;
    }
    if (scheme == "data") {
      await _openDataPdf(url, fileName);
      return;
    }
    final cookies = await CookieManager.instance().getCookies(
      url: WebUri(url),
      webViewController: _controller,
    );
    final cookie = cookies
        .map((item) => "${item.name}=${item.value ?? ''}")
        .join("; ");
    final referer = (await _controller?.getUrl())?.toString();
    if (!mounted) {
      return;
    }
    final title = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : _fileNameFromUrl(url);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewerPage(
          remoteUrl: url,
          title: title,
          userAgent:
              userAgent ??
              (AppConfig.desktopMode ? AppConfig.desktopUserAgent : null),
          cookie: cookie.isEmpty ? null : cookie,
          referer: referer,
        ),
      ),
    );
  }

  Future<void> _openExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      return;
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openScanner() async {
    final value = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const BarcodeScannerPage(),
        fullscreenDialog: true,
      ),
    );
    if (value == null || value.trim().isEmpty) {
      return;
    }
    await _controller?.evaluateJavascript(
      source: _buildFillScript(value.trim()),
    );
  }

  Future<void> _startBlobDownload(String blobUrl, {String? fileName}) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final name = (fileName != null && fileName.trim().isNotEmpty)
        ? fileName.trim()
        : "download_${DateTime.now().millisecondsSinceEpoch}";
    _blobBuffers[id] = BlobBuffer(fileName: name);
    await _controller?.evaluateJavascript(
      source: _buildBlobScript(blobUrl, id),
    );
  }

  Future<void> _handleCompletedBlob(BlobBuffer buffer, String mime) async {
    if (mime.contains("pdf")) {
      try {
        final name = buffer.fileName.toLowerCase().endsWith(".pdf")
            ? buffer.fileName
            : "${buffer.fileName}.pdf";
        final file = await DownloadService.saveBase64ToTemp(
          buffer.base64.toString(),
          name,
        );
        if (!mounted) {
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfViewerPage(filePath: file.path, title: name),
          ),
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Falha ao abrir PDF: $error')));
        }
      }
      return;
    }
    await DownloadService.saveBlobBuffer(context, buffer);
  }

  Future<void> _openDataPdf(String url, String? fileName) async {
    final comma = url.indexOf(',');
    if (comma <= 0) {
      return;
    }
    final header = url.substring(0, comma).toLowerCase();
    if (!header.contains('base64')) {
      return;
    }
    try {
      final data = url.substring(comma + 1);
      final name = (fileName != null && fileName.trim().isNotEmpty)
          ? fileName.trim()
          : "documento.pdf";
      final file = await DownloadService.saveBase64ToTemp(data, name);
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(filePath: file.path, title: name),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Falha ao abrir PDF: $error')));
      }
    }
  }

  String _buildBlobScript(String blobUrl, String id) {
    final jsUrl = jsonEncode(blobUrl);
    final jsId = jsonEncode(id);
    return '''
(function(){
  var url = $jsUrl;
  var id = $jsId;
  fetch(url).then(function(r){return r.blob();}).then(function(blob){
    var reader = new FileReader();
    reader.onloadend = function(){
      try {
        var result = typeof reader.result === 'string' ? reader.result : '';
        var comma = result.indexOf(',');
        var base64 = comma >= 0 ? result.substring(comma + 1) : result;
        var chunkSize = 262144;
        var index = 0;
        function sendNext(){
          if (index >= base64.length) {
            window.flutter_inappwebview.callHandler('blobDownload', id, '', true, blob.type || '');
            return;
          }
          var chunk = base64.substring(index, index + chunkSize);
          index += chunkSize;
          var isLast = index >= base64.length;
          window.flutter_inappwebview.callHandler('blobDownload', id, chunk, isLast, blob.type || '');
          setTimeout(sendNext, 0);
        }
        sendNext();
      } catch (e) {}
    };
    reader.readAsDataURL(blob);
  }).catch(function(){});
})();
''';
  }

  String _buildFillScript(String value) {
    final jsValue = jsonEncode(value);
    final jsInput = jsonEncode(AppConfig.eanInputSelector);
    final jsButton = jsonEncode(AppConfig.searchButtonSelector);
    return '''
(function() {
  var value = $jsValue;
  var input = document.querySelector($jsInput);
  if (!input) { input = document.activeElement; }
  if (!input) { return; }
  try {
    if (document.activeElement === input) { input.blur(); }
    if (input.tagName === 'INPUT') {
      var inputSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
      inputSetter.call(input, value);
    } else if (input.tagName === 'TEXTAREA') {
      var textareaSetter = Object.getOwnPropertyDescriptor(window.HTMLTextAreaElement.prototype, 'value').set;
      textareaSetter.call(input, value);
    } else if (input.isContentEditable) {
      input.textContent = value;
    } else {
      return;
    }
    input.dispatchEvent(new Event('input', { bubbles: true }));
    input.dispatchEvent(new Event('change', { bubbles: true }));
  } catch (error) {}
  var attempts = 0;
  var timer = setInterval(function() {
    attempts++;
    var button = document.querySelector($jsButton);
    if (button && !button.disabled) {
      clearInterval(timer);
      button.click();
      return;
    }
    if (attempts >= 20) {
      clearInterval(timer);
      var enterInit = { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true, cancelable: true };
      input.dispatchEvent(new KeyboardEvent('keydown', enterInit));
      input.dispatchEvent(new KeyboardEvent('keypress', enterInit));
      input.dispatchEvent(new KeyboardEvent('keyup', enterInit));
      setTimeout(function() {
        var fallbackButton = document.querySelector($jsButton);
        if (fallbackButton && !fallbackButton.disabled) {
          fallbackButton.click();
          return;
        }
        var form = input.closest('form');
        if (form && form.requestSubmit) {
          try { form.requestSubmit(); } catch (error) {}
        }
      }, 400);
    }
  }, 150);
})();
''';
  }
}
