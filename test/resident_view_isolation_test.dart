import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/billing_screen.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expenses_screen.dart';
import 'package:maintain_x/features/notices/presentation/screens/notices_screen.dart';
import 'package:maintain_x/features/rules/presentation/screens/rules_screen.dart';

Widget _wrapWithProvider(Widget child, AppStateProvider provider) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStateProvider stateProvider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stateProvider = AppStateProvider();
    stateProvider.initializeFromCache(
      isAuthenticated: true,
      isAdminMode: true,
      name: 'Admin User',
      phone: '9876543210',
    );
  });

  group('Resident View Isolation from Admin Actions', () {
    testWidgets('ExpensesScreen never shows Add Expense button even for admin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const ExpensesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Society Expenses'), findsOneWidget);
      expect(find.text('Add Expense'), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('BillingScreen never shows Generate Monthly Bills or Admin Console even for admin', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const BillingScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Maintenance Dues'), findsOneWidget);
      expect(find.text('Society Billing Console'), findsNothing);
      expect(find.textContaining('Generate Monthly Bills'), findsNothing);
    });

    testWidgets('RulesScreen never shows Add Rule or delete controls in Resident View', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const RulesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Society Rules'), findsOneWidget);
      expect(find.text('Add Rule'), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    });

    testWidgets('NoticesScreen never shows create notice + button in Resident View', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const NoticesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Notices & Events'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
    });

    testWidgets('Tapping avatar on AdminDashboardScreen resets isAdminMode to false before going to /profile', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const AdminDashboardScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(stateProvider.isAdminMode, isTrue);
      await tester.tap(find.text('A'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(stateProvider.isAdminMode, isFalse);
    });

    testWidgets('DashboardScreen displays active building name at top without greeting or weather', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      stateProvider.setAdminMode(false);
      await tester.pumpWidget(_wrapWithProvider(const DashboardScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(stateProvider.activeFlat.buildingName), findsWidgets);
      expect(find.text('Good Morning'), findsNothing);
      expect(find.text('Good Afternoon'), findsNothing);
      expect(find.text('Good Evening'), findsNothing);
      expect(find.textContaining('°C'), findsNothing);
      expect(find.textContaining('AQI'), findsNothing);
    });
  });
}
