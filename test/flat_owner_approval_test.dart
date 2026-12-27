import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_controls_screen.dart';
import 'package:maintain_x/features/admin/presentation/widgets/flat_accounts_bottom_sheet.dart';
import 'package:maintain_x/features/auth/presentation/screens/verification_screen.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:maintain_x/features/profile/presentation/screens/profile_screen.dart';
import 'package:maintain_x/features/profile/presentation/widgets/flat_members_bottom_sheet.dart';
import 'package:maintain_x/models/user_flat.dart';

Widget _wrapApp(Widget child, AppStateProvider provider) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: provider,
    child: MaterialApp(home: child),
  );
}

UserFlat _buildFlat({
  required String flatId,
  required String flatNo,
  String approvalStatus = 'APPROVED',
  String approvalTarget = 'BUILDING_ADMIN',
  bool isPrimaryOwner = false,
  int pendingMemberRequestsCount = 0,
  String? ownerPhone,
  String? ownerName,
}) {
  return UserFlat(
    flatId: flatId,
    flatNo: flatNo,
    buildingName: 'Al Meena Apt',
    buildingCode: 'ALMEENA',
    city: 'Mumbai',
    dues: '₹0',
    dueDateText: 'Paid up to date',
    status: 'Paid',
    approvalStatus: approvalStatus,
    approvalTarget: approvalTarget,
    isPrimaryOwner: isPrimaryOwner,
    pendingMemberRequestsCount: pendingMemberRequestsCount,
    ownerPhone: ownerPhone,
    ownerName: ownerName,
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Flat Owner Approval & Owner Edit Flow', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('UserFlat preserves approvalTarget, isPrimaryOwner, ownerPhone, and copyWith overrides', () {
      final flat = _buildFlat(
        flatId: 'flat-701',
        flatNo: 'S 701',
        approvalStatus: 'PENDING',
        approvalTarget: 'FLAT_OWNER',
        isPrimaryOwner: false,
        pendingMemberRequestsCount: 2,
        ownerPhone: '8080742420',
        ownerName: 'Saad Vadanagara',
      );

      expect(flat.approvalTarget, 'FLAT_OWNER');
      expect(flat.isPrimaryOwner, isFalse);
      expect(flat.pendingMemberRequestsCount, 2);
      expect(flat.ownerPhone, '8080742420');
      expect(flat.ownerName, 'Saad Vadanagara');

      final promoted = flat.copyWith(
        approvalStatus: 'APPROVED',
        isPrimaryOwner: true,
        pendingMemberRequestsCount: 3,
      );
      expect(promoted.approvalStatus, 'APPROVED');
      expect(promoted.approvalTarget, 'FLAT_OWNER');
      expect(promoted.isPrimaryOwner, isTrue);
      expect(promoted.pendingMemberRequestsCount, 3);
      expect(promoted.ownerPhone, '8080742420');
    });

    testWidgets('VerificationScreen distinguishes Flat Owner Approval vs Building Admin Approval', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setFlatsForTest([
        _buildFlat(
          flatId: 'flat-701',
          flatNo: 'S 701',
          approvalStatus: 'PENDING',
          approvalTarget: 'FLAT_OWNER',
          ownerPhone: '8080742420',
          ownerName: 'Primary Owner',
        ),
        _buildFlat(
          flatId: 'flat-702',
          flatNo: 'S 702',
          approvalStatus: 'PENDING',
          approvalTarget: 'BUILDING_ADMIN',
        ),
      ]);

      await tester.pumpWidget(_wrapApp(const VerificationScreen(), provider));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Owner Approval'), findsOneWidget);
      expect(find.text('Admin Approval'), findsOneWidget);
    });

    testWidgets('DashboardScreen displays Flat Owner join request banner for primary flat', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setFlatsForTest([
        _buildFlat(
          flatId: 'flat-701',
          flatNo: 'S 701',
          approvalStatus: 'APPROVED',
          approvalTarget: 'FLAT_OWNER',
          isPrimaryOwner: true,
          pendingMemberRequestsCount: 1,
          ownerPhone: '8080742420',
          ownerName: 'Saad',
        ),
      ]);
      provider.setFlatPendingRequestsForTest([
        {
          'id': 'uf-req-1',
          'flatId': 'flat-701',
          'approvalTarget': 'FLAT_OWNER',
          'user': {'name': 'Ayan Khan', 'phone': '9123456789'},
          'flat': {'id': 'flat-701', 'flatNumber': 'S 701', 'wing': 'S'},
        },
      ]);

      await tester.pumpWidget(_wrapApp(const DashboardScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Ayan Khan wants to join Flat S 701'), findsOneWidget);
      expect(find.text('Only you (Flat Owner) can approve or reject this request.'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
    });

    testWidgets('ProfileScreen shows Owner Review / Manage button and opens FlatMembersBottomSheet', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setFlatsForTest([
        _buildFlat(
          flatId: 'flat-701',
          flatNo: 'S 701',
          approvalStatus: 'APPROVED',
          approvalTarget: 'FLAT_OWNER',
          isPrimaryOwner: true,
          pendingMemberRequestsCount: 1,
          ownerPhone: '8080742420',
          ownerName: 'Saad',
        ),
        _buildFlat(
          flatId: 'flat-702',
          flatNo: 'S 702',
          approvalStatus: 'PENDING',
          approvalTarget: 'FLAT_OWNER',
        ),
      ]);
      provider.setFlatPendingRequestsForTest([
        {
          'id': 'uf-req-1',
          'flatId': 'flat-701',
          'approvalTarget': 'FLAT_OWNER',
          'user': {'name': 'Ayan Khan', 'phone': '9123456789'},
          'flat': {'id': 'flat-701', 'flatNumber': 'S 701', 'wing': 'S'},
        },
      ]);

      await tester.pumpWidget(_wrapApp(const ProfileScreen(), provider));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Owner Review'), findsOneWidget);
      expect(find.text('Manage'), findsOneWidget);

      await tester.ensureVisible(find.text('Manage'));
      await tester.tap(find.text('Manage'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(FlatMembersBottomSheet), findsOneWidget);
      expect(find.text('Ayan Khan'), findsWidgets);
    });

    testWidgets('AdminControlsScreen shows owner contact, Edit Owner & Phone button, and opens edit dialog', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      await tester.pumpWidget(_wrapApp(const AdminControlsScreen(), provider));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Owner & Phone'), findsWidgets);
      expect(find.text('Manage Accounts & Limits'), findsWidgets);

      final editOwnerBtn = find.text('Edit Owner & Phone').first;
      await tester.ensureVisible(editOwnerBtn);
      await tester.pumpAndSettle();
      await tester.tap(editOwnerBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Update Flat Details'), findsOneWidget);
      expect(find.text('Owner Name'), findsOneWidget);
      expect(find.text('Owner Mobile Number'), findsOneWidget);
      expect(find.text('Tenant Name'), findsNothing);

      // Selecting Tenant reveals Owner & Tenant Details with both Owner Name and Tenant Name
      await tester.tap(find.text('Owner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tenant').last);
      await tester.pumpAndSettle();

      expect(find.text('Owner & Tenant Details'), findsOneWidget);
      expect(find.text('Owner Name'), findsOneWidget);
      expect(find.text('Tenant Name'), findsOneWidget);
    });

    testWidgets('FlatAccountsBottomSheet hides Admin Approve/Reject for FLAT_OWNER pending requests', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();
      provider.setAdminMode(true);

      final flatData = <String, dynamic>{
        'id': 'flat-701',
        'flatNumber': '701',
        'wing': 'S',
        'ownerName': 'Saad Vadanagara',
        'ownerPhone': '8080742420',
        'residentType': 'OWNER',
        'accountsCount': 1,
        'maxAccounts': 5,
        'accounts': [
          {
            'userFlatId': 'uf-1',
            'userId': 'u-1',
            'name': 'Saad Vadanagara',
            'phone': '8080742420',
            'role': 'OWNER',
            'isPrimaryOwner': true,
            'status': 'APPROVED',
            'approvalStatus': 'APPROVED',
            'approvalTarget': 'FLAT_OWNER',
          },
          {
            'userFlatId': 'uf-2',
            'userId': 'u-2',
            'name': 'Secondary User',
            'phone': '9111222333',
            'role': 'FAMILY',
            'isPrimaryOwner': false,
            'status': 'PENDING',
            'approvalStatus': 'PENDING',
            'approvalTarget': 'FLAT_OWNER',
          },
        ],
      };

      await tester.pumpWidget(
        _wrapApp(
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => FlatAccountsBottomSheet.show(context, flatData),
                child: const Text('Open Sheet'),
              ),
            ),
          ),
          provider,
        ),
      );
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Primary Owner'), findsOneWidget);
      await tester.ensureVisible(find.text('Awaiting Flat Owner Approval'));
      expect(find.text('Awaiting Flat Owner Approval'), findsOneWidget);
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Reject'), findsNothing);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Registered Flat Owner'), findsOneWidget);
    });
  });
}
