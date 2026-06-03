import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<AppStateProvider>(context, listen: false);
      state.fetchPendingRequests();
      state.fetchAdminBills();
      state.fetchAdminFlats();
      state.fetchDashboard(); // for weather data
    });
  }

  Future<void> _onRefresh() async {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    await Future.wait([
      state.fetchPendingRequests(),
      state.fetchAdminBills(),
      state.fetchAdminFlats(),
      state.fetchDashboard(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final int pendingCount = stateProvider.pendingRequests.length;
    final int totalFlats = stateProvider.adminFlats.length;
    final int occupiedFlats = stateProvider.adminFlats.where((f) => f['owner'] != null).length;
    final double occupancyRate = totalFlats > 0 ? (occupiedFlats / totalFlats) * 100 : 0.0;

    final summary = stateProvider.adminBillsSummary;
    final double totalBilled = summary != null ? (summary['totalBilledAmount']?.toDouble() ?? 0.0) : 0.0;
    final double totalCollected = summary != null ? (summary['collectedAmount']?.toDouble() ?? 0.0) : 0.0;
    final double collectionProgress = totalBilled > 0 ? (totalCollected / totalBilled) : 0.0;

    final int defaultersCount = stateProvider.adminBills.where((b) => b['status'] == 'PENDING' || b['status'] == 'OVERDUE').map((b) => b['flatId']).toSet().length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: stateProvider.profileImagePath != null
                  ? ClipOval(
                      child: Image.file(
                        File(stateProvider.profileImagePath!),
                        fit: BoxFit.cover,
                        width: 48,
                        height: 48,
                      ),
                    )
                  : Center(
                      child: Text(
                        stateProvider.userName.isNotEmpty ? stateProvider.userName[0].toUpperCase() : 'A',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Hello, ${stateProvider.userName}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                        ),
                        child: const Text(
                          'ADMIN ⚡',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Building Administrator Console',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Admin Mode',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 2),
              Transform.scale(
                scale: 0.8,
                child: Switch.adaptive(
                  value: stateProvider.isAdminMode,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primary,
                  inactiveThumbColor: AppColors.textTertiary,
                  inactiveTrackColor: AppColors.border,
                  onChanged: (val) {
                    stateProvider.setAdminMode(val);
                    if (!val) {
                      context.go('/profile');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: const [
                              Icon(Icons.home, color: Colors.white),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Switched to Resident View',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              tooltip: 'Log Out',
              onPressed: () async {
                final state = Provider.of<AppStateProvider>(context, listen: false);
                await state.logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ambient greeting & weather
              _buildAmbientGreetingAndWeather(context, stateProvider),
              const SizedBox(height: 20),

              // KPI Metric cards: Occupancy & Collection Progress
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Occupancy Rate',
                      value: '${occupancyRate.toStringAsFixed(0)}%',
                      subtitle: '$occupiedFlats / $totalFlats Flats',
                      icon: Icons.people_outline,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Collection Rate',
                      value: '${(collectionProgress * 100).toStringAsFixed(0)}%',
                      subtitle: '₹${(totalCollected / 1000).toStringAsFixed(1)}k / ₹${(totalBilled / 1000).toStringAsFixed(1)}k',
                      icon: Icons.currency_rupee,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Collections expected vs collected progress bar
              _buildCollectionsProgressMeter(collectionProgress, totalCollected, totalBilled),
              const SizedBox(height: 20),

              // Pending Approvals Banner (Dynamic alert banner)
              if (pendingCount > 0) ...[
                _buildPendingApprovalsBanner(context, pendingCount),
                const SizedBox(height: 20),
              ],

              // Quick Management Services Grid
              const Text(
                'Administrative Controls',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _buildControlsGrid(context, defaultersCount, pendingCount),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmbientGreetingAndWeather(BuildContext context, AppStateProvider provider) {
    final hour = DateTime.now().hour;
    String greeting;
    IconData greetingIcon;
    if (hour < 12) {
      greeting = 'Good Morning';
      greetingIcon = Icons.light_mode_rounded;
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
      greetingIcon = Icons.wb_sunny_rounded;
    } else {
      greeting = 'Good Evening';
      greetingIcon = Icons.dark_mode_rounded;
    }

    String weatherTemp = '27°C';
    String aqiText = 'Good (38) 🟢';

    if (provider.dashboardData != null && provider.dashboardData!['weather'] != null) {
      final weather = provider.dashboardData!['weather'];
      weatherTemp = weather['temperature'] ?? '27°C';
      final condition = weather['condition'] ?? 'Good';
      final aqi = weather['aqi'] ?? 38;

      String aqiIndicator = '🟢';
      if (aqi > 150) {
        aqiIndicator = '🔴';
      } else if (aqi > 50) {
        aqiIndicator = '🟡';
      }
      aqiText = '$condition ($aqi) $aqiIndicator';
    } else {
      weatherTemp = '28°C';
      aqiText = 'Moderate (64) 🟡';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(greetingIcon, color: Colors.orangeAccent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        greeting,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        provider.userName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_queue_rounded, color: AppColors.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  '$weatherTemp • $aqiText',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionsProgressMeter(double progress, double collected, double billed) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Collection Target Progress',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.isFinite ? progress : 0.0,
              backgroundColor: AppColors.background,
              color: AppColors.success,
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTargetLegend('Collected', '₹${collected.toStringAsFixed(0)}', AppColors.success),
              _buildTargetLegend('Total Billed', '₹${billed.toStringAsFixed(0)}', AppColors.textSecondary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetLegend(String label, String amount, Color dotColor) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildPendingApprovalsBanner(BuildContext context, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.warning.withValues(alpha: 0.15),
            AppColors.warning.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.warning,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_user, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pending Resident Approvals',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$count request(s) waiting for flat verification.',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              // Direct navigation to Controls tab branch
              final shell = StatefulNavigationShell.of(context);
              shell.goBranch(3);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Review', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsGrid(BuildContext context, int defaulters, int pendingCount) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        _buildGridCard(
          context: context,
          title: 'Defaulters Directory',
          subtitle: '$defaulters flats unpaid',
          icon: Icons.person_search,
          color: AppColors.error,
          tabIndex: 1, // Billing Tab
        ),
        _buildGridCard(
          context: context,
          title: 'Verification Queue',
          subtitle: '$pendingCount requests pending',
          icon: Icons.how_to_reg,
          color: AppColors.info,
          tabIndex: 3, // Controls Tab
        ),
        _buildGridCard(
          context: context,
          title: 'Announcements',
          subtitle: 'Publish society notices',
          icon: Icons.campaign_rounded,
          color: AppColors.warning,
          tabIndex: 3, // Controls Tab
        ),
        _buildGridCard(
          context: context,
          title: 'Rule Manager',
          subtitle: 'Configure guidelines',
          icon: Icons.gavel_rounded,
          color: AppColors.primary,
          tabIndex: 3, // Controls Tab
        ),
      ],
    );
  }

  Widget _buildGridCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required int tabIndex,
  }) {
    return GestureDetector(
      onTap: () {
        final shell = StatefulNavigationShell.of(context);
        shell.goBranch(tabIndex);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
