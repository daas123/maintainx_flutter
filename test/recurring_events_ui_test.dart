import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_expenses_screen.dart';

void main() {
  group('Admin Recurring Events UI Tests', () {
    testWidgets('AdminExpensesScreen renders tabs and floating add button', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminExpensesScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Verify Header & Tabs
      expect(find.text('Society Accounts'), findsOneWidget);
      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('Incomes'), findsOneWidget);

      // Verify Floating Action Button
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // Tap Floating Action Button to open Add Expense BottomSheet
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Record New Expense Sheet & Recurring Monthly Toggle
      expect(find.text('Record New Expense'), findsOneWidget);
      expect(find.text('Repeat Every Month'), findsOneWidget);
      expect(find.textContaining('Auto-renews monthly (e.g. Security, Lift AMC, Housekeeping)'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsOneWidget);

      // Verify Switch can be toggled
      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);
      await tester.ensureVisible(switchFinder);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(switchFinder, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 200));

      // Close Expense BottomSheet
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump(const Duration(milliseconds: 300));
    });
  });
}
