import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/presentation/routes/routes_screen.dart';

class GoogleRegisterScreen extends StatefulWidget {
  final String email;
  final String? imageUrl;
  final String fullName;

  const GoogleRegisterScreen({
    super.key,
    required this.email,
    this.imageUrl,
    required this.fullName,
  });

  @override
  State<GoogleRegisterScreen> createState() => _GoogleRegisterScreenState();
}

class _GoogleRegisterScreenState extends State<GoogleRegisterScreen> {
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fullNameController.text = widget.fullName;
  }

  /// طلب صلاحية الإشعارات (iOS) وجلب وحفظ fcm token للمستخدم الحالي
  Future<void> _requestAndSaveFcmToken(String uid) async {
    try {
      // request permission (iOS). On Android this will just return granted.
      await FirebaseMessaging.instance.requestPermission();

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set({'fcmToken': token}, SetOptions(merge: true));
        debugPrint("Saved FCM token for $uid -> $token");
      } else {
        debugPrint("FCM token is null or empty");
      }
    } catch (e) {
      debugPrint("Error saving fcm token: $e");
    }
  }

  Future<void> _saveData() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final uid = user.uid;

      // حفظ بيانات المستخدم
      await FirebaseFirestore.instance.collection("users").doc(uid).set({
        "fullName": _fullNameController.text.trim(),
        "phone": _phoneController.text.trim(),
        "address": _addressController.text.trim(),
        "email": widget.email,
        "imageUrl": widget.imageUrl,
        "role": "user",
        "createdAt": Timestamp.now(),
      });

      // حفظ FCM token بعد حفظ البيانات
      await _requestAndSaveFcmToken(uid);

      if (!mounted) return;
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const RoutesScreen()),
      );
    } catch (e) {
      debugPrint("Error saving user data: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Complete Your Profile")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundImage: widget.imageUrl != null
                    ? NetworkImage(widget.imageUrl!)
                    : null,
                child: widget.imageUrl == null
                    ? const Icon(Icons.person, size: 50)
                    : null,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: "Full Name",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: "Phone Number",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: "Address",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _saveData,
                      child: const Text("Save & Continue"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}