import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  String? imageUrl;
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection("users").doc(uid).get();

    final data = doc.data()!;
    _nameController.text = data["fullName"] ?? "";
    _phoneController.text = data["phone"] ?? "";
    _addressController.text = data["address"] ?? "";
    setState(() {
      imageUrl = data["imageUrl"];
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _pickedImage = File(pickedFile.path);
      });
    }
  }

  Future<String?> _uploadToCloudinary(File imageFile) async {
  
  final String cloudName = "dobrjr0sc";
  final String uploadPreset = "wahba-store";

    final url = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");

    final request = http.MultipartRequest("POST", url)
      ..fields["upload_preset"] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath("file", imageFile.path));

    final response = await request.send();
    final res = await http.Response.fromStream(response);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data["secure_url"]; // URL النهائي للصورة
    } else {
      debugPrint("Cloudinary upload failed: ${res.body}");
      return null;
    }
  }

  Future<void> _saveProfile() async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  String? finalImageUrl = imageUrl;

  if (_pickedImage != null) {
    final uploadedUrl = await _uploadToCloudinary(_pickedImage!);
    if (uploadedUrl != null) {
      finalImageUrl = uploadedUrl;
    }
  }

  await FirebaseFirestore.instance.collection("users").doc(uid).update({
    "fullName": _nameController.text,
    "phone": _phoneController.text,
    "address": _addressController.text,
    "imageUrl": finalImageUrl,
  });

  if (!mounted) return;
Navigator.pop(context, true); // ابعت true عشان أعرف إن فيه تعديل حصل

}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text("edit_profile".tr())),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundImage: _pickedImage != null
                      ? FileImage(_pickedImage!)
                      : (imageUrl != null ? NetworkImage(imageUrl!) : null)
                          as ImageProvider?,
                  child: (_pickedImage == null && imageUrl == null)
                      ? const Icon(Icons.person, size: 50)
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration:  InputDecoration(labelText: "full_name".tr()),
              ),
              TextFormField(
                controller: _phoneController,
                decoration:  InputDecoration(labelText: "phone_number".tr()),
              ),
              TextFormField(
                controller: _addressController,
                decoration:  InputDecoration(labelText: "address".tr()),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _saveProfile,
                child:  Text("save_changes".tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
