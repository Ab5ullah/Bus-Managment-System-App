import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';

class StripeCheckoutWebViewArgs {
  const StripeCheckoutWebViewArgs({
    required this.checkoutUrl,
    required this.pnr,
    this.sessionId,
  });

  final String checkoutUrl;
  final String pnr;
  final String? sessionId;
}

class StripeCheckoutResult {
  const StripeCheckoutResult({
    required this.status,
    this.pnr,
  });

  final String status;
  final String? pnr;

  bool get isSuccess => status.trim().toLowerCase() == 'success';
  bool get isCancelled => status.trim().toLowerCase() == 'cancel';
}

/// SCR-033 (In-App WebView): Loads hosted Stripe Checkout inside the app and
/// intercepts `safarline://checkout/return` redirects without leaving the app.
class StripeCheckoutWebViewScreen extends StatefulWidget {
  const StripeCheckoutWebViewScreen({
    super.key,
    required this.args,
  });

  final StripeCheckoutWebViewArgs args;

  @override
  State<StripeCheckoutWebViewScreen> createState() =>
      _StripeCheckoutWebViewScreenState();
}

class _StripeCheckoutWebViewScreenState
    extends State<StripeCheckoutWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _hasError = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && _isReturnUri(uri)) {
              _finishWithUri(uri);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            if (!mounted || _completed) return;
            if (error.isForMainFrame ?? true) {
              setState(() => _hasError = true);
            }
          },
        ),
      );

    final initialUri = Uri.tryParse(widget.args.checkoutUrl.trim());
    if (initialUri != null && initialUri.hasScheme) {
      _controller.loadRequest(initialUri);
    } else {
      _hasError = true;
    }
  }

  bool _isReturnUri(Uri uri) {
    if (uri.scheme.toLowerCase() == 'safarline' &&
        uri.host.toLowerCase() == 'checkout') {
      return true;
    }
    return uri.path == '/return';
  }

  void _finishWithUri(Uri uri) {
    if (_completed || !mounted) return;
    _completed = true;
    final status = (uri.queryParameters['status'] ?? 'success').trim();
    final pnr = (uri.queryParameters['pnr'] ?? widget.args.pnr).trim();
    context.pop(
      StripeCheckoutResult(
        status: status.isEmpty ? 'success' : status,
        pnr: pnr.isEmpty ? widget.args.pnr : pnr,
      ),
    );
  }

  void _cancelCheckout() {
    if (_completed || !mounted) return;
    _completed = true;
    context.pop(
      StripeCheckoutResult(
        status: 'cancel',
        pnr: widget.args.pnr,
      ),
    );
  }

  Future<void> _handleBackNavigation() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return;
    }
    _cancelCheckout();
  }

  void _retryLoad() {
    final uri = Uri.tryParse(widget.args.checkoutUrl.trim());
    if (uri == null || !uri.hasScheme) return;
    setState(() {
      _hasError = false;
      _progress = 0;
    });
    _controller.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.payWithStripe,
          onBackPressed: _cancelCheckout,
        ),
        body: Column(
          children: [
            if (_progress > 0 && _progress < 100 && !_hasError)
              LinearProgressIndicator(value: _progress / 100),
            Expanded(
              child: _hasError
                  ? ErrorView(
                      message: l10n.couldntOpenCheckout,
                      onRetry: _retryLoad,
                    )
                  : WebViewWidget(controller: _controller),
            ),
          ],
        ),
      ),
    );
  }
}
