import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

class BlobBuffer {
  BlobBuffer({required this.fileName});

  final String fileName;
  final StringBuffer base64 = StringBuffer();
}

class DownloadService {
  static Future<Directory> _downloadDir() async {
    final base =
        await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Downloads');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String _sanitize(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    if (cleaned.isEmpty) {
      return 'download_${DateTime.now().millisecondsSinceEpoch}';
    }
    return cleaned;
  }

  static Future<String> _uniquePath(Directory dir, String fileName) async {
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot) : '';
    var candidate = fileName;
    var index = 1;
    while (await File('${dir.path}/$candidate').exists()) {
      candidate = '$base ($index)$ext';
      index++;
    }
    return '${dir.path}/$candidate';
  }

  static Future<void> handle(
    BuildContext context,
    InAppWebViewController controller,
    DownloadStartRequest request,
  ) async {
    final url = request.url.toString();
    final fileName = _sanitize(
      request.suggestedFilename ??
          'download_${DateTime.now().millisecondsSinceEpoch}',
    );
    try {
      final dir = await _downloadDir();
      final path = await _uniquePath(dir, fileName);
      final cookieList = await CookieManager.instance().getCookies(
        url: WebUri(url),
        webViewController: controller,
      );
      final cookie =
          cookieList.map((item) => '${item.name}=${item.value ?? ''}').join('; ');
      final referer = (await controller.getUrl())?.toString();
      await Dio().download(
        url,
        path,
        options: Options(
          followRedirects: true,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 60),
          headers: {
            if (request.userAgent != null && request.userAgent!.isNotEmpty)
              'User-Agent': request.userAgent,
            if (cookie.isNotEmpty) 'Cookie': cookie,
            if (referer != null) 'Referer': referer,
          },
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Salvo em $path')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha no download: $error')),
        );
      }
    }
  }

  static Future<File> downloadToTemp({
    required String url,
    String? fileName,
    String? userAgent,
    String? cookie,
    String? referer,
  }) async {
    final dir = await getTemporaryDirectory();
    final rawName = fileName?.trim();
    var safeName = (rawName == null || rawName.isEmpty)
        ? 'documento_${DateTime.now().millisecondsSinceEpoch}.pdf'
        : _sanitize(rawName);
    if (!safeName.toLowerCase().endsWith('.pdf')) {
      safeName = '$safeName.pdf';
    }
    final path = await _uniquePath(dir, safeName);
    await Dio().download(
      url,
      path,
      options: Options(
        followRedirects: true,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        headers: {
          if (userAgent != null && userAgent.isNotEmpty)
            'User-Agent': userAgent,
          if (cookie != null && cookie.isNotEmpty) 'Cookie': cookie,
          if (referer != null) 'Referer': referer,
        },
      ),
    );
    return File(path);
  }

  static Future<File> saveBase64ToTemp(
    String base64Data,
    String fileName,
  ) async {
    final dir = await getTemporaryDirectory();
    var safeName = _sanitize(fileName);
    if (!safeName.toLowerCase().endsWith('.pdf')) {
      safeName = '$safeName.pdf';
    }
    final path = await _uniquePath(dir, safeName);
    final bytes = base64Decode(base64Data);
    final file = File(path);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> saveBlobBuffer(
    BuildContext context,
    BlobBuffer buffer,
  ) async {
    try {
      final dir = await _downloadDir();
      final path = await _uniquePath(dir, _sanitize(buffer.fileName));
      final bytes = base64Decode(buffer.base64.toString());
      await File(path).writeAsBytes(bytes, flush: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Salvo em $path')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha no download: $error')),
        );
      }
    }
  }
}
