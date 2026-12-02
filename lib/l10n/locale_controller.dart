import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'strings.dart';

/// Таңдалған тілді сақтайды және бүкіл қосымшаға хабарлайды.
class LocaleController extends ChangeNotifier {
  LocaleController._();
  static final LocaleController instance = LocaleController._();

  static const _prefsKey = 'app_language';

  Locale _locale = const Locale('kk');
  Locale get locale => _locale;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && S.supportedLanguages.contains(saved)) {
        _locale = Locale(saved);
        return;
      }
    } catch (_) {
      // баптаулар оқылмаса — әдепкі тіл
    }
    // Алғаш ашқанда — телефон тілі (егер қолдау болса)
    final system = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    if (S.supportedLanguages.contains(system)) _locale = Locale(system);
  }

  Future<void> setLanguage(String code) async {
    if (!S.supportedLanguages.contains(code) || code == _locale.languageCode) return;
    _locale = Locale(code);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, code);
    } catch (_) {}
  }
}
