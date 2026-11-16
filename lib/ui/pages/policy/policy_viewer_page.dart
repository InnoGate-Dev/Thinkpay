import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:Thinkpay/core/constant/app_colors.dart';
import 'package:Thinkpay/core/constant/theme_provider.dart';

class PolicyViewerPage extends StatefulWidget {
  final String title;
  final String assetPath;

  const PolicyViewerPage({
    super.key,
    required this.title,
    required this.assetPath,
  });

  @override
  State<PolicyViewerPage> createState() => _PolicyViewerPageState();
}

class _PolicyViewerPageState extends State<PolicyViewerPage> {
  WebViewController? _controller;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    final isDark = ThemeNotifier().isDark;
    final theme = isDark ? 'dark' : 'light';

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (NavigationRequest request) {
            final url = request.url.toLowerCase();
            if (url.contains('privacy_policy.html') && !widget.assetPath.contains('privacy_policy.html')) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PolicyViewerPage(
                    title: 'Privacy Policy',
                    assetPath: 'lib/assets/policyAgreement/privacy_policy.html',
                  ),
                ),
              );
              return NavigationDecision.prevent;
            } else if (url.contains('terms_and_conditions.html') && !widget.assetPath.contains('terms_and_conditions.html')) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PolicyViewerPage(
                    title: 'Terms of Service',
                    assetPath: 'lib/assets/policyAgreement/terms_and_conditions.html',
                  ),
                ),
              );
              return NavigationDecision.prevent;
            } else if (url.contains('faq.html') && !widget.assetPath.contains('faq.html')) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PolicyViewerPage(
                    title: 'Frequently Asked Questions',
                    assetPath: 'lib/assets/policyAgreement/faq.html',
                  ),
                ),
              );
              return NavigationDecision.prevent;
            } else if (url.contains('user_guide.html') && !widget.assetPath.contains('user_guide.html')) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PolicyViewerPage(
                    title: 'User Guide',
                    assetPath: 'lib/assets/policyAgreement/user_guide.html',
                  ),
                ),
              );
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );

    try {
      final rawHtml = await rootBundle.loadString(widget.assetPath);
      final htmlWithTheme = rawHtml.replaceFirst(
        '<html lang="en">',
        '<html lang="en" data-theme="$theme">',
      );
      await controller.loadHtmlString(
        htmlWithTheme,
        baseUrl: 'file:///android_asset/flutter_assets/${widget.assetPath}',
      );
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Error loading policy asset ${widget.assetPath}: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loadError = 'This document could not be loaded. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);

    return Scaffold(
      backgroundColor: tc.background,
      appBar: AppBar(
        backgroundColor: tc.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: tc.text100,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          style: TextStyle(
            color: tc.text100,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Stack(
        children: [
          if (_controller case final controller?)
            WebViewWidget(controller: controller)
          else if (_loadError case final error?)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tc.text100),
                ),
              ),
            ),
          if (_isLoading)
            Center(
              child: CircularProgressIndicator(
                color: tc.lime,
              ),
            ),
        ],
      ),
    );
  }
}
