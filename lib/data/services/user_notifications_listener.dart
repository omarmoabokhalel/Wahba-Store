import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wahba_store/data/services/local_notification_service.dart';

class UserNotificationListener {
  static void startListening(String currentUserId) {
    FirebaseFirestore.instance
        .collection("notifications")
        .where("toUserId", isEqualTo: currentUserId)
        .snapshots()
        .listen((snapshot) {
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final title = data["title"] ?? "إشعار";
        final body = data["body"] ?? "";

        // ✅ عرض Local Notification
        LocalNotificationService.showNotification(
          title: title,
          body: body,
        );

        // ✅ حذف الإشعار بعد العرض عشان متكرررش
        FirebaseFirestore.instance
            .collection("notifications")
            .doc(doc.id)
            .delete();
      }
    });
  }
}
