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
    testWidgets('AdminBillingScreen renders Month & Year dropdowns allowing old completed bills while locking already generated periods', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminBillingMeta({
        'registrationMonth': 9,
        'registrationYear': 2026,
        'currentMonth': 12,
        'currentYear': 2026,
        'maxBillableMonth': 11,
        'maxBillableYear': 2026,
        'defaultMaintenanceAmount': 3000,
        'generatedMonths': [
          {'month': 9, 'year': 2026},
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

      // Verify Screen Header & Summary Cards
      expect(find.text('Maintenance & Billing'), findsOneWidget);
      expect(find.text('Pending Dues'), findsOneWidget);
      expect(find.text('Collected'), findsOneWidget);
      expect(find.text('Generate Bills'), findsOneWidget);
      expect(find.text('Flat Maintenance Bills'), findsOneWidget);

      // Tap Generate Bills button to open Month & Year dropdown dialog
      await tester.tap(find.text('Generate Bills'));
      await tester.pumpAndSettle();

      // Default selection picks latest ungenerated completed month (October 2026)
      expect(find.byKey(const Key('bill_month_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('bill_year_dropdown')), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('October 2026 is available to generate.'), findsOneWidget);
      final genBtnReady = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Generate for All Flats'));
      expect(genBtnReady.onPressed, isNotNull);

      // Switching Year dropdown to an older year (2025, pre-registration) keeps Generate enabled
      await tester.tap(find.byKey(const Key('bill_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();
      expect(find.text('October 2025 is available to generate.'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      // Switching back to 2026 and choosing already-generated November 2026 locks Generate
      await tester.tap(find.byKey(const Key('bill_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bill_month_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('November (Done)').last);
      await tester.pumpAndSettle();

      expect(find.text('Already Generated'), findsOneWidget);
      expect(find.text('November 2026 bills are already generated.'), findsOneWidget);
      final genBtnDone = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Generate for All Flats'));
      expect(genBtnDone.onPressed, isNull);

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

    testWidgets('AdminBillingScreen allows selecting old pre-registration months even when recent completed months are already generated', (WidgetTester tester) async {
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

      // Auto-picks ungenerated October 2026 (even though registrationMonth was Nov 2026)
      expect(find.text('October 2026 is available to generate.'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      final genBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Generate for All Flats'));
      expect(genBtn.onPressed, isNotNull);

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

    testWidgets('Admin Controls Accounts tab supports flat/owner/tenant search and Linked vs Unlinked filters', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminFlatsForTest([
        {
          'id': 'f-linked',
          'flatNumber': '101',
          'wing': 'A',
          'residentType': 'OWNER',
          'ownerName': 'Saad Vadanagara',
          'ownerPhone': '8080742420',
          'accountsCount': 2,
          'maxAccounts': 5,
          'accounts': [
            {'name': 'Saad Vadanagara', 'phone': '8080742420'},
          ],
        },
        {
          'id': 'f-unlinked',
          'flatNumber': '702',
          'wing': 'B',
          'residentType': 'TENANT',
          'ownerName': 'Ramesh Iyer',
          'tenantName': 'Ayan Khan',
          'ownerPhone': '9988776655',
          'accountsCount': 0,
          'maxAccounts': 5,
          'accounts': [],
        },
      ]);
      await tester.pumpWidget(createTestApp(const AdminControlsScreen(), provider));
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('accounts_search_field')), findsOneWidget);
      expect(find.byKey(const Key('accounts_filter_all')), findsOneWidget);
      expect(find.byKey(const Key('accounts_filter_linked')), findsOneWidget);
      expect(find.byKey(const Key('accounts_filter_unlinked')), findsOneWidget);
      expect(find.text('Flat 101'), findsOneWidget);
      expect(find.text('Flat 702'), findsOneWidget);

      // Filter: Linked only
      await tester.tap(find.byKey(const Key('accounts_filter_linked')));
      await tester.pumpAndSettle();
      expect(find.text('Flat 101'), findsOneWidget);
      expect(find.text('Flat 702'), findsNothing);

      // Filter: Unlinked only
      await tester.tap(find.byKey(const Key('accounts_filter_unlinked')));
      await tester.pumpAndSettle();
      expect(find.text('Flat 101'), findsNothing);
      expect(find.text('Flat 702'), findsOneWidget);

      // Filter: All + Search by tenant name
      await tester.tap(find.byKey(const Key('accounts_filter_all')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('accounts_search_field')), 'Ayan');
      await tester.pumpAndSettle();
      expect(find.text('Flat 101'), findsNothing);
      expect(find.text('Flat 702'), findsOneWidget);

      // Search by flat number 101
      await tester.enterText(find.byKey(const Key('accounts_search_field')), '101');
      await tester.pumpAndSettle();
      expect(find.text('Flat 101'), findsOneWidget);
      expect(find.text('Flat 702'), findsNothing);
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

    testWidgets('Generate Bills dialog supports No Penalty, Custom 1-3 Months, and Strict 3+ Months defaulter rules with live flat match counts', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminBillingMeta({
        'registrationMonth': 1,
        'registrationYear': 2026,
        'currentMonth': 12,
        'currentYear': 2026,
        'maxBillableMonth': 11,
        'maxBillableYear': 2026,
        'defaultMaintenanceAmount': 3000,
        'generatedMonths': [
          {'month': 8, 'year': 2026},
          {'month': 9, 'year': 2026},
          {'month': 10, 'year': 2026},
        ],
      });
      provider.setAdminBills([
        // Flat A-101 has 3 unpaid prior months (Aug, Sep, Oct)
        {'id': 'b1', 'flatId': 'f1', 'month': 8, 'year': 2026, 'status': 'OVERDUE', 'totalAmount': 3000, 'flat': {'id': 'f1', 'flatNumber': '101', 'wing': 'A'}},
        {'id': 'b2', 'flatId': 'f1', 'month': 9, 'year': 2026, 'status': 'OVERDUE', 'totalAmount': 3000, 'flat': {'id': 'f1', 'flatNumber': '101', 'wing': 'A'}},
        {'id': 'b3', 'flatId': 'f1', 'month': 10, 'year': 2026, 'status': 'PENDING', 'totalAmount': 3000, 'flat': {'id': 'f1', 'flatNumber': '101', 'wing': 'A'}},
        // Flat A-102 has 2 unpaid prior months (Sep, Oct)
        {'id': 'b4', 'flatId': 'f2', 'month': 9, 'year': 2026, 'status': 'PENDING', 'totalAmount': 3000, 'flat': {'id': 'f2', 'flatNumber': '102', 'wing': 'A'}},
        {'id': 'b5', 'flatId': 'f2', 'month': 10, 'year': 2026, 'status': 'PENDING', 'totalAmount': 3000, 'flat': {'id': 'f2', 'flatNumber': '102', 'wing': 'A'}},
      ]);

      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Generate Bills'));
      await tester.pumpAndSettle();

      // Verify fee defaults to defaultMaintenanceAmount (3000) when bills omit baseAmount
      expect(find.widgetWithText(TextField, '3000'), findsOneWidget);

      expect(find.text('3. Defaulter Penalty Rule (Optional)'), findsOneWidget);
      expect(find.byKey(const Key('penalty_mode_none')), findsOneWidget);
      expect(find.byKey(const Key('penalty_mode_custom')), findsOneWidget);
      expect(find.byKey(const Key('penalty_mode_strict_3')), findsOneWidget);

      // Select Custom (1-3 Mo) -> defaults to 2+ Months (matches both f1 & f2)
      await tester.ensureVisible(find.byKey(const Key('penalty_mode_custom')));
      await tester.tap(find.byKey(const Key('penalty_mode_custom')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('penalty_min_months_1')), findsOneWidget);
      expect(find.byKey(const Key('penalty_min_months_2')), findsOneWidget);
      expect(find.byKey(const Key('penalty_min_months_3')), findsOneWidget);
      expect(find.textContaining('2 flat(s) match 2+ unpaid prior month(s)'), findsOneWidget);
      expect(find.byKey(const Key('defaulter_penalty_amount_field')), findsOneWidget);
      expect(find.byKey(const Key('defaulter_penalty_note_field')), findsOneWidget);

      // Select Strict 3+ Months -> matches only f1 (1 flat)
      await tester.tap(find.byKey(const Key('penalty_mode_strict_3')));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 flat(s) match 3+ unpaid prior month(s)'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify fee defaults to last month's maintenance baseAmount (4250) when present in adminBills
      provider.setAdminBills([
        {'id': 'b1', 'flatId': 'f1', 'month': 10, 'year': 2026, 'baseAmount': 4250.0, 'status': 'PENDING', 'totalAmount': 4250.0, 'flat': {'id': 'f1', 'flatNumber': '101', 'wing': 'A'}},
      ]);
      await tester.tap(find.text('Generate Bills'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '4250'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('Admin can edit an existing fine and remove a fine with mandatory note and see it in logs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminBills([
        {
          'id': 'bill-fine-1',
          'flatId': 'f1',
          'month': 11,
          'year': 2026,
          'baseAmount': 3000.0,
          'fineAmount': 500.0,
          'fineReason': '3+ Months Late Penalty',
          'deductionAmount': 0.0,
          'lateFee': 0.0,
          'totalAmount': 3500.0,
          'status': 'PENDING',
          'flat': {
            'id': 'f1',
            'flatNumber': '701',
            'wing': 'A',
            'owner': {'name': 'Saad', 'phone': '8080742420'},
          },
        },
      ]);

      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), provider));
      await tester.pumpAndSettle();

      // Verify fine badge plus Edit Fine & Remove Fine actions render
      expect(find.textContaining('Fine: +₹500 (3+ Months Late Penalty)'), findsOneWidget);
      expect(find.text('Edit Fine'), findsOneWidget);
      expect(find.text('Remove Fine'), findsOneWidget);

      // 1. Edit Fine requires note when modifying existing fine
      await tester.tap(find.text('Edit Fine'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('adjust_fine_amount_field')), findsOneWidget);
      expect(find.byKey(const Key('adjust_fine_note_field')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('adjust_fine_amount_field')), '250');
      await tester.tap(find.text('Save Adjustments'));
      await tester.pumpAndSettle();
      expect(find.textContaining('explain'), findsOneWidget);

      // Enter note and save edited fine
      await tester.enterText(find.byKey(const Key('adjust_fine_note_field')), 'Reduced fine by 50 percent');
      await tester.tap(find.text('Save Adjustments'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Fine: +₹250'), findsOneWidget);
      expect(find.text('₹3250'), findsNWidgets(2));

      // 2. Remove Fine opens confirmation dialog requiring note
      await tester.tap(find.text('Remove Fine'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_remove_fine_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('min 3 characters'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('remove_fine_note_field')), 'Paid arrears in society office');
      await tester.tap(find.byKey(const Key('confirm_remove_fine_button')));
      await tester.pumpAndSettle();

      // Verify fine removed and total updated back to 3000
      expect(find.textContaining('Fine: +₹'), findsNothing);
      expect(find.text('₹3000'), findsNWidgets(2));

      // Verify audit logs contain both the edit and removal notes
      final logs = provider.getLogsForBill('bill-fine-1');
      expect(logs.length, greaterThanOrEqualTo(2));
      expect(logs.first['entryType'], equals('FINE_REMOVED'));
      expect(logs.first['reason'], equals('Paid arrears in society office'));
    });

    testWidgets('AdminBillingScreen shows Wing filter chips only when building has multiple wings and filters bills by wing', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. Single-wing / wingless building should NOT display Wing filter bar
      final singleWingProvider = AppStateProvider();
      singleWingProvider.setAdminMode(true);
      singleWingProvider.setAdminBills([
        {
          'id': 'b-main-1',
          'flatId': 'f1',
          'month': 11,
          'year': 2026,
          'totalAmount': 3000.0,
          'status': 'PENDING',
          'flat': {'id': 'f1', 'flatNumber': '101', 'wing': 'Main', 'owner': {'name': 'Aman'}},
        },
      ]);

      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), singleWingProvider));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('billing_wing_filter_bar')), findsNothing);

      // 2. Multi-wing building displays All Wings, Wing A, Wing B and filters cards
      final multiWingProvider = AppStateProvider();
      multiWingProvider.setAdminMode(true);
      multiWingProvider.setAdminBills([
        {
          'id': 'b-a1',
          'flatId': 'fa1',
          'month': 11,
          'year': 2026,
          'totalAmount': 3000.0,
          'status': 'PENDING',
          'flat': {'id': 'fa1', 'flatNumber': '101', 'wing': 'A', 'owner': {'name': 'Aman'}},
        },
        {
          'id': 'b-b1',
          'flatId': 'fb1',
          'month': 11,
          'year': 2026,
          'totalAmount': 3200.0,
          'status': 'PENDING',
          'flat': {'id': 'fb1', 'flatNumber': '202', 'wing': 'B', 'owner': {'name': 'Bilal'}},
        },
      ]);

      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), multiWingProvider));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('billing_wing_filter_bar')), findsOneWidget);
      expect(find.byKey(const Key('billing_wing_filter_ALL')), findsOneWidget);
      expect(find.byKey(const Key('billing_wing_filter_A')), findsOneWidget);
      expect(find.byKey(const Key('billing_wing_filter_B')), findsOneWidget);
      expect(find.textContaining('Flat 101'), findsOneWidget);
      expect(find.textContaining('Flat 202'), findsOneWidget);

      await tester.tap(find.byKey(const Key('billing_wing_filter_A')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Flat 101'), findsOneWidget);
      expect(find.textContaining('Flat 202'), findsNothing);

      await tester.tap(find.byKey(const Key('billing_wing_filter_B')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Flat 101'), findsNothing);
      expect(find.textContaining('Flat 202'), findsOneWidget);

      await tester.tap(find.byKey(const Key('billing_wing_filter_ALL')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Flat 101'), findsOneWidget);
      expect(find.textContaining('Flat 202'), findsOneWidget);
    });

    testWidgets('AdminBillingScreen paginates large bill lists with Load More button', (WidgetTester tester) async {
      final largeProvider = AppStateProvider();
      final bills = List.generate(75, (i) {
        final flatNum = '${101 + i}';
        return {
          'id': 'b-$i',
          'flatId': 'f-$i',
          'month': (i % 12) + 1,
          'year': 2026,
          'totalAmount': 2500.0,
          'status': 'PENDING',
          'flat': {'id': 'f-$i', 'flatNumber': flatNum, 'wing': 'A', 'owner': {'name': 'Owner $i'}},
        };
      });
      largeProvider.setAdminBills(bills);

      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), largeProvider));
      await tester.pumpAndSettle();

      expect(find.text('Showing 50 of 75 bills'), findsOneWidget);
      expect(find.byKey(const Key('admin_billing_top_load_more_btn')), findsOneWidget);
      expect(find.textContaining('Flat 175'), findsNothing);

      await tester.tap(find.byKey(const Key('admin_billing_top_load_more_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Showing 75 of 75 bills'), findsOneWidget);
      expect(find.byKey(const Key('admin_billing_top_load_more_btn')), findsNothing);
      await tester.scrollUntilVisible(
        find.textContaining('Flat 175'),
        600,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Flat 175'), findsOneWidget);
    });

    test('AppStateProvider.getLogsForBill supports O(1) billHint lookup', () {
      final provider = AppStateProvider();
      final logs = provider.getLogsForBill(
        'b-hint',
        billHint: {
          'id': 'b-hint',
          'statusHistory': [
            {
              'id': 'log-1',
              'reason': 'Direct hint lookup',
              'timestamp': '2026-12-20T10:00:00Z',
            },
          ],
        },
      );
      expect(logs.length, 1);
      expect(logs.first['reason'], 'Direct hint lookup');
    });
  });
}
