import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:wahba_store/presentation/core/app_color.dart';
import 'package:wahba_store/presentation/screens/home/product_details.dart';

class CategoryWidget extends StatefulWidget {
  const CategoryWidget({
    super.key,
    required this.productId, // 👈 لازم تضيف ده
    required this.name,
    required this.image,
    required this.description,
    required this.productDetails,
    required this.price,
    required this.count,
  });

  final String productId;
  final String image;
  final String name;
  final String description;
  final String productDetails;
  final double price;
  final int count;

  @override
  State<CategoryWidget> createState() => _CategoryWidgetState();
}

class _CategoryWidgetState extends State<CategoryWidget> {
  bool _isFavourite = false;
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _listenToFavorite();
  }

  void _listenToFavorite() {
    if (user == null) return;

    FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('favorites')
        .doc(widget.productId)
        .snapshots()
        .listen((doc) {
          if (mounted) {
            setState(() {
              _isFavourite = doc.exists;
            });
          }
        });
  }

  void toggleFavorite() async {
    if (user == null) return;

    final favRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .collection('favorites')
        .doc(widget.productId);

    if (_isFavourite) {
      await favRef.delete();
    } else {
      await favRef.set({
        'productId': widget.productId,
        'name': widget.name,
        'image': widget.image,
        'description': widget.description,
        'productDetails': widget.productDetails,
        'price': widget.price,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
  }

 void addToCart() async {
  if (user == null) return;

  final cartRef = FirebaseFirestore.instance
      .collection('users')
      .doc(user!.uid)
      .collection('cart')
      .doc(widget.productId);

  // 🔹 احفظ الاسم بكلا اللغتين عشان يظهر في الكارت
  await cartRef.set({
    'productId': widget.productId,
    'name': widget.name, // الاسم الحالي (حسب اللغة المختارة)
    'nameAr': widget.name, // في حالة كان عربي
 // في حالة كان إنجليزي
    'image': widget.image,
    'price': widget.price,
    'qty': 1,
    'addedAt': FieldValue.serverTimestamp(),
  });

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text("add_to_shopping_cart".tr()))
  );
}

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return ProductDetails(
                            image: widget.image,
                            name: widget.name,
                            description: widget.description,
                            productDetails: widget.productDetails,
                            price: widget.price,
                            count: widget.count,
                            productId: widget.productId,
                          );
                        },
                      ),
                    );
                  },
                  child: AspectRatio(
                    aspectRatio: 1.3,
                    child: Image.network(
                      widget.image,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.broken_image,
                          size: 50,
                          color: Colors.grey,
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  right: 5,
                  top: 3,
                  child: GestureDetector(
                    onTap: toggleFavorite,
                    child: CircleAvatar(
                      backgroundColor: Colors.white.withOpacity(0.9),
                      child: Icon(
                        _isFavourite ? Icons.favorite : Icons.favorite_border,
                        color: _isFavourite ? Colors.red : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // باقي تفاصيل المنتج هنا ...
            // ---------- تفاصيل المنتج ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    widget.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.description,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${widget.price.toStringAsFixed(2)} EG",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColor.primary,
                        ),
                      ),
                      GestureDetector(
                        onTap: addToCart,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColor.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: const Icon(
                            LucideIcons.shoppingCart,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
