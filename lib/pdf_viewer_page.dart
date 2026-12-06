
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:url_launcher/url_launcher.dart';

import 'download_service.dart';

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({
    super.key,
    this.filePath,
    this.remoteUrl,
    this.title = 'PDF',
    this.userAgent,
    this.cookie,
    this.referer,
  });

  final String? filePath;
  final String? remoteUrl;
  final String title;
  final String? userAgent;
  final String? cookie;
  final String? referer;

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  String? _path;
  String? _error;
  int _currentPage = 0;
  int _totalPages = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    if (widget.filePath != null) {
      setState(() {
        _path = widget.filePath;
        _loading = false;
      });
      return;
    }
    try {
      debugPrint('Abrindo PDF: ${widget.remoteUrl}');
      final file = await DownloadService.downloadToTemp(
        url: widget.remoteUrl!,
        fileName: widget.title,
        userAgent: widget.userAgent,
        cookie: widget.cookie,
        referer: widget.referer,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _path = file.path;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Erro ao abrir PDF: $error');
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _retry() async {
    setState(() {
      _error = null;
      _loading = true;
      _path = null;
    });
    await _open();
  }

  Future<void> _openExternal() async {
    final remote = widget.remoteUrl;
    if (remote == null) {
      return;
    }
    final uri = Uri.tryParse(remote);
    if (uri == null) {
      return;
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_totalPages > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text('${_currentPage + 1} / $_totalPages'),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _path == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text('Não foi possível abrir o PDF.'),
              const SizedBox(height: 8),
              Text(
                _error ?? '',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (widget.remoteUrl != null) ...[
                const SizedBox(height: 16),
                Text(
                  widget.remoteUrl!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: _retry,
                    child: const Text('Tentar novamente'),
                  ),
                  if (widget.remoteUrl != null) ...[
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _openExternal,
                      child: const Text('Abrir no navegador'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    }
    return PDFView(
      filePath: _path,
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
      pageSnap: true,
      fitPolicy: FitPolicy.WIDTH,
      onRender: (pages) {
        setState(() => _totalPages = pages ?? 0);
      },
      onPageChanged: (page, total) {
        setState(() {
          _currentPage = page ?? 0;
          _totalPages = total ?? _totalPages;
        });
      },
      onError: (error) {
        setState(() => _error = error.toString());
      },
      onViewCreated: (controller) {},
    );
  }
}
