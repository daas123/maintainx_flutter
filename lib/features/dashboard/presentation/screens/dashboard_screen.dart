import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/widgets/platform_image.dart';
import 'package:maintain_x/features/profile/presentation/widgets/flat_members_bottom_sheet.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/shared/widgets/loading_overlay.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final activeFlat = stateProvider.activeFlat;
    final int unreadNotifications = activeFlat.notifications.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 74,
        titleSpacing: 16,
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            GestureDetector(
              onTap: () => context.go('/profile'),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: stateProvider.profileImagePath != null
                    ? ClipOval(
                        child: PlatformImage(
                          path: stateProvider.profileImagePath!,
                          fit: BoxFit.cover,
                          width: 42,
                          height: 42,
                        ),
                      )
                    : Center(
                        child: Text(
                          stateProvider.userName.isNotEmpty ? stateProvider.userName[0].toUpperCase() : 'S',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showDashboardFlatSwitcher(context, stateProvider),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        activeFlat.flatNo.trim().toLowerCase() == 'admin'
                            ? 'Building Admin'
                            : 'Flat ${activeFlat.flatNo}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            activeFlat.buildingName,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (stateProvider.flats.length > 1)
                          const Icon(Icons.arrow_drop_down_rounded, color: AppColors.primary, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (stateProvider.hasActiveBuildingAdminAccess)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await runWithLoadingOverlay(
                      context,
                      () => stateProvider.switchToAdminBuilding(stateProvider.activeFlat),
                      message: 'Opening Admin Portal...',
                    );
                    if (!context.mounted) return;
                    context.go('/admin/dashboard');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.shield_rounded, color: Colors.white, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'Switched to ${stateProvider.activeFlat.buildingName} Admin Portal',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_rounded, color: AppColors.primary, size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Admin Portal',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Center(
            child: GestureDetector(
              onTap: () => context.push('/notifications'),
              child: Stack(
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.notifications_none, color: AppColors.textPrimary, size: 19),
                  ),
                  if (unreadNotifications > 0)
                    Positioned(
                      right: 19,
                      top: 3,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                      ),
                    )
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (stateProvider.isAuthenticated && stateProvider.isDashboardLoading)
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await stateProvider.fetchDashboard();
                await stateProvider.fetchFlats();
              },
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Active Building Card
              _buildActiveBuildingCard(context, stateProvider),
              const SizedBox(height: 20),

              // Flat Owner Pending Member Join Requests Banner
              if (stateProvider.flatPendingRequestsForFlat(activeFlat.flatId).isNotEmpty) ...[
                _buildFlatOwnerJoinRequestsBanner(
                  context,
                  activeFlat,
                  stateProvider.flatPendingRequestsForFlat(activeFlat.flatId),
                ),
                const SizedBox(height: 18),
              ],

              // Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Maintenance Dues',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: GestureDetector(
                            onTap: () => context.go('/billing'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'View All Bills →',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            activeFlat.dues,
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(activeFlat.dueDateText, style: const TextStyle(color: Colors.white, fontSize: 12)),
                        )
                      ],
                    ),
                    
                    // Glassmorphic overdue banner
                    if (activeFlat.arrears != '₹0' && activeFlat.arrears != '') ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.amberAccent,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Includes Previous Pending: ${activeFlat.arrears}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.98),
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    activeFlat.arrearsMonth.isNotEmpty
                                        ? 'Pending from ${activeFlat.arrearsMonth} • Current: ${activeFlat.currentDues}'
                                        : 'Current month: ${activeFlat.currentDues}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.88),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => _showArrearsBreakdown(context, activeFlat),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                backgroundColor: Colors.white.withValues(alpha: 0.18),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Details',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: activeFlat.dues == '₹0'
                            ? null
                            : (activeFlat.arrears != '₹0' && activeFlat.arrears != '')
                                ? () => _showArrearsBreakdown(context, activeFlat)
                                : () => context.push(
                                      '/payment',
                                      extra: {
                                        'amount': activeFlat.dues,
                                        'description': 'Current Maintenance Dues',
                                        'type': 'all',
                                      },
                                    ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeFlat.dues == '₹0' ? Colors.white.withValues(alpha: 0.5) : Colors.white,
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
                          disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
                        ),
                        child: Text(activeFlat.dues == '₹0' ? 'Dues Paid & Cleared' : 'Pay Now'),
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSocietyTreasuryTracker(context, stateProvider),
              const SizedBox(height: 32),
              // Quick Actions
              const Text('Quick Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildQuickAction(context, Icons.handyman, 'Raise Ticket', '/ticket'),
                  const SizedBox(width: 16),
                  _buildQuickAction(context, Icons.assignment_turned_in_rounded, 'Track Support', '/tickets-history'),
                  const SizedBox(width: 16),
                  _buildQuickAction(context, Icons.receipt_long_rounded, 'Bills & Dues', '/billing'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildQuickAction(context, Icons.people_alt_rounded, 'Committee', '/committee'),
                  const SizedBox(width: 16),
                  _buildQuickAction(context, Icons.gavel_rounded, 'Rules', '/rules'),
                  const SizedBox(width: 16),
                  _buildQuickAction(context, Icons.event, 'Events', '/events'),
                ],
              ),
              const SizedBox(height: 32),

              // Interactive Community Opinion Poll
              _buildCommunityOpinionPoll(context, stateProvider),

              const SizedBox(height: 32),
              // Urgent Emergency Helpdesk SOS Panel
              _buildEmergencyHelpdesk(context, stateProvider),

              const SizedBox(height: 32),
              // Notice Board (Announcements)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Announcements', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  GestureDetector(
                    onTap: () => context.push('/notices'),
                    child: const Text('View All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              if (activeFlat.notices.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: const Column(
                    children: [
                      Icon(Icons.campaign_outlined, color: AppColors.textTertiary, size: 40),
                      SizedBox(height: 12),
                      Text(
                        'No announcements yet.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeFlat.notices.length.clamp(0, 3),
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final notice = activeFlat.notices[index];
                    return _buildNoticeItemCard(context, notice);
                  },
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, IconData icon, String label, String? route) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (route != null) {
            if (route == '/billing') {
              context.go('/billing');
            } else if (route == '/expenses') {
              context.go('/expenses');
            } else if (route == '/profile') {
              context.go('/profile');
            } else {
              context.push(route);
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Coming soon!')));
          }
        },
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeItemCard(BuildContext context, NoticeItem notice) {
    final IconData iconData;
    switch (notice.tag.toLowerCase()) {
      case 'urgent':
        iconData = Icons.campaign_rounded;
        break;
      case 'maintenance':
        iconData = Icons.build_rounded;
        break;
      case 'event':
        iconData = Icons.event_rounded;
        break;
      default:
        iconData = Icons.info_rounded;
    }

    return GestureDetector(
      onTap: () => context.push('/notice/${notice.title}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: notice.tagColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                iconData,
                color: notice.tagColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: notice.tagBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            notice.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: notice.tagColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notice.date,
                        style: const TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    notice.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notice.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Dashboard Flat Switcher Modal Sheet
  void _showDashboardFlatSwitcher(BuildContext context, AppStateProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Switch Building / Flat',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Select building connection to view details, pay bills, or view announcements.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 20),
              
              // List of current flats
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const ClampingScrollPhysics(),
                  itemCount: provider.flats.length,
                  itemBuilder: (itemCtx, index) {
                    final flat = provider.flats[index];
                    final isActive = index == provider.activeFlatIndex;

                    return GestureDetector(
                      onTap: () async {
                        if (flat.approvalStatus == 'PENDING') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Verification pending for this flat. Please wait for admin approval.'),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                          return;
                        }
                        if (flat.approvalStatus == 'REJECTED') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('This request has been rejected by the admin.'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                          return;
                        }
                        Navigator.pop(itemCtx);
                        if (!isActive) {
                          await runWithLoadingOverlay(
                            context,
                            () => provider.switchActiveFlat(index),
                            message: 'Switching building...',
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.swap_horiz, color: Colors.white),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Switched active building to ${flat.buildingName}!',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              backgroundColor: AppColors.primary,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.primaryLight : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isActive ? AppColors.primary : AppColors.border,
                            width: isActive ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isActive ? Colors.white : AppColors.background,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.apartment,
                                color: isActive ? AppColors.primary : AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    flat.buildingName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${flat.flatDisplayLabel} • ${flat.city}',
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle, color: AppColors.success, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'Active',
                                      style: TextStyle(
                                        color: AppColors.success,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (flat.approvalStatus == 'PENDING')
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.hourglass_empty, color: AppColors.warning, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'Pending',
                                      style: TextStyle(
                                        color: AppColors.warning,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (flat.approvalStatus == 'REJECTED')
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.errorLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.cancel, color: AppColors.error, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'Rejected',
                                      style: TextStyle(
                                        color: AppColors.error,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              const Icon(
                                Icons.chevron_right,
                                color: AppColors.textTertiary,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Add Flat Address Action Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/search-society');
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline, color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Add New Flat / Building Address',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Show detailed arrears breakdown bottom sheet
  void _showArrearsBreakdown(BuildContext context, UserFlat flat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        bool isExpanded = true;
        final overdueBills = flat.outstandingDetails.where((d) => d.isOverdue).toList();
        final currentBills = flat.outstandingDetails.where((d) => !d.isOverdue).toList();
        return StatefulBuilder(
          builder: (context, setState) {
            List<Map<String, String>> arrearsList = overdueBills.reversed
                .map((b) => {'month': b.month, 'amount': b.amount})
                .toList();

            if (arrearsList.isEmpty && flat.arrears != '₹0' && flat.arrears.isNotEmpty) {
              arrearsList = [
                {'month': flat.arrearsMonth.isNotEmpty ? flat.arrearsMonth : 'Previous Month', 'amount': flat.arrears},
              ];
            }

            final String currentLabel = currentBills.isNotEmpty
                ? currentBills.map((b) => b.month).join(', ')
                : 'Current Month Bill';

            final hasArrears = arrearsList.isNotEmpty;
            final oldestMonth = hasArrears ? arrearsList.last : null;
            final oldestMonthName = oldestMonth != null ? oldestMonth['month'] : '';
            final oldestMonthAmount = oldestMonth != null ? oldestMonth['amount'] : '';

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.receipt_long, color: AppColors.primary, size: 24),
                          SizedBox(width: 8),
                          Text(
                            'Dues Breakdown',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.textSecondary),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your flat dues include outstanding bills from previous billing periods. Select an itemized option to proceed with payment.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                  ),
                  const SizedBox(height: 20),

                  // 1. Current Month Dues Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentLabel,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Current month maintenance dues',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              flat.currentDues,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Current',
                                style: TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2. Overdue Arrears Accordion
                  if (hasArrears) ...[
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          isExpanded = !isExpanded;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: const BoxDecoration(
                                    color: AppColors.errorLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        arrearsList.length > 1
                                            ? 'Missed Bills (${arrearsList.length} Months)'
                                            : 'Outstanding Arrears',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Missed bills from ${flat.arrearsMonth}',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          flat.arrears,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.error),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          isExpanded ? Icons.expand_less : Icons.expand_more,
                                          color: AppColors.error,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.errorLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Overdue',
                                        style: TextStyle(color: AppColors.error, fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (isExpanded) ...[
                              const SizedBox(height: 16),
                              Divider(color: AppColors.error.withValues(alpha: 0.3), thickness: 0.5),
                              const SizedBox(height: 16),
                              // Timeline list of individual months
                              ...List.generate(arrearsList.length, (index) {
                                final item = arrearsList[index];
                                final isOldest = index == arrearsList.length - 1;
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Left timeline dot
                                    Column(
                                      children: [
                                        Container(
                                          width: 2,
                                          height: 8,
                                          color: index == 0 ? Colors.transparent : AppColors.error.withValues(alpha: 0.3),
                                        ),
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: isOldest ? AppColors.error : AppColors.error.withValues(alpha: 0.2),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.error,
                                              width: isOldest ? 2.5 : 1.5,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 2,
                                          height: index == arrearsList.length - 1 ? 0 : 20,
                                          color: index == arrearsList.length - 1 ? Colors.transparent : AppColors.error.withValues(alpha: 0.3),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                item['month']!,
                                                style: TextStyle(
                                                  fontWeight: isOldest ? FontWeight.bold : FontWeight.w600,
                                                  fontSize: 13,
                                                  color: isOldest ? AppColors.textPrimary : AppColors.textSecondary,
                                                ),
                                              ),
                                              Text(
                                                item['amount']!,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: isOldest ? AppColors.error : AppColors.textPrimary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                                decoration: BoxDecoration(
                                                  color: isOldest ? AppColors.errorLight : AppColors.border,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  isOldest ? 'Oldest - Pay First' : 'Overdue',
                                                  style: TextStyle(
                                                    color: isOldest ? AppColors.error : AppColors.textSecondary,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (index != arrearsList.length - 1) const SizedBox(height: 10),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  const Divider(color: AppColors.border),
                  const SizedBox(height: 12),

                  // Total Sum display
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Dues Outstanding',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      Text(
                        flat.dues,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Action buttons vertical pile
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/payment', extra: {
                          'amount': flat.dues,
                          'description': 'All Pending Maintenance Dues',
                          'type': 'all',
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        backgroundColor: AppColors.primary,
                      ),
                      child: Text(
                        'Pay Total Outstanding (${flat.dues})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: flat.currentDues == '₹0'
                              ? null
                              : () {
                                  Navigator.pop(context);
                                  context.push('/payment', extra: {
                                    'amount': flat.currentDues,
                                    'description': '$currentLabel Maintenance Dues',
                                    'type': 'current',
                                  });
                                },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: AppColors.primary, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text(
                            'Pay Current (${flat.currentDues})',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      if (hasArrears) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              context.push('/payment', extra: {
                                'amount': oldestMonthAmount,
                                'description': '$oldestMonthName Arrears Dues',
                                'type': 'oldest_arrears',
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: AppColors.error, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: Text(
                              'Pay Oldest ($oldestMonthAmount)',
                              style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  
                  if (arrearsList.length > 1) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          context.push('/payment', extra: {
                            'amount': flat.arrears,
                            'description': 'All Overdue Arrears Dues',
                            'type': 'all_arrears',
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Colors.amber, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text(
                          'Clear All Arrears (${flat.arrears})',
                          style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  // 1. Active Building Visibility Card
  Widget _buildActiveBuildingCard(BuildContext context, AppStateProvider provider) {
    final activeFlat = provider.activeFlat;
    final buildingName = activeFlat.buildingName.isNotEmpty
        ? activeFlat.buildingName
        : 'No Building Selected';
    final flatSubtitle =
        'Flat ${activeFlat.flatNo}${activeFlat.city.isNotEmpty ? " • ${activeFlat.city}" : ""}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showDashboardFlatSwitcher(context, provider),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      buildingName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      flatSubtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (provider.flats.length > 1) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Switch',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary, size: 16),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 2. Society Treasury & Balance Meter (Transparency Tracker)
  Widget _buildSocietyTreasuryTracker(BuildContext context, AppStateProvider provider) {
    final activeFlat = provider.activeFlat;
    String collectionText = '₹3,00,000 / ₹3,75,000';
    double collectionRatio = 0.80;
    String spentText = '₹1,02,000';
    String balanceText = '₹1,98,000';
    String statusNote = 'All major AMC & utility bills are cleared for this period.';

    if (provider.dashboardData != null && provider.dashboardData!['treasury'] != null) {
      final treasury = provider.dashboardData!['treasury'];
      final expected = _parseDouble(treasury['expectedCollected']) ?? 375000.0;
      final collected = _parseDouble(treasury['actualCollected']) ?? 300000.0;
      final spent = _parseDouble(treasury['spent']) ?? 102000.0;
      final balance = _parseDouble(treasury['netBalance']) ?? 198000.0;
      final String formattedExpected = '₹${expected.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
      final String formattedCollected = '₹${collected.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
      
      collectionText = '$formattedCollected / $formattedExpected';
      collectionRatio = (expected > 0) ? (collected / expected).clamp(0.0, 1.0) : 0.0;
      spentText = '₹${spent.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
      balanceText = '₹${balance.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
      statusNote = treasury['statusText'] ?? 'All major AMC & utility bills are cleared for this period.';
    } else {
      if (activeFlat.buildingName.contains('Green Valley')) {
        collectionText = '₹3,67,200 / ₹5,40,000';
        collectionRatio = 0.68;
        spentText = '₹2,10,000';
        balanceText = '₹1,57,200';
        statusNote = '3 pending utility balances under review by core committee.';
      } else if (activeFlat.buildingName.contains('Sunrise Towers')) {
        collectionText = '₹6,39,200 / ₹6,80,000';
        collectionRatio = 0.94;
        spentText = '₹3,43,000';
        balanceText = '₹2,96,200';
        statusNote = 'Excellent collection rate! Excess funds allocated to sinking fund.';
      } else if (!activeFlat.buildingName.contains('Residenta')) {
        collectionText = '₹90,000 / ₹1,80,000';
        collectionRatio = 0.50;
        spentText = '₹45,000';
        balanceText = '₹45,000';
        statusNote = 'New connection initialized. Dues collections ongoing.';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.success, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Society Treasury & Budget',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Live Audit 🟢',
                  style: TextStyle(color: AppColors.success, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Collected (This Month)',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      collectionText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(collectionRatio * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 8,
              child: LinearProgressIndicator(
                value: collectionRatio,
                backgroundColor: AppColors.background,
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Spent',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        spentText,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.error),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Net Balance',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        balanceText,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  statusNote,
                  style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, height: 1.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 3. Interactive Community Opinion Poll Widget
  Widget _buildCommunityOpinionPoll(BuildContext context, AppStateProvider provider) {
    final activeFlat = provider.activeFlat;
    String question = 'Should we install solar panels on the roof of Wing A & B?';
    List<String> options = ['Yes, go green', 'No, too expensive', 'Undecided'];
    List<int> votes = [72, 18, 10];
    List<int> percentages = [72, 18, 10];
    bool hasVoted = false;
    int? votedIndex;
    dynamic pollId;

    if (provider.dashboardData != null && provider.dashboardData!['opinionPoll'] != null) {
      final poll = provider.dashboardData!['opinionPoll'];
      pollId = poll['id'];
      question = poll['question'] ?? '';
      
      final List<dynamic> optsJson = poll['options'] ?? [];
      options = optsJson.map((o) => o.toString()).toList();
      
      hasVoted = poll['hasVoted'] ?? false;
      votedIndex = poll['userVotedIndex'];
      
      final List<dynamic> resultsJson = poll['results'] ?? [];
      votes = resultsJson.map<int>((r) => (r['votes'] as num?)?.toInt() ?? 0).toList();
      percentages = resultsJson.map<int>((r) => (r['percentage'] as num?)?.toInt() ?? 0).toList();
    } else {
      if (activeFlat.buildingName.contains('Residenta')) {
        question = 'Should we upgrade the Clubhouse gym equipment?';
        options = ['Yes, definitely', 'No, too expensive', 'Undecided'];
        votes = [58, 32, 10];
        percentages = [58, 32, 10];
      } else if (activeFlat.buildingName.contains('Green Valley')) {
        question = 'Should we extend the children pool timing to 10 PM?';
        options = ['Yes, extend hours', 'No, safety hazard', 'Neutral'];
        votes = [45, 50, 5];
        percentages = [45, 50, 5];
      } else if (activeFlat.buildingName.contains('Sunrise Towers')) {
        question = 'Should we install dynamic EV Chargers in all parking bays?';
        options = ['Yes, urgently', 'No, not required yet', 'Undecided'];
        votes = [82, 12, 6];
        percentages = [82, 12, 6];
      }
    }

    bool isVoting = false;

    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.03),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.how_to_vote_rounded, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Community Opinion Poll',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Active 🗳️',
                      style: TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                question,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.4),
              ),
              const SizedBox(height: 16),
              if (!hasVoted) ...[
                for (int i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _buildPollOptionButton(
                    options[i],
                    isVoting
                        ? null
                        : () async {
                            if (pollId != null) {
                              setState(() => isVoting = true);
                              try {
                                await provider.castVote(pollId.toString(), i);
                              } finally {
                                if (context.mounted) {
                                  setState(() => isVoting = false);
                                }
                              }
                            } else {
                              setState(() {
                                hasVoted = true;
                                votedIndex = i;
                                votes = List.from(votes);
                                percentages = List.from(percentages);
                                votes[i]++;
                                final total = votes.reduce((a, b) => a + b);
                                for (int j = 0; j < percentages.length; j++) {
                                  percentages[j] = ((votes[j] / total) * 100).round();
                                }
                              });
                            }
                          },
                  ),
                ],
                if (isVoting) ...[
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Submitting vote...',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ] else ...[
                for (int i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildPollResultRow(options[i], percentages[i], votedIndex == i),
                ],
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Your vote has been cast. Thank you for voting!',
                        style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPollOptionButton(String label, VoidCallback? onTap) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.centerLeft,
        ),
        child: Text(
          label,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Widget _buildPollResultRow(String label, int percentage, bool isUserChoice) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isUserChoice ? FontWeight.bold : FontWeight.w500,
                    color: isUserChoice ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
                if (isUserChoice) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.check_circle, color: AppColors.primary, size: 14),
                ],
              ],
            ),
            Text(
              '$percentage%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isUserChoice ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Container(
                height: 8,
                color: AppColors.background,
              ),
              FractionallySizedBox(
                widthFactor: percentage / 100.0,
                child: Container(
                  height: 8,
                  color: isUserChoice ? AppColors.primary : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 4. Urgent Emergency Helpdesk SOS Panel
  Widget _buildEmergencyHelpdesk(BuildContext context, AppStateProvider provider) {
    final activeFlat = provider.activeFlat;
    String securityNo = '+91 98111 22222';
    String liftNo = '1800 120 4545';
    String plumberNo = '+91 95402 10291';
    String electricianNo = '+91 93201 93821';

    if (provider.dashboardData != null && provider.dashboardData!['emergencyContacts'] != null) {
      final List<dynamic> contacts = provider.dashboardData!['emergencyContacts'];
      for (var c in contacts) {
        final id = c['id'];
        final numStr = c['number'] ?? '';
        if (id == 'security_gate') securityNo = numStr;
        if (id == 'lift_rescue') liftNo = numStr;
        if (id == 'plumber_sos') plumberNo = numStr;
        if (id == 'electrician_sos') electricianNo = numStr;
      }
    } else {
      if (activeFlat.buildingName.contains('Green Valley')) {
        securityNo = '+91 91444 55555';
        liftNo = '1800 120 7777';
        plumberNo = '+91 92831 92831';
        electricianNo = '+91 91726 91726';
      } else if (activeFlat.buildingName.contains('Sunrise Towers')) {
        securityNo = '+91 90111 90111';
        liftNo = '1800 120 9000';
        plumberNo = '+91 90432 90432';
        electricianNo = '+91 90543 90543';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.errorLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emergency_share_rounded, color: AppColors.error, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Urgent Helpdesk & SOS Contacts',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Quick-dial emergency services or local on-site technicians with a single tap.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5, height: 1.3),
          ),
          const SizedBox(height: 18),
          
          Row(
            children: [
              _buildHelpdeskButton(context, Icons.shield_rounded, Colors.orange, 'Security Gate', securityNo),
              const SizedBox(width: 12),
              _buildHelpdeskButton(context, Icons.elevator_rounded, Colors.blue, 'Lift Rescue', liftNo),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildHelpdeskButton(context, Icons.water_drop_rounded, Colors.cyan, 'Plumber SOS', plumberNo),
              const SizedBox(width: 12),
              _buildHelpdeskButton(context, Icons.bolt_rounded, Colors.amber, 'Electrician SOS', electricianNo),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHelpdeskButton(BuildContext context, IconData icon, Color color, String label, String number) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(width: 10),
                    const Text('Confirm Dial', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Do you want to call the $label?', style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.phone_in_talk, color: AppColors.primary, size: 16),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(number, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.phone_callback_rounded, color: Colors.white),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text('Simulating outgoing call to $number...', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Call Now', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              );
            },
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(number, style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlatOwnerJoinRequestsBanner(
    BuildContext context,
    UserFlat activeFlat,
    List<dynamic> pendingRequests,
  ) {
    final firstApplicant = pendingRequests.first['user']?['name']?.toString() ?? 'Someone';
    final count = pendingRequests.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.6), width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.warning, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1
                      ? '$firstApplicant wants to join ${activeFlat.flatDisplayLabel}'
                      : '$count Join Requests for ${activeFlat.flatDisplayLabel}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Only you (Flat Owner) can approve or reject this request.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => FlatMembersBottomSheet.show(context, activeFlat),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Review', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
