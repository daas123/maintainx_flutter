import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_billing_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_controls_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_expenses_screen.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:maintain_x/features/profile/presentation/screens/profile_screen.dart';
import 'package:maintain_x/models/user_flat.dart';

Widget _wrap(Widget child, AppStateProvider provider) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Building Admin Discrepancy Fixes', () {
    test('allBillStatusLogs merges backend statusHistory from adminBills with enriched metadata', () {
      final provider = AppStateProvider();
      provider.setAdminBills([
        {
          'id': 'bill-uuid-1',
          'month': 11,
          'year': 2026,
          'status': 'PAID',
          'totalAmount': 3500,
          'flat': {
            'id': 'flat-1',
            'flatNumber': 'S-701',
            'wing': 'S',
            'ownerName': 'Saad Vadanagara',
          },
          'statusHistory': [
            {
              'id': 'hist-1',
              'previousStatus': 'PENDING',
              'newStatus': 'PAID',
              'reason': 'Bank NEFT verified',
              'changedBy': 'Secretary',
              'timestamp': '2026-12-01T10:00:00.000Z',
            },
          ],
        },
      ]);

      final logs = provider.allBillStatusLogs;
      expect(logs.length, 1);
      expect(logs.first['flatNumber'], 'S-701');
      expect(logs.first['wing'], 'S');
      expect(logs.first['ownerName'], 'Saad Vadanagara');
      expect(logs.first['reason'], 'Bank NEFT verified');
    });

    test('deleteIncome accepts String UUID without throwing TypeError', () async {
      final provider = AppStateProvider();
      final result = await provider.deleteIncome('550e8400-e29b-41d4-a716-446655440000');
      expect(result, isA<bool>());
    });

    test('manualRegisterFlat defaults empty wing to Main when local', () async {
      final provider = AppStateProvider();
      final ok = await provider.manualRegisterFlat(
        flatNumber: 'G-01',
        wing: '',
        residentName: 'Shop Owner',
        phone: '9988776655',
        residentType: 'OWNER',
        registrationNo: '',
        syncBackend: false,
      );
      expect(ok, isTrue);
      final added = provider.adminFlats.firstWhere((f) => f['flatNumber'] == 'G-01');
      expect(added['wing'], 'Main');
    });

    testWidgets('AdminDashboardScreen renders cleanly on 360px narrow phone without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(_wrap(const AdminDashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(provider.activeFlat.buildingName), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('ADMIN ⚡'), findsNothing);
      expect(find.text('Building Administrator Console'), findsNothing);
      expect(find.text('Verification Queue'), findsOneWidget);
      expect(find.text('Announcements'), findsOneWidget);
      expect(find.text('Rule Manager'), findsOneWidget);
    });

    testWidgets('AdminControlsScreen renders 5 scrollable tabs on 360px phone and syncs initialTabIndex via didUpdateWidget', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(_wrap(const AdminControlsScreen(initialTabIndex: 0), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Approvals'), findsOneWidget);
      expect(find.text('Notices'), findsOneWidget);
      expect(find.text('Rules'), findsOneWidget);

      await tester.pumpWidget(_wrap(const AdminControlsScreen(initialTabIndex: 3), provider));
      await tester.pumpAndSettle();

      expect(find.text('No notices published.'), findsOneWidget);
    });

    testWidgets('AdminBillingScreen displays flat.ownerName fallback, billNo, and formatted dates in statutory preview', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);
      provider.setAdminBills([
        {
          'id': 'uuid-bill-701',
          'billNo': '701\\26-27',
          'billDate': '2026-11-01T00:00:00.000Z',
          'dueDate': '2026-11-25T00:00:00.000Z',
          'month': 11,
          'year': 2026,
          'totalAmount': 0.0,
          'baseAmount': 0.0,
          'status': 'PAID',
          'breakdown': [
            {'head': 'Exempted Maintenance', 'amount': 0},
          ],
          'flat': {
            'id': 'flat-701',
            'flatNumber': '701',
            'wing': 'S',
            'ownerName': 'Nadeem Merchant',
            'ownerPhone': '9111122222',
          },
        },
      ]);

      await tester.pumpWidget(_wrap(const AdminBillingScreen(), provider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('All (1)'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Nadeem Merchant'), findsOneWidget);

      await tester.tap(find.textContaining('Flat 701'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bill #701\\26-27'), findsOneWidget);
      expect(find.textContaining('2026-11-01'), findsOneWidget);
      expect(find.textContaining('2026-11-25'), findsOneWidget);
      expect(find.text('Exempted Maintenance'), findsOneWidget);
    });

    testWidgets('AdminExpensesScreen safely renders empty filterPeriod and shows LIFT + Edit Income options', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(_wrap(const AdminExpensesScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Society Accounts'), findsOneWidget);

      // Open Add Expense sheet and confirm Lift category item exists in dropdown
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Record New Expense'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      expect(find.text('Lift / Elevator Service'), findsWidgets);
    });

    testWidgets('AdminExpensesScreen allows editing only unbilled current-month expenses and locks billed ones', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(
        _wrap(
          const AdminExpensesScreen(
            initialExpenses: [
              {
                'id': 'exp-uuid-123',
                'title': 'Water Supply',
                'subtitle': 'Tanker refill',
                'description': 'Tanker refill',
                'category': 'WATER',
                'amount': '₹5,000',
                'rawAmount': 5000,
                'month': 12,
                'year': 2026,
                'date': 'Paid on Dec 15',
                'isRecurring': false,
                'isBilled': false,
                'isEditable': true,
              },
              {
                'id': 'exp-uuid-456',
                'title': 'Housekeeping',
                'subtitle': 'Nov cleaning',
                'description': 'Nov cleaning',
                'category': 'CLEANING',
                'amount': '₹3,000',
                'rawAmount': 3000,
                'month': 11,
                'year': 2026,
                'date': 'Paid on Nov 20',
                'isRecurring': false,
                'isBilled': true,
                'isEditable': false,
              },
            ],
          ),
          provider,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Billed item displays lock badge; only the unbilled current-month item shows Edit
      expect(find.text('Billed'), findsOneWidget);
      final editFinder = find.text('Edit');
      expect(editFinder, findsOneWidget);
      await tester.ensureVisible(editFinder);
      await tester.tap(editFinder);
      await tester.pumpAndSettle();

      expect(find.text('Edit Expense'), findsOneWidget);
      expect(find.text('5000'), findsOneWidget);
      expect(find.text('Tanker refill'), findsWidgets);
      expect(
        find.byWidgetPredicate((w) => w is EditableText && w.controller.text == 'Tanker refill'),
        findsOneWidget,
      );
      expect(find.text('Save Changes'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('Admin mode top bar displays Building Name and switches across multiple Admin buildings', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      UserFlat makeFlat({
        required int societyId,
        required String flatId,
        required String flatNo,
        required String buildingName,
        required bool isAdmin,
      }) {
        return UserFlat(
          societyId: societyId,
          flatId: flatId,
          flatNo: flatNo,
          wing: 'A',
          buildingName: buildingName,
          buildingCode: 'CODE$societyId',
          city: 'Mumbai',
          dues: '₹0',
          dueDateText: 'No Outstanding Dues',
          status: 'Paid',
          approvalStatus: 'APPROVED',
          isPrimaryOwner: true,
          isBuildingAdmin: isAdmin,
          expenses: const [],
          notices: const [],
          rules: const [],
          activities: const [],
          notifications: const [],
          paymentHistory: const [],
          currentDues: '₹0',
          arrears: '₹0',
          arrearsMonth: '',
        );
      }

      final provider = AppStateProvider();
      provider.setFlatsForTest([
        makeFlat(societyId: 5, flatId: 'f-pearl', flatNo: '304', buildingName: 'Pearl aosis', isAdmin: false),
        makeFlat(societyId: 6, flatId: 'f-almena', flatNo: 'S-701', buildingName: 'al meena apt', isAdmin: true),
        makeFlat(societyId: 7, flatId: 'f-sun', flatNo: '101', buildingName: 'Sunshine Towers', isAdmin: true),
      ], activeIndex: 1);
      provider.setAdminMode(true);

      // 1. AdminDashboardScreen shows active Building Name prominently in AppBar & Switcher sheet lists both Admin buildings
      await tester.pumpWidget(_wrap(const AdminDashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('al meena apt'), findsWidgets);

      await tester.tap(find.text('al meena apt').first);
      await tester.pumpAndSettle();

      expect(find.text('Switch Building / Portal'), findsOneWidget);
      expect(find.text('ADMIN BUILDINGS (2)'), findsOneWidget);
      expect(find.text('Sunshine Towers'), findsOneWidget);
      expect(find.text('Pearl aosis'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 2. Billing tab displays active Building Name without switcher; Controls tab allows switching
      await tester.pumpWidget(_wrap(const AdminBillingScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('al meena apt'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_drop_down_rounded), findsNothing);
      await tester.tap(find.text('al meena apt'));
      await tester.pumpAndSettle();
      expect(find.text('Switch Building / Portal'), findsNothing);

      await tester.pumpWidget(_wrap(const AdminControlsScreen(initialTabIndex: 0), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('al meena apt'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_drop_down_rounded), findsOneWidget);
      await tester.tap(find.text('al meena apt'));
      await tester.pumpAndSettle();
      expect(find.text('Switch Building / Portal'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // 3. When active flat is non-admin (Pearl aosis), DashboardScreen & ProfileScreen top card hide Admin switch mode
      provider.setFlatsForTest(provider.flats, activeIndex: 0);
      provider.setAdminMode(false);
      await tester.pumpWidget(_wrap(const DashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(provider.hasActiveBuildingAdminAccess, isFalse);
      expect(provider.isUserAdmin, isFalse);
      expect(find.text('Admin Portal'), findsNothing);

      await tester.pumpWidget(_wrap(const ProfileScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(provider.hasAnyAdminAccess, isTrue);
      expect(provider.hasActiveBuildingAdminAccess, isFalse);
      expect(find.textContaining('Active Role'), findsNothing);
      expect(find.textContaining('Resident Portal'), findsNothing);
      expect(find.text('Pearl aosis'), findsWidgets);
      expect(find.text('Resident View'), findsNothing);
      expect(find.text('Admin Portal'), findsNothing);
      expect(find.text('Building Admin'), findsNWidgets(2));
      expect(find.text('Admin Console'), findsNWidgets(2));

      // 4. Switching active flat to admin building (al meena apt) enables Admin Portal switch on both Dashboard & Profile
      provider.setFlatsForTest(provider.flats, activeIndex: 1);
      provider.setAdminMode(false);
      await tester.pumpWidget(_wrap(const DashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(provider.hasActiveBuildingAdminAccess, isTrue);
      expect(provider.isUserAdmin, isTrue);
      expect(find.text('Admin Portal'), findsOneWidget);

      await tester.pumpWidget(_wrap(const ProfileScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('al meena apt'), findsWidgets);
      expect(find.text('Resident View'), findsOneWidget);
      expect(find.text('Admin Portal'), findsOneWidget);

      // 5. ProfileScreen for non-admin user shows only current building name at top and hides portal switch
      final residentProvider = AppStateProvider();
      residentProvider.setFlatsForTest([
        makeFlat(societyId: 5, flatId: 'f-pearl', flatNo: '304', buildingName: 'Pearl aosis', isAdmin: false),
      ], activeIndex: 0);
      await tester.pumpWidget(_wrap(const ProfileScreen(), residentProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(residentProvider.hasAnyAdminAccess, isFalse);
      expect(residentProvider.hasActiveBuildingAdminAccess, isFalse);
      expect(find.text('Pearl aosis'), findsWidgets);
      expect(find.textContaining('Active Role'), findsNothing);
      expect(find.text('Resident View'), findsNothing);
      expect(find.text('Admin Portal'), findsNothing);
    });
  });
}
