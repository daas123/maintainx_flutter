import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class OtpScreen extends StatefulWidget {
  final String? phoneNumber;
  const OtpScreen({super.key, this.phoneNumber});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String _otpCode = '';
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _otpController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_focusNode);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String get _cleanPhoneNumber {
    final raw = widget.phoneNumber ?? '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length == 12) {
      return digits.substring(2);
    }
    return digits;
  }

  Future<void> _handleVerify() async {
    if (_otpCode.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 4-digit OTP code.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_isLoading) return;
    final phone = _cleanPhoneNumber;
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mobile number missing. Please go back and enter your number.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final success = await Provider.of<AppStateProvider>(context, listen: false)
          .loginWithOtp(phone, _otpCode);

      if (success && mounted) {
        final state = Provider.of<AppStateProvider>(context, listen: false);
        if (state.isAdminMode) {
          context.go('/admin/dashboard');
        } else if (state.hasApprovedFlat) {
          context.go('/dashboard');
        } else {
          context.go('/verification');
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid OTP code. For demo, use "0000".'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login failed: ${err.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final phoneDisplay = _cleanPhoneNumber.isNotEmpty ? '+91 $_cleanPhoneNumber' : 'your mobile number';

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
            const Text(
              'Verify OTP',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the 4-digit code sent to $phoneDisplay',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 36),

            // OTP Boxes
            Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _otpController,
                    focusNode: _focusNode,
                    readOnly: _isLoading,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    onChanged: (val) {
                      setState(() {
                        _otpCode = val;
                      });
                      if (val.length == 4) {
                        _handleVerify();
                      }
                    },
                  ),
                ),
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
                          border: Border.all(
                            color: index == _otpCode.length ? AppColors.primary : AppColors.border,
                            width: index == _otpCode.length ? 2 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          hasDigit ? _otpCode[index] : '-',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: hasDigit ? AppColors.textPrimary : AppColors.textTertiary,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Fast Demo Code Autofill
            Center(
              child: ActionChip(
                avatar: const Icon(Icons.bolt_rounded, size: 16, color: AppColors.primary),
                label: const Text('Tap to autofill demo OTP: 0000', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                backgroundColor: AppColors.primaryLight,
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _otpCode = '0000';
                          _otpController.text = '0000';
                        });
                        _handleVerify();
                      },
              ),
            ),
            const SizedBox(height: 20),

            Center(
              child: TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('A new OTP has been sent to your mobile number!')),
                  );
                },
                child: const Text('Resend Code', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 20, top: 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleVerify,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Verify & Proceed', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}
