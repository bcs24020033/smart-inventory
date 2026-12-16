import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/services/secure_storage_service.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';

class MockSecureStorageService implements ISecureStorageService {
  final Map<String, String> _storage = {};

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<String?> read(String key) async {
    return _storage[key];
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }

  @override
  Future<void> clearAll() async {
    _storage.clear();
  }
}

void main() {
  group('ThemeViewModel Tests', () {
    late MockSecureStorageService mockStorage;
    late ThemeViewModel themeViewModel;

    setUp(() {
      mockStorage = MockSecureStorageService();
      themeViewModel = ThemeViewModel(secureStorage: mockStorage);
    });

    test('Initial theme mode is ThemeMode.system', () {
      expect(themeViewModel.themeMode, equals(ThemeMode.system));
      expect(themeViewModel.isSystemMode, isTrue);
    });

    test('setThemeMode updates state and notifies listeners', () async {
      int notifyCount = 0;
      themeViewModel.addListener(() {
        notifyCount++;
      });

      themeViewModel.setThemeMode(ThemeMode.dark);

      expect(themeViewModel.themeMode, equals(ThemeMode.dark));
      expect(themeViewModel.isDarkMode, isTrue);
      expect(notifyCount, equals(1));

      final savedTheme = await mockStorage.read('app_theme_mode');
      expect(savedTheme, equals('dark'));
    });

    test('toggleTheme cycles through light, dark, and system modes', () {
      // System -> Light
      themeViewModel.toggleTheme();
      expect(themeViewModel.themeMode, equals(ThemeMode.light));

      // Light -> Dark
      themeViewModel.toggleTheme();
      expect(themeViewModel.themeMode, equals(ThemeMode.dark));

      // Dark -> System
      themeViewModel.toggleTheme();
      expect(themeViewModel.themeMode, equals(ThemeMode.system));
    });
  });
}
