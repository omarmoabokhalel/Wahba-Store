import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/presentation/screens/account/account_screen.dart';
import 'package:wahba_store/presentation/screens/cart/cart_screen.dart';
import 'package:wahba_store/presentation/screens/favorite/favorite_screen.dart';
import 'package:wahba_store/presentation/screens/home/home_screen.dart';

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  int currentIndex = 0;
  List<Widget> screens = [
    HomeScreen(),
    CartScreen(),
    FavoritesScreen(),
    AccountScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        unselectedItemColor: Colors.grey,
        selectedItemColor: Colors.black,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
        showUnselectedLabels: true,
        currentIndex: currentIndex,
        onTap: (value) {
          currentIndex = value;
          setState(() {});
        },
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "home".tr(),
          ),
          
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "cart".tr(),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            label: "favorites".tr(),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_2_outlined),
            label: "account".tr(),
          ),
        ],
      ),
      body: screens[currentIndex],
    );
  }
}
