import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wahba_store/data/services/notification_service.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  @override
  Widget build(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);

    final tabs = ["Pending", "Processing", "Shipped", "Delivered"];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title:  Text("اداره الطلبات"),
          bottom: TabBar(
            isScrollable: false,
            tabs: tabs.map((s) => Tab(text: s)).toList(),
          ),
        ),
        body: TabBarView(
          children: tabs.map((status) {
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("orders")
                  .where("status", isEqualTo: status)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final orders = snapshot.data!.docs;

                if (orders.isEmpty) {
                  return  Center(child: Text("لا توجد طلبات"));
                }

                return ListView.builder(
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final data = order.data() as Map<String, dynamic>;

                    if (data["status"] == "Cancelled") {
                      return const SizedBox.shrink();
                    }

                    final items = data["items"] as List<dynamic>? ?? [];
                    final total = (data["total"] ?? 0).toDouble();
                    final paymentMethod = data["paymentMethod"] ?? "Unknown";
                    final currentStatus = data["status"] ?? "Pending";

                    // ✅ بيانات العميل من داخل customer object
                    final customer =
                        data["customer"] as Map<String, dynamic>? ?? {};
                    final customerName = customer["name"] ?? "N/A";
                    final customerEmail = customer["email"] ?? "N/A";
                    final customerPhone = customer["phone"] ?? "N/A";
                    final address = customer["address"] ?? "N/A";

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.receipt_long,
                          color: Colors.blue,
                        ),
                        title: Text(
                          "الاجمالي : ${total.toStringAsFixed(2)} EGP",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text("👤 $customerName • $paymentMethod"),
                        children: [
                          // 🔹 بيانات العميل
                          // 🔹 بيانات العميل
                          ListTile(
                            leading: const Icon(Icons.person),
                            title: Text("اسم العميل : $customerName"),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("📧 $customerEmail"),
                                Text("📞 $customerPhone"),
                                Text("🏠 $address"),
                                const SizedBox(height: 10),

                                // 🔹 أزرار التواصل
                                Row(
                                  children: [
                                    // زر الاتصال
                                    IconButton(
                                      icon: const Icon(
                                        Icons.phone,
                                        color: Colors.green,
                                      ),
                                      onPressed: () async {
                                        final Uri telUri = Uri.parse(
                                          "رقم الهاتف :$customerPhone",
                                        );
                                        if (await canLaunchUrl(telUri)) {
                                          await launchUrl(
                                            telUri,
                                            mode:
                                                LaunchMode.externalApplication,
                                          );
                                        } else {
                                          messenger.showSnackBar(
                                             SnackBar(
                                              content: Text(
                                                "لا يمكن اجراء اتصال",
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                    ),

                                    // زر واتساب
                                    IconButton(
                                      icon: const Icon(
                                        Icons.chat,
                                        color: Colors.teal,
                                      ),
                                      onPressed: () async {
                                        String phone = customerPhone.trim();

                                        // ✅ لو الرقم مش بصيغة دولية نضيف +20 (مصر)
                                        if (!phone.startsWith("+")) {
                                          if (phone.startsWith("0")) {
                                            phone =
                                                "+20${phone.substring(1)}"; // يشيل الـ 0 الأولاني
                                          } else {
                                            phone = "+20$phone";
                                          }
                                        }

                                        final Uri whatsappUri = Uri.parse(
                                          "https://wa.me/${phone.replaceAll('+', '')}?text=مرحباً%20$customerName،%20بخصوص%20طلبك%20📦",
                                        );

                                        await launchUrl(
                                          whatsappUri,
                                          mode: LaunchMode.externalApplication,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const Divider(),

                          // 🔹 تفاصيل المنتجات
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              final it = items[i] as Map<String, dynamic>;
                              return ListTile(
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
                          const SizedBox(height: 10),

                          // 🔹 التحكم في الحالة (لو مش Delivered)
                          if (currentStatus != "Delivered")
                            Wrap(
                              spacing: 8,
                              children: [
                                for (var s in [
                                  "Pending",
                                  "Processing",
                                  "Shipped",
                                  "Delivered",
                                ])
                                  
ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: currentStatus == s
        ? Colors.green
        : Colors.grey,
  ),
  onPressed: () async {
    // تحديث حالة الـ Order
    await order.reference.update({
      "status": s,
    });

    // 🔥 إرسال إشعار للمستخدم عن تغيير حالة الطلب
    await _sendOrderStatusNotificationToUser(
      userId: data["userId"],
      orderId: order.id,
      newStatus: s,
      customerName: customerName,
    );

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          "✅ تم تحديث الاوردر الى $s",
        ),
      ),
    );
  },
  child: Text(s),
),
                              ],
                            )
                          else
                             Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                "لا تستطيع التعديل",
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          }).toList(),
        ),
      ),
    );
    
  }
  
// إضافة هذه الدالة في آخر الكلاس _AdminOrdersScreenState
Future<void> _sendOrderStatusNotificationToUser({
  required String userId,
  required String orderId,
  required String newStatus,
  required String customerName,
}) async {
  try {
    // إرسال إشعار خارجي للمستخدم
    await NotificationService.sendNotificationToSpecificUser(
      userId: userId,
      title: "📦 تم تحديث حاله الاوردر",
      body: "الطلب #${orderId.substring(0, 8)} تغير حالته الى: $newStatus",
      data: {
        'type': 'order_status_update',
        'order_id': orderId,
        'new_status': newStatus,
      },
    );

    // حفظ إشعار داخلي في Firestore
    await FirebaseFirestore.instance.collection("notifications").add({
      "title":"📦 تم تحديث حاله الاوردر",
      "body": "تم تحديث حاله الاوردر الى : $newStatus",
      "orderId": orderId,
      "toUserId": userId, // للمستخدم المحدد
      "newStatus": newStatus,
      "createdAt": FieldValue.serverTimestamp(),
    });

    print("✅ Order status notification sent to user successfully");
  } catch (e) {
    print("❌ Error sending order status notification: $e");
  }
}
}
