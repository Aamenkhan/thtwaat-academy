import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

class VideoPlayerWidget extends StatefulWidget {
  final String? youtubeUrl;
  final String? driveUrl;
  final String? pdfUrl;
  final String type;

  const VideoPlayerWidget({
    super.key,
    required this.youtubeUrl,
    required this.driveUrl,
    required this.type,
    this.pdfUrl,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  YoutubePlayerController? _youtubeController;
  WebViewController? _webViewController;

  bool _isLoading = true;
  String? _error;

  String? _pdfPath;
  int _pdfTotalPages = 0;
  int _pdfCurrentPage = 0;
  double _downloadPercent = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    if (widget.type == 'youtube') {
      _initYoutube();
      return;
    }
    if (widget.type == 'drive') {
      _initDrive();
      return;
    }
    if (widget.type == 'pdf') {
      await _initPdf();
      return;
    }

    setState(() {
      _isLoading = false;
      _error = 'Unsupported lesson type';
    });
  }

  void _initYoutube() {
    final id = _extractYoutubeId(widget.youtubeUrl);
    if (id == null) {
      setState(() {
        _isLoading = false;
        _error = 'Invalid YouTube URL';
      });
      return;
    }

    _youtubeController = YoutubePlayerController(
      initialVideoId: id,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: true,
      ),
    );

    setState(() => _isLoading = false);
  }

  void _initDrive() {
    final embed = _toDrivePreview(widget.driveUrl);
    if (embed == null) {
      setState(() {
        _isLoading = false;
        _error = 'Invalid Google Drive URL';
      });
      return;
    }

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
          onWebResourceError: (err) {
            setState(() {
              _isLoading = false;
              _error = 'Drive video unavailable. Check sharing permission.';
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(embed));
  }

  Future<void> _initPdf() async {
    final url = widget.pdfUrl;
    if (url == null || url.trim().isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'PDF URL not found';
      });
      return;
    }

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      setState(() {
        _isLoading = false;
        _error = 'No internet connection';
      });
      return;
    }

    try {
      final dio = Dio();
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.pdf';

      await dio.download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (!mounted) return;
          final progress = total > 0 ? (received / total) * 100 : 0.0;
          setState(() => _downloadPercent = progress);
        },
      );

      _pdfPath = filePath;
      setState(() => _isLoading = false);
    } catch (_) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to load PDF';
      });
    }
  }

  String? _extractYoutubeId(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;

    if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }

    if (uri.host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments[0] == 'embed' || uri.pathSegments[0] == 'shorts')) {
        return uri.pathSegments[1];
      }
    }

    return null;
  }

  String? _toDrivePreview(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final match = RegExp(r'/file/d/([^/]+)/').firstMatch(url);
    if (match == null) return null;
    final fileId = match.group(1);
    if (fileId == null || fileId.isEmpty) return null;
    return 'https://drive.google.com/file/d/$fileId/preview';
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      if (widget.type == 'pdf' && _downloadPercent > 0) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 8),
              Text('${_downloadPercent.toStringAsFixed(0)}%'),
            ],
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.type == 'youtube' && _youtubeController != null) {
      return YoutubePlayerBuilder(
        player: YoutubePlayer(controller: _youtubeController!, showVideoProgressIndicator: true),
        builder: (_, player) => player,
      );
    }

    if (widget.type == 'drive' && _webViewController != null) {
      return WebViewWidget(controller: _webViewController!);
    }

    if (widget.type == 'pdf' && _pdfPath != null) {
      return Stack(
        children: [
          PDFView(
            filePath: _pdfPath!,
            autoSpacing: true,
            pageSnap: true,
            fitEachPage: true,
            swipeHorizontal: false,
            onRender: (pages) => setState(() => _pdfTotalPages = pages ?? 0),
            onViewCreated: (_) {},
            onPageChanged: (page, _) => setState(() => _pdfCurrentPage = (page ?? 0) + 1),
            onError: (e) => setState(() => _error = e.toString()),
            onPageError: (_, e) => setState(() => _error = e.toString()),
          ),
          if (_pdfTotalPages > 0)
            Positioned(
              right: 12,
              top: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Page $_pdfCurrentPage of $_pdfTotalPages',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}
