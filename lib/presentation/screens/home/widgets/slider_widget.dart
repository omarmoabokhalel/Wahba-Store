import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/presentation/screens/home/product_details.dart';

class DealsSlider extends StatefulWidget {
  const DealsSlider({super.key});

  @override
  State<DealsSlider> createState() => _DealsSliderState();
}

class _DealsSliderState extends State<DealsSlider> {
  final PageController _pageController = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _currentPage = 0;
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_pageController.hasClients) {
        _currentPage++;
        if (_currentPage >= _pageController.positions.length) {
          _currentPage = 0;
        }
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(
    String productId,
    bool isFav,
    Map<String, dynamic> productData,
  ) async {
    if (user == null) return;

    final favRef = FirebaseFirestore.instance
        .collection("users")
        .doc(user!.uid)
        .collection("favorites")
        .doc(productId);

    if (isFav) {
      await favRef.delete();
    } else {
      await favRef.set({
        "productId": productId,
        "name": productData["product_name".tr()],
        "image": productData["image"],
        "description": productData["product_description".tr()],
        "productDetails": productData["product_details".tr()],
        "price": productData["price"],
        "oldPrice": productData["oldPrice"],
        "category": productData["category"],
        "addedAt": FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 170,
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("products")
            .where("isDeal", isEqualTo: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No deals available"));
          }

          final deals = snapshot.data!.docs;

          return PageView.builder(
            controller: _pageController,
            itemCount: deals.length,
            itemBuilder: (context, index) {
              final doc = deals[index];
              final data = doc.data() as Map<String, dynamic>;

              final productId = doc.id;
              final image = data["image"] ?? "";
              // ignore: unused_local_variable
              final category = data["category"] ?? "";
              final name = data["product_name".tr()] ?? "";
              final description = data["product_description".tr()] ?? "";
              final productDetails = data["product_details".tr()] ?? "";
              final price = (data["price"] ?? 0).toDouble();
              final oldPrice = (data["oldPrice"] ?? 0).toDouble();

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductDetails(
                          productId: productId,
                          name: name,
                          description: description,
                          productDetails: productDetails,
                          price: price,
                          count: 1,
                          image: image,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 300,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        /// Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            image,
                            height: 110,
                            width: 110,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 20),

                        /// Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Prices
                              Row(
                                children: [
                                  Text(
                                    "$price EG",
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "$oldPrice EG",
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),

                              // Product name
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),

                              // Description
                              Text(
                                description,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        /// Favorite Icon (linked with user/favorites)
                        StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("users")
                              .doc(user?.uid)
                              .collection("favorites")
                              .doc(productId)
                              .snapshots(),
                          builder: (context, favSnapshot) {
                            final isFav = favSnapshot.data?.exists ?? false;

                            return Align(
                              alignment: Alignment.topRight,

                              child: IconButton(
                                onPressed: () =>
                                    _toggleFavorite(productId, isFav, data),
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFav ? Colors.red : Colors.black,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
