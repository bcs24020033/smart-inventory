// ignore_for_file: prefer_initializing_formals

import 'package:flutter/material.dart';

import '../services/secure_storage_service.dart';

/// ViewModel managing system-adaptive Light / Dark Theme states via ChangeNotifier.
class ThemeViewModel extends ChangeNotifier {
  static const String _themeStorageKey = 'app_theme_mode';

  final ISecureStorageService _secureStorage;
  ThemeMode _themeMode = ThemeMode.system;
  bool _isDisposed = false;

  ThemeViewModel({required ISecureStorageService secureStorage})
    : _secureStorage = secureStorage {
    _loadThemeFromStorage();
  }

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isLightMode => _themeMode == ThemeMode.light;
  bool get isSystemMode => _themeMode == ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    if (_isDisposed || _themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    _saveThemeToStorage(mode);
  }

  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      setThemeMode(ThemeMode.dark);
    } else if (_themeMode == ThemeMode.dark) {
      setThemeMode(ThemeMode.system);
    } else {
      setThemeMode(ThemeMode.light);
    }
  }

  /// Immediate 1-tap Light <-> Dark switch relative to the rendered [brightness].
  void toggleLightDark(Brightness currentBrightness) {
    setThemeMode(
      currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _loadThemeFromStorage() async {
    try {
      final savedTheme = await _secureStorage.read(_themeStorageKey);
      if (_isDisposed) return;
      if (savedTheme != null) {
        if (savedTheme == 'dark') {
          _themeMode = ThemeMode.dark;
        } else if (savedTheme == 'light') {
          _themeMode = ThemeMode.light;
        } else {
          _themeMode = ThemeMode.system;
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('ThemeViewModel: failed to load saved theme mode: $e');
    }
  }

  Future<void> _saveThemeToStorage(ThemeMode mode) async {
    try {
      String value = 'system';
      if (mode == ThemeMode.dark) value = 'dark';
      if (mode == ThemeMode.light) value = 'light';
      await _secureStorage.write(_themeStorageKey, value);
    } catch (e) {
      debugPrint('ThemeViewModel: failed to persist theme mode: $e');
    }
  }
}
