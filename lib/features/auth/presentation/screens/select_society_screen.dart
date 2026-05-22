import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class SelectSocietyScreen extends StatefulWidget {
  const SelectSocietyScreen({super.key});

  @override
  State<SelectSocietyScreen> createState() => _SelectSocietyScreenState();
}

class _SelectSocietyScreenState extends State<SelectSocietyScreen> {
  bool isFlatOwner = true;
  String _buildingCode = '';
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
        automaticallyImplyLeading: false, // Removed back button
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () {
                context.push('/help');
              },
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
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/images/maintainx_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Welcome to Residenta',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select your role and enter your building\ncode to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 40),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('I AM A...', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary.withValues(alpha: 0.6))),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => isFlatOwner = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isFlatOwner ? AppColors.primary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Column(
                            children: [
                              Icon(Icons.home, color: isFlatOwner ? AppColors.primary : AppColors.textSecondary, size: 28),
                              const SizedBox(height: 12),
                              Text('Flat Owner', style: TextStyle(fontWeight: FontWeight.bold, color: isFlatOwner ? AppColors.textPrimary : AppColors.textSecondary)),
                            ],
                          ),
                          if (isFlatOwner)
                            const Positioned(
                              top: -16,
                              right: 10,
                              child: Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => isFlatOwner = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: !isFlatOwner ? AppColors.primary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Column(
                            children: [
                              Icon(Icons.manage_accounts, color: !isFlatOwner ? AppColors.primary : AppColors.textSecondary, size: 28),
                              const SizedBox(height: 12),
                              Text('Admin', style: TextStyle(fontWeight: FontWeight.bold, color: !isFlatOwner ? AppColors.textPrimary : AppColors.textSecondary)),
                            ],
                          ),
                          if (!isFlatOwner)
                            const Positioned(
                              top: -16,
                              right: 10,
                              child: Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Building Code', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text('Enter the 6-digit code provided by your\nmanagement.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
                  const SizedBox(height: 24),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Hidden TextField for input capture
                      Opacity(
                        opacity: 0,
                        child: TextField(
                          focusNode: _focusNode,
                          maxLength: 6,
                          keyboardType: TextInputType.number,
                          onChanged: (val) {
                            setState(() {
                              _buildingCode = val;
                            });
                          },
                        ),
                      ),
                      // Visual Boxes
                      GestureDetector(
                        onTap: () => FocusScope.of(context).requestFocus(_focusNode),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(6, (index) {
                            bool hasDigit = index < _buildingCode.length;
                            return Container(
                              width: 40,
                              height: 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: index == _buildingCode.length ? AppColors.primary : AppColors.border, width: index == _buildingCode.length ? 2 : 1),
                              ),
                              child: Text(
                                hasDigit ? _buildingCode[index] : '-',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: hasDigit ? AppColors.textPrimary : AppColors.textTertiary),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('OR', style: TextStyle(color: AppColors.textTertiary, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        context.push('/search-society');
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search, color: AppColors.textPrimary, size: 20),
                          SizedBox(width: 8),
                          Text('Search Society', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 16, top: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_buildingCode.length == 6) {
                      Provider.of<AppStateProvider>(context, listen: false).setAdminMode(!isFlatOwner);
                      context.push('/login');
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid 6-digit code.'), backgroundColor: AppColors.error),
                      );
                    }
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Continue'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
