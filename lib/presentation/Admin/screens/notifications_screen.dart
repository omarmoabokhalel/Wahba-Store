import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  bool _useOrderBy = true;

  Stream<QuerySnapshot> _getOrdersStream() {
    try {
      if (_useOrderBy) {
        // محاولة استخدام orderBy أولاً
        return FirebaseFirestore.instance
            .collection("orders")
            .where("status", isEqualTo: "Pending")
            .orderBy("createdAt", descending: true)
            .limit(50) // تحديد عدد النتائج
            .snapshots();
      } else {
        // إذا فشل orderBy، استخدم بدون ترتيب
        return FirebaseFirestore.instance
            .collection("orders")
            .where("status", isEqualTo: "Pending")
            .limit(50)
            .snapshots();
      }
    } catch (e) {
      print("❌ Error creating stream: $e");
      // في حالة الفشل، ارجع stream فارغ
      return const Stream.empty();
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:  Text("الاشعارات"),
        actions: [
          // إضافة زر refresh للتجربة
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                // Force rebuild
              });
            },
          ),
          // زر للتبديل بين استخدام orderBy أو لا
          IconButton(
            icon: Icon(_useOrderBy ? Icons.sort : Icons.sort_outlined),
            onPressed: () {
              setState(() {
                _useOrderBy = !_useOrderBy;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_useOrderBy 
                    ? "تم تفعيل الترتيب" 
                    : "تم إلغاء الترتيب"),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getOrdersStream(),
        builder: (context, snapshot) {
          // طباعة معلومات الـ debugging مع إضافة timeout
          print("🔍 Connection State: ${snapshot.connectionState}");
          print("🔍 Has Error: ${snapshot.hasError}");
          print("🔍 Has Data: ${snapshot.hasData}");
          
          if (snapshot.hasError) {
            print("❌ Firestore Error: ${snapshot.error}");
            final errorMessage = snapshot.error.toString();
            
            // التحقق من نوع الخطأ
            if (errorMessage.contains("index")) {
              return _buildIndexErrorWidget();
            } else if (errorMessage.contains("permission")) {
              return _buildPermissionErrorWidget();
            } else {
              return _buildGenericErrorWidget(snapshot.error.toString());
            }
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return  Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text("تحميل ..."),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            print("⚠️ No data received from Firestore");
            return  Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text("لا يوجد بيانات"),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;
          print("📊 Number of documents: ${docs.length}");

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inbox, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                   Text("لا يوجد اوردرات"),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // تجربة عرض كل الطلبات للتأكد من وجود بيانات
                      _showAllOrders(context);
                    },
                    child:  Text("كل الطلبات"),
                  ),
                  const SizedBox(height: 8),
                  
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              try {
                final data = docs[index].data() as Map<String, dynamic>?;
                if (data == null) {
                  return  Card(
                    child: ListTile(
                      title: Text("لا يوجد بيانات"),
                      leading: Icon(Icons.error, color: Colors.red),
                    ),
                  );
                }
                
                final orderId = docs[index].id;
                
                print("📝 Order $index: $data");
                
                final customer = data["customer"] as Map<String, dynamic>? ?? {};
                final customerName = customer["name"] ?? "Unknown Customer";
                final total = ((data["total"] ?? 0) as num).toDouble();
                final status = data["status"] ?? "Unknown";
                final createdAt = data["createdAt"] as Timestamp?;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.shopping_bag, color: Colors.blue),
                    title: Text("طلب جديد : $customerName"),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("الكمية : ${total.toStringAsFixed(2)} EGP"),
                        Text("الحالة : $status"),
                        if (createdAt != null)
                          Text(
                            "التاريخ : ${createdAt.toDate().toString().split(' ')[0]}",
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                      ],
                    ),
                    trailing: Text(
                      "#${orderId.substring(0, 6)}",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    onTap: () {
                      // عرض تفاصيل الطلب
                      _showOrderDetails(context, data, orderId);
                    },
                  ),
                );
              } catch (e) {
                print("❌ Error building item $index: $e");
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: const Icon(Icons.error, color: Colors.red),
                    title: Text("خطا في #$index"),
                    subtitle: Text("خطا: $e"),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }

  // widgets لعرض أنواع مختلفة من الأخطاء
  Widget _buildIndexErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.storage, size: 64, color: Colors.orange),
          const SizedBox(height: 16),
          const Text(
            "مطلوب إنشاء فهرس في قاعدة البيانات",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "يرجى الانتظار أو المحاولة بدون ترتيب",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _useOrderBy = false;
              });
            },
            child: const Text("المحاولة بدون ترتيب"),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text(
            "مشكلة في صلاحيات قاعدة البيانات",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "يرجى التأكد من صلاحيات المستخدم",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildGenericErrorWidget(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
           Text("خطأ"),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              error,
              style: const TextStyle(fontSize: 12, color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {});
            },
            child:  Text("حاول مره اخرى"),
          ),
        ],
      ),
    );
  }
  void _showAllOrders(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:  Text("كل الاوردرات"),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("orders")
                .orderBy("createdAt", descending: true)
                .limit(10)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data!.docs;
              
              if (docs.isEmpty) {
                return const Center(child: Text("لا توجد طلبات في قاعدة البيانات"));
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final status = data["status"] ?? "Unknown";
                  final customer = data["customer"] ?? {};
                  final customerName = customer["name"] ?? "Unknown";
                  
                  return ListTile(
                    title: Text(customerName),
                    subtitle: Text("الحالة: $status"),
                    dense: true,
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:  Text("اغلاق"),
          ),
        ],
      ),
    );
  }

  // دالة لعرض تفاصيل الطلب
  void _showOrderDetails(BuildContext context, Map<String, dynamic> data, String orderId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("تفاصيل الاوردر #${orderId.substring(0, 6)}"),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("ID: $orderId"),
              const SizedBox(height: 8),
              Text("اسم العميل : ${data["customer"]?["name"] ?? "Unknown"}"),
              Text("البريد الالكتروني : ${data["customer"]?["email"] ?? "Unknown"}"),
              Text("رقم الهاتف : ${data["customer"]?["phone"] ?? "Unknown"}"),
              const SizedBox(height: 8),
              Text("الاجمالي : ${(data["total"] ?? 0).toDouble()} EGP"),
              Text("الحاله : ${data["status"] ?? "Unknown"}"),
              const SizedBox(height: 8),
               Text("المنتجات :", style: TextStyle(fontWeight: FontWeight.bold)),
              if (data["items"] != null)
                ...List.generate(
                  (data["items"] as List).length,
                  (index) {
                    final item = (data["items"] as List)[index];
                    return Padding(
                      padding: const EdgeInsets.only(left: 16, top: 4),
                      child: Text("• ${item["name"]} x${item["quantity"]}"),
                    );
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:  Text("اغلاق"),
          ),
        ],
      ),
    );
  }
}