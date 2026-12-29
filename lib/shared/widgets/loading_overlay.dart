import 'package:flutter/material.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

/// Displays a non-dismissible loading overlay while [action] runs so users
/// have clear visual feedback and cannot double-tap API-dependent actions.
Future<T> runWithLoadingOverlay<T>(
  BuildContext context,
  Future<T> Function() action, {
  String? message,
}) async {
  final NavigatorState rootNav = Navigator.of(context, rootNavigator: true);
  final DialogRoute<void> route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: Center(
        child: Card(
          color: Colors.white,
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                if (message != null && message.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  rootNav.push(route);
  try {
    return await action();
  } finally {
    if (rootNav.mounted && route.isActive) {
      rootNav.removeRoute(route);
    }
  }
}
