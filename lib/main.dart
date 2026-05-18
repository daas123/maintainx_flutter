import 'package:flutter/material.dart';
import 'package:maintain_x/core/router/app_router.dart';
import 'package:maintain_x/core/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        // Add your providers here later
        Provider(create: (_) => ()),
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
