import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageService extends ChangeNotifier {
  static const String _languageKey = 'app_language';
  static const String _localeKey = 'app_locale';
  
  // Singleton instance
  static LanguageService? _instance;
  static LanguageService get instance {
    _instance ??= LanguageService._();
    return _instance!;
  }
  
  // Private constructor for singleton
  LanguageService._() {
    _loadLanguage();
  }
  
  // Public constructor that returns the singleton
  factory LanguageService() => instance;
  
  Locale _locale = const Locale('en', 'US');
  
  Locale get locale => _locale;
  
  // Map language names to locale codes
  static const Map<String, Locale> _languageMap = {
    'English': Locale('en', 'US'),
    'తెలుగు': Locale('te', 'IN'),
    'हिंदी': Locale('hi', 'IN'),
  };
  
  // Reverse map: locale to language name (not const because Locale can't be const map key)
  static final Map<Locale, String> _localeToLanguage = {
    const Locale('en', 'US'): 'English',
    const Locale('te', 'IN'): 'తెలుగు',
    const Locale('hi', 'IN'): 'हिंदी',
  };
  
  static String getLanguageNameFromLocale(Locale locale) {
    return _localeToLanguage[locale] ?? 'English';
  }
  
  static Locale getLocaleFromLanguageName(String languageName) {
    return _languageMap[languageName] ?? const Locale('en', 'US');
  }
  
  static List<String> get supportedLanguages => _languageMap.keys.toList();
  
  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageName = prefs.getString(_languageKey);
      if (languageName != null && _languageMap.containsKey(languageName)) {
        _locale = _languageMap[languageName]!;
        notifyListeners();
      }
    } catch (e) {
      // Use default locale if loading fails
      _locale = const Locale('en', 'US');
    }
  }
  
  Future<void> setLanguage(String languageName) async {
    if (!_languageMap.containsKey(languageName)) {
      return;
    }
    
    _locale = _languageMap[languageName]!;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, languageName);
      await prefs.setString(_localeKey, '${_locale.languageCode}_${_locale.countryCode}');
      notifyListeners();
    } catch (e) {
      // Still update locale even if saving fails
      notifyListeners();
    }
  }
  
  String getCurrentLanguageName() {
    return getLanguageNameFromLocale(_locale);
  }
}

