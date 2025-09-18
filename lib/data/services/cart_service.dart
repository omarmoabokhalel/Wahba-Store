import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference get _cartRef =>
      _db.collection('users').doc(uid).collection('cart');

  /// 🔹 إضافة منتج أو زيادة الكمية
  Future<void> addToCart(Map<String, dynamic> product, {int qty = 1}) async {
    final prodId = product['id'].toString();
    final docRef = _cartRef.doc(prodId);
    final snapshot = await docRef.get();

    if (snapshot.exists) {
      await docRef.update({'qty': FieldValue.increment(qty)});
    } else {
      await docRef.set({
        'productId': prodId,
        'name': product['name'],
        'price': (product['price'] ?? 0).toDouble(),
        'image': product['image'] ?? '',
        'qty': qty,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// 🔹 تحديث الكمية
  Future<void> updateQuantity(String productId, int qty) async {
    final docRef = _cartRef.doc(productId);
    if (qty <= 0) {
      await docRef.delete();
    } else {
      await docRef.update({'qty': qty});
    }
  }

  /// 🔹 حذف منتج من الكارت
  Future<void> removeFromCart(String productId) async {
    await _cartRef.doc(productId).delete();
  }

  /// 🔹 استريم للكارت
  Stream<List<Map<String, dynamic>>> cartStream() {
    return _cartRef.orderBy('addedAt', descending: true).snapshots().map((snap) {
      return snap.docs.map((d) {
        return d.data() as Map<String, dynamic>;
      }).toList();
    });
  }

  /// 🔹 جلب عناصر الكارت مرة واحدة (مفيد للأوردر)
  Future<List<Map<String, dynamic>>> getCartItems() async {
    final snap = await _cartRef.get();
    return snap.docs.map((d) => d.data() as Map<String, dynamic>).toList();
  }

  /// 🔹 مسح الكارت كله (بعد الدفع أو COD)
  Future<void> clearCart() async {
    final snap = await _cartRef.get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  /// 🔹 إجمالي السعر في الكارت
  Future<double> getCartTotal() async {
    final items = await getCartItems();
    return items.fold(
      0.0,
      (sum, item) => sum + ((item['price'] ?? 0) * (item['qty'] ?? 1)),
    );
  }

  /// 🔹 استريم لإجمالي السعر والعدد
  Stream<Map<String, dynamic>> cartSummaryStream() {
    return _cartRef.snapshots().map((snap) {
      double total = 0;
      int count = 0;
      for (var d in snap.docs) {
        final item = d.data() as Map<String, dynamic>;
        total += (item['price'] ?? 0) * (item['qty'] ?? 1);
        count += (item['qty'] ?? 1) as int;
      }
      return {'total': total, 'count': count};
    });
  }

  /// 🔹 إعادة الطلب (Reorder)
  Future<void> reorder(List items) async {
    for (var it in items) {
      await addToCart({
        'id': it['productId'],
        'name': it['name'],
        'price': it['price'],
        'image': it['image'],
      }, qty: it['qty']);
    }
  }
}

extension on FutureOr<double> {
  FutureOr<double> operator +(other) {
    throw UnimplementedError('operator + is not implemented');
  }
}
