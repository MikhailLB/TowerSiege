import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../app/app_theme.dart';

/// In-app browser for the Privacy Policy and Support pages required by the
/// stores. Falls back to the system browser if the embedded WebView fails.
class InfoWebScreen extends StatefulWidget {
  const InfoWebScreen({super.key, required this.title, required this.url});

  final String title;
  final String url;

  @override
  State<InfoWebScreen> createState() => _InfoWebScreenState();
}

class _InfoWebScreenState extends State<InfoWebScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.skyBottom)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (_) {
          if (mounted) {
            setState(() {
              _loading = false;
              _error = true;
            });
          }
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _openExternal() async {
    final uri = Uri.parse(widget.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      appBar: AppBar(
        backgroundColor: AppColors.barDark,
        foregroundColor: AppColors.text,
        title: Text(widget.title, style: AppText.heading(size: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: _openExternal,
          ),
        ],
      ),
      body: Stack(
        children: [
          if (!_error) WebViewWidget(controller: _controller),
          if (_error)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        color: Colors.white54, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load the page.',
                      style: AppText.heading(size: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _openExternal,
                      child: Text('Open in browser',
                          style:
                              AppText.body(size: 14, color: AppColors.blueLight)),
                    ),
                  ],
                ),
              ),
            ),
          if (_loading && !_error)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
        ],
      ),
    );
  }
}
