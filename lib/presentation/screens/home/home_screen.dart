import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wahba_store/data/services/local_notification_service.dart';
import 'package:wahba_store/presentation/core/app_color.dart';
import 'package:wahba_store/presentation/screens/home/nonifications_screen_user.dart';
import 'package:wahba_store/presentation/screens/home/widgets/category_tab.dart';
import 'package:wahba_store/presentation/widgets/custom_search_bar.dart';
import 'package:wahba_store/presentation/widgets/language_switcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late TabController _tabController;
  String _searchQuery = "";
  bool _isFirebaseAvailable = true;

  // إضافة متغير لتتبع الإشعارات اللي تم عرضها
  static final Set<String> _displayedNotifications = <String>{};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _setupNotifications();
  }

  Future<void> _setupNotifications() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        _firestore
            .collection("notifications")
            .where("toUserId", isEqualTo: currentUser.uid)
            .orderBy("createdAt", descending: true)
            .snapshots()
            .timeout(
              const Duration(seconds: 10),
              onTimeout: (sink) {
                print("⚠️ Firestore connection timeout");
                sink.close();
              },
            )
            .listen(
              (snapshot) {
                try {
                  for (var change in snapshot.docChanges) {
                    if (change.type == DocumentChangeType.added) {
                      final data = change.doc.data() as Map<String, dynamic>;
                      final docId = change.doc.id;

                      // التحقق من إن الإشعار ده متعرضش قبل كده
                      if (!_displayedNotifications.contains(docId)) {
                        final title = data["title"] ?? "New Notification";
                        final body = data["body"] ?? "";

                        // إضافة الإشعار للقائمة عشان ميتعرضش تاني
                        _displayedNotifications.add(docId);

                        LocalNotificationService.showNotification(
                          title: title,
                          body: body,
                        );
                      }
                    }
                  }
                } catch (e) {
                  print("⚠️ Error processing notification: $e");
                }
              },
              onError: (error) {
                print("⚠️ Firestore listener error: $error");
                setState(() {
                  _isFirebaseAvailable = false;
                });
              },
            );
      }
    } catch (e) {
      print("⚠️ Firebase setup error: $e");
      setState(() {
        _isFirebaseAvailable = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _updateSearch(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "app_name".tr(),
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: AppColor.primary,
            fontFamily: GoogleFonts.libreBaskerville().fontFamily,
          ),
        ),
        actions: [
          const LanguageSwitcher(),
          IconButton(
            icon: Icon(Icons.notifications, color: AppColor.primary),
            onPressed: _isFirebaseAvailable
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return const UserNotificationsScreen();
                        },
                      ),
                    );
                  }
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Notifications are currently unavailable",
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
          ),
        ],
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: CustomSearchBar(onSearch: _updateSearch),
          ),
          if (!_isFirebaseAvailable)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              color: Colors.orange.shade100,
              child: Text(
                "⚠️ Some features may be limited due to connection issues",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.orange.shade800),
              ),
            ),
          TabBar(
            tabs: [
              Tab(
                child: Text(
                  "all".tr(),
                  style: TextStyle(color: AppColor.primary),
                ),
              ),
              Tab(
                child: Text(
                  "electronics".tr(),
                  style: TextStyle(color: AppColor.primary),
                ),
              ),
              Tab(
                child: Text(
                  "tools".tr(),
                  style: TextStyle(color: AppColor.primary),
                ),
              ),
              Tab(
                child: Text(
                  "supplies".tr(),
                  style: TextStyle(color: AppColor.primary),
                ),
              ),
            ],
            controller: _tabController,
            indicatorColor: AppColor.primary,
            labelPadding: const EdgeInsets.symmetric(horizontal: 5),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _isFirebaseAvailable
                    ? CategoryTab(
                        firestore: _firestore,
                        searchQuery: _searchQuery,
                      )
                    : _buildOfflineMessage(),
                _isFirebaseAvailable
                    ? CategoryTab(
                        firestore: _firestore,
                        category: "machine",
                        searchQuery: _searchQuery,
                      )
                    : _buildOfflineMessage(),
                _isFirebaseAvailable
                    ? CategoryTab(
                        firestore: _firestore,
                        category: "tools",
                        searchQuery: _searchQuery,
                      )
                    : _buildOfflineMessage(),
                _isFirebaseAvailable
                    ? CategoryTab(
                        firestore: _firestore,
                        category: "supplies",
                        searchQuery: _searchQuery,
                      )
                    : _buildOfflineMessage(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineMessage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            "Unable to load data",
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Please check your internet connection\nand restart the app",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _isFirebaseAvailable = true;
              });
              _setupNotifications();
            },
            icon: const Icon(Icons.refresh),
            label: const Text("Try Again"),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
