import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:wahba_store/data/services/local_notification_service.dart';
import 'package:wahba_store/presentation/Admin/admin_home_screen.dart';
import 'package:wahba_store/presentation/routes/routes_screen.dart';
import 'package:wahba_store/presentation/screens/auth/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp();
  // 🔔 تهيئة إشعارات الجهاز
  LocalNotificationService.initialize();

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('ar', 'SA'), // العربية - السعودية
        Locale('en', 'US'), // الإنجليزية - أمريكا
      ],
      path: 'assets/translations', // مسار ملفات الترجمة
      fallbackLocale: const Locale('ar', 'SA'), // اللغة الافتراضية
      startLocale: const Locale('ar', 'SA'), // لغة البداية
      child: const WahbaStore(),
    ),
  );
}

class WahbaStore extends StatefulWidget {
  const WahbaStore({super.key});

  @override
  State<WahbaStore> createState() => _WahbaStoreState();
}

class _WahbaStoreState extends State<WahbaStore> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      debugShowCheckedModeBanner: false,
      title: 'Wahba Store',

      // إضافة theme يدعم الـ RTL للعربية
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Cairo', // خط عربي (اختياري)
        // إعدادات RTL
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text("loading_app".tr()), // استخدام الترجمة
                  ],
                ),
              ),
            );
          }

          if (snapshot.hasData) {
            // المستخدم مسجل دخول - نحتاج فحص نوعه
            return RoleChecker(user: snapshot.data!);
          }

          return const LoginScreen(); // المستخدم غير مسجل دخول
        },
      ),
    );
  }
}

// ✅ Widget منفصل لفحص نوع المستخدم (مع تصحيح الاسم)
class RoleChecker extends StatelessWidget {
  final User user;

  const RoleChecker({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text("checking_user_type".tr()), // استخدام الترجمة
                ],
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text("error_checking_user_type".tr()),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // إعادة تحميل التطبيق
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const WahbaStore(),
                        ),
                      );
                    },
                    child: Text("retry".tr()),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: Text("sign_out".tr()),
                  ),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          // المستخدم غير موجود في قاعدة البيانات - قد يكون مستخدم جديد
          return const LoginScreen();
        }

        // فحص نوع المستخدم من البيانات
        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        final role = userData?['role'] ?? 'user'; // افتراضي: user
        final isAdmin = role == 'admin';

        print("✅ User logged in: ${user.email}, Type: $role");

        if (isAdmin) {
          // توجيه للوحة الادمن
          return const AdminHomeScreen();
        } else {
          // توجيه لشاشة المستخدم العادي
          return const RoutesScreen();
        }
      },
    );
  }
}
