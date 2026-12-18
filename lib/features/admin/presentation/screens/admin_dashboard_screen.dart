import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/widgets/platform_image.dart';
import 'package:maintain_x/features/admin/presentation/widgets/admin_building_switcher.dart';
import 'package:maintain_x/features/admin/presentation/widgets/flat_accounts_bottom_sheet.dart';
import 'package:maintain_x/shared/widgets/auto_dispose_scope.dart';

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
    final activeFlat = stateProvider.activeFlat;
    final int pendingCount = stateProvider.pendingRequests.length;

    final summary = stateProvider.adminBillsSummary;
    final double totalBilled = summary != null ? (summary['totalBilledAmount']?.toDouble() ?? 0.0) : 0.0;
    final double totalCollected = summary != null ? (summary['collectedAmount']?.toDouble() ?? 0.0) : 0.0;
    final double collectionProgress = totalBilled > 0 ? (totalCollected / totalBilled) : 0.0;

    final int defaultersCount = stateProvider.adminBills
        .where((b) {
          final st = (b['status'] ?? '').toString().toUpperCase();
          return st == 'PENDING' || st == 'OVERDUE';
        })
        .map((b) => b['flatId'])
        .toSet()
        .length;

    final double pendingAmount = totalBilled > 0
        ? ((totalBilled - totalCollected) > 0 ? (totalBilled - totalCollected) : 0.0)
        : stateProvider.adminBills
            .where((b) {
              final st = (b['status'] ?? '').toString().toUpperCase();
              return st == 'PENDING' || st == 'OVERDUE';
            })
            .fold(0.0, (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        title: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Provider.of<AppStateProvider>(context, listen: false).setAdminMode(false);
                try {
                  context.go('/profile');
                } catch (_) {}
              },
              child: Container(
                width: 48,
                height: 48,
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
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showAdminBuildingSwitcherSheet(context, stateProvider),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            activeFlat.buildingName,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          fit: FlexFit.loose,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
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
                                if (stateProvider.flats.length > 1 || stateProvider.adminBuildingFlats.length > 1)
                                  const Icon(
                                    Icons.arrow_drop_down_rounded,
                                    size: 15,
                                    color: AppColors.primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          fit: FlexFit.loose,
                          child: Text(
                            activeFlat.flatNo.trim().toLowerCase() == 'admin'
                                ? 'Building Admin'
                                : 'Flat ${activeFlat.flatNo}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3),
                          child: SizedBox(
                            width: 3,
                            height: 3,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.textSecondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 2,
                          child: Text(
                            'Building Administrator Console',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                final state = Provider.of<AppStateProvider>(context, listen: false);
                state.setAdminMode(false);
                context.go('/dashboard');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: const [
                        Icon(Icons.home_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 10),
                        Text(
                          'Switched to Resident View',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.sizeOf(context).width < 400 ? 8 : 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.home_rounded, color: AppColors.primary, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      'Resident View',
                      style: TextStyle(
                        fontSize: MediaQuery.sizeOf(context).width < 400 ? 10.5 : 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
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

              // KPI Metric cards: Outstanding Dues & Collection Progress
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Outstanding Dues',
                      value: pendingAmount >= 100000
                          ? '₹${(pendingAmount / 100000).toStringAsFixed(2)}L'
                          : pendingAmount >= 1000
                              ? '₹${(pendingAmount / 1000).toStringAsFixed(1)}k'
                              : '₹${pendingAmount.toStringAsFixed(0)}',
                      subtitle: defaultersCount > 0
                          ? '$defaultersCount Defaulter ${defaultersCount == 1 ? 'Flat' : 'Flats'}'
                          : (pendingAmount > 0 ? 'Pending Collection' : 'All Dues Cleared 🎉'),
                      icon: Icons.pending_actions_rounded,
                      color: defaultersCount > 0 || pendingAmount > 0 ? AppColors.error : AppColors.success,
                      onTap: () {
                        try {
                          context.go('/admin/billing');
                        } catch (_) {}
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      title: 'Collection Rate',
                      value: '${(collectionProgress * 100).toStringAsFixed(0)}%',
                      subtitle: '${_formatCompactRupee(totalCollected)} / ${_formatCompactRupee(totalBilled)}',
                      icon: Icons.currency_rupee,
                      color: AppColors.success,
                      onTap: () {
                        try {
                          context.go('/admin/billing');
                        } catch (_) {}
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Collections expected vs collected progress bar
              GestureDetector(
                onTap: () {
                  try {
                    context.go('/admin/billing');
                  } catch (_) {}
                },
                child: _buildCollectionsProgressMeter(collectionProgress, totalCollected, totalBilled),
              ),
              const SizedBox(height: 20),

              // App-Registered Flats & Tenant Breakdown Section
              _buildAppRegistrationsSection(context, stateProvider),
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
                const SizedBox(width: 8),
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
                          fontSize: 15,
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
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_queue_rounded, color: AppColors.primary, size: 16),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '$weatherTemp • $aqiText',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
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
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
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
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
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
              const Expanded(
                child: Text(
                  'Collection Target Progress',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
              Flexible(child: _buildTargetLegend('Collected', '₹${collected.toStringAsFixed(0)}', AppColors.success)),
              const SizedBox(width: 8),
              Flexible(child: _buildTargetLegend('Total Billed', '₹${billed.toStringAsFixed(0)}', AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTargetLegend(String label, String amount, Color dotColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: RichText(
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
              children: [
                TextSpan(text: '$label: '),
                TextSpan(
                  text: amount,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppRegistrationsSection(BuildContext context, AppStateProvider provider) {
    final int appFlats = provider.appRegisteredFlatsCount;
    final int totalFlats = provider.adminFlats.length;
    final int tenantsOnApp = provider.appTenantsCount;
    final int ownersOnApp = provider.appOwnersCount;
    final int preApprovedCount = provider.preApprovedFlatsCount;
    final double adoptionRatio = totalFlats > 0 ? (appFlats / totalFlats) : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Title and "+ Pre-Register" Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.phonelink_setup_rounded, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'App Registrations & Onboarding',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$appFlats of $totalFlats flats registered via mobile app',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _showManualRegistrationBottomSheet(context, provider),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.add_circle_outline, color: AppColors.primary, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Pre-Register',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Mini Metric Cards Row (Tenants, Owners, Pre-Approved)
          Row(
            children: [
              Expanded(
                child: _buildRegistrationPill(
                  label: 'Tenants on App',
                  count: '$tenantsOnApp',
                  icon: Icons.person_pin_circle_outlined,
                  color: const Color(0xFF0284C7),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildRegistrationPill(
                  label: 'Owners on App',
                  count: '$ownersOnApp',
                  icon: Icons.home_work_outlined,
                  color: const Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildRegistrationPill(
                  label: 'Pre-Approved',
                  count: '$preApprovedCount',
                  icon: Icons.verified_user_outlined,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Adoption Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Mobile App Adoption',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(adoptionRatio * 100).round()}% Completed',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: adoptionRatio.clamp(0.0, 1.0),
              backgroundColor: AppColors.background,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 14),

          // Horizontal scroll of Flats registration chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: provider.adminFlats.map<Widget>((flat) {
                final String flatNo = flat['flatNumber']?.toString() ?? 'N/A';
                final String wing = (flat['wing']?.toString().trim().isNotEmpty == true) ? flat['wing'].toString() : 'Main';
                final String resType = flat['residentType']?.toString().toUpperCase() == 'TENANT' ? 'Tenant' : 'Owner';
                final bool isTenant = resType == 'Tenant';
                final bool isApp = flat['isAppRegistered'] == true || flat['registrationSource'] == 'APP_SELF' || flat['owner'] != null;
                final bool isManual = flat['registrationSource'] == 'ADMIN_MANUAL';
                final String? regNo = flat['registrationNo']?.toString();
                final String name = flat['ownerName']?.toString() ?? flat['owner']?['name']?.toString() ?? 'Unoccupied';
                final int accountsCount = flat['accountsCount'] ?? (flat['accounts'] is List ? (flat['accounts'] as List).length : (isApp ? 1 : 0));
                final int pendingAccCount = flat['pendingAccountsCount'] ?? 0;

                Color badgeBg;
                Color badgeText;
                String badgeLabel;

                if (isApp) {
                  badgeBg = isTenant ? const Color(0xFFE0F2FE) : const Color(0xFFEEF2FF);
                  badgeText = isTenant ? const Color(0xFF0369A1) : const Color(0xFF4338CA);
                  badgeLabel = '📱 $resType App';
                } else if (isManual) {
                  badgeBg = const Color(0xFFF0FDF4);
                  badgeText = const Color(0xFF15803D);
                  badgeLabel = regNo != null ? '⚡ $regNo' : '⚡ Pre-Approved';
                } else {
                  badgeBg = AppColors.background;
                  badgeText = AppColors.textSecondary;
                  badgeLabel = '⚪ Offline';
                }

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => FlatAccountsBottomSheet.show(context, flat),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: pendingAccCount > 0 ? AppColors.warning.withValues(alpha: 0.6) : AppColors.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Flat $flatNo ($wing)',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badgeLabel,
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeText),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 140),
                                child: Text(
                                  name,
                                  style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '• 👥 $accountsCount acc',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: pendingAccCount > 0 ? AppColors.warning : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Explanatory Whitelist Box / Action helper
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.bolt_rounded, color: Colors.orange, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: const Text(
                    'Pre-register tenants or enter a manual registration no. so they bypass approval queues and onboard instantly upon login.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationPill({
    required String label,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 15),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            count,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  void _showManualRegistrationBottomSheet(BuildContext context, AppStateProvider provider) {
    final flatNoController = TextEditingController();
    final wingController = TextEditingController(text: 'Main');
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final regNoController = TextEditingController();
    final messenger = ScaffoldMessenger.of(this.context);
    String selectedRole = 'TENANT';
    bool preApprove = true;
    String? inlineError;
    bool isSaving = false;

    void updateRegNo() {
      final f = flatNoController.text.trim();
      final w = wingController.text.trim();
      if (f.isNotEmpty) {
        regNoController.text = 'REG-$f-${w.isNotEmpty ? w : 'Main'}';
      }
    }

    flatNoController.addListener(updateRegNo);
    wingController.addListener(updateRegNo);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return AutoDisposeScope(
          resources: [
            flatNoController,
            wingController,
            nameController,
            phoneController,
            regNoController,
          ],
          child: StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Manual Pre-Registration',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Pre-approve tenants/owners for instant app onboarding',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(modalCtx),
                          ),
                        ],
                      ),
                      const Divider(height: 24),

                      // Resident Type Segmented Selection (Tenant vs Owner)
                      const Text(
                        'Resident Type',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setModalState(() => selectedRole = 'TENANT'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selectedRole == 'TENANT' ? const Color(0xFF0284C7) : AppColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selectedRole == 'TENANT' ? const Color(0xFF0284C7) : AppColors.border,
                                  ),
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.person_pin_circle_outlined,
                                        size: 16,
                                        color: selectedRole == 'TENANT' ? Colors.white : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Tenant',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: selectedRole == 'TENANT' ? Colors.white : AppColors.textPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setModalState(() => selectedRole = 'OWNER'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selectedRole == 'OWNER' ? AppColors.primary : AppColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selectedRole == 'OWNER' ? AppColors.primary : AppColors.border,
                                  ),
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.home_outlined,
                                        size: 16,
                                        color: selectedRole == 'OWNER' ? Colors.white : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Owner',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: selectedRole == 'OWNER' ? Colors.white : AppColors.textPrimary,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Flat No & Wing inputs
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Flat Number *',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: flatNoController,
                                  keyboardType: TextInputType.text,
                                  decoration: InputDecoration(
                                    hintText: 'e.g. 501, G-01',
                                    filled: true,
                                    fillColor: AppColors.background,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Wing',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: wingController,
                                  textCapitalization: TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    hintText: 'A',
                                    filled: true,
                                    fillColor: AppColors.background,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Resident Name
                      const Text(
                        'Resident Name *',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          hintText: 'e.g. Karan Kapoor',
                          prefixIcon: const Icon(Icons.person_outline, size: 20),
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Mobile Number
                      const Text(
                        'Mobile Number (for App Matching) *',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: 'e.g. 9812345678',
                          prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Manual Registration No. (Whitelist ID)
                      const Text(
                        'Manual Registration / Account No.',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: regNoController,
                        decoration: InputDecoration(
                          hintText: 'e.g. REG-501-A',
                          prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Instant Pre-Approval Checkbox Switch
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: preApprove,
                              activeColor: AppColors.success,
                              onChanged: (val) => setModalState(() => preApprove = val ?? true),
                            ),
                            const Expanded(
                              child: Text(
                                'Pre-Approve Account: Skip verification queue when this resident signs in.',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (inlineError != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            inlineError!,
                            style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final flatNo = flatNoController.text.trim();
                                  final rawWing = wingController.text.trim();
                                  final resolvedWing = rawWing.isNotEmpty ? rawWing : 'Main';
                                  final name = nameController.text.trim();
                                  final phone = phoneController.text.trim();
                                  final regNo = regNoController.text.trim();

                                  if (flatNo.isEmpty || name.isEmpty || phone.isEmpty) {
                                    setModalState(() => inlineError = 'Please fill Flat Number, Resident Name, and Mobile Number.');
                                    return;
                                  }

                                  setModalState(() {
                                    isSaving = true;
                                    inlineError = null;
                                  });

                                  final ok = await provider.manualRegisterFlat(
                                    flatNumber: flatNo,
                                    wing: resolvedWing,
                                    residentName: name,
                                    phone: phone,
                                    residentType: selectedRole,
                                    registrationNo: regNo.isNotEmpty ? regNo : 'REG-$flatNo-$resolvedWing',
                                    preApprove: preApprove,
                                  );

                                  if (!modalCtx.mounted) return;
                                  if (!ok) {
                                    setModalState(() {
                                      isSaving = false;
                                      inlineError = 'Failed to pre-register flat. Please check connection and try again.';
                                    });
                                    return;
                                  }

                                  Navigator.pop(modalCtx);
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text('🎉 Flat $flatNo ($resolvedWing) pre-registered for $selectedRole $name! Direct onboarding active.'),
                                        backgroundColor: AppColors.success,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          child: isSaving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text(
                                  'Save & Pre-Approve Account',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        );
      },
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
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go('/admin/controls?tab=0');
              } else {
                StatefulNavigationShell.maybeOf(context)?.goBranch(3);
              }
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

  String _formatCompactRupee(double amount) {
    if (amount >= 100000) return '₹${(amount / 100000).toStringAsFixed(2)}L';
    if (amount >= 1000) return '₹${(amount / 1000).toStringAsFixed(1)}k';
    return '₹${amount.toStringAsFixed(0)}';
  }

  Widget _buildControlsGrid(BuildContext context, int defaulters, int pendingCount) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [
        _buildGridCard(
          context: context,
          title: 'Defaulters Directory',
          subtitle: '$defaulters flats unpaid',
          icon: Icons.person_search,
          color: AppColors.error,
          tabIndex: 1, // Billing Tab
          routePath: '/admin/billing',
        ),
        _buildGridCard(
          context: context,
          title: 'Verification Queue',
          subtitle: '$pendingCount requests pending',
          icon: Icons.how_to_reg,
          color: AppColors.info,
          tabIndex: 3, // Controls Tab
          routePath: '/admin/controls?tab=0',
        ),
        _buildGridCard(
          context: context,
          title: 'Announcements',
          subtitle: 'Publish society notices',
          icon: Icons.campaign_rounded,
          color: AppColors.warning,
          tabIndex: 3, // Controls Tab
          routePath: '/admin/controls?tab=3',
        ),
        _buildGridCard(
          context: context,
          title: 'Rule Manager',
          subtitle: 'Configure guidelines',
          icon: Icons.gavel_rounded,
          color: AppColors.primary,
          tabIndex: 3, // Controls Tab
          routePath: '/admin/controls?tab=4',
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
    String? routePath,
  }) {
    return GestureDetector(
      onTap: () {
        final router = GoRouter.maybeOf(context);
        if (router != null && routePath != null) {
          router.go(routePath);
        } else {
          StatefulNavigationShell.maybeOf(context)?.goBranch(tabIndex);
        }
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
