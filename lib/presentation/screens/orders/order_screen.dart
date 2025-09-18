import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/data/services/cart_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String filter = "All";
  final CartService _cartService = CartService();

  /// 🔹 فلترة حسب الحالة
  Stream<QuerySnapshot> _getOrdersStream(String uid) {
    var base = FirebaseFirestore.instance
        .collection("orders")
        .where("userId", isEqualTo: uid);
    //.orderBy("createdAt", descending: true);

    if (filter != "All") {
      base = base.where("status", isEqualTo: filter);
    }

    return base.snapshots();
  }

  /// 🔹 إلغاء الطلب
  Future<void> _cancelOrder(String orderId) async {
    await FirebaseFirestore.instance.collection("orders").doc(orderId).update({
      "status": "Cancelled",
    });
  }

  /// 🔹 إعادة الطلب (Reorder)
  Future<void> _reorder(List items) async {
    for (var it in items) {
      await _cartService.addToCart({
        'productId': it["productId"],
        'name': it["name"],
        'price': (it["price"] ?? 0).toDouble(),
        'image': it["image"] ?? '',
      }, qty: (it["qty"] ?? 1) as int);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("✅ Items added back to your cart")),
    );
  }

  /// 🔹 ألوان الحالة
  Color _getStatusColor(String status) {
    switch (status) {
      case "Pending":
        return Colors.orange;
      case "Paid":
        return Colors.blue;
      case "Shipped":
        return Colors.purple;
      case "Delivered":
        return Colors.green;
      case "Cancelled":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// 🔹 أيقونات الحالة
  IconData _getStatusIcon(String status) {
    switch (status) {
      case "Pending":
        return Icons.pending_actions;
      case "Paid":
        return Icons.payment;
      case "Shipped":
        return Icons.local_shipping;
      case "Delivered":
        return Icons.check_circle;
      case "Cancelled":
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title:  Text("my_orders".tr()),
        actions: [
          PopupMenuButton<String>(
            initialValue: filter,
            onSelected: (value) => setState(() => filter = value),
            itemBuilder: (ctx) =>  [
              PopupMenuItem(value: "All", child: Text("all_orders".tr())),
              PopupMenuItem(value: "Pending", child: Text("pending".tr())),
              PopupMenuItem(value: "Paid", child: Text("processing".tr())),
              PopupMenuItem(value: "Shipped", child: Text("shipped".tr())),
              PopupMenuItem(value: "Delivered", child: Text("delivered".tr())),
              PopupMenuItem(value: "Cancelled", child: Text("cancelled".tr())),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getOrdersStream(uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data!.docs;

          if (orders.isEmpty) {
            return  Center(child: Text("No_orders_found".tr()));
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final orderDoc = orders[index];
              final order = orderDoc.data() as Map<String, dynamic>;

              final items = order["items"] as List<dynamic>? ?? [];
              final total = (order["total"] ?? 0).toDouble();
              final status = order["status"] ?? "Pending";
              final paymentMethod = order["paymentMethod"] ?? "Unknown";
              final customer = order["customer"] ?? {};
              final orderId = orderDoc.id;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ExpansionTile(
                  leading: Icon(
                    _getStatusIcon(status),
                    color: _getStatusColor(status),
                  ),
                  title: Text(
                    "${"total".tr()} : ${total.toStringAsFixed(2)} EGP",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "${"status".tr()} : $status • $paymentMethod",
                    style: TextStyle(color: _getStatusColor(status)),
                  ),
                  children: [
                    /// 🔹 بيانات العميل
                    ListTile(
                      leading: const Icon(Icons.person),
                      title: Text(customer["name"] ?? "Guest User"),
                      subtitle: Text(
                        "${customer["phone"] ?? ""}\n${customer["address"] ?? ""}",
                      ),
                    ),
                    const Divider(),

                    /// 🔹 تفاصيل المنتجات
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final it = items[i] as Map<String, dynamic>;
                        return ListTile(
                          leading: Image.network(
                            it["image"] ?? "",
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.image_not_supported),
                          ),
                          title: Text(it["name"] ?? "Product"),
                          subtitle: Text(
                            "${it["qty"] ?? 1} × ${it["price"] ?? 0} EGP",
                          ),
                          trailing: Text(
                            "${(it["price"] ?? 0) * (it["qty"] ?? 1)} EGP",
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),

                    /// 🔹 أكشنز
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (status == "Pending")
                          TextButton.icon(
                            onPressed: () => _cancelOrder(orderId),
                            icon: const Icon(Icons.cancel, color: Colors.red),
                            label:  Text("cancel".tr()),
                          ),
                        TextButton.icon(
                          onPressed: () => _reorder(items),
                          icon: const Icon(Icons.shopping_cart),
                          label:  Text("reorder".tr()),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            // 👇 هنا ممكن تفتح شاشة Track Order (Timeline)
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("📍 Tracking not implemented"),
                              ),
                            );
                          },
                          icon: const Icon(Icons.location_on),
                          label:  Text("track".tr()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
