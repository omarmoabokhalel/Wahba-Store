import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

/// Service لإرسال إشعارات الـ FCM
class NotificationService {
  // ⚠️ ضع الـ Server Key الصحيح بتاع Firebase Cloud Messaging
  static const String serverKey = "AAAAxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"; // ضع الـ Server Key الصحيح هنا

  /// إرسال إشعار لكل الـ Admins
  static Future<void> sendNotificationToAdmins({
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // جلب كل الأدمنز من Firestore
      final admins = await FirebaseFirestore.instance
          .collection("users")
          .where("role", isEqualTo: "admin")
          .get();

      final tokens = admins.docs
          .map((doc) => doc.data()["fcmToken"])
          .where((token) => token != null && token.toString().isNotEmpty)
          .cast<String>()
          .toList();

      if (tokens.isEmpty) {
        print("❌ No admin tokens found");
        return;
      }

      // إرسال إشعار لكل التوكنز
      await _sendNotification(
        tokens: tokens,
        title: title,
        body: body,
        data: data,
      );

      print("✅ Notification sent to ${tokens.length} admins");
    } catch (e) {
      print("❌ Error sending notification to admins: $e");
    }
  }

  /// إرسال إشعار لمستخدم محدد
  static Future<void> sendNotificationToSpecificUser({
    required String userId,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      // جلب fcmToken للمستخدم المحدد
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final userData = userDoc.data();
      if (userData == null || !userData.containsKey('fcmToken')) {
        print("❌ No FCM token found for user $userId");
        return;
      }

      final fcmToken = userData['fcmToken'] as String?;
      if (fcmToken == null || fcmToken.isEmpty) {
        print("❌ Empty FCM token for user $userId");
        return;
      }

      // إرسال الإشعار
      await _sendNotification(
        tokens: [fcmToken],
        title: title,
        body: body,
        data: data ?? {},
      );

      print("✅ Notification sent to user $userId");
    } catch (e) {
      print("❌ Error sending notification to user $userId: $e");
    }
  }

  /// دالة مشتركة لإرسال الإشعارات
  static Future<void> _sendNotification({
    required List<String> tokens,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    for (String token in tokens) {
      await _sendPushMessage(token, title, body, data);
    }
  }

  /// دالة خاصة ترسل إشعار عبر FCM HTTP API
  static Future<void> _sendPushMessage(
    String token,
    String title,
    String body,
    Map<String, dynamic> data,
  ) async {
    try {
      const String url = "https://fcm.googleapis.com/fcm/send";

      final payload = {
        "to": token,
        "notification": {
          "title": title,
          "body": body,
          "sound": "default",
        },
        "data": data,
        "priority": "high",
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "key=$serverKey",
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['success'] == 1) {
          print("✅ Push message sent successfully");
        } else {
          print("❌ FCM Error: ${result['results'][0]['error']}");
        }
      } else {
        print("❌ HTTP Error: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      print("❌ Exception in sending push message: $e");
    }
  }
}