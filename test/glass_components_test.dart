import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_inventory/core/theme/app_theme.dart';
import 'package:smart_inventory/views/components/glass_button.dart';
import 'package:smart_inventory/views/components/glass_card.dart';
import 'package:smart_inventory/views/components/status_chip.dart';

void main() {
  group('Liquid Glass UI Components Tests', () {
    testWidgets('GlassCard renders child widget correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: GlassCard(child: Text('Test Glass Content')),
          ),
        ),
      );

      expect(find.text('Test Glass Content'), findsOneWidget);
      expect(find.byType(GlassCard), findsOneWidget);
    });

    testWidgets('GlassButton renders label and responds to tap', (
      WidgetTester tester,
    ) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: GlassButton(
              label: 'Click Me',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Click Me'), findsOneWidget);
      await tester.tap(find.byType(GlassButton));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('StatusChip renders status variants', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Column(
              children: [
                StatusChip(label: 'Fresh Item', type: StatusChipType.fresh),
                StatusChip(
                  label: 'Expiring Soon',
                  type: StatusChipType.warning,
                ),
                StatusChip(label: 'Expired Item', type: StatusChipType.danger),
                StatusChip(label: 'Active System', type: StatusChipType.info),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Fresh Item'), findsOneWidget);
      expect(find.text('Expiring Soon'), findsOneWidget);
      expect(find.text('Expired Item'), findsOneWidget);
      expect(find.text('Active System'), findsOneWidget);
    });
  });
}
