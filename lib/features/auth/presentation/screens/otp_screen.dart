import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String _otpCode = '';
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, size: 20),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () => context.push('/help'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Help', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Verify OTP', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            const Text('Enter the 4-digit code sent to your registered mobile number.', style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5)),
            const SizedBox(height: 40),
            Stack(
              alignment: Alignment.center,
              children: [
                // Hidden TextField for input capture
                Opacity(
                  opacity: 0,
                  child: TextField(
                    focusNode: _focusNode,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    onChanged: (val) {
                      setState(() {
                        _otpCode = val;
                      });
                    },
                  ),
                ),
                // Visual Boxes
                GestureDetector(
                  onTap: () => FocusScope.of(context).requestFocus(_focusNode),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(4, (index) {
                      bool hasDigit = index < _otpCode.length;
                      return Container(
                        width: 60,
                        height: 70,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: index == _otpCode.length ? AppColors.primary : AppColors.border, width: index == _otpCode.length ? 2 : 1),
                        ),
                        child: Text(
                          hasDigit ? _otpCode[index] : '-',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: hasDigit ? AppColors.textPrimary : AppColors.textTertiary),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Center(
              child: TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('OTP Resent!')));
                },
                child: const Text('Resend Code', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 16, top: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_otpCode.length == 4) {
                  // Navigate to Dashboard (Home)
                  context.go('/dashboard');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter the 4-digit OTP.'), backgroundColor: AppColors.error),
                  );
                }
              },
              child: const Text('Verify & Login'),
            ),
          ),
        ),
      ),
    );
  }
}
