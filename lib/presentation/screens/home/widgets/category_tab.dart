import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wahba_store/presentation/core/app_color.dart';
import 'package:wahba_store/presentation/screens/home/widgets/slider_widget.dart';
import 'package:wahba_store/presentation/widgets/category_widget.dart';

class CategoryTab extends StatelessWidget {
  final FirebaseFirestore firestore;
  final String? category;
  final String searchQuery;

  const CategoryTab({
    super.key,
    required this.firestore,
    this.category,
    this.searchQuery = "",
  });

  @override
  Widget build(BuildContext context) {
    Query query = firestore.collection("products");

    if (category != null && category!.isNotEmpty) {
      query = query.where("category", isEqualTo: category);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 15),

          /// Deals section
          if (category == null) ...[
            const DealsSlider(),
            const SizedBox(height: 15),
          ],

          /// Recommended
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              "all_products".tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColor.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),

          /// Products Grid
          StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No products available"));
              }

              var products = snapshot.data!.docs;

              // فلترة بالسيرش
              if (searchQuery.isNotEmpty) {
                products = products.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data["product_name".tr()] ?? "").toString().toLowerCase();
                  return name.contains(searchQuery);
                }).toList();
              }

              if (products.isEmpty) {
                return  Center(
                  child: Text("No_match_search".tr()),
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: products.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final data = products[index].data() as Map<String, dynamic>;
                    return CategoryWidget(
                      image: data["image"] ?? "",
                      name: data["product_name".tr()] ?? "",
                      description: data["product_description".tr()] ?? "",
                      productDetails: data["product_details".tr()] ?? "",
                      price: (data["price"] ?? 0).toDouble(),
                      count: data["count"] ?? 1,
                      productId: products[index].id,
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
