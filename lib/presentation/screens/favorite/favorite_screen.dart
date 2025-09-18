import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wahba_store/presentation/screens/home/product_details.dart';
import 'package:wahba_store/data/services/favorites_service.dart';

class FavoritesScreen extends StatelessWidget {
  final FavoritesService _fav = FavoritesService();
  FavoritesScreen({super.key});

  /// 🔹 بناء عنصر المفضلة مع جلب البيانات من Firebase
  Widget _buildFavoriteItem(Map<String, dynamic> item) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('products')
          .doc(item['productId'])
          .get(),
      builder: (context, productSnapshot) {
        if (!productSnapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final productData = productSnapshot.data!.data() as Map<String, dynamic>?;
        if (productData == null) {
          return const ListTile(
            title: Text('Product not found'),
            subtitle: Text('This product may have been deleted'),
          );
        }

        // 🔹 جلب البيانات حسب اللغة الحالية
        String getProductName() {
          final isArabic = context.locale.languageCode == 'ar';
          if (isArabic) {
            return productData['nameAr'] ?? productData['name'] ?? 'منتج غير معروف';
          } else {
            return productData['name'] ?? 'Unknown Product';
          }
        }

        String getProductDescription() {
          final isArabic = context.locale.languageCode == 'ar';
          if (isArabic) {
            return productData['descriptionAr'] ?? productData['description'] ?? 'لا يوجد وصف';
          } else {
            return productData['description'] ??  'No description';
          }
        }

        String getProductDetails() {
          final isArabic = context.locale.languageCode == 'ar';
          if (isArabic) {
            return productData['productDetailsAr'] ?? productData['productDetails'] ?? 'لا توجد تفاصيل';
          } else {
            return productData['productDetails'] ?? 'No details';
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
          child: Card(
            elevation: 2,
            child: ListTile(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetails(
                      image: productData['image'] ?? '',
                      name: getProductName(),
                      description: getProductDescription(),
                      productDetails: getProductDetails(),
                      price: (productData['price'] ?? 0).toDouble(),
                      count: productData['count'] ?? 1,
                      productId: item['productId'] ?? '',
                    ),
                  ),
                );
              },
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  productData['image'] ?? '',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.image_not_supported,
                    size: 80,
                    color: Colors.grey,
                  ),
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const SizedBox(
                      width: 80,
                      height: 80,
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                ),
              ),
              title: Text(
                getProductName(),
                style: const TextStyle(fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    getProductDescription(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${(productData['price'] ?? 0)} EGP",
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                ),
                onPressed: () {
                  _fav.toggleFavorite(item['productId']);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Removed from favorites'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("favorites".tr())),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _fav.favoritesStream(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final items = snap.data!;
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "no_favorites".tr(),
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => _buildFavoriteItem(items[i]),
          );
        },
      ),
    );
  }
}