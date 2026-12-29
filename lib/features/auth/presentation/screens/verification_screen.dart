import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isRefreshing = false;
  bool _isLoggingOut = false;

  void _handleRefresh() async {
    setState(() => _isRefreshing = true);
    final state = Provider.of<AppStateProvider>(context, listen: false);
    
    // Fetch flats from server dynamically
    await state.fetchFlats();
    
    if (mounted) {
      setState(() => _isRefreshing = false);
      if (state.hasApprovedFlat) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Your flat request got approved! Welcome!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/dashboard');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification status refreshed. No approved flats found yet.'),
            backgroundColor: Colors.black87,
          ),
        );
      }
    }
  }

  void _handleLogout() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      final state = Provider.of<AppStateProvider>(context, listen: false);
      await state.logout();
      if (mounted) {
        context.go('/login');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppStateProvider>(context);
    final flats = state.flats;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: state.hasApprovedFlat
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    context.go('/dashboard');
                  }
                },
              )
            : null,
        title: const Text(
          'Verification Status',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: AppColors.error, strokeWidth: 2),
                  )
                : const Icon(Icons.logout, color: AppColors.error, size: 18),
            label: Text(
              _isLoggingOut ? 'Logging out...' : 'Logout',
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Glassmorphic status header card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      flats.isEmpty ? Icons.explore_outlined : Icons.gpp_maybe,
                      color: AppColors.primary,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    flats.isEmpty ? 'Welcome to MaintainX' : 'Approval Pending',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    flats.isEmpty
                        ? 'Please search and join your building using the code provided by your society to proceed.'
                        : (flats.any((f) => f.approvalStatus == 'PENDING' && f.approvalTarget == 'FLAT_OWNER')
                            ? 'Your join request has been sent to the Flat Owner. Once the Flat Owner approves from their app, your flat will unlock.'
                            : 'No flat owner phone is pre-registered for this flat. Once the Building Admin approves, your dashboard will unlock.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Main CTA Onboarding section if flats list is completely empty
            if (flats.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.search, size: 48, color: AppColors.primary),
                    const SizedBox(height: 16),
                    const Text(
                      'Ready to Join Your Society?',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Find your building by searching its name, city, or pincode. You can then submit your flat details for approval.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/search-society'),
                      icon: const Icon(Icons.search, color: Colors.white, size: 18),
                      label: const Text(
                        'Search & Join a Society',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Track Requests section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Your Flat Connections',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _isRefreshing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        )
                      : GestureDetector(
                          onTap: _handleRefresh,
                          child: const Row(
                            children: [
                              Icon(Icons.refresh, size: 16, color: AppColors.primary),
                              SizedBox(width: 4),
                              Text(
                                'Refresh',
                                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                ],
              ),
              const SizedBox(height: 12),

              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: flats.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final f = flats[index];
                  final isPending = f.approvalStatus == 'PENDING';
                  final isRejected = f.approvalStatus == 'REJECTED';

                  Color badgeColor = AppColors.success;
                  Color badgeBg = AppColors.successLight;
                  String badgeText = 'Approved';
                  IconData statusIcon = Icons.check_circle_outline;

                  if (isPending) {
                    badgeColor = AppColors.warning;
                    badgeBg = AppColors.warningLight;
                    badgeText = f.approvalTarget == 'FLAT_OWNER'
                        ? 'Owner Approval'
                        : 'Admin Approval';
                    statusIcon = Icons.hourglass_empty;
                  } else if (isRejected) {
                    badgeColor = AppColors.error;
                    badgeBg = AppColors.errorLight;
                    badgeText = 'Rejected';
                    statusIcon = Icons.cancel_outlined;
                  }

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(statusIcon, color: badgeColor, size: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                f.buildingName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${f.flatDisplayLabel} • ${f.city}',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                              if (isPending) ...[
                                const SizedBox(height: 2),
                                Text(
                                  f.approvalTarget == 'FLAT_OWNER'
                                      ? 'Waiting for Flat Owner approval'
                                      : 'Waiting for Building Admin approval',
                                  style: const TextStyle(
                                    color: AppColors.warning,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Button to join another flat
              OutlinedButton.icon(
                onPressed: () => context.push('/search-society'),
                icon: const Icon(Icons.add, color: AppColors.primary, size: 18),
                label: const Text(
                  'Join Another Building/Flat',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
