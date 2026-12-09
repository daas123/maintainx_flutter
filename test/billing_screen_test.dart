import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/billing/presentation/screens/billing_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStateProvider stateProvider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stateProvider = AppStateProvider();
  });

  Widget buildTestWidget() {
    return ChangeNotifierProvider<AppStateProvider>.value(
      value: stateProvider,
      child: const MaterialApp(
        home: BillingScreen(),
      ),
    );
  }

  group('Redesigned Senior-Friendly BillingScreen Tests', () {
    testWidgets('shows total pending split into previous pending and current month, plus old paid bills',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Maintenance Dues'), findsOneWidget);
      expect(find.text('Total Amount to Pay'), findsOneWidget);
      expect(find.text('Previous Pending'), findsOneWidget);
      expect(find.text('Current Month'), findsOneWidget);

      // Separated pending sections
      expect(find.text('Previous Pending Bills'), findsOneWidget);
      expect(find.text('Current Month Bill'), findsOneWidget);
      expect(find.text('September 2023'), findsOneWidget);
      expect(find.text('October 2023'), findsOneWidget);

      // Old & Paid bills section
      expect(find.text('Old & Paid Bills'), findsOneWidget);
      expect(find.text('August 2023'), findsOneWidget);
      expect(find.text('July 2023'), findsOneWidget);
    });

    testWidgets('filter tabs switch between All, Pending, and Old Bills cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Switch to Pending only
      await tester.tap(find.textContaining('Pending ('));
      await tester.pumpAndSettle();
      expect(find.text('Previous Pending Bills'), findsOneWidget);
      expect(find.text('Old & Paid Bills'), findsNothing);

      // Switch to Old Bills only
      await tester.tap(find.textContaining('Old Bills ('));
      await tester.pumpAndSettle();
      expect(find.text('Previous Pending Bills'), findsNothing);
      expect(find.text('Old & Paid Bills'), findsOneWidget);
      expect(find.text('August 2023'), findsOneWidget);
    });

    testWidgets('paying a single previous pending bill clears arrears and adds receipt',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final paid = await stateProvider.payActiveFlatDues(
        '₹1,000',
        'single',
        billId: 'mock-res-sep-2023',
        method: 'UPI',
      );
      expect(paid, isTrue);

      await tester.pumpAndSettle();

      expect(stateProvider.activeFlat.arrears, equals('₹0'));
      expect(stateProvider.activeFlat.dues, equals('₹1,500'));
      expect(find.text('Previous Pending Bills'), findsNothing);
      expect(find.text('Current Month Bill'), findsOneWidget);
      expect(stateProvider.activeFlat.paymentHistory.any((p) => p.month == 'September 2023'), isTrue);
    });
  });
}
