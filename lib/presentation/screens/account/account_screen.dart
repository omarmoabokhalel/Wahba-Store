import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wahba_store/presentation/core/app_color.dart';
import 'package:wahba_store/presentation/screens/account/edit_profile_screen.dart';
import 'package:wahba_store/presentation/screens/auth/login_screen.dart';
import 'package:wahba_store/presentation/screens/orders/order_screen.dart';
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  Future<DocumentSnapshot<Map<String, dynamic>>> _getUserData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return await FirebaseFirestore.instance.collection("users").doc(uid).get();
  }

  late Future<DocumentSnapshot<Map<String, dynamic>>> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _getUserData();
  }

  void _refreshUserData() {
    setState(() {
      _userFuture = _getUserData(); // اعمل refresh للـ Future
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'my_account'.tr(),
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: AppColor.primary,
            fontFamily: GoogleFonts.libreBaskerville().fontFamily,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.black),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EditProfileScreen(),
                ),
              );
              if (result == true) {
                _refreshUserData(); // لو رجعنا من EditProfileScreen وعمل save
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("No user data found"));
          }

          final userData = snapshot.data!.data()!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundImage: userData["imageUrl"] != null
                      ? NetworkImage(userData["imageUrl"])
                      : null,
                  child: userData["imageUrl"] == null
                      ? const Icon(Icons.person, size: 60)
                      : null,
                ),
                const SizedBox(height: 20),
                Text(
                  userData["fullName"] ?? "No Name",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w400,
                    fontFamily: GoogleFonts.libreBaskerville().fontFamily,
                  ),
                ),
                Text(
                  userData["email"] ?? "",
                  style: TextStyle(color: Colors.grey[700]),
                ),
                const Divider(height: 40, thickness: 1),

                _buildInfoTile(Icons.phone, "phone_number".tr(), userData["phone"] ?? ""),
                _buildInfoTile(
                    Icons.home, "address".tr(), userData["address"] ?? ""),
                _buildInfoTile(
                  Icons.calendar_today,
                  "joined_on".tr(),
                  userData["createdAt"] != null
                      ? userData["createdAt"].toDate().toString().split(" ")[0]
                      : "Unknown",
                ),
                
    const SizedBox(height: 20),

    /// ✅ زرار My Orders
    Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.shopping_bag, color: Colors.teal),
        title:  Text("my_orders".tr()),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrdersScreen()),
          );
        },
      ),
    ),
   
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.white),
                  label:  Text(
                    "logout".tr(),
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColor.primary),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}
