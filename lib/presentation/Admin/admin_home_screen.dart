import 'package:flutter/material.dart';
import 'package:wahba_store/presentation/Admin/screens/add_product_screen.dart';
import 'package:wahba_store/presentation/Admin/screens/admin_profile_screen.dart';
import 'package:wahba_store/presentation/Admin/screens/notifications_screen.dart';
import 'package:wahba_store/presentation/Admin/screens/orders_screen.dart';
import 'package:wahba_store/presentation/Admin/screens/product_list_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    ProductsListScreen(),      // عرض المنتجات
    AddProductScreen(),         // إضافة منتج
    AdminOrdersScreen(),       // عرض 
    AdminNotificationsScreen(), // إشعارات الأدمن
    AdminProfileScreen(),     // ملف الأدمن
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items:  [
          BottomNavigationBarItem(
            icon: Icon(Icons.store),
            label: "المنتجات",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box),
            label: "اضافه",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: "الطلبات",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "الاشعارات",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "الحساب",
          ),
          
       
        ],
      ),
    );
  }
}
