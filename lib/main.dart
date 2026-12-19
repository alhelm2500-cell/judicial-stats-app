import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JudicialStatsApp());
}

class JudicialStatsApp extends StatelessWidget {
  const JudicialStatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'الإحصائية القضائية',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2C3E50)),
        useMaterial3: true,
      ),
      home: const JudicialWebViewScreen(),
    );
  }
}

class JudicialWebViewScreen extends StatefulWidget {
  const JudicialWebViewScreen({super.key});

  @override
  State<JudicialWebViewScreen> createState() => _JudicialWebViewScreenState();
}

class _JudicialWebViewScreenState extends State<JudicialWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF0F2F5))
      ..addJavaScriptChannel(
        'Android',
        onMessageReceived: (JavaScriptMessage message) async {
          await _handleAndroidBridgeMessage(message.message);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            await _injectAndroidBridge();
            if (mounted) {
              setState(() => _isLoading = false);
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.navigate;
            if (uri.scheme == 'http' || uri.scheme == 'https') {
              launchUrl(uri, mode: LaunchMode.externalApplication);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    _loadHtmlAsset();
  }

  Future<void> _loadHtmlAsset() async {
    final html = await rootBundle.loadString('assets/www/index.html');
    await _controller.loadHtmlString(html, baseUrl: 'https://app.local/');
  }

  Future<void> _injectAndroidBridge() async {
    const js = r'''
      (function() {
        if (!window.Android) {
          window.Android = {};
        }
        window.Android.saveFile = function(dataUrlOrContent, fileName) {
          try {
            Android.postMessage(JSON.stringify({
              action: 'saveFile',
              payload: dataUrlOrContent,
              fileName: fileName || 'export.json'
            }));
          } catch (e) {}
        };
        window.Android.showNotification = function(title, body) {
          try {
            Android.postMessage(JSON.stringify({
              action: 'showNotification',
              title: title || 'الإحصائية القضائية',
              body: body || ''
            }));
          } catch (e) {}
        };
      })();
    ''';
    await _controller.runJavaScript(js);
  }

  Future<void> _handleAndroidBridgeMessage(String raw) async {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final action = decoded['action'] as String?;

      if (action == 'saveFile') {
        final payload = (decoded['payload'] ?? '').toString();
        final fileName = (decoded['fileName'] ?? 'backup.json').toString();
        Uint8List bytes;

        if (payload.startsWith('data:')) {
          final commaIdx = payload.indexOf(',');
          final base64Part = commaIdx >= 0 ? payload.substring(commaIdx + 1) : payload;
          bytes = base64Decode(base64Part);
        } else {
          bytes = Uint8List.fromList(utf8.encode(payload));
        }

        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);

        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'ملف من تطبيق الإحصائية القضائية: $fileName',
        );
      } else if (action == 'showNotification') {
        final title = (decoded['title'] ?? 'تنبيه').toString();
        final body = (decoded['body'] ?? '').toString();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title\n$body'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {}
  }

  Future<bool> _onWillPop() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              WebViewWidget(controller: _controller),
              if (_isLoading)
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }
}
