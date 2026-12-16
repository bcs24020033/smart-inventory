import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/services/secure_storage_service.dart';
import 'package:smart_inventory/viewmodels/theme_viewmodel.dart';
import 'package:smart_inventory/views/components/glass_card.dart';

class DelayedSecureStorageService implements ISecureStorageService {
  final Completer<String?> readCompleter = Completer<String?>();
  final Map<String, String> _storage = {};

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<String?> read(String key) => readCompleter.future;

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
  group('Foundation Defect Regression Tests (AUD-MED-01, AUD-MED-02)', () {
    test('AUD-MED-01: ThemeViewModel ignores async load completion after dispose', () async {
      final storage = DelayedSecureStorageService();
      final vm = ThemeViewModel(secureStorage: storage);

      var notified = false;
      vm.addListener(() {
        notified = true;
      });

      // Dispose before async storage read resolves
      vm.dispose();

      // Complete storage read after dispose — must not throw or notify
      storage.readCompleter.complete('dark');
      await Future<void>.delayed(Duration.zero);

      expect(notified, isFalse);
      expect(vm.themeMode, equals(ThemeMode.system));
    });

    testWidgets('AUD-MED-02: GlassCard renders customSurfaceColor without gradient override', (
      WidgetTester tester,
    ) async {
      const customColor = Color(0xAA112233);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                GlassCard(
                  key: ValueKey('custom-card'),
                  customSurfaceColor: customColor,
                  child: Text('Custom'),
                ),
                GlassCard(
                  key: ValueKey('default-card'),
                  child: Text('Default'),
                ),
              ],
            ),
          ),
        ),
      );

      final customContainer = tester.widgetList<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('custom-card')),
          matching: find.byType(Container),
        ),
      ).firstWhere((c) => c.decoration is BoxDecoration);
      final customDecoration = customContainer.decoration! as BoxDecoration;
      expect(customDecoration.color, equals(customColor));
      expect(customDecoration.gradient, isNull);

      final defaultContainer = tester.widgetList<Container>(
        find.descendant(
          of: find.byKey(const ValueKey('default-card')),
          matching: find.byType(Container),
        ),
      ).firstWhere((c) => c.decoration is BoxDecoration);
      final defaultDecoration = defaultContainer.decoration! as BoxDecoration;
      expect(defaultDecoration.gradient, isNotNull);
    });
  });
}