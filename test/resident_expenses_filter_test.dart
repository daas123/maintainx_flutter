import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expense_filter_screen.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expenses_screen.dart';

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
      isAdminMode: false,
      name: 'Resident User',
      phone: '9876543210',
    );
  });

  group('Resident Expenses Month & Year Filter Navigation', () {
    testWidgets('Tapping period dropdown opens ExpenseFilterScreen and applies month/year filter', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const ExpensesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify initial non-zero total from default expenses (45k + 22k + 35k + 15k = 1,17,000)
      expect(find.text('Society Expenses'), findsOneWidget);
      expect(find.text('₹1,17,000'), findsOneWidget);

      // Tap the top-right dropdown next to Society Expenses
      final filterBtn = find.byKey(const Key('expense_period_filter_button'));
      expect(filterBtn, findsOneWidget);
      await tester.tap(filterBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Verify full navigation page ExpenseFilterScreen opened
      expect(find.byType(ExpenseFilterScreen), findsOneWidget);
      expect(find.text('Select Month & Year'), findsOneWidget);
      expect(find.text('Select Year'), findsOneWidget);
      expect(find.text('Select Month'), findsOneWidget);

      // Pick a specific year and month
      final targetYear = DateTime.now().year - 1;
      await tester.tap(find.text(targetYear.toString()));
      await tester.pump();
      await tester.tap(find.text('Oct'));
      await tester.pump();

      expect(find.text('Show Expenses for October $targetYear'), findsOneWidget);

      // Apply filter and verify navigation back to ExpensesScreen with updated period
      await tester.tap(find.text('Show Expenses for October $targetYear'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(ExpensesScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('expense_period_filter_button')),
          matching: find.text('Oct $targetYear'),
        ),
        findsOneWidget,
      );
      expect(stateProvider.selectedExpenseMonth, 10);
      expect(stateProvider.selectedExpenseYear, targetYear);
    });

    testWidgets('ExpenseFilterScreen supports selecting All Months for a year', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrapWithProvider(const ExpensesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('expense_period_filter_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final targetYear = DateTime.now().year - 1;
      await tester.tap(find.text(targetYear.toString()));
      await tester.pump();
      await tester.tap(find.text('All Months in $targetYear'));
      await tester.pump();

      await tester.tap(find.text('Show Expenses for All Months ($targetYear)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(ExpensesScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('expense_period_filter_button')),
          matching: find.text('$targetYear'),
        ),
        findsOneWidget,
      );
      expect(stateProvider.selectedExpenseMonth, isNull);
      expect(stateProvider.selectedExpenseYear, targetYear);
    });
  });
}
