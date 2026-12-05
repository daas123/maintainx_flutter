import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/auth/presentation/screens/login_screen.dart';
import 'package:maintain_x/features/auth/presentation/screens/otp_screen.dart';

void main() {
  group('Auth Flow Verification (Strictly Mobile No + OTP Only)', () {
    testWidgets('LoginScreen displays Mobile Number input and no email/password fields', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Mobile Login Title and Subtitle
      expect(find.text('Welcome to MaintainX'), findsOneWidget);
      expect(find.textContaining('Enter your mobile number to get a secure'), findsOneWidget);

      // Verify Indian +91 Country Code prefix
      expect(find.text('+91'), findsOneWidget);

      // Verify Mobile Phone Input field
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);

      // Tapping TextField focuses it and allows entering a phone number
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), '9876501234');
      await tester.pumpAndSettle();
      expect(find.text('9876501234'), findsOneWidget);

      // Tapping anywhere outside the TextField unfocuses it (hides keyboard)
      await tester.tap(find.text('Welcome to MaintainX'));
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus == null ||
            FocusManager.instance.primaryFocus is FocusScopeNode,
        isTrue,
      );

      // Verify Quick Demo Chips are removed
      expect(find.text('Quick Test Numbers:'), findsNothing);
      expect(find.text('Resident (8888888888)'), findsNothing);
      expect(find.text('Admin (9876543210)'), findsNothing);

      // Verify STRICT ABSENCE of email, password, forgot password, or social logins
      expect(find.text('Email'), findsNothing);
      expect(find.text('Password'), findsNothing);
      expect(find.text('Forgot Password?'), findsNothing);
      expect(find.text('OR'), findsNothing);
      expect(find.text('Google'), findsNothing);
    });

    testWidgets('OtpScreen displays 4-digit code boxes and 0000 demo autofill chip', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = AppStateProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppStateProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: OtpScreen(phoneNumber: '9876543210'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify OTP screen elements
      expect(find.text('Verify OTP'), findsOneWidget);
      expect(find.textContaining('+91 9876543210'), findsOneWidget);

      // 4 digit visual placeholders
      expect(find.text('-'), findsNWidgets(4));

      // Quick Demo Autofill chip
      expect(find.text('Tap to autofill demo OTP: 0000'), findsOneWidget);

      // Verify button
      expect(find.text('Verify & Proceed'), findsOneWidget);
    });
  });
}
