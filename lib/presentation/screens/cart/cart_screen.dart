import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/data/services/cart_service.dart';
import 'package:wahba_store/data/services/notification_service.dart';
import 'package:wahba_store/data/services/paymob_service.dart';
import 'package:wahba_store/presentation/screens/checkout/checkout_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wahba_store/presentation/screens/orders/order_screen.dart';

class CartScreen extends StatelessWidget {
  final CartService _cartService = CartService();

  CartScreen({super.key});

  /// 🔹 جلب بيانات المستخدم
  Future<Map<String, dynamic>> _getUserData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();
    return doc.data() ?? {};
  }

  /// 🔹 حفظ الأوردر في Firestore
  Future<String> _saveOrder({
    required double total,
    required String paymentMethod,
    required Map<String, dynamic> userData,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final cartItems = await _cartService.getCartItems();

    final doc = await FirebaseFirestore.instance.collection("orders").add({
      "userId": uid,
      "items": cartItems,
      "total": total,
      "paymentMethod": paymentMethod,
      "status": "Pending",
      "createdAt": FieldValue.serverTimestamp(),
      "customer": {
        "name": userData["fullName"] ?? "Guest User",
        "email": userData["email"] ?? "",
        "phone": userData["phone"] ?? "",
        "address": userData["address"] ?? "Cairo, Egypt",
      },
    });

    // 🔥 إرسال اشعار لكل الـ Admins
    await _sendOrderNotificationToAdmins(
      orderId: doc.id,
      customerName: userData["fullName"] ?? "Guest User",
      total: total,
      paymentMethod: paymentMethod,
      itemsCount: cartItems.length,
    );

    return doc.id;
  }

  Future<void> _sendOrderNotificationToAdmins({
    required String orderId,
    required String customerName,
    required double total,
    required String paymentMethod,
    required int itemsCount,
  }) async {
    try {
      // إرسال الإشعار الخارجي للأدمنز
      await NotificationService.sendNotificationToAdmins(
        title: "🛒 New Order Received!",
        body:
            "$customerName placed an order worth ${total.toStringAsFixed(2)} EGP",
        data: {
          'type': 'new_order',
          'order_id': orderId,
          'customer_name': customerName,
          'total': total.toString(),
          'payment_method': paymentMethod,
          'items_count': itemsCount.toString(),
        },
      );

      // حفظ إشعار داخلي واحد فقط في Firestore
      await FirebaseFirestore.instance.collection("notifications").add({
        "title": "🛒 New Order Received!",
        "body":
            "$customerName placed an order worth ${total.toStringAsFixed(2)} EGP",
        "orderId": orderId,
        "toRole": "admin", // للأدمنز
        "data": {
          'type': 'new_order',
          'order_id': orderId,
          'customer_name': customerName,
          'total': total.toString(),
          'payment_method': paymentMethod,
          'items_count': itemsCount.toString(),
        },
        "createdAt": FieldValue.serverTimestamp(),
      });

      print("✅ Order notification sent to admins successfully");
    } catch (e) {
      print("❌ Error sending notification to admins: $e");
    }
  }

  /// 🔹 بدء الدفع
  Future<void> _startCheckout(
    BuildContext context,
    double total,
    bool isWallet,
  ) async {
    try {
      final userData = await _getUserData();

      final email = userData["email"] ?? "test@test.com";
      final name = userData["fullName"] ?? "Guest User";
      final phone = userData["phone"] ?? "01000000000";
      final address = userData["address"] ?? "Cairo, Egypt";

      final token = await PayMobService.getAuthToken();
      final orderId = await PayMobService.createOrder(
        token,
        (total * 100).toInt(),
      );

      final paymentKey = await PayMobService.getPaymentKey(
        token: token,
        orderId: orderId,
        amount: (total * 100).toInt(),
        email: email,
        name: name,
        phone: phone,
        address: address,
        isWallet: isWallet,
      );

      // ⬇️ خزّن الأوردر (مع إرسال الاشعارات)
      // ignore: unused_local_variable
      final firestoreOrderId = await _saveOrder(
        total: total,
        paymentMethod: isWallet ? "Wallet" : "Card",
        userData: userData,
      );

      if (isWallet) {
        final walletUrl = await PayMobService.payWithWallet(
          paymentKey: paymentKey,
          walletNumber: phone,
        );

        // ignore: unnecessary_null_comparison
        if (walletUrl == null || walletUrl.isEmpty) {
          throw "Wallet URL is null or empty!";
        }

        // 🔹 افتح شاشة Checkout بالمحفظة
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CheckoutScreen(
              paymentKey: "",
              isWallet: true,
              walletUrl: walletUrl,
            ),
          ),
        );
      } else {
        // 🔹 افتح شاشة Checkout بالكارت
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                CheckoutScreen(paymentKey: paymentKey, isWallet: false),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ Payment Error: $e")));
    }
  }

  /// 🔹 اختيار وسيلة الدفع
  void _showPaymentOptions(BuildContext context, double total) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("select_payment_method".tr()),
        content: Text("choose_how_you_want_to_pay".tr()),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _startCheckout(context, total, false); // 💳 Card
            },
            child: Text("credit_card".tr()),
          ),

          // in future, enable Wallet option
          // TextButton(
          //   onPressed: () {
          //     Navigator.pop(ctx);
          //     _startCheckout(context, total, true); // 📱 Wallet
          //   },
          //   child: const Text("📱 Wallet"),
          // ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);

              try {
                final userData = await _getUserData();
                final uid = FirebaseAuth.instance.currentUser!.uid;
                final cartItems = await _cartService.getCartItems();

                // 🔹 حفظ الأوردر
                final docRef = await FirebaseFirestore.instance
                    .collection("orders")
                    .add({
                      "userId": uid,
                      "items": cartItems,
                      "total": total,
                      "paymentMethod": "Cash on Delivery",
                      "status": "Pending",
                      "createdAt": FieldValue.serverTimestamp(),
                      "customer": {
                        "name": userData["fullName"] ?? "Guest User",
                        "email": userData["email"] ?? "",
                        "phone": userData["phone"] ?? "",
                        "address": userData["address"] ?? "Cairo, Egypt",
                      },
                    });

                // 🔥 إرسال اشعار للـ Admins
                await _sendOrderNotificationToAdmins(
                  orderId: docRef.id,
                  customerName: userData["fullName"] ?? "Guest User",
                  total: total,
                  paymentMethod: "Cash on Delivery",
                  itemsCount: cartItems.length,
                );

                // 🔹 فضي الكارت
                await _cartService.clearCart();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("order_placed_with_cash_on_delivery".tr()),
                  ),
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OrdersScreen()),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("❌ Error placing order: $e")),
                );
              }
            },
            child: Text("cash_on_delivery".tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item) {
  return FutureBuilder<DocumentSnapshot>(
    future: FirebaseFirestore.instance
        .collection('products')
        .doc(item['productId'])
        .get(),
    builder: (context, productSnapshot) {
      if (!productSnapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }

      final productData = productSnapshot.data!.data() as Map<String, dynamic>?;
      if (productData == null) {
        return const ListTile(title: Text('Product not found'));
      }

      // 🔹 جيب اسم المنتج حسب اللغة
      String getProductName() {
        final isArabic = context.locale.languageCode == 'ar';
        if (isArabic) {
          return productData['nameAr'] ?? productData['name'] ?? 'منتج غير معروف';
        } else {
          return productData['name'] ?? 'Unknown Product';
        }
      }

      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: ListTile(
          leading: Image.network(
            productData['image'] ?? '',
            width: 60,
            height: 60,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
          ),
          title: Text(
            getProductName(), // 👈 هيجيب الاسم بالشكل الصحيح
            style: const TextStyle(fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: () {
                  final newQty = (item['qty'] ?? 1) - 1;
                  _cartService.updateQuantity(item['productId'], newQty);
                },
              ),
              Text(
                "${item['qty'] ?? 1}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () {
                  final newQty = (item['qty'] ?? 1) + 1;
                  _cartService.updateQuantity(item['productId'], newQty);
                },
              ),
            ],
          ),
          trailing: Text(
            "${((item['price'] ?? 0) * (item['qty'] ?? 1))} EGP",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    },
  );
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("your_cart".tr())),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _cartService.cartStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snapshot.data!;
          if (items.isEmpty) {
            return Center(child: Text("cart_is_empty".tr()));
          }

          double total = items.fold(
            0,
            (sum, it) =>
                sum + ((it['price'] ?? 0).toDouble() * (it['qty'] ?? 0)),
          );

          return Column(
            children: [
              /// 🔹 المنتجات
              
Expanded(
  child: ListView.builder(
    itemCount: items.length,
    itemBuilder: (context, i) => _buildCartItem(items[i]),
  ),
),

              /// 🔹 الإجمالي + Checkout
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  border: const Border(top: BorderSide(color: Colors.black12)),
                ),
                child: Row(
                  children: [
                    Text(
                      "${"total".tr()} : ${total.toStringAsFixed(2)} EGP",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => _showPaymentOptions(context, total),
                      child: Text("checkout".tr()),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
