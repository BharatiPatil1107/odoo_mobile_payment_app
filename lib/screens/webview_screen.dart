// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../config/env.dart';
import '../models/payment_response_model.dart';

class WebViewScreen extends StatefulWidget {
  final PaymentResponse paymentResponse;

  const WebViewScreen({super.key, required this.paymentResponse});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String _pageTitle = 'Processing Payment';
  bool _hasNavigatedAway = false;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final url = request.url;
            if (_isPaymentComplete(url)) {
              _finishWithResult('success');
              return NavigationDecision.prevent;
            }
            if (_isPaymentCancelled(url)) {
              _finishWithResult('cancelled');
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
            if (_isPaymentComplete(url)) {
              _finishWithResult('success');
            } else if (_isPaymentCancelled(url)) {
              _finishWithResult('cancelled');
            }
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
            _controller
                .getTitle()
                .then((title) {
                  if (title != null && title.isNotEmpty && mounted) {
                    setState(() => _pageTitle = title);
                  }
                })
                .catchError((_) {});
          },
          onUrlChange: (UrlChange change) {
            final url = change.url ?? '';
            if (_isPaymentComplete(url)) {
              _finishWithResult('success');
            } else if (_isPaymentCancelled(url)) {
              _finishWithResult('cancelled');
            }
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('WebView error: ${error.description}');
          },
        ),
      );

    _loadPaymentContent();
  }

  void _loadPaymentContent() {
    final pr = widget.paymentResponse;

    if (pr.hasFormFields && !pr.paymentUrl.startsWith(AppConfig.baseUrl)) {
      // Provider redirect form: build HTML form and auto-submit
      final html = _buildAutoSubmitForm(
        pr.paymentUrl,
        pr.formMethod,
        pr.formFields,
      );
      _controller.loadHtmlString(html);
    } else {
      // Use the payment page URL (handles Razorpay, Stripe, etc.)
      _controller.loadRequest(Uri.parse(pr.paymentPageUrl));
    }
  }

  String _buildAutoSubmitForm(
    String actionUrl,
    String method,
    Map<String, dynamic> fields,
  ) {
    final inputsBuffer = StringBuffer();
    fields.forEach((key, value) {
      final safeKey = _htmlEscape(key);
      final safeValue = _htmlEscape(value.toString());
      inputsBuffer.writeln(
        '<input type="hidden" name="$safeKey" value="$safeValue"/>',
      );
    });

    return '''<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width,initial-scale=1.0"/>
    <title>Processing Payment</title>
    <style>
        body {
            display: flex;
            justify-content: center;
            align-items: center;
            min-height: 100vh;
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: #f5f5f5;
            margin: 0;
        }
        .loading {
            text-align: center;
        }
        .spinner {
            border: 4px solid #e0e0e0;
            border-top: 4px solid #1976d2;
            border-radius: 50%;
            width: 40px;
            height: 40px;
            animation: spin 1s linear infinite;
            margin: 0 auto 16px;
        }
        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }
        p {
            color: #666;
            font-size: 16px;
        }
    </style>
</head>
<body>
    <div class="loading">
        <div class="spinner"></div>
        <p>Redirecting to payment provider...</p>
    </div>
    <form id="paymentForm" action="${_htmlEscape(actionUrl)}" method="$method" style="display:none;">
        ${inputsBuffer.toString()}
    </form>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            setTimeout(function() {
                document.getElementById('paymentForm').submit();
            }, 500);
        });
    </script>
</body>
</html>''';
  }

  bool _isPaymentComplete(String url) {
    return AppConfig.successUrlPatterns.any((pattern) => url.contains(pattern));
  }

  bool _isPaymentCancelled(String url) {
    return AppConfig.cancelUrlPatterns.any((pattern) => url.contains(pattern));
  }

  void _finishWithResult(String result) {
    if (_hasNavigatedAway) return;
    _hasNavigatedAway = true;
    if (mounted) {
      Navigator.pop(context, result);
    }
  }

  String _htmlEscape(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#x27;');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldLeave = await _showExitDialog();
        if (shouldLeave && mounted) {
          Navigator.pop(context, 'cancelled');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _pageTitle,
            style: const TextStyle(fontSize: 16),
            overflow: TextOverflow.ellipsis,
          ),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              final shouldLeave = await _showExitDialog();
              if (shouldLeave && mounted) {
                Navigator.pop(context, 'cancelled');
              }
            },
          ),
          bottom: _isLoading
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(
                    backgroundColor: Colors.transparent,
                    color: colorScheme.primary,
                  ),
                )
              : null,
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }

  Future<bool> _showExitDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cancel Payment?'),
            content: const Text(
              'Are you sure you want to cancel this payment?',
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Continue Payment'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ) ??
        false;
  }
}
