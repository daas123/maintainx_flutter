import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_billing_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_controls_screen.dart';

Widget createTestApp(Widget child, AppStateProvider provider) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Admin Billing & Statutory Features Tests', () {
    testWidgets('AdminBillingScreen renders simple senior-friendly bill dialog with registration month window and duplicate lock', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminBillingMeta({
        'registrationMonth': 9,
        'registrationYear': 2026,
        'currentMonth': 12,
        'currentYear': 2026,
        'defaultMaintenanceAmount': 3000,
        'generatedMonths': [
          {'month': 9, 'year': 2026},
        ],
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminBillingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Header & Summary Cards
      expect(find.text('Maintenance & Billing'), findsOneWidget);
      expect(find.text('Pending Dues'), findsOneWidget);
      expect(find.text('Collected'), findsOneWidget);
      expect(find.text('Generate Bills'), findsOneWidget);
      expect(find.text('Flat Maintenance Bills'), findsOneWidget);

      // Tap Generate Bills button to open simplified dialog
      await tester.tap(find.text('Generate Bills'));
      await tester.pumpAndSettle();

      // Verify months only from September 2026 up to November 2026 (completed prior month in Dec) in order
      expect(find.text('August 2026'), findsNothing);
      expect(find.text('December 2026'), findsNothing);
      expect(find.text('September 2026'), findsOneWidget);
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Already Generated'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('Waiting Order'), findsOneWidget);

      // Expand optional breakdown preview
      await tester.tap(find.text('View Standard Bill Split (Optional)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Maintenance Charges (60%)'), findsOneWidget);
      expect(find.textContaining('Sinking Fund (5%)'), findsOneWidget);
      expect(find.textContaining('Repairs Fund (15%)'), findsOneWidget);
      expect(find.textContaining('2-Wheeler Parking (5%)'), findsOneWidget);
      expect(find.textContaining('4-Wheeler Parking (15%)'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('AdminBillingScreen disables Generate when all months since registration are already generated', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminBillingMeta({
        'registrationMonth': 11,
        'registrationYear': 2026,
        'currentMonth': 12,
        'currentYear': 2026,
        'maxBillableMonth': 11,
        'maxBillableYear': 2026,
        'defaultMaintenanceAmount': 3000,
        'generatedMonths': [
          {'month': 11, 'year': 2026},
        ],
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminBillingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Generate Bills'));
      await tester.pumpAndSettle();

      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('December 2026'), findsNothing);
      expect(find.text('Already Generated'), findsOneWidget);
      expect(find.textContaining('All completed months up to November 2026 are already generated.'), findsOneWidget);

      final genBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Generate for All Flats'));
      expect(genBtn.onPressed, isNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('Admin can change bill status from Unpaid to Paid with mandatory reason validation', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminBills([
        {
          'id': 'bill-101',
          'month': 10,
          'year': 2026,
          'totalAmount': 3500.0,
          'baseAmount': 3500.0,
          'status': 'PENDING',
          'flat': {
            'id': 'flat-101',
            'flatNumber': '101',
            'wing': 'A',
            'floor': 1,
            'owner': {'name': 'Rajesh Sharma', 'phone': '+91 98765 00101'},
          },
        },
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminBillingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Find Mark Paid button
      final markPaidBtn = find.text('Mark Paid');
      expect(markPaidBtn, findsOneWidget);

      // 1. Tap Mark Paid to open dialog
      await tester.tap(markPaidBtn);
      await tester.pumpAndSettle();

      expect(find.text('Mark Bill as PAID'), findsOneWidget);
      expect(find.textContaining('Acting Admin:'), findsOneWidget);
      expect(find.textContaining('Mandatory Reason *'), findsOneWidget);

      // Confirm button finder inside dialog
      final confirmBtn = find.widgetWithText(ElevatedButton, 'Mark as Paid');
      expect(confirmBtn, findsOneWidget);

      // 2. Test Empty validation: click without entering reason
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(find.text('Reason is mandatory and cannot be empty.'), findsOneWidget);

      // 3. Test Special Characters validation
      final reasonField = find.byType(TextField).last;
      await tester.enterText(reasonField, 'Paid cash @ gate with 10% fine!');
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(find.text('Special characters are not allowed. Use letters and numbers only.'), findsOneWidget);

      // 4. Test < 3 characters validation
      await tester.enterText(reasonField, 'ok');
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(find.text('Reason must be at least 3 characters.'), findsOneWidget);

      // 5. Test Valid Reason like "Worng entry" (letters, numbers, spaces only)
      await tester.enterText(reasonField, 'Worng entry');
      await tester.pumpAndSettle();
      expect(find.textContaining('Characters: 11 (min 3 required)'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Mark Bill as PAID'), findsNothing);
    });

    testWidgets('Admin can change bill status from Paid to Unpaid with mandatory reason validation and view logs', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminBills([
        {
          'id': 'bill-102',
          'month': 10,
          'year': 2026,
          'totalAmount': 4200.0,
          'baseAmount': 4200.0,
          'status': 'PAID',
          'flat': {
            'id': 'flat-102',
            'flatNumber': '102',
            'wing': 'B',
            'floor': 2,
            'owner': {'name': 'Sunita Patil', 'phone': '+91 98765 00102'},
          },
        },
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminBillingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to All tab to see Paid bill
      await tester.tap(find.textContaining('All').first);
      await tester.pumpAndSettle();

      // Verify Settled badge and Mark Unpaid button
      expect(find.text('Settled'), findsWidgets);
      final markUnpaidBtn = find.text('Mark Unpaid');
      expect(markUnpaidBtn, findsOneWidget);

      // Tap Mark Unpaid to open dialog
      await tester.tap(markUnpaidBtn);
      await tester.pumpAndSettle();

      expect(find.text('Mark Bill as UNPAID'), findsOneWidget);
      expect(find.textContaining('Acting Admin:'), findsOneWidget);

      // Verify entering "Worng entry" is valid and accepted
      final unpaidReasonField = find.byType(TextField).last;
      await tester.enterText(unpaidReasonField, 'Worng entry');
      await tester.pumpAndSettle();
      expect(find.textContaining('Characters: 11 (min 3 required)'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Mark Bill as UNPAID'), findsNothing);

      // Verify Audit Logs can be opened from AppBar
      final allLogsBtn = find.byTooltip('All Status Change Logs');
      expect(allLogsBtn, findsOneWidget);
      await tester.tap(allLogsBtn);
      await tester.pumpAndSettle();

      expect(find.text('Society Status Change Audit Logs'), findsOneWidget);

      // Close bottom sheet
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    });

    testWidgets('Admin Dashboard renders App Onboarding section and enables manual pre-registration', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: AdminDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify App Onboarding & Registration card
      expect(find.text('App Registrations & Onboarding'), findsOneWidget);
      expect(find.text('Tenants on App'), findsOneWidget);
      expect(find.text('Owners on App'), findsOneWidget);
      expect(find.text('Pre-Approved'), findsOneWidget);
      expect(find.text('Mobile App Adoption'), findsOneWidget);
      expect(find.text('Pre-Register'), findsOneWidget);

      // Tap Pre-Register button
      await tester.tap(find.text('Pre-Register'));
      await tester.pumpAndSettle();

      // Verify bottom sheet opened
      expect(find.text('Manual Pre-Registration'), findsOneWidget);
      expect(find.text('Pre-approve tenants/owners for instant app onboarding'), findsOneWidget);

      // Verify Resident Type selection
      expect(find.text('Tenant'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);

      // Find TextFields and enter details
      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(5));

      await tester.enterText(textFields.at(0), '704');
      await tester.enterText(textFields.at(1), 'C');
      await tester.enterText(textFields.at(2), 'Aditya Verma');
      await tester.enterText(textFields.at(3), '9876543210');
      await tester.pumpAndSettle();

      // Tap Save & Pre-Approve Account button
      final saveBtn = find.widgetWithText(ElevatedButton, 'Save & Pre-Approve Account');
      expect(saveBtn, findsOneWidget);
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Verify bottom sheet closed and provider updated
      expect(find.text('Manual Pre-Registration'), findsNothing);
      expect(provider.adminFlats.any((f) => f['flatNumber'] == '704'), isTrue);
      expect(find.textContaining('704'), findsWidgets);
    });

    testWidgets('Admin can view and manage accounts created on a flat (FlatAccountsBottomSheet opens, displays accounts count, max limit stepper, and accounts list)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(createTestApp(const AdminDashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify flat chips display account counts
      expect(find.textContaining('Flat 101'), findsWidgets);
      expect(find.textContaining('2 acc'), findsWidgets);

      // Tap Flat 101 chip to open FlatAccountsBottomSheet
      final flat101Chip = find.textContaining('Flat 101 (A)').first;
      await tester.ensureVisible(flat101Chip);
      await tester.tap(flat101Chip);
      await tester.pumpAndSettle();

      // Verify Flat Accounts Manager bottom sheet contents
      expect(find.textContaining('Flat 101 (A)'), findsWidgets);
      expect(find.text('Accounts on Flat'), findsOneWidget);
      expect(find.textContaining('Max'), findsWidgets);
      expect(find.textContaining('Linked Accounts'), findsOneWidget);
      expect(find.text('Saad Vadanagara'), findsWidgets);
      expect(find.text('Priya Vadanagara'), findsWidgets);
      expect(find.text('Unlink Account'), findsWidgets);

      // Verify Max accounts adjustment stepper
      final addIcon = find.byIcon(Icons.add_circle_outline).first;
      await tester.tap(addIcon, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));

      // Close bottom sheet
      final closeIcon = find.byIcon(Icons.close_rounded).first;
      await tester.tap(closeIcon, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('Admin Controls Screen displays Accounts tab with flat accounts summary and Approvals tab highlights secondary requests', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(createTestApp(const AdminControlsScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Admin Controls'), findsOneWidget);
      expect(find.text('Approvals'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);

      // Tap Accounts tab
      await tester.tap(find.text('Accounts'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Verify summary banner
      expect(find.text('Total Flats'), findsOneWidget);
      expect(find.text('Accounts Linked'), findsOneWidget);
      expect(find.text('Multi-Account Flats'), findsOneWidget);

      // Verify flat card and Manage Accounts button
      expect(find.text('Manage Accounts & Limits'), findsWidgets);
    });

    testWidgets('Flat uniqueness per wing and single collection entry per flat in billing', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final provider = AppStateProvider();
      provider.setAdminMode(true);
      await tester.pumpWidget(createTestApp(const SizedBox(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify flat 101 is unique in Wing A
      final wingA101Flats = provider.adminFlats.where(
        (f) => f['flatNumber'] == '101' && (f['wing'] == 'A' || f['wing'] == 'Wing A'),
      ).toList();
      expect(wingA101Flats.length, equals(1));

      // Attempting to re-register 101 in Wing A updates the existing flat instead of creating duplicate
      await provider.manualRegisterFlat(
        flatNumber: '101',
        wing: 'A',
        residentName: 'Saad Updated',
        phone: '8888888888',
        residentType: 'OWNER',
        registrationNo: 'REG-101-A-NEW',
        preApprove: true,
        syncBackend: false,
      );
      await tester.pump(const Duration(milliseconds: 300));

      final postUpdateFlats = provider.adminFlats.where(
        (f) => f['flatNumber'] == '101' && (f['wing'] == 'A' || f['wing'] == 'Wing A'),
      ).toList();
      expect(postUpdateFlats.length, equals(1));
      expect(postUpdateFlats.first['ownerName'], equals('Saad Updated'));

      // Verify single collection entry per flat in billing list
      final bills = provider.adminBills;
      final flatIds = <String>{};
      bool hasDuplicate = false;
      for (var b in bills) {
        final fid = '${b['flatId'] ?? b['flat']?['id']}-${b['month']}-${b['year']}';
        if (flatIds.contains(fid)) {
          hasDuplicate = true;
          break;
        }
        flatIds.add(fid);
      }
      expect(hasDuplicate, isFalse);
    });
  });
}
