import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wahba_store/presentation/screens/auth/login_screen.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? get currentUser => _auth.currentUser;
  bool _isLoading = false;
  bool _isLoadingData = true;
  
  // بيانات المستخدم
  String _userName = '';
  String _userPhone = '';
  String _userEmail = '';
  
  // Controllers للتعديل
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    if (currentUser != null) {
      setState(() => _isLoadingData = true);
      
      try {
        print("🔍 Loading admin data for user: ${currentUser!.uid}");
        
        // محاولة البحث في مجموعة users
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(currentUser!.uid)
            .get();
            
        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          print("📄 User data from 'users' collection: $data");
          
          setState(() {
            _userName = data['fullName'] ?? data['displayName'] ?? '';
            _userPhone = data['phone'] ?? data['phoneNumber'] ?? '';
            _userEmail = currentUser!.email ?? '';
          });
        } else {
          // محاولة البحث في مجموعة admins إذا لم توجد في users
          print("🔍 User not found in 'users', checking 'admins' collection");
          
          DocumentSnapshot adminDoc = await _firestore
              .collection('admins')
              .doc(currentUser!.uid)
              .get();
              
          if (adminDoc.exists) {
            final data = adminDoc.data() as Map<String, dynamic>;
            print("📄 Admin data from 'admins' collection: $data");
            
            setState(() {
              _userName = data['fullName'] ?? data['displayName'] ?? '';
              _userPhone = data['phone'] ?? data['phoneNumber'] ?? '';
              _userEmail = currentUser!.email ?? '';
            });
          } else {
            print("⚠️ User not found in both 'users' and 'admins' collections");
            
            // إنشاء بيانات افتراضية
            setState(() {
              _userName = currentUser!.displayName ?? 'system_administrator';
              _userPhone = '';
              _userEmail = currentUser!.email ?? '';
            });
          }
        }
        
        // تحديث الـ controllers
        _nameController.text = _userName;
        _phoneController.text = _userPhone;
        _emailController.text = _userEmail;
        
        print("✅ Final loaded data: Name='$_userName', Phone='$_userPhone', Email='$_userEmail'");
        
      } catch (e) {
        print("❌ Error loading admin data: $e");
        _showSnackBar('${"error"} $e', isError: true);
        
        // البيانات الافتراضية في حالة الخطأ
        setState(() {
          _userName = currentUser!.displayName ?? 'مدير النظام';
          _userPhone = '';
          _userEmail = currentUser!.email ?? '';
        });
        
        _nameController.text = _userName;
        _phoneController.text = _userPhone;
        _emailController.text = _userEmail;
      } finally {
        setState(() => _isLoadingData = false);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _updateProfile() async {
    if (_nameController.text.trim().isEmpty) {
      _showSnackBar('من فضلك ادخل اسمك', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // تحديد المجموعة المناسبة للحفظ
      String collection = 'users';
      
      // التحقق من وجود المستخدم في مجموعة admins
      DocumentSnapshot adminCheck = await _firestore
          .collection('admins')
          .doc(currentUser!.uid)
          .get();
          
      if (adminCheck.exists) {
        collection = 'admins';
      }

      // تحديث بيانات Firestore
      await _firestore.collection(collection).doc(currentUser!.uid).set({
        'fullName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'role': 'admin', // تأكيد دور المستخدم
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)); // merge: true للحفاظ على البيانات الموجودة

      // تحديث الحالة المحلية
      setState(() {
        _userName = _nameController.text.trim();
        _userPhone = _phoneController.text.trim();
        _userEmail = _emailController.text.trim();
      });

      // // تحديث الإيميل إذا تغير
      // if (_emailController.text.trim() != currentUser!.email) {
      //   await currentUser!.updateEmail(_emailController.text.trim());
      //   await currentUser!.reload();
      // }

      _showSnackBar('تم بنجاح');
    } catch (e) {
      print("❌ Error updating profile: $e");
      _showSnackBar('error : $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    if (_oldPasswordController.text.isEmpty || _newPasswordController.text.isEmpty) {
      _showSnackBar('من فضلك ادخل كلمه المرور القديمه والحديثه', isError: true);
      return;
    }

    if (_newPasswordController.text.length < 6) {
      _showSnackBar('يجب أن تكون كلمة المرور الجديدة 6 أحرف على الأقل', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // إعادة تأكيد الهوية
      final credential = EmailAuthProvider.credential(
        email: currentUser!.email!,
        password: _oldPasswordController.text,
      );
      
      await currentUser!.reauthenticateWithCredential(credential);
      
      // تغيير كلمة المرور
      await currentUser!.updatePassword(_newPasswordController.text);
      
      _oldPasswordController.clear();
      _newPasswordController.clear();
      
      _showSnackBar('تم تغيير كلمة المرور بنجاح');
    } catch (e) {
      if (e.toString().contains('wrong-password')) {
        _showSnackBar('كلمة المرور القديمة غير صحيحة.', isError: true);
      } else {
        _showSnackBar('error : $e', isError: true);
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:  Text('تسجيل خروج'),
        content:  Text('هل انت متاكد من انك تريد تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:  Text('الغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child:  Text('تسجيل الخروج', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _auth.signOut();
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
      }
    }
  }

  void _showEditDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:  Text('تعديل البيانات الشخصية'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration:  InputDecoration(
                  labelText: 'الاسم بالكامل',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                decoration:  InputDecoration(
                  labelText: 'الايميل',
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _phoneController,
                decoration:  InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:  Text('الغاء'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () {
              Navigator.pop(context);
              _updateProfile();
            },
            child: _isLoading 
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              :  Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:  Text('تغيير كلمه المرور'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _oldPasswordController,
              decoration:  InputDecoration(
                labelText: 'كلمه المرور الحاليه',
                prefixIcon: Icon(Icons.lock),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _newPasswordController,
              decoration:  InputDecoration(
                labelText: 'كلمه المرور الجديده',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _oldPasswordController.clear();
              _newPasswordController.clear();
              Navigator.pop(context);
            },
            child:  Text('الغاء'),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : () {
              Navigator.pop(context);
              _changePassword();
            },
            child: _isLoading 
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              :  Text('تغيير'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'حساب المدير',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: currentUser == null
          ? const Center(child: Text('يرجى تسجيل الدخول أولاً'))
          : _isLoadingData 
              ?  Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('تحميل ...'),
                    ],
                  ),
                )
              : SingleChildScrollView(
              child: Column(
                children: [
                  // Header with gradient
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade700, Colors.blue.shade500],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings,
                            size: 50,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _userName.isNotEmpty ? _userName : 'مدير النظام',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _userEmail.isNotEmpty ? _userEmail : (currentUser!.email ?? ''),
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Profile Options
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Personal Info Section
                        _buildSectionTitle('البيانات الشخصية'),
                        _buildProfileCard([
                          _buildProfileItem(
                            Icons.person,
                            'الاسم',
                            _userName.isNotEmpty ? _userName : '',
                            onTap: _showEditDialog,
                          ),
                          _buildProfileItem(
                            Icons.email,
                            'البريد الالكتروني',
                            _userEmail.isNotEmpty ? _userEmail : (currentUser!.email ?? ''),
                            onTap: _showEditDialog,
                          ),
                          _buildProfileItem(
                            Icons.phone,
                            'رقم الهاتف',
                            _userPhone.isNotEmpty ? _userPhone : '',
                            onTap: _showEditDialog,
                          ),
                        ]),

                        const SizedBox(height: 20),

                        // Account Settings Section
                        _buildSectionTitle('اعدادات الحساب'),
                        _buildProfileCard([
                          _buildProfileItem(
                            Icons.lock,
                            'تغيير كلمه المرور',
                            'انقر لتغيير كلمه المرور',
                            onTap: _showChangePasswordDialog,
                          ),
                          _buildProfileItem(
                            Icons.verified_user,
                            'حاله التحقق',
                            currentUser!.emailVerified ? 'محققق' : 'غير محقق',
                            trailing: Icon(
                              currentUser!.emailVerified 
                                  ? Icons.check_circle 
                                  : Icons.warning,
                              color: currentUser!.emailVerified 
                                  ? Colors.green 
                                  : Colors.orange,
                            ),
                          ),
                        ]),

                        
                        const SizedBox(height: 32),

                        // Sign Out Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _signOut,
                            icon: const Icon(Icons.logout),
                            label:  Text('تسجيل الخروج'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(children: children),
    );
  }

  Widget _buildProfileItem(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.blue.shade600),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(subtitle),
      trailing: trailing ?? (onTap != null ? const Icon(Icons.arrow_forward_ios, size: 16) : null),
      onTap: onTap,
    );
  }
}