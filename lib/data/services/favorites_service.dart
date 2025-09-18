import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoritesService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference get _favRef =>
      _db.collection('users').doc(uid).collection('favorites');

  Future<void> toggleFavorite(
    String productId, {
    Map<String, dynamic>? product,
  }) async {
    final docRef = _favRef.doc(productId);
    final snapshot = await docRef.get();

    if (snapshot.exists) {
      await docRef.delete();
    } else {
      await docRef.set({
        'productId': productId,
        'name': product?['name'] ?? '', // 🔹統一 مع CartService
        'image': product?['image'] ?? '',
        'description': product?['description'] ?? '',
        'price': (product?['price'] ?? 0).toDouble(),
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Stream of favorite docs list
  Stream<List<Map<String, dynamic>>> favoritesStream() {
    return _favRef.orderBy('addedAt', descending: true).snapshots().map(
      (snap) => snap.docs.map((d) {
        return d.data() as Map<String, dynamic>;
      }).toList(),
    );
  }

  // Stream to check single favorite (useful in widgets)
  Stream<bool> isFavoriteStream(String productId) {
    return _favRef.doc(productId).snapshots().map((snap) => snap.exists);
  }
}
