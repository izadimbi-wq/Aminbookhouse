
 // ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'appearance/appearance_controller.dart';
import 'appearance/app_language_cnontroller.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';

class AminbookhouseApp extends StatelessWidget {
  const AminbookhouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appAppearance,
      builder: (context, _) {
        return AnimatedBuilder(
          animation: appLanguage,
          builder: (context, _) {
            return MaterialApp(
              title: 'Aminbookhouse',
              debugShowCheckedModeBanner: false,

              theme: appAppearance.theme,

              // زبان انتخاب‌شده توسط کاربر
              locale: appLanguage.locale,

              // زبان‌های پشتیبانی‌شده
              supportedLocales: const [
                Locale('en'),
                Locale('ar'),
                Locale('ur'),
                Locale('es'),
                Locale('az'),
                Locale('tr'),
              ],

              // فعال‌سازی تنظیمات زبانی Flutter
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],

              home: const AminbookhouseSplashScreen(
                child: HomeScreen(),
              ),
            );
          },
        );
      },
    );
  }
}
