import 'package:flutter/material.dart';
import 'package:maintain_x/core/router/app_router.dart';
import 'package:maintain_x/core/theme/app_theme.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Instant local cache read (< 2ms) to check existing session
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token');
  final role = prefs.getString('user_role');
  final name = prefs.getString('user_name');
  final phone = prefs.getString('user_phone');

  final isAuthenticated = token != null && token.isNotEmpty;
  final isAdmin = role == 'ADMIN';

  final initialLocation = isAuthenticated
      ? (isAdmin ? '/admin/dashboard' : '/dashboard')
      : '/login';

  final appState = AppStateProvider();
  if (isAuthenticated) {
    appState.initializeFromCache(
      isAuthenticated: true,
      isAdminMode: isAdmin,
      name: name,
      phone: phone,
    );
  }

  // Initialize router with the exact landing page
  AppRouter.initialize(initialLocation: initialLocation);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppStateProvider>.value(value: appState),
      ],
      child: const MaintainXApp(),
    ),
  );
}

class MaintainXApp extends StatelessWidget {
  const MaintainXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MaintainX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: AppRouter.router,
    );
  }
}
