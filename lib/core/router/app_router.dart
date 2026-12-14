import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/billing_screen.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expenses_screen.dart';
import 'package:maintain_x/features/notices/presentation/screens/notices_screen.dart';
import 'package:maintain_x/shared/widgets/main_layout.dart';
import 'package:maintain_x/features/auth/presentation/screens/login_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/help_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/otp_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/verification_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/search_society_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/join_flat_screen.dart';
import 'package:maintain_x/features/payments/presentation/screens/payment_screen.dart';
import 'package:maintain_x/features/maintenance/presentation/screens/ticket_screen.dart';
import 'package:maintain_x/features/rules/presentation/screens/rules_screen.dart';
import 'package:maintain_x/features/profile/presentation/screens/profile_screen.dart';
import 'package:maintain_x/features/dashboard/presentation/screens/notifications_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/flat_detail_screen.dart';
import 'package:maintain_x/features/billing/presentation/screens/bill_detail_screen.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expense_detail_screen.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expense_filter_screen.dart';
import 'package:maintain_x/features/notices/presentation/screens/notice_detail_screen.dart';
import 'package:maintain_x/features/notices/presentation/screens/create_notice_screen.dart';
import 'package:maintain_x/features/committee/presentation/screens/committee_screen.dart';
import 'package:maintain_x/features/events/presentation/screens/events_screen.dart';
import 'package:maintain_x/features/maintenance/presentation/screens/tickets_history_screen.dart';
import 'package:maintain_x/features/admin/presentation/widgets/admin_layout.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_billing_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_expenses_screen.dart';
import 'package:maintain_x/features/admin/presentation/screens/admin_controls_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorHomeKey = GlobalKey<NavigatorState>(debugLabel: 'homeShell');
final GlobalKey<NavigatorState> _shellNavigatorBillingKey = GlobalKey<NavigatorState>(debugLabel: 'billingShell');
final GlobalKey<NavigatorState> _shellNavigatorExpensesKey = GlobalKey<NavigatorState>(debugLabel: 'expensesShell');
final GlobalKey<NavigatorState> _shellNavigatorProfileKey = GlobalKey<NavigatorState>(debugLabel: 'profileShell');

final GlobalKey<NavigatorState> _shellNavigatorAdminHomeKey = GlobalKey<NavigatorState>(debugLabel: 'adminHomeShell');
final GlobalKey<NavigatorState> _shellNavigatorAdminBillingKey = GlobalKey<NavigatorState>(debugLabel: 'adminBillingShell');
final GlobalKey<NavigatorState> _shellNavigatorAdminExpensesKey = GlobalKey<NavigatorState>(debugLabel: 'adminExpensesShell');
final GlobalKey<NavigatorState> _shellNavigatorAdminControlsKey = GlobalKey<NavigatorState>(debugLabel: 'adminControlsShell');

class AppRouter {
  static GoRouter _router = _buildRouter('/login');
  static GoRouter get router => _router;

  static void initialize({String initialLocation = '/login'}) {
    _router = _buildRouter(initialLocation);
  }

  static GoRouter _buildRouter(String initialLocation) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: initialLocation,
      routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/otp',
        builder: (context, state) {
          final phone = state.extra as String?;
          return OtpScreen(phoneNumber: phone);
        },
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: '/verification',
        builder: (context, state) => const VerificationScreen(),
      ),
      GoRoute(
        path: '/search-society',
        builder: (context, state) => const SearchSocietyScreen(),
      ),
      GoRoute(
        path: '/join-flat',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return JoinFlatScreen(
            societyId: extra['societyId'] as int,
            buildingName: extra['buildingName']?.toString() ?? 'Building',
            buildingCode: extra['buildingCode']?.toString() ?? '',
          );
        },
      ),
      GoRoute(
        path: '/payment',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PaymentScreen(
            customAmount: extra?['amount'] as String?,
            customDescription: extra?['description'] as String?,
            paymentType: extra?['type'] as String?,
            billId: extra?['billId'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/ticket',
        builder: (context, state) => const TicketScreen(),
      ),
      GoRoute(
        path: '/committee',
        builder: (context, state) => const CommitteeScreen(),
      ),
      GoRoute(
        path: '/events',
        builder: (context, state) => const EventsScreen(),
      ),
      GoRoute(
        path: '/rules',
        builder: (context, state) => const RulesScreen(),
      ),
      GoRoute(
        path: '/tickets-history',
        builder: (context, state) => const TicketsHistoryScreen(),
      ),


      GoRoute(
        path: '/notices',
        builder: (context, state) => const NoticesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/flat/:id',
        builder: (context, state) => FlatDetailScreen(flatId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/bill-detail',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return BillDetailScreen(
            payment: extra['payment'] as PaymentHistoryItem,
            flat: extra['flat'] as UserFlat,
          );
        },
      ),
      GoRoute(
        path: '/expenses/filter',
        builder: (context, state) => const ExpenseFilterScreen(),
      ),
      GoRoute(
        path: '/expense/:title',
        builder: (context, state) => ExpenseDetailScreen(title: state.pathParameters['title']!),
      ),
      GoRoute(
        path: '/notice/:title',
        builder: (context, state) => NoticeDetailScreen(title: state.pathParameters['title']!),
      ),
      GoRoute(
        path: '/create-notice',
        builder: (context, state) => const CreateNoticeScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayout(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorHomeKey,
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorBillingKey,
            routes: [
              GoRoute(
                path: '/billing',
                builder: (context, state) => const BillingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorExpensesKey,
            routes: [
              GoRoute(
                path: '/expenses',
                builder: (context, state) => const ExpensesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorProfileKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminLayout(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAdminHomeKey,
            routes: [
              GoRoute(
                path: '/admin/dashboard',
                builder: (context, state) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAdminBillingKey,
            routes: [
              GoRoute(
                path: '/admin/billing',
                builder: (context, state) => const AdminBillingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAdminExpensesKey,
            routes: [
              GoRoute(
                path: '/admin/expenses',
                builder: (context, state) => const AdminExpensesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAdminControlsKey,
            routes: [
              GoRoute(
                path: '/admin/controls',
                builder: (context, state) {
                  final tabStr = state.uri.queryParameters['tab'];
                  final initialTab = int.tryParse(tabStr ?? '') ?? 0;
                  return AdminControlsScreen(initialTabIndex: initialTab);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    );
  }
}
