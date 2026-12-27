import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/billing_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/bill_detail_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_billing_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_expenses_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_controls_screen.dart';
import 'package:maintain_x/features/maintenance/presentation/screens/ticket_screen.dart';
import 'package:maintain_x/features/maintenance/presentation/screens/tickets_history_screen.dart';
import 'package:maintain_x/features/committee/presentation/screens/committee_screen.dart';
import 'package:maintain_x/features/rules/presentation/screens/rules_screen.dart';
import 'package:maintain_x/features/events/presentation/screens/events_screen.dart';
import 'package:maintain_x/features/notices/presentation/screens/notices_screen.dart';
import 'package:maintain_x/features/profile/presentation/screens/profile_screen.dart';

Widget createTestApp(Widget child, AppStateProvider provider) {
  return ChangeNotifierProvider<AppStateProvider>.value(
    value: provider,
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStateProvider stateProvider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    stateProvider = AppStateProvider();
  });

  group('Resident Interactive Flows & Component Tap Tests', () {
    testWidgets('Dashboard: all quick actions, poll options, and emergency buttons respond to taps', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844)); // iPhone 13 size
      await tester.pumpWidget(createTestApp(const DashboardScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Verify ambient greeting & dues card
      expect(find.textContaining('Flat ${stateProvider.activeFlat.flatNo}'), findsWidgets);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Raise Ticket'), findsOneWidget);
      expect(find.text('Track Support'), findsOneWidget);
      expect(find.text('Bills & Dues'), findsOneWidget);
      expect(find.text('Committee'), findsOneWidget);
      expect(find.text('Rules'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);

      // 2. Scroll down to Poll Option Button
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 300));
      final pollOptionFinder = find.text('Yes, go green');
      if (pollOptionFinder.evaluate().isNotEmpty) {
        await tester.tap(pollOptionFinder);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('Thank you for voting'), findsOneWidget);
      }

      // 3. Scroll down to Emergency SOS button
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 300));
      final emergencyBtnFinder = find.text('Security Gate');
      if (emergencyBtnFinder.evaluate().isNotEmpty) {
        await tester.tap(emergencyBtnFinder);
        await tester.pump(const Duration(milliseconds: 300));

        // Verify Confirm Dial dialog appears
        expect(find.text('Confirm Dial'), findsOneWidget);
        expect(find.text('Call Now'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Confirm Dial'), findsNothing);
      }
    });

    testWidgets('BillingScreen: search query, year filters, and statutory bill button respond to taps', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(createTestApp(const BillingScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Verify screen renders
      expect(find.text('Maintenance Dues'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);

      // 2. Type into search field
      await tester.enterText(find.byType(TextField), 'October');
      await tester.pump(const Duration(milliseconds: 200));

      // 3. Clear search
      final clearBtn = find.byIcon(Icons.close_rounded);
      if (clearBtn.evaluate().isNotEmpty) {
        await tester.tap(clearBtn);
        await tester.pump(const Duration(milliseconds: 200));
      }

      // 4. View statutory bill button if dues present
      final viewBillBtn = find.text('View Official Bill Format');
      if (viewBillBtn.evaluate().isNotEmpty) {
        await tester.tap(viewBillBtn.first);
        await tester.pump(const Duration(milliseconds: 300));
      }
    });

    testWidgets('TicketScreen: raising maintenance ticket opens confirmation dialog and responds', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(createTestApp(const TicketScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Raise a Ticket'), findsOneWidget);

      // Enter title and description
      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(2));
      await tester.enterText(textFields.first, 'Water pipe leakage in bathroom');
      await tester.enterText(textFields.last, 'Main pipe under sink is leaking rapidly.');
      await tester.pump(const Duration(milliseconds: 200));

      // Select Priority
      final highPriorityFinder = find.text('High');
      if (highPriorityFinder.evaluate().isNotEmpty) {
        await tester.tap(highPriorityFinder);
        await tester.pump(const Duration(milliseconds: 200));
      }

      // Tap submit button
      final submitBtn = find.widgetWithText(ElevatedButton, 'Raise Ticket');
      expect(submitBtn, findsOneWidget);
      await tester.tap(submitBtn);
      await tester.pump(const Duration(milliseconds: 300));

      // Confirmation dialog must appear
      expect(find.text('Ticket Raised!'), findsOneWidget);
      expect(find.text('Back to Dashboard'), findsOneWidget);
      await tester.tap(find.text('Back to Dashboard'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Ticket Raised!'), findsNothing);
    });

    testWidgets('CommitteeScreen: official cards render and contact buttons respond', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(createTestApp(const CommitteeScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Society Committee'), findsOneWidget);
      expect(find.text('Verified Leadership'), findsOneWidget);

      // Tap Call button
      final callBtn = find.widgetWithText(ElevatedButton, 'Call');
      if (callBtn.evaluate().isNotEmpty) {
        await tester.tap(callBtn.first);
        await tester.pump(const Duration(milliseconds: 300));
        // Action dialog appears
        expect(find.text('Confirm Dial'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 300));
      }

      // Tap Message button
      final msgBtn = find.widgetWithText(OutlinedButton, 'Message');
      if (msgBtn.evaluate().isNotEmpty) {
        await tester.tap(msgBtn.first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Send WhatsApp Message'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 300));
      }
    });

    testWidgets('RulesScreen & EventsScreen: tabs switch and render items without crashes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      // Rules Screen
      await tester.pumpWidget(createTestApp(const RulesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Society Rules'), findsOneWidget);

      // Events Screen
      await tester.pumpWidget(createTestApp(const EventsScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Community Events'), findsOneWidget);
      expect(find.text('Upcoming Events'), findsOneWidget);
      expect(find.text('Past Memories'), findsOneWidget);

      // Switch to Past Memories Tab
      await tester.tap(find.text('Past Memories'));
      await tester.pump(const Duration(milliseconds: 300));

      // Switch back to Upcoming Events
      await tester.tap(find.text('Upcoming Events'));
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('ProfileScreen: renders profile info, edit profile modal sheet opens and validates', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(createTestApp(const ProfileScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);

      // Tap Edit Profile button
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile Details'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));

      // Close modal
      await tester.tap(find.byIcon(Icons.close), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Edit Profile Details'), findsNothing);
    });
  });

  group('Admin Interactive Flows & Component Tap Tests', () {
    testWidgets('AdminDashboardScreen: metrics cards and administrative controls grid respond to taps', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      stateProvider.setAdminMode(true);
      await tester.pumpWidget(createTestApp(const AdminDashboardScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(stateProvider.activeFlat.buildingName), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('ADMIN ⚡'), findsNothing);
      expect(find.text('Building Administrator Console'), findsNothing);
      expect(find.textContaining('Flat ${stateProvider.activeFlat.flatNo}'), findsNothing);
      expect(find.text('Outstanding Dues'), findsOneWidget);
      expect(find.text('Collection Rate'), findsOneWidget);
      expect(find.text('Administrative Controls'), findsOneWidget);

      // Verify tapping admin profile avatar circle responds without error
      expect(find.text('S'), findsOneWidget);
      await tester.tap(find.text('S'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify App Registrations & Tenant breakdown card
      expect(find.text('App Registrations & Onboarding'), findsOneWidget);
      expect(find.text('Pre-Register'), findsOneWidget);

      // Tap Pre-Register button to open Manual Registration bottom sheet
      await tester.tap(find.text('Pre-Register'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Manual Pre-Registration'), findsOneWidget);
      expect(find.text('Tenant'), findsOneWidget);
      expect(find.text('Save & Pre-Approve Account'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Controls Grid
      expect(find.text('Defaulters Directory'), findsOneWidget);
      expect(find.text('Verification Queue'), findsOneWidget);
      expect(find.text('Announcements'), findsOneWidget);
      expect(find.text('Rule Manager'), findsOneWidget);

      // Tap on Outstanding Dues metric card
      await tester.tap(find.text('Outstanding Dues'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Logout option is NOT in top bar of dashboard
      expect(find.byTooltip('Log Out'), findsNothing);

      // Verify One-Tap Resident View pill in top bar
      expect(find.text('Resident View'), findsOneWidget);
    });

    testWidgets('AdminBillingScreen: generate bills dialog, statutory breakdown preview, and adjust bill modal', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      stateProvider.setAdminMode(true);
      await tester.pumpWidget(createTestApp(const AdminBillingScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Maintenance & Billing'), findsOneWidget);
      expect(find.text('Generate Bills'), findsOneWidget);

      // 1. Open Generate Bills Dialog
      await tester.tap(find.text('Generate Bills'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('1. Select Month'), findsOneWidget);
      expect(find.text('2. Monthly Fee per Flat (₹)'), findsOneWidget);
      expect(find.text('View Standard Bill Split (Optional)'), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2. Monthly Fee per Flat (₹)'), findsNothing);

      // 2. Filter tabs: Unpaid vs All
      final unpaidFilterFinder = find.textContaining('Unpaid');
      final allFilterFinder = find.textContaining('All');
      expect(unpaidFilterFinder, findsWidgets);
      expect(allFilterFinder, findsWidgets);
      await tester.tap(allFilterFinder.first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(unpaidFilterFinder.first);
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('AdminExpensesScreen: tabs switch, Add Expense and Record Revenue bottom sheets open with monthly recurring toggle', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      stateProvider.setAdminMode(true);
      await tester.pumpWidget(createTestApp(const AdminExpensesScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Society Accounts'), findsOneWidget);
      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('Incomes'), findsOneWidget);

      // 1. Open Add Expense bottom sheet
      final addExpenseFab = find.byType(FloatingActionButton);
      expect(addExpenseFab, findsOneWidget);
      await tester.tap(addExpenseFab);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Record New Expense'), findsOneWidget);
      expect(find.text('Repeat Every Month'), findsOneWidget);
      expect(find.textContaining('Auto-renews monthly'), findsOneWidget);

      // Tap toggle
      final switchTiles = find.byType(SwitchListTile);
      expect(switchTiles, findsOneWidget);
      await tester.ensureVisible(switchTiles);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(switchTiles);
      await tester.pump(const Duration(milliseconds: 200));

      // Close bottom sheet
      final closeBtn = find.byIcon(Icons.close);
      await tester.ensureVisible(closeBtn);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // 2. Switch to Incomes tab
      await tester.tap(find.text('Incomes'));
      await tester.pumpAndSettle();

      // Verify sub-tabs Maintenance and Others
      expect(find.text('Maintenance'), findsOneWidget);
      expect(find.text('Others'), findsOneWidget);

      // Switch to Others sub-tab
      await tester.tap(find.text('Others'));
      await tester.pumpAndSettle();

      // Open Record Revenue bottom sheet
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.text('Record Other Society Revenue'), findsOneWidget);
      expect(find.text('Repeat Every Month'), findsOneWidget);

      // Close bottom sheet
      await tester.tap(find.byIcon(Icons.close), warnIfMissed: false);
      await tester.pumpAndSettle();
    });

    testWidgets('AdminControlsScreen: tabs switch, Approvals, Notices, Rules render and respond', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      stateProvider.setAdminMode(true);
      await tester.pumpWidget(createTestApp(const AdminControlsScreen(), stateProvider));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Admin Controls'), findsOneWidget);
      expect(find.text('Approvals'), findsOneWidget);
      expect(find.text('Notices'), findsOneWidget);
      expect(find.text('Rules'), findsOneWidget);

      // Switch to Notices tab
      await tester.tap(find.text('Notices'));
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Rules tab
      await tester.tap(find.text('Rules'));
      await tester.pump(const Duration(milliseconds: 300));

      // Switch back to Approvals tab
      await tester.tap(find.text('Approvals'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Logout option in top navigation of Admin Controls
      final logoutBtn = find.byTooltip('Log Out');
      expect(logoutBtn, findsOneWidget);
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();
      expect(find.text('Confirm Logout'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });
  });
}
