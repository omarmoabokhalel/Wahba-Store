import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CheckoutScreen extends StatefulWidget {
  final String paymentKey; // خاص بالكارت
  final bool isWallet;     // علشان نفرق بين الكارت والمحفظة
  final String? walletUrl; // خاص بالمحفظة (redirect URL)

  const CheckoutScreen({
    super.key,
    required this.paymentKey,
    this.isWallet = false,
    this.walletUrl,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  WebViewController? _controller;
  String? paymentUrl;

  @override
  void initState() {
    super.initState();

    if (widget.isWallet) {
      // محفظة
      if (widget.walletUrl != null && widget.walletUrl!.isNotEmpty) {
        paymentUrl = widget.walletUrl;
      } else {
        debugPrint("❌ Error: Wallet URL is null or empty!");
      }
    } else {
      // كارت
      paymentUrl =
          "https://accept.paymob.com/api/acceptance/iframes/959300?payment_token=${widget.paymentKey}";
    }

    if (paymentUrl != null) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFFFFFFFF))
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (url) {
              debugPrint("➡️ Started loading: $url");
            },
            onPageFinished: (url) {
              debugPrint("✅ Finished loading: $url");
            },
            onWebResourceError: (error) {
              debugPrint("❌ WebView error: ${error.description}");
            },
          ),
        )
        ..loadRequest(Uri.parse(paymentUrl!));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (paymentUrl == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Checkout")),
        body: const Center(
          child: Text(
            "❌ Failed to load payment page. Please try again.",
            style: TextStyle(fontSize: 16, color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Checkout")),
      body: _controller != null
          ? WebViewWidget(controller: _controller!)
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
