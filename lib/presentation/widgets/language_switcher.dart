import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:restart_app/restart_app.dart';

class LanguageSwitcher extends StatelessWidget {
  const LanguageSwitcher({super.key});

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('اختر اللغة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Text('🇸🇦'),
                title: Text('arabic'.tr()),
                onTap: () async {
                  Navigator.pop(dialogContext);
                  await context.setLocale(const Locale('ar', 'SA'));
                  // إعادة تشغيل التطبيق
                  Restart.restartApp();
                },
              ),
              ListTile(
                leading: const Text('🇺🇸'),
                title: Text('english'.tr()),
                onTap: () async {
                  Navigator.pop(dialogContext);
                  await context.setLocale(const Locale('en', 'US'));
                  // إعادة تشغيل التطبيق
                  Restart.restartApp();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.language),
      onPressed: () => _showLanguageDialog(context),
    );
  }
}