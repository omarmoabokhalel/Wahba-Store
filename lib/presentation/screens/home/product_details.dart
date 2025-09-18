import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/presentation/widgets/custom_button.dart';

class ProductDetails extends StatefulWidget {
  const ProductDetails({
    super.key,
    required this.productId,
    required this.image,
    required this.name,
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
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  final user = FirebaseAuth.instance.currentUser;
  late int _count;
  bool _isFavourite = false;

  @override
  void initState() {
    super.initState();
    _count = widget.count;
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
        'price': widget.price,
        'description': widget.description,
        'productDetails': widget.productDetails,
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

    await cartRef.set({
      'productId': widget.productId,
      'name': widget.name,
      'image': widget.image,
      'price': widget.price,
      'qty': _count,
      'addedAt': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar( SnackBar(content: Text("add_to_cart".tr())));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 🔹 صورة المنتج مع الـ back و share
            Container(
              padding: const EdgeInsets.symmetric(vertical: 25),
              decoration: const BoxDecoration(
                color: Color(0xffF2F3F2),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.ios_share),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Image.network(
                    widget.image,
                    width: 325,
                    height: 200,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
            const SizedBox(height: 27),

            // 🔹 اسم + وصف + زرار قلب
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment:
                    CrossAxisAlignment.start, // مهم عشان ما يحصلش تضارب
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.description,
                          style: const TextStyle(
                            color: Color(0xff7C7C7C),
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 2, // يظهر سطرين بس
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: toggleFavorite,
                    icon: _isFavourite
                        ? const Icon(
                            Icons.favorite,
                            color: Colors.red,
                            size: 30,
                          )
                        : const Icon(Icons.favorite_border, size: 30),
                  ),
                ],
              ),
            ),

            // 🔹 زيادة/نقصان الكمية + السعر
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      setState(() {
                        if (_count > 1) _count--;
                      });
                    },
                    icon: const Icon(
                      Icons.remove,
                      size: 30,
                      color: Colors.black,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 20,
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xffE2E2E2)),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Text(
                      "$_count",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _count++;
                      });
                    },
                    icon: const Icon(Icons.add, size: 30, color: Colors.black),
                  ),
                  const Spacer(),
                  Text(
                    "${(widget.price * _count).toStringAsFixed(2)} EG",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(indent: 25, endIndent: 25, color: Color(0xffE2E2E2)),

            // 🔹 باقي الـ ExpansionTiles زي ما هي
            ExpansionTile(
              shape: const Border(bottom: BorderSide(width: 0)),
              title:  Text(
                "product_details_screen".tr(),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    widget.productDetails,
                    style: const TextStyle(
                      color: Color(0xff7C7C7C),
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(indent: 25, endIndent: 25, color: Color(0xffE2E2E2)),

            // 🔹 زرار Add to Basket
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: CustomButton(title: "add_to_cart".tr(), onPressed: addToCart),
            ),
          ],
        ),
      ),
    );
  }
}
