
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.nativeName,
  });

  final String code;
  final String nativeName;

  Locale get locale => Locale(code);
}

class AppLanguageController extends ChangeNotifier {
  AppLanguageController() {
    _load();
  }

  static const String _preferenceKey = 'app_language';

  static const List<AppLanguage> languages = [
    AppLanguage(code: 'en', nativeName: 'English'),
    AppLanguage(code: 'ar', nativeName: 'العربية'),
    AppLanguage(code: 'ur', nativeName: 'اردو'),
    AppLanguage(code: 'es', nativeName: 'Español'),
    AppLanguage(code: 'az', nativeName: 'Azərbaycanca'),
    AppLanguage(code: 'tr', nativeName: 'Türkçe'),
  ];

  String _languageCode = 'en';

  String get languageCode => _languageCode;

  Locale get locale => Locale(_languageCode);

  AppLanguage get selectedLanguage {
    return languages.firstWhere(
      (language) => language.code == _languageCode,
      orElse: () => languages.first,
    );
  }

  Future<void> _load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedCode = preferences.getString(_preferenceKey);

      if (savedCode != null &&
          languages.any((language) => language.code == savedCode)) {
        _languageCode = savedCode;
      }
    } catch (_) {
      // Keep English as the safe default.
    }

    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (!languages.any((language) => language.code == code)) {
      return;
    }

    if (_languageCode == code) {
      return;
    }

    _languageCode = code;
    notifyListeners();

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_preferenceKey, code);
    } catch (_) {
      // The selected language remains active for this session.
    }
  }
}

final appLanguage = AppLanguageController();
