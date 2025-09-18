import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nameArController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _descArController = TextEditingController();
  final TextEditingController _productDetailsController = TextEditingController();
  final TextEditingController _productDetailsArController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _oldPriceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  File? _selectedImage;
  bool _isLoading = false;
  bool _isDeal = false;
  String? _selectedCategory; // 👈 متغير للكاتيجوري

  final String cloudName = "dobrjr0sc";
  final String uploadPreset = "wahba-store";

  // 👈 قائمة الفئات المتاحة
  final List<Map<String, String>> _categories = [
    {'value': 'electronics', 'label': 'الإلكترونيات / Electronics'},
    {'value': 'tools', 'label': 'الأدوات / Tools'},
    {'value': 'supplies', 'label': 'اللوازم / Supplies'},
  ];

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<String?> _uploadToCloudinary(File imageFile) async {
    final url = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");

    final request = http.MultipartRequest("POST", url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath("file", imageFile.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final resData = jsonDecode(await response.stream.bytesToString()) as Map<String, dynamic>;
      return resData["secure_url"];
    }
    return null;
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate() || 
        _selectedImage == null || 
        _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("يرجى ملئ جميع الحقول واختيار صورة وفئة")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final imageUrl = await _uploadToCloudinary(_selectedImage!);
      if (imageUrl == null) throw Exception("حدث خطأ في رفع الصورة");

      final docRef = FirebaseFirestore.instance.collection("products").doc();

      await docRef.set({
        "productId": docRef.id,
        "name": _nameController.text.trim(),
        "nameAr": _nameArController.text.trim(),
        "description": _descController.text.trim(),
        "descriptionAr": _descArController.text.trim(),
        "productDetails": _productDetailsController.text.trim(),
        "productDetailsAr": _productDetailsArController.text.trim(),
        "price": double.parse(_priceController.text.trim()),
        "oldPrice": double.tryParse(_oldPriceController.text.trim()) ?? 0,
        "stock": int.parse(_stockController.text.trim()),
        "category": _selectedCategory, // 👈 استخدام الفئة المحددة
        "image": imageUrl,
        "isAvailable": _stockController.text.trim() != "0",
        "isDeal": _isDeal,
        "count": 1,
        "rating": 0.0,
        "createdAt": FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تم إضافة المنتج بنجاح")),
      );

      _formKey.currentState!.reset();
      setState(() {
        _selectedImage = null;
        _isDeal = false;
        _selectedCategory = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("خطأ: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("إضافة منتج")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: "اسم المنتج بالإنجليزية",
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل اسم المنتج" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _nameArController,
                  decoration: const InputDecoration(
                    labelText: "اسم المنتج بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل اسم المنتج بالعربي" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: "الوصف بالإنجليزية",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل الوصف" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _descArController,
                  decoration: const InputDecoration(
                    labelText: "الوصف بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل الوصف بالعربي" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _productDetailsController,
                  decoration: const InputDecoration(
                    labelText: "تفاصيل المنتج بالإنجليزية",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل تفاصيل المنتج" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _productDetailsArController,
                  decoration: const InputDecoration(
                    labelText: "تفاصيل المنتج بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل تفاصيل المنتج بالعربي" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "سعر المنتج",
                    border: OutlineInputBorder(),
                    prefixText: "EGP ",
                  ),
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل السعر" : null,
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _oldPriceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "السعر القديم للمنتج (اختياري)",
                    border: OutlineInputBorder(),
                    prefixText: "EGP ",
                  ),
                ),
                const SizedBox(height: 16),
                
                TextFormField(
                  controller: _stockController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "المخزون",
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      val == null || val.isEmpty ? "ادخل كمية المخزون" : null,
                ),
                const SizedBox(height: 16),
                
                // 👈 Dropdown للفئات
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: "فئة المنتج",
                    border: OutlineInputBorder(),
                  ),
                  items: _categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category['value'],
                      child: Text(category['label']!),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedCategory = value);
                  },
                  validator: (value) => value == null ? "اختر فئة المنتج" : null,
                ),
                const SizedBox(height: 20),
                
                // Switch للعروض
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "هل هو عرض اليوم؟",
                          style: TextStyle(fontSize: 16),
                        ),
                        Switch(
                          value: _isDeal,
                          onChanged: (val) => setState(() => _isDeal = val),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // قسم الصورة
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _selectedImage == null
                            ? const Column(
                                children: [
                                  Icon(Icons.image, size: 80, color: Colors.grey),
                                  Text("لم يتم تحديد صورة"),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  _selectedImage!,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.image),
                          label: Text(_selectedImage == null ? "اختر صورة" : "تغيير الصورة"),
                          onPressed: _pickImage,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // زر الإضافة
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text("إضافة منتج"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          textStyle: const TextStyle(fontSize: 18),
                        ),
                        onPressed: _addProduct,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}