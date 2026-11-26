import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:maintain_x/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('E2E UI Login and Navigation Test', (WidgetTester tester) async {
    // 1. Start the app
    app.main();
    await tester.pumpAndSettle();

    // Verify we are on the Login screen by looking for the welcome text
    expect(find.text('Welcome Back'), findsOneWidget);

    // 2. Switch to the Email Tab
    final emailTab = find.text('Email');
    expect(emailTab, findsOneWidget);
    await tester.tap(emailTab);
    await tester.pumpAndSettle();

    // 3. Enter Email Address
    final emailField = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.hintText == 'Enter your email address');
    expect(emailField, findsOneWidget);
    await tester.enterText(emailField, 'ravi@example.com');
    await tester.pumpAndSettle();

    // 4. Enter Password
    final passwordField = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.hintText == 'Enter password');
    expect(passwordField, findsOneWidget);
    await tester.enterText(passwordField, 'password123');
    await tester.pumpAndSettle();

    // 5. Tap the Log In button
    final logInButton = find.widgetWithText(ElevatedButton, 'Log In');
    expect(logInButton, findsOneWidget);
    await tester.tap(logInButton);
    
    // Pump and wait for transition to Admin Dashboard (wait for live network requests)
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // 6. Verify we are on the Admin Dashboard Screen
    expect(find.text('Building Administrator Console'), findsOneWidget);
    expect(find.text('Hello, Ravi Kumar'), findsOneWidget);

    // 7. Verify the Administrative controls cards are loaded
    expect(find.text('Defaulters Directory'), findsOneWidget);
    expect(find.text('Verification Queue'), findsOneWidget);
    expect(find.text('Announcements'), findsOneWidget);

    // 8. Log Out
    final logoutButton = find.byIcon(Icons.logout_rounded);
    expect(logoutButton, findsOneWidget);
    await tester.tap(logoutButton);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 9. Verify we are back on the Login Screen
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('E2E UI OTP Auto-Registration Test', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle();

    // Verify we are on the Login screen by looking for the welcome text
    expect(find.text('Welcome Back'), findsOneWidget);

    // 2. Make sure we are on the Mobile Tab (it should be by default, but let's select it just in case)
    final mobileTab = find.text('Mobile');
    expect(mobileTab, findsOneWidget);
    await tester.tap(mobileTab);
    await tester.pumpAndSettle();

    // 3. Enter a new Phone Number
    final phoneField = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.hintText == 'Enter your mobile number');
    expect(phoneField, findsOneWidget);

    // Create a unique phone number using milliseconds timestamp
    final randomPhone = '9${DateTime.now().millisecondsSinceEpoch.toString().substring(4, 13)}';
    await tester.enterText(phoneField, randomPhone);
    await tester.pumpAndSettle();

    // 4. Tap "Login with OTP" button
    final otpLoginButton = find.widgetWithText(OutlinedButton, 'Login with OTP');
    expect(otpLoginButton, findsOneWidget);
    await tester.tap(otpLoginButton);

    // Wait for route transition to OtpScreen
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 5. Verify we are on the Verify OTP screen
    expect(find.text('Verify OTP'), findsOneWidget);

    // 6. Enter OTP '0000' in the hidden TextField
    final hiddenOtpField = find.byType(TextField);
    expect(hiddenOtpField, findsOneWidget);
    await tester.enterText(hiddenOtpField, '0000');
    await tester.pumpAndSettle();

    // 7. Click Verify & Login button
    final verifyButton = find.widgetWithText(ElevatedButton, 'Verify & Login');
    expect(verifyButton, findsOneWidget);
    await tester.tap(verifyButton);

    // Wait for the login and navigation to onboarding verification screen
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // 8. Verify we are on the Verification Screen as a new user (flats list is empty)
    expect(find.text('Welcome to MaintainX'), findsOneWidget);
    expect(find.text('Search & Join a Society'), findsOneWidget);

    // 9. Logout to reset state
    final logoutButton = find.text('Logout');
    expect(logoutButton, findsOneWidget);
    await tester.tap(logoutButton);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 10. Verify we are back on the Login screen
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
