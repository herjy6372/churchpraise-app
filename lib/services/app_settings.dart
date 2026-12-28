import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n.dart';

class AppSettings {
  static final instance = AppSettings._();
  AppSettings._();

  late SharedPreferences _prefs;
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

  final language = ValueNotifier<AppLanguage>(AppLanguage.system);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final savedLanguage = _prefs.getString('app_language');
    language.value = AppLanguage.values.firstWhere(
      (l) => l.name == savedLanguage,
      orElse: () => AppLanguage.system,
    );
    L10n.isEnglish = L10n.resolveEnglish(language.value);
    final saved = _prefs.getString('theme_mode');
    themeMode.value = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setLanguage(AppLanguage next) async {
    L10n.isEnglish = L10n.resolveEnglish(next);
    language.value = next;
    await _prefs.setString('app_language', next.name);
  }

  /// 언어 이름은 누구나 알아보도록 그 언어로 적는다
  static String languageLabel(AppLanguage l) => switch (l) {
    AppLanguage.system => tr('시스템', 'System'),
    AppLanguage.korean => '한국어',
    AppLanguage.english => 'English',
  };

  Future<void> cycleTheme() async {
    final next = switch (themeMode.value) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    themeMode.value = next;
    await _prefs.setString('theme_mode', next.name);
  }

  IconData get themeIcon => switch (themeMode.value) {
    ThemeMode.light => Icons.light_mode,
    ThemeMode.dark => Icons.dark_mode,
    _ => Icons.brightness_auto,
  };

  String get themeLabel => switch (themeMode.value) {
    ThemeMode.light => tr('라이트 모드', 'Light'),
    ThemeMode.dark => tr('다크 모드', 'Dark'),
    _ => tr('시스템', 'System'),
  };
}
