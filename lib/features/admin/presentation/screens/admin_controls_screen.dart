import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/widgets/admin_building_switcher.dart';
import 'package:maintain_x/features/admin/presentation/widgets/flat_accounts_bottom_sheet.dart';
import 'package:maintain_x/shared/widgets/auto_dispose_scope.dart';
import 'package:maintain_x/shared/widgets/loading_overlay.dart';

import 'package:maintain_x/models/committee_member.dart';

class AdminControlsScreen extends StatefulWidget {
  final int initialTabIndex;
  const AdminControlsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AdminControlsScreen> createState() => _AdminControlsScreenState();
}

class _AdminControlsScreenState extends State<AdminControlsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _accountsSearchController = TextEditingController();
  String _accountsSearchQuery = '';
  String _accountsLinkFilter = 'ALL'; // 'ALL', 'LINKED', 'UNLINKED'
  String _committeeSearchQuery = '';
  String? _togglingAdminFlatId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<AppStateProvider>(context, listen: false);
      state.fetchPendingRequests();
      state.fetchAdminFlats();
      state.fetchAdminCommitteeFlats();
      state.fetchNotices();
      state.fetchRules();
    });
  }

  @override
  void didUpdateWidget(covariant AdminControlsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      final target = widget.initialTabIndex.clamp(0, 4);
      if (_tabController.index != target) {
        _tabController.animateTo(target);
      }
    }
  }

  @override
  void dispose() {
    _accountsSearchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    await Future.wait([
      state.fetchPendingRequests(),
      state.fetchAdminFlats(),
      state.fetchAdminCommitteeFlats(),
      state.fetchNotices(),
      state.fetchRules(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final pendingCount = stateProvider.pendingRequests.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AdminAppBarTitle(title: 'Admin Controls', allowSwitch: true),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              tooltip: 'Log Out',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Confirm Logout'),
                    content: const Text('Are you sure you want to log out of your Admin session?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  final state = Provider.of<AppStateProvider>(context, listen: false);
                  await runWithLoadingOverlay(
                    context,
                    () => state.logout(),
                    message: 'Logging out...',
                  );
                  if (context.mounted) {
                    context.go('/login');
                  }
                }
              },
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
          labelPadding: const EdgeInsets.symmetric(horizontal: 12),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(child: Text('Approvals', overflow: TextOverflow.ellipsis)),
                  if (pendingCount > 0) ...[
                    const SizedBox(width: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                      child: Text(
                        pendingCount.toString(),
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Accounts'),
            const Tab(text: 'Committee'),
            const Tab(text: 'Notices'),
            const Tab(text: 'Rules'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildApprovalsTab(context, stateProvider),
          _buildFlatAccountsTab(context, stateProvider),
          _buildCommitteeTab(context, stateProvider),
          _buildNoticesTab(context, stateProvider),
          _buildRulesTab(context, stateProvider),
        ],
      ),
    );
  }

  // ─── Tab 1: Pending Approvals ────────────────────────────────────────────────
  Widget _buildApprovalsTab(BuildContext context, AppStateProvider provider) {
    final pending = provider.pendingRequests;

    if (provider.isPendingRequestsLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (pending.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),
                  Icon(Icons.verified_user_outlined, color: AppColors.primary.withValues(alpha: 0.4), size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'All Caught Up!',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'No pending join requests in Building Admin queue.\nFlats with a registered Flat Owner route join requests directly to the Flat Owner.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: pending.length,
        separatorBuilder: (context, idx) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final req = pending[index];
          final reqId = req['id']?.toString() ?? '';
          final tenantName = req['user']?['name'] ?? 'Unknown Resident';
          final phone = req['user']?['phone'] ?? '';
          final email = req['user']?['email'] ?? '';
          final flatNo = req['flat']?['flatNumber'] ?? 'N/A';
          final wing = req['flat']?['wing'] ?? 'General';
          final ownerName = req['primaryResidentName'] ?? req['ownerName'] ?? 'N/A';
          final bool isAdditional = req['isAdditionalAccount'] == true || (req['totalAccounts'] != null && (req['totalAccounts'] as int) > 1);
          final int totalAccounts = req['totalAccounts'] ?? 1;
          final String? notes = req['notes']?.toString();

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isAdditional ? const Color(0xFFF59E0B) : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Flat $flatNo',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Wing $wing',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isAdditional) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_outlined, size: 16, color: Color(0xFFD97706)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Secondary Account Request: Flat already occupied by $ownerName ($totalAccounts accounts linked). Admin approval required.',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(),
                const SizedBox(height: 8),
                _buildInfoRow('Applicant Name', tenantName),
                if (phone.isNotEmpty) _buildInfoRow('Phone No', phone),
                if (email.isNotEmpty) _buildInfoRow('Email Address', email),
                _buildInfoRow('Current Resident', ownerName),
                if (notes != null && notes.isNotEmpty) _buildInfoRow('Request Note', notes),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _handleApproval(context, reqId, false, tenantName),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.error),
                          foregroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _handleApproval(context, reqId, true, tenantName),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _handleApproval(BuildContext context, String reqId, bool approve, String name) async {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    
    // Show progress loader on root navigator and keep its context reference
    BuildContext? dialogContext;
    showDialog(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dCtx) {
        dialogContext = dCtx;
        return const PopScope(
          canPop: false,
          child: Center(
            child: Card(
              color: Colors.white,
              elevation: 4,
              shape: CircleBorder(),
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ),
        );
      },
    );

    bool success = false;
    try {
      success = approve
          ? await state.approveJoinRequest(reqId)
          : await state.rejectJoinRequest(reqId);
    } catch (e) {
      debugPrint('[HANDLE APPROVAL ERROR] $e');
    } finally {
      // Always dismiss the progress dialog reliably
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!).pop();
      } else if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? (approve
                  ? 'Approved $name\'s join request successfully!'
                  : 'Rejected $name\'s join request.')
              : 'Failed to process request. Please try again.'),
          backgroundColor: success
              ? (approve ? AppColors.success : AppColors.error)
              : AppColors.error,
        ),
      );
    }
  }

  int _flatAccountsCount(dynamic f) {
    return f['accountsCount'] as int? ?? (f['accounts'] is List ? (f['accounts'] as List).length : 0);
  }

  // ─── Tab 2: Flats & Multi-Account Management ──────────────────────────────
  Widget _buildFlatAccountsTab(BuildContext context, AppStateProvider provider) {
    final flats = provider.adminFlats;

    if (provider.isAdminFlatsLoading && flats.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final totalAccounts = flats.fold<int>(0, (sum, f) => sum + _flatAccountsCount(f));
    final multiAccountFlats = flats.where((f) => _flatAccountsCount(f) > 1).length;
    final linkedFlatsCount = flats.where((f) => _flatAccountsCount(f) > 0).length;
    final unlinkedFlatsCount = flats.where((f) => _flatAccountsCount(f) == 0).length;

    final String q = _accountsSearchQuery.trim().toLowerCase();
    final filteredFlats = flats.where((f) {
      final int accCount = _flatAccountsCount(f);
      if (_accountsLinkFilter == 'LINKED' && accCount <= 0) return false;
      if (_accountsLinkFilter == 'UNLINKED' && accCount > 0) return false;
      if (q.isEmpty) return true;

      final String flatNo = (f['flatNumber'] ?? '').toString().toLowerCase();
      final String wing = (f['wing'] ?? '').toString().toLowerCase();
      final String ownerName = (f['ownerName'] ?? f['owner']?['name'] ?? '').toString().toLowerCase();
      final String tenantName = (f['tenantName'] ?? '').toString().toLowerCase();
      final String ownerPhone = (f['ownerPhone'] ?? f['owner']?['phone'] ?? '').toString().toLowerCase();
      final String resType = (f['residentType'] ?? '').toString().toLowerCase();

      bool matchesLinkedMember = false;
      if (f['accounts'] is List) {
        for (final acc in (f['accounts'] as List)) {
          if (acc is! Map) continue;
          final accName = (acc['name'] ?? acc['user']?['name'] ?? '').toString().toLowerCase();
          final accPhone = (acc['phone'] ?? acc['user']?['phone'] ?? '').toString().toLowerCase();
          if (accName.contains(q) || accPhone.contains(q)) {
            matchesLinkedMember = true;
            break;
          }
        }
      }

      return flatNo.contains(q) ||
          wing.contains(q) ||
          'flat $flatNo'.contains(q) ||
          '$wing-$flatNo'.contains(q) ||
          '$wing $flatNo'.contains(q) ||
          ownerName.contains(q) ||
          tenantName.contains(q) ||
          ownerPhone.contains(q) ||
          resType.contains(q) ||
          matchesLinkedMember;
    }).toList();

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Summary Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Flats', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text('${flats.length}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    ],
                  ),
                ),
                Container(width: 1, height: 30, color: AppColors.border),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text('Accounts Linked', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text('$totalAccounts', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    ],
                  ),
                ),
                Container(width: 1, height: 30, color: AppColors.border),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Multi-Account Flats', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      const SizedBox(height: 2),
                      Text('$multiAccountFlats', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.success)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Search Flats Bar
          TextField(
            key: const Key('accounts_search_field'),
            controller: _accountsSearchController,
            onChanged: (val) => setState(() => _accountsSearchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search flat, wing, owner, tenant, or phone...',
              hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textTertiary),
              prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textTertiary),
              suffixIcon: _accountsSearchQuery.isNotEmpty
                  ? IconButton(
                      key: const Key('accounts_search_clear'),
                      icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                      onPressed: () {
                        _accountsSearchController.clear();
                        setState(() => _accountsSearchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Linked vs Unlinked Filter Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('accounts_filter_all'),
                visualDensity: VisualDensity.compact,
                label: Text('All (${flats.length})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                selected: _accountsLinkFilter == 'ALL',
                onSelected: (_) => setState(() => _accountsLinkFilter = 'ALL'),
              ),
              ChoiceChip(
                key: const Key('accounts_filter_linked'),
                visualDensity: VisualDensity.compact,
                label: Text('Linked ($linkedFlatsCount)', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                selected: _accountsLinkFilter == 'LINKED',
                onSelected: (_) => setState(() => _accountsLinkFilter = 'LINKED'),
              ),
              ChoiceChip(
                key: const Key('accounts_filter_unlinked'),
                visualDensity: VisualDensity.compact,
                label: Text('Unlinked ($unlinkedFlatsCount)', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                selected: _accountsLinkFilter == 'UNLINKED',
                onSelected: (_) => setState(() => _accountsLinkFilter = 'UNLINKED'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Empty filter result
          if (filteredFlats.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'No flats match your search or filter.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  if (_accountsSearchQuery.isNotEmpty || _accountsLinkFilter != 'ALL') ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        _accountsSearchController.clear();
                        setState(() {
                          _accountsSearchQuery = '';
                          _accountsLinkFilter = 'ALL';
                        });
                      },
                      child: const Text('Reset Filters', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
            )
          else
          // Flats Cards
          ...filteredFlats.map((flat) {
            final String flatNo = flat['flatNumber']?.toString() ?? 'N/A';
            final String wing = flat['wing']?.toString() ?? 'A';
            final String resType = flat['residentType']?.toString().toUpperCase() == 'TENANT' ? 'Tenant' : 'Owner';
            final int accountsCount = flat['accountsCount'] as int? ?? (flat['accounts'] is List ? (flat['accounts'] as List).length : 0);
            final int maxAccounts = flat['maxAccounts'] as int? ?? 5;
            final int pendingAcc = flat['pendingAccountsCount'] as int? ?? 0;
            final String ownerName = flat['ownerName']?.toString() ?? flat['owner']?['name']?.toString() ?? 'Unoccupied';
            final String tenantName = (flat['tenantName'] ?? '').toString().trim();
            final String ownerPhone = (flat['ownerPhone'] ?? flat['owner']?['phone'] ?? '').toString().trim();
            final Map<String, dynamic> flatMap = flat is Map<String, dynamic>
                ? flat
                : Map<String, dynamic>.from(flat as Map);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: pendingAcc > 0 ? AppColors.warning.withValues(alpha: 0.7) : AppColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Flat $flatNo',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Wing $wing',
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: accountsCount > 0 ? const Color(0xFFF0FDF4) : AppColors.background,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '👥 $accountsCount/$maxAccounts Acc',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: accountsCount > 0 ? const Color(0xFF15803D) : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    resType == 'Tenant' && tenantName.isNotEmpty
                        ? 'Owner: $ownerName • Tenant: $tenantName ($resType)'
                        : 'Resident: $ownerName ($resType)',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        ownerPhone.isNotEmpty ? Icons.phone_outlined : Icons.phone_disabled_outlined,
                        size: 13,
                        color: ownerPhone.isNotEmpty ? AppColors.textSecondary : AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ownerPhone.isNotEmpty
                              ? 'Owner Phone: $ownerPhone'
                              : 'No owner phone set (Admin approves requests)',
                          style: TextStyle(
                            fontSize: 11,
                            color: ownerPhone.isNotEmpty ? AppColors.textSecondary : AppColors.warning,
                            fontWeight: ownerPhone.isNotEmpty ? FontWeight.normal : FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (pendingAcc > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '⏳ $pendingAcc secondary account pending approval',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => FlatAccountsBottomSheet.showEditOwnerDialog(context, flatMap),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit Owner & Phone', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => FlatAccountsBottomSheet.show(context, flat),
                      icon: const Icon(Icons.manage_accounts_outlined, size: 16),
                      label: const Text('Manage Accounts & Limits', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Tab 3: Core Committee & Admin Access Management ────────────────────────
  Widget _buildCommitteeTab(BuildContext context, AppStateProvider provider) {
    final flats = provider.adminCommitteeFlats;
    final summary = provider.adminCommitteeSummary;

    if (provider.isAdminCommitteeLoading && flats.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    final int coreCount = (summary?['coreCommitteeCount'] as int?) ??
        flats.where((f) => (f['committeeRole'] ?? 'SOCIETY_MEMBER') != 'SOCIETY_MEMBER').length;
    final int adminCount = (summary?['adminAccessCount'] as int?) ??
        flats.where((f) => f['isBuildingAdmin'] == true).length;

    final chairman = flats.cast<Map<String, dynamic>?>().firstWhere(
          (f) => f?['committeeRole'] == 'CHAIRMAN',
          orElse: () => null,
        );
    final secretary = flats.cast<Map<String, dynamic>?>().firstWhere(
          (f) => f?['committeeRole'] == 'SECRETARY',
          orElse: () => null,
        );
    final treasurer = flats.cast<Map<String, dynamic>?>().firstWhere(
          (f) => f?['committeeRole'] == 'TREASURER',
          orElse: () => null,
        );

    final filtered = flats.where((f) {
      final q = _committeeSearchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      final flatNum = (f['flatNumber'] ?? '').toString().toLowerCase();
      final wing = (f['wing'] ?? '').toString().toLowerCase();
      final name = (f['residentName'] ?? '').toString().toLowerCase();
      final phone = (f['residentPhone'] ?? '').toString().toLowerCase();
      final role = (f['committeeRole'] ?? '').toString().toLowerCase();
      return flatNum.contains(q) || wing.contains(q) || name.contains(q) || phone.contains(q) || role.contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // Leadership & Core Committee Overview Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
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
                        'Society Leadership & Access',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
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
                      child: Text(
                        '$coreCount Core • $adminCount Admins',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Chairman, Secretary, Treasurer & Building Admins can assign or update committee roles and grant or revoke Admin Console access.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 12),
                _buildOfficeBearerRow('Chairman', chairman, const Color(0xFFD4AF37)),
                const SizedBox(height: 6),
                _buildOfficeBearerRow('Secretary', secretary, AppColors.primary),
                const SizedBox(height: 6),
                _buildOfficeBearerRow('Treasurer', treasurer, AppColors.success),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Box
          TextField(
            onChanged: (val) => setState(() => _committeeSearchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search flat, member name, phone, or role...',
              hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textTertiary),
              prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textTertiary),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No flats match your search.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            )
          else
            ...filtered.map((item) {
              final flatId = item['flatId']?.toString() ?? '';
              final flatNo = item['flatNumber']?.toString() ?? 'N/A';
              final wing = item['wing']?.toString() ?? 'Main';
              final roleCode = item['committeeRole']?.toString() ?? 'SOCIETY_MEMBER';
              final bool isAdmin = item['isBuildingAdmin'] == true;
              final residentName = item['residentName']?.toString() ?? 'Vacant Flat';
              final residentPhone = item['residentPhone']?.toString() ?? '';
              final roleLabel = CommitteeMember.formatRoleLabel(roleCode, isBuildingAdmin: isAdmin);
              final bool isCore = roleCode != 'SOCIETY_MEMBER';

              Color badgeColor = AppColors.textSecondary;
              Color badgeBg = AppColors.background;
              if (roleCode == 'CHAIRMAN') {
                badgeColor = const Color(0xFFB45309);
                badgeBg = const Color(0xFFFEF3C7);
              } else if (roleCode == 'SECRETARY') {
                badgeColor = AppColors.primary;
                badgeBg = AppColors.primaryLight;
              } else if (roleCode == 'TREASURER') {
                badgeColor = AppColors.success;
                badgeBg = AppColors.successLight;
              } else if (roleCode == 'COMMITTEE_MEMBER') {
                badgeColor = AppColors.info;
                badgeBg = AppColors.infoLight;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isAdmin
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.7)
                        : (isCore ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Wing $wing • Flat $flatNo',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                residentPhone.isNotEmpty ? '$residentName • $residentPhone' : residentName,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            roleLabel,
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: badgeColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showRoleManagerSheet(context, provider, item),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('Update Role', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _togglingAdminFlatId == flatId
                                ? null
                                : () async {
                                    setState(() => _togglingAdminFlatId = flatId);
                                    try {
                                      final err = await provider.toggleFlatAdminAccess(flatId, isBuildingAdmin: !isAdmin);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ??
                                                (!isAdmin
                                                    ? 'Admin access granted to Flat $flatNo'
                                                    : 'Admin access removed from Flat $flatNo'),
                                          ),
                                          backgroundColor: err != null ? AppColors.error : AppColors.success,
                                        ),
                                      );
                                    } finally {
                                      if (mounted) {
                                        setState(() => _togglingAdminFlatId = null);
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: isAdmin ? const Color(0xFFF59E0B) : AppColors.background,
                              foregroundColor: isAdmin ? Colors.white : AppColors.textPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(color: isAdmin ? const Color(0xFFD97706) : AppColors.border),
                              ),
                            ),
                            icon: _togglingAdminFlatId == flatId
                                ? SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      color: isAdmin ? Colors.white : AppColors.primary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    isAdmin ? Icons.shield_rounded : Icons.admin_panel_settings_outlined,
                                    size: 15,
                                  ),
                            label: Text(
                              _togglingAdminFlatId == flatId
                                  ? 'Updating...'
                                  : (isAdmin ? 'Admin ON' : 'Grant Admin'),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildOfficeBearerRow(String title, Map<String, dynamic>? holder, Color accent) {
    final name = holder?['residentName']?.toString();
    final flatNo = holder?['flatNumber']?.toString();
    final wing = holder?['wing']?.toString();
    final isAdmin = holder?['isBuildingAdmin'] == true;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Text(
              title,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: Text(
              holder != null ? '$name ($wing-$flatNo)' : 'Unassigned',
              style: TextStyle(
                fontSize: 11.5,
                color: holder != null ? AppColors.textPrimary : AppColors.textTertiary,
                fontWeight: holder != null ? FontWeight.w600 : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (holder != null && isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'ADMIN',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
              ),
            ),
        ],
      ),
    );
  }

  void _showRoleManagerSheet(BuildContext context, AppStateProvider provider, Map<String, dynamic> item) {
    final flatId = item['flatId']?.toString() ?? '';
    final flatNo = item['flatNumber']?.toString() ?? '';
    final wing = item['wing']?.toString() ?? 'Main';
    final residentName = item['residentName']?.toString() ?? 'Resident';
    String selectedRole = item['committeeRole']?.toString() ?? 'SOCIETY_MEMBER';
    bool grantAdmin = item['isBuildingAdmin'] == true;
    bool replaceExisting = true;
    bool saving = false;

    const roleOptions = [
      {'code': 'CHAIRMAN', 'label': 'Chairman (Key Office Bearer)'},
      {'code': 'SECRETARY', 'label': 'Secretary (Key Office Bearer)'},
      {'code': 'TREASURER', 'label': 'Treasurer (Key Office Bearer)'},
      {'code': 'COMMITTEE_MEMBER', 'label': 'Core Committee Member'},
      {'code': 'SOCIETY_MEMBER', 'label': 'Society Member (Remove from Committee)'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isKeyRole = ['CHAIRMAN', 'SECRETARY', 'TREASURER'].contains(selectedRole);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage Role • Wing $wing-$flatNo',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      residentName,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                    const Divider(height: 20),
                    const Text(
                      'Committee Designation',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    ...roleOptions.map((opt) {
                      final code = opt['code']!;
                      final selected = selectedRole == code;
                      return InkWell(
                        onTap: () {
                          setSheetState(() {
                            selectedRole = code;
                            if (['CHAIRMAN', 'SECRETARY', 'TREASURER'].contains(code)) {
                              grantAdmin = true;
                            } else if (code == 'SOCIETY_MEMBER') {
                              grantAdmin = false;
                            }
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.primaryLight : AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                                size: 18,
                                color: selected ? AppColors.primary : AppColors.textTertiary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  opt['label']!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Grant Building Admin Access',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Allows billing, approvals, expenses & role management in Admin Console',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: grantAdmin,
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) => setSheetState(() => grantAdmin = val),
                    ),
                    if (isKeyRole)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Replace previous holder of this post',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Moves previous holder to Core Committee Member',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: replaceExisting,
                        activeColor: AppColors.primary,
                        onChanged: (val) => setSheetState(() => replaceExisting = val ?? true),
                      ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                final err = await provider.updateCommitteeRole(
                                  flatId,
                                  selectedRole,
                                  isBuildingAdmin: grantAdmin,
                                  replaceExisting: isKeyRole && replaceExisting,
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.pop(sheetCtx);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      err ?? 'Updated Wing $wing-$flatNo role & access successfully!',
                                    ),
                                    backgroundColor: err != null ? AppColors.error : AppColors.success,
                                  ),
                                );
                              },
                        child: saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Save Role & Access'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ─── Tab 4: Notices Board ───────────────────────────────────────────────────
  Widget _buildNoticesTab(BuildContext context, AppStateProvider provider) {
    final notices = provider.notices;

    if (provider.isNoticesLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refreshData,
          child: notices.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Text('No notices published.', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    )
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: notices.length,
                  separatorBuilder: (context, idx) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final n = notices[index];
                    final rawNotice = index < provider.rawNotices.length ? provider.rawNotices[index] : null;
                    final String? noticeId = rawNotice is Map ? rawNotice['id']?.toString() : null;
                    final String rawType = rawNotice is Map ? (rawNotice['type']?.toString() ?? '') : '';
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: n.tagBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  n.tag,
                                  style: TextStyle(color: n.tagColor, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (noticeId != null && noticeId.isNotEmpty)
                                    IconButton(
                                      padding: const EdgeInsets.only(right: 6),
                                      constraints: const BoxConstraints(),
                                      tooltip: 'Edit Notice',
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 19),
                                      onPressed: () => _showNoticeFormBottomSheet(
                                        context,
                                        provider,
                                        noticeId: noticeId,
                                        initialTitle: n.title,
                                        initialBody: n.description,
                                        initialType: rawType,
                                      ),
                                    ),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Delete Notice',
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                    onPressed: () => _confirmDeleteNotice(context, index, n.title, provider, noticeId: noticeId),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            n.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            n.description,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            n.date,
                            style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: 'admin_add_notice_fab',
            onPressed: () => _showNoticeFormBottomSheet(context, provider),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            mini: true,
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteNotice(BuildContext context, int index, String title, AppStateProvider provider, {String? noticeId}) {
    final messenger = ScaffoldMessenger.of(this.context);
    showDialog(
      context: context,
      builder: (dialogCtx) {
        bool isDeleting = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDlgState) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Delete Notice', style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text('Are you sure you want to permanently delete notice: "$title"?'),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: isDeleting
                    ? null
                    : () async {
                        setDlgState(() => isDeleting = true);
                        try {
                          final ok = await provider.deleteNotice(index, noticeId: noticeId);
                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(ok ? 'Deleted notice: $title' : 'Failed to delete notice.'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        } catch (_) {
                          if (dialogCtx.mounted) setDlgState(() => isDeleting = false);
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                child: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Delete'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNoticeFormBottomSheet(
    BuildContext context,
    AppStateProvider provider, {
    String? noticeId,
    String initialTitle = '',
    String initialBody = '',
    String initialType = '',
  }) {
    final bool isEdit = noticeId != null && noticeId.isNotEmpty;
    final titleController = TextEditingController(text: initialTitle);
    final descController = TextEditingController(text: initialBody);
    final messenger = ScaffoldMessenger.of(this.context);
    String category = 'Info';
    if (initialType.toUpperCase() == 'ALERT') {
      category = 'Urgent';
    } else if (initialType.toUpperCase() == 'ANNOUNCEMENT') {
      category = 'Maintenance';
    } else if (initialType.toUpperCase() == 'EVENT') {
      category = 'Event';
    }
    String? errorMsg;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [titleController, descController],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                top: 24,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Notice' : 'Publish Notice',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const Divider(),
                    if (errorMsg != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text('Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: 'E.g., Lift B Service Shutdown',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: category,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Info', child: Text('General Information')),
                        DropdownMenuItem(value: 'Urgent', child: Text('Urgent Alert')),
                        DropdownMenuItem(value: 'Maintenance', child: Text('Maintenance Update')),
                        DropdownMenuItem(value: 'Event', child: Text('Society Event')),
                      ],
                      onChanged: (val) {
                        if (val != null) setSheetState(() => category = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Message Body', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type notice description details...',
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                final body = descController.text.trim();
                                if (title.isEmpty || body.isEmpty) {
                                  setSheetState(() => errorMsg = 'Title and message body are required.');
                                  return;
                                }
                                setSheetState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });
                                final ok = isEdit
                                    ? await provider.updateNotice(noticeId, category, title, body)
                                    : await provider.addNotice(category, title, body);
                                if (!sheetCtx.mounted) return;
                                if (!ok) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMsg = 'Failed to save notice. Please check your connection.';
                                  });
                                  return;
                                }
                                Navigator.pop(sheetCtx);
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(isEdit ? 'Notice updated successfully!' : 'Notice published successfully!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                        child: isSaving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(isEdit ? 'Save Notice Changes' : 'Publish Notice'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    );
  }

  // ─── Tab 3: Rules Manager ───────────────────────────────────────────────────
  Widget _buildRulesTab(BuildContext context, AppStateProvider provider) {
    final rules = provider.rules;

    if (provider.isRulesLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refreshData,
          child: rules.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Text('No society guidelines rules.', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    )
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: rules.length,
                  separatorBuilder: (context, idx) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final rawRule = index < provider.rawRules.length ? provider.rawRules[index] : null;
                    final String? ruleId = rawRule is Map ? rawRule['id']?.toString() : null;
                    String title;
                    String description;
                    if (rawRule is Map && rawRule['title'] != null) {
                      title = rawRule['title'].toString();
                      description = rawRule['description']?.toString() ?? '';
                    } else {
                      final ruleStr = rules[index];
                      final parts = ruleStr.split(':');
                      title = parts.isNotEmpty ? parts[0].trim() : 'Rule ${index + 1}';
                      description = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';
                    }

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                                ),
                                if (description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    description,
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (ruleId != null && ruleId.isNotEmpty)
                            IconButton(
                              padding: const EdgeInsets.only(right: 6),
                              constraints: const BoxConstraints(),
                              tooltip: 'Edit Rule',
                              icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 19),
                              onPressed: () => _showRuleFormBottomSheet(
                                context,
                                provider,
                                ruleId: ruleId,
                                initialTitle: title,
                                initialDescription: description,
                              ),
                            ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Delete Rule',
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                            onPressed: () => _confirmDeleteRule(context, index, title, provider, ruleId: ruleId),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: 'admin_add_rule_fab',
            onPressed: () => _showRuleFormBottomSheet(context, provider),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            mini: true,
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteRule(BuildContext context, int index, String title, AppStateProvider provider, {String? ruleId}) {
    final messenger = ScaffoldMessenger.of(this.context);
    showDialog(
      context: context,
      builder: (dialogCtx) {
        bool isDeleting = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDlgState) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Delete Rule', style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text('Are you sure you want to permanently delete rule: "$title"?'),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                onPressed: isDeleting
                    ? null
                    : () async {
                        setDlgState(() => isDeleting = true);
                        try {
                          final ok = await provider.deleteRule(index, ruleId: ruleId);
                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(ok ? 'Deleted rule: $title' : 'Failed to delete rule.'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        } catch (_) {
                          if (dialogCtx.mounted) setDlgState(() => isDeleting = false);
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                child: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Delete'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRuleFormBottomSheet(
    BuildContext context,
    AppStateProvider provider, {
    String? ruleId,
    String initialTitle = '',
    String initialDescription = '',
  }) {
    final bool isEdit = ruleId != null && ruleId.isNotEmpty;
    final titleController = TextEditingController(text: initialTitle);
    final descController = TextEditingController(text: initialDescription);
    final messenger = ScaffoldMessenger.of(this.context);
    String? errorMsg;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [titleController, descController],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                top: 24,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Building Rule' : 'Add Building Rule',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const Divider(),
                    if (errorMsg != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          errorMsg!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Text('Rule Title', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: 'E.g., 4. Garbage Disposal',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Rule Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'E.g., Segregate wet and dry waste, trash collected at 8 AM...',
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                final desc = descController.text.trim();
                                if (title.isEmpty || desc.isEmpty) {
                                  setSheetState(() => errorMsg = 'Title and description are required.');
                                  return;
                                }
                                setSheetState(() {
                                  isSaving = true;
                                  errorMsg = null;
                                });
                                final ok = isEdit
                                    ? await provider.updateRule(ruleId, title: title, description: desc)
                                    : await provider.addRule('$title: $desc', title: title, description: desc);
                                if (!sheetCtx.mounted) return;
                                if (!ok) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMsg = 'Failed to save rule. Please try again.';
                                  });
                                  return;
                                }
                                Navigator.pop(sheetCtx);
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(isEdit ? 'Building rule updated!' : 'Building guideline rule published!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                        child: isSaving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(isEdit ? 'Save Rule Changes' : 'Publish Rule'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    );
  }
}
