import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class EditProductScreen extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> productData;

  const EditProductScreen({
    super.key,
    required this.docId,
    required this.productData,
  });

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _nameArController;
  late TextEditingController _descController;
  late TextEditingController _descArController;
  late TextEditingController _productDetailsController;
  late TextEditingController _productDetailsArController;
  late TextEditingController _priceController;
  late TextEditingController _oldPriceController;
  late TextEditingController _stockController;

  File? _newImage;
  bool _isLoading = false;
  bool _isDeal = false;
  String? _selectedCategory; // 👈 متغير الفئة

  final String cloudName = "dobrjr0sc";
  final String uploadPreset = "wahba-store";

  // 👈 قائمة الفئات المتاحة
  final List<Map<String, String>> _categories = [
    {'value': 'electronics', 'label': 'الإلكترونيات / Electronics'},
    {'value': 'tools', 'label': 'الأدوات / Tools'},
    {'value': 'supplies', 'label': 'اللوازم / Supplies'},
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.productData["name"]);
    _nameArController = TextEditingController(text: widget.productData["nameAr"]);
    _descController = TextEditingController(text: widget.productData["description"]);
    _descArController = TextEditingController(text: widget.productData["descriptionAr"]);
    _productDetailsController = TextEditingController(text: widget.productData["productDetails"]);
    _productDetailsArController = TextEditingController(text: widget.productData["productDetailsAr"]);
    _priceController = TextEditingController(text: widget.productData["price"].toString());
    _oldPriceController = TextEditingController(text: widget.productData["oldPrice"]?.toString() ?? "0");
    _stockController = TextEditingController(text: widget.productData["stock"].toString());
    _selectedCategory = widget.productData["category"]; // 👈 تعيين الفئة الحالية
    _isDeal = widget.productData["isDeal"] ?? false;
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _newImage = File(picked.path));
  }

  Future<String?> _uploadToCloudinary(File imageFile) async {
    final url = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");
    final request = http.MultipartRequest("POST", url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath("file", imageFile.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final resData = jsonDecode(await response.stream.bytesToString());
      return resData["secure_url"];
    }
    return null;
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate() || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("يرجى ملء جميع الحقول واختيار فئة")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String imageUrl = widget.productData["image"];
      if (_newImage != null) {
        final uploadedUrl = await _uploadToCloudinary(_newImage!);
        if (uploadedUrl != null) imageUrl = uploadedUrl;
      }

      await FirebaseFirestore.instance
          .collection("products")
          .doc(widget.docId)
          .update({
        "name": _nameController.text.trim(),
        "nameAr": _nameArController.text.trim(),
        "description": _descController.text.trim(),
        "descriptionAr": _descArController.text.trim(),
        "productDetails": _productDetailsController.text.trim(),
        "productDetailsAr": _productDetailsArController.text.trim(),
        "price": double.parse(_priceController.text.trim()),
        "oldPrice": double.tryParse(_oldPriceController.text.trim()) ?? 0,
        "stock": int.parse(_stockController.text.trim()),
        "category": _selectedCategory, // 👈 حفظ الفئة المحددة
        "image": imageUrl,
        "isDeal": _isDeal,
        "isAvailable": _stockController.text.trim() != "0",
        "updatedAt": FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تم تحديث المنتج بنجاح")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("خطأ: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteProduct() async {
    // تأكيد الحذف
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تأكيد الحذف"),
        content: const Text("هل أنت متأكد من حذف هذا المنتج؟ لا يمكن التراجع عن هذا الإجراء."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("حذف"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection("products")
            .doc(widget.docId)
            .delete();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("تم حذف المنتج بنجاح")),
        );
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("خطأ في الحذف: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("تعديل المنتج")),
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
                  validator: (val) => val == null || val.isEmpty ? "ادخل اسم المنتج" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _nameArController,
                  decoration: const InputDecoration(
                    labelText: "اسم المنتج بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) => val == null || val.isEmpty ? "ادخل اسم المنتج بالعربي" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: "وصف المنتج بالإنجليزية",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) => val == null || val.isEmpty ? "ادخل الوصف" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descArController,
                  decoration: const InputDecoration(
                    labelText: "وصف المنتج بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) => val == null || val.isEmpty ? "ادخل الوصف بالعربي" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _productDetailsController,
                  decoration: const InputDecoration(
                    labelText: "تفاصيل المنتج بالإنجليزية",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) => val == null || val.isEmpty ? "ادخل تفاصيل المنتج" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _productDetailsArController,
                  decoration: const InputDecoration(
                    labelText: "تفاصيل المنتج بالعربي",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (val) => val == null || val.isEmpty ? "ادخل تفاصيل المنتج بالعربي" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "السعر الحالي",
                    border: OutlineInputBorder(),
                    prefixText: "EGP ",
                  ),
                  validator: (val) => val == null || val.isEmpty ? "ادخل السعر" : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _oldPriceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "السعر القديم (اختياري)",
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
                  validator: (val) => val == null || val.isEmpty ? "ادخل كمية المخزون" : null,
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
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _newImage != null
                              ? Image.file(
                                  _newImage!,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  widget.productData["image"],
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.broken_image,
                                    size: 100,
                                    color: Colors.grey,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _pickImage,
                          icon: const Icon(Icons.image),
                          label: Text(_newImage == null ? "تغيير صورة المنتج" : "تم اختيار صورة جديدة"),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // أزرار الحفظ والحذف
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.save),
                              label: const Text("حفظ التغييرات"),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.all(16),
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _updateProduct,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.delete),
                              label: const Text("حذف المنتج"),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.all(16),
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _deleteProduct,
                            ),
                          ),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}