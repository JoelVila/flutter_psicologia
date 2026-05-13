import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Pantalla de pago con WebView integrado.
/// Abre la URL de Stripe DENTRO de la app, evitando que Android mate
/// el proceso Flutter al ir al navegador externo.
class StripeWebViewScreen extends StatefulWidget {
  final String checkoutUrl;
  final String sessionId;

  const StripeWebViewScreen({
    super.key,
    required this.checkoutUrl,
    required this.sessionId,
  });

  @override
  State<StripeWebViewScreen> createState() => _StripeWebViewScreenState();
}

class _StripeWebViewScreenState extends State<StripeWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _paymentDone = false;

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
          onPageStarted: (url) {
            setState(() => _isLoading = true);
            _checkIfPaymentComplete(url);
          },
          onPageFinished: (url) {
            setState(() => _isLoading = false);
            _checkIfPaymentComplete(url);
          },
          onNavigationRequest: (request) {
            final url = request.url;
            debugPrint('[STRIPE WEBVIEW] Navigating to: $url');

            // Detectar URL de éxito (success_url del backend)
            if (_isSuccessUrl(url)) {
              _handlePaymentSuccess(url);
              return NavigationDecision.prevent;
            }

            // Detectar URL de cancelación
            if (_isCancelUrl(url)) {
              _handlePaymentCancelled();
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            debugPrint('[STRIPE WEBVIEW] Error: ${error.description}');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  bool _isSuccessUrl(String url) {
    return url.contains('psicologiaapp://payment/success') ||
        url.contains('payment/success') ||
        url.contains('success') && url.contains('session_id');
  }

  bool _isCancelUrl(String url) {
    return url.contains('psicologiaapp://payment/cancel') ||
        url.contains('payment/cancel') ||
        url.contains('cancel');
  }

  void _checkIfPaymentComplete(String url) {
    if (!_paymentDone && _isSuccessUrl(url)) {
      _handlePaymentSuccess(url);
    }
  }

  void _handlePaymentSuccess(String url) {
    if (_paymentDone) return;
    _paymentDone = true;

    debugPrint('[STRIPE WEBVIEW] Payment success detected! URL: $url');

    // Extraer session_id de la URL si está disponible
    String sessionId = widget.sessionId;
    try {
      final uri = Uri.parse(url);
      final urlSessionId = uri.queryParameters['session_id'];
      if (urlSessionId != null && urlSessionId.isNotEmpty) {
        sessionId = urlSessionId;
      }
    } catch (_) {}

    // Volver a la pantalla anterior con el resultado de éxito
    if (mounted) {
      Navigator.of(context).pop({
        'success': true,
        'session_id': sessionId,
      });
    }
  }

  void _handlePaymentCancelled() {
    if (_paymentDone) return;
    _paymentDone = true;

    debugPrint('[STRIPE WEBVIEW] Payment cancelled');
    if (mounted) {
      Navigator.of(context).pop({
        'success': false,
        'cancelled': true,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E5EFF),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.lock, size: 16, color: Colors.white70),
            SizedBox(width: 6),
            Text(
              'Pago Seguro con Stripe',
              style: TextStyle(fontSize: 16, color: Colors.white),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            _showCancelConfirmation();
          },
        ),
        elevation: 0,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFF1E5EFF)),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Cargando pasarela de pago...',
                    style: TextStyle(color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showCancelConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('¿Cancelar pago?'),
        content: const Text(
            'Si cierras ahora, el pago no se completará y la cita no será reservada.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Continuar pagando',
                style: TextStyle(color: Color(0xFF1E5EFF))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _handlePaymentCancelled();
            },
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
