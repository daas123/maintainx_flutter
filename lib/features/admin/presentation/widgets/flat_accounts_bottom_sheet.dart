import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/shared/widgets/auto_dispose_scope.dart';

class FlatAccountsBottomSheet extends StatefulWidget {
  final Map<String, dynamic> flat;

  const FlatAccountsBottomSheet({super.key, required this.flat});

  static void show(BuildContext context, Map<String, dynamic> flat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FlatAccountsBottomSheet(flat: flat),
    );
  }

  static void showEditOwnerDialog(BuildContext context, Map<String, dynamic> flat) {
    final flatId = flat['id']?.toString() ?? '';
    final flatNo = flat['flatNumber']?.toString() ?? 'N/A';
    final wing = flat['wing']?.toString() ?? 'Main';
    final nameCtrl = TextEditingController(text: flat['ownerName']?.toString() ?? '');
    final tenantNameCtrl = TextEditingController(text: flat['tenantName']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: flat['ownerPhone']?.toString() ?? '');
    String residentType = (flat['residentType']?.toString().toUpperCase() == 'TENANT') ? 'TENANT' : 'OWNER';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => AutoDisposeScope(
        resources: [nameCtrl, tenantNameCtrl, phoneCtrl],
        child: StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Update Flat Details — Flat $flatNo ($wing)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set or update occupancy, owner details, and mobile number. Once an owner mobile is set, future join requests for this flat go directly to the Flat Owner.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: residentType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Occupancy Type',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'OWNER', child: Text('Owner')),
                    DropdownMenuItem(value: 'TENANT', child: Text('Tenant')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDlgState(() => residentType = val);
                  },
                ),
                const SizedBox(height: 12),
                if (residentType == 'TENANT')
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Owner & Tenant Details',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Owner Name',
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: tenantNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Tenant Name',
                            hintText: 'Enter tenant full name',
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Owner Name',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Owner Mobile Number',
                    hintText: 'e.g. 9876543210 (leave blank to clear)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      final provider = Provider.of<AppStateProvider>(context, listen: false);
                      final messenger = ScaffoldMessenger.of(context);
                      final ownerNameText = nameCtrl.text.trim();
                      final tenantNameText = residentType == 'TENANT' ? tenantNameCtrl.text.trim() : '';
                      final ownerPhoneText = phoneCtrl.text.trim();
                      setDlgState(() => isSaving = true);
                      final ok = await provider.updateAdminFlatOwnerDetails(
                        flatId: flatId,
                        ownerName: ownerNameText,
                        ownerPhone: ownerPhoneText,
                        residentType: residentType,
                        tenantName: tenantNameText,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Flat details updated for Flat $flatNo!'
                                  : 'Failed to update flat details. Please try again.',
                            ),
                            backgroundColor: ok ? AppColors.success : AppColors.error,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
      ),
    );
  }

  @override
  State<FlatAccountsBottomSheet> createState() => _FlatAccountsBottomSheetState();
}

class _FlatAccountsBottomSheetState extends State<FlatAccountsBottomSheet> {
  late int _maxAccounts;
  bool _isUpdatingLimit = false;
  String? _processingRequestId;

  @override
  void initState() {
    super.initState();
    _maxAccounts = widget.flat['maxAccounts'] ?? 5;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppStateProvider>();
    final flatId = widget.flat['id']?.toString() ?? '';
    final flatNo = widget.flat['flatNumber']?.toString() ?? 'N/A';
    final wing = widget.flat['wing']?.toString() ?? 'A';
    final floor = widget.flat['floor'] != null ? 'Floor ${widget.flat['floor']}' : 'Floor 1';
    final primaryName = widget.flat['ownerName']?.toString() ?? widget.flat['owner']?['name']?.toString() ?? 'Unoccupied';

    // Find the latest flat data from state
    final latestFlat = provider.adminFlats.firstWhere(
      (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatNo,
      orElse: () => widget.flat,
    );

    final String latestOwnerName = latestFlat['ownerName']?.toString() ?? latestFlat['owner']?['name']?.toString() ?? primaryName;
    final String latestOwnerPhone = latestFlat['ownerPhone']?.toString() ?? latestFlat['owner']?['phone']?.toString() ?? '';
    final List<dynamic> accounts = latestFlat['accounts'] is List ? (latestFlat['accounts'] as List) : [];
    final int activeCount = accounts
        .where((a) => (a['status'] ?? a['approvalStatus'] ?? 'APPROVED').toString().toUpperCase() == 'APPROVED')
        .length;
    final int pendingCount = accounts
        .where((a) => (a['status'] ?? a['approvalStatus'] ?? '').toString().toUpperCase() == 'PENDING')
        .length;
    if (!_isUpdatingLimit && latestFlat['maxAccounts'] is int) {
      _maxAccounts = latestFlat['maxAccounts'] as int;
    }
    final int minAllowedMax = activeCount > 1 ? activeCount : 1;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Flat $flatNo ($wing)',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              wing.startsWith('Wing') ? wing : 'Wing $wing',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$floor • Owner: $latestOwnerName${latestOwnerPhone.isNotEmpty ? ' ($latestOwnerPhone)' : ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),

          // Scrollable Content
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                // Account Capacity & Limit Management Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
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
                                const Icon(Icons.people_alt_outlined, color: AppColors.primary, size: 18),
                                const SizedBox(width: 6),
                                const Flexible(
                                  child: Text(
                                    'Accounts on Flat',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: pendingCount > 0 ? const Color(0xFFFEF3C7) : AppColors.successLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${accounts.length} of $_maxAccounts Max',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: pendingCount > 0 ? const Color(0xFFD97706) : AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Active: $activeCount  •  Pending: $pendingCount',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          // Stepper to adjust Max Accounts
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Max: ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                icon: const Icon(Icons.remove_circle_outline, size: 18, color: AppColors.textSecondary),
                                onPressed: (!_isUpdatingLimit && _maxAccounts > minAllowedMax)
                                    ? () async {
                                        final prevMax = _maxAccounts;
                                        setState(() {
                                          _isUpdatingLimit = true;
                                          _maxAccounts--;
                                        });
                                        final ok = await provider.updateFlatMaxAccounts(flatId: flatId, maxAccounts: _maxAccounts);
                                        if (!mounted) return;
                                        setState(() {
                                          _isUpdatingLimit = false;
                                          if (!ok) _maxAccounts = prevMax;
                                        });
                                        if (!ok) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Could not update max account limit.'),
                                              backgroundColor: AppColors.error,
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                              ),
                              Text('$_maxAccounts', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              IconButton(
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                icon: const Icon(Icons.add_circle_outline, size: 18, color: AppColors.primary),
                                onPressed: (!_isUpdatingLimit && _maxAccounts < 10)
                                    ? () async {
                                        final prevMax = _maxAccounts;
                                        setState(() {
                                          _isUpdatingLimit = true;
                                          _maxAccounts++;
                                        });
                                        final ok = await provider.updateFlatMaxAccounts(flatId: flatId, maxAccounts: _maxAccounts);
                                        if (!mounted) return;
                                        setState(() {
                                          _isUpdatingLimit = false;
                                          if (!ok) _maxAccounts = prevMax;
                                        });
                                        if (!ok) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Could not update max account limit.'),
                                              backgroundColor: AppColors.error,
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Rule: Flats with a registered owner route secondary requests to the Flat Owner. Flats without an owner route to Building Admin.',
                        style: TextStyle(fontSize: 10.5, color: AppColors.textTertiary, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Accounts List Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Linked Accounts (${accounts.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (accounts.length < _maxAccounts)
                      Flexible(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _showAddAccountDialog(context, provider, flatId, flatNo, wing),
                          icon: const Icon(Icons.person_add_alt, size: 15, color: AppColors.primary),
                          label: const Text('Add Account', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Empty Accounts State
                if (accounts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.person_outline, size: 36, color: AppColors.textTertiary),
                        const SizedBox(height: 8),
                        const Text(
                          'No registered accounts on this flat yet.',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'When a resident registers on this flat, their account will be tracked here.',
                          style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...accounts.map<Widget>((acc) {
                    final accMap = Map<String, dynamic>.from(acc as Map);
                    final String userFlatId = accMap['userFlatId']?.toString() ?? accMap['id']?.toString() ?? '';
                    final String name = accMap['name']?.toString() ?? 'Resident';
                    final String phone = accMap['phone']?.toString() ?? '';
                    final String role = accMap['role']?.toString().toUpperCase() ?? 'RESIDENT';
                    final String status = (accMap['status'] ?? accMap['approvalStatus'] ?? 'APPROVED').toString().toUpperCase();
                    final String? notes = accMap['notes']?.toString();
                    final bool isPending = status == 'PENDING';
                    final String approvalTarget = accMap['approvalTarget']?.toString().toUpperCase() ?? 'BUILDING_ADMIN';
                    final bool isPrimaryOwner = accMap['isPrimaryOwner'] == true;

                    final Color roleBg = role == 'OWNER'
                        ? const Color(0xFFEEF2FF)
                        : (role == 'TENANT' ? const Color(0xFFE0F2FE) : const Color(0xFFF0FDF4));
                    final Color roleColor = role == 'OWNER'
                        ? const Color(0xFF4338CA)
                        : (role == 'TENANT' ? const Color(0xFF0369A1) : const Color(0xFF15803D));

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isPending ? AppColors.warning.withValues(alpha: 0.6) : AppColors.border,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: roleBg,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: roleColor),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppColors.textPrimary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: roleBg,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            role,
                                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: roleColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      phone.isNotEmpty ? '📞 $phone' : 'No mobile registered',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isPending ? const Color(0xFFFEF3C7) : AppColors.successLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isPending ? Icons.hourglass_top_rounded : Icons.check_circle_rounded,
                                      size: 11,
                                      color: isPending ? const Color(0xFFD97706) : AppColors.success,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isPending ? 'Pending' : 'Approved',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isPending ? const Color(0xFFD97706) : AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (notes != null && notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Note: $notes',
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),

                          // Action Buttons
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (isPending && approvalTarget == 'FLAT_OWNER') ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.infoLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Awaiting Flat Owner Approval',
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.info),
                                    ),
                                  ),
                                ] else if (isPending) ...[
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      side: const BorderSide(color: AppColors.error),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    ),
                                    onPressed: _processingRequestId == userFlatId
                                        ? null
                                        : () async {
                                            setState(() => _processingRequestId = userFlatId);
                                            try {
                                              final ok = await provider.rejectJoinRequest(userFlatId);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      ok ? 'Account request for $name rejected.' : 'Failed to reject request.',
                                                    ),
                                                    backgroundColor: ok ? null : AppColors.error,
                                                    duration: const Duration(seconds: 2),
                                                  ),
                                                );
                                              }
                                            } finally {
                                              if (mounted) setState(() => _processingRequestId = null);
                                            }
                                          },
                                    child: _processingRequestId == userFlatId
                                        ? const SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(color: AppColors.error, strokeWidth: 1.8),
                                          )
                                        : const Text('Reject', style: TextStyle(fontSize: 11)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    ),
                                    onPressed: _processingRequestId == userFlatId
                                        ? null
                                        : () async {
                                            setState(() => _processingRequestId = userFlatId);
                                            try {
                                              final ok = await provider.approveJoinRequest(userFlatId);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      ok ? 'Account for $name approved on Flat $flatNo.' : 'Failed to approve request.',
                                                    ),
                                                    backgroundColor: ok ? AppColors.success : AppColors.error,
                                                    duration: const Duration(seconds: 2),
                                                  ),
                                                );
                                              }
                                            } finally {
                                              if (mounted) setState(() => _processingRequestId = null);
                                            }
                                          },
                                    child: _processingRequestId == userFlatId
                                        ? const SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 1.8),
                                          )
                                        : const Text('Approve', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                ] else ...[
                                  if (isPrimaryOwner)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Primary Owner',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                      ),
                                    ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => _confirmUnlinkAccount(
                                      context,
                                      provider,
                                      flatId,
                                      userFlatId,
                                      name,
                                      flatNo,
                                      isPrimaryOwner: isPrimaryOwner,
                                    ),
                                    icon: const Icon(Icons.link_off, size: 14),
                                    label: const Text('Unlink Account', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 6),
                // Registered Flat Owner Details Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: latestOwnerPhone.isNotEmpty ? AppColors.successLight.withValues(alpha: 0.45) : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: latestOwnerPhone.isNotEmpty
                          ? AppColors.success.withValues(alpha: 0.35)
                          : AppColors.warning.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Registered Flat Owner',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              latestOwnerName,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              latestOwnerPhone.isNotEmpty ? '📞 $latestOwnerPhone' : 'No owner mobile number set',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: latestOwnerPhone.isNotEmpty ? AppColors.success : AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => FlatAccountsBottomSheet.showEditOwnerDialog(context, latestFlat),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Edit Owner', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmUnlinkAccount(
    BuildContext context,
    AppStateProvider provider,
    String flatId,
    String userFlatId,
    String userName,
    String flatNo, {
    bool isPrimaryOwner = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) {
        bool isUnlinking = false;
        return StatefulBuilder(
          builder: (ctx, setDlgState) => AlertDialog(
            title: Text(isPrimaryOwner ? 'Unlink Primary Owner?' : 'Unlink Account?'),
            content: Text(
              isPrimaryOwner
                  ? '$userName is the Primary Owner of Flat $flatNo. Unlinking will remove their flat access until re-linked. Continue?'
                  : 'Are you sure you want to unlink $userName from Flat $flatNo? They will no longer have access to this flat.',
            ),
            actions: [
              TextButton(
                onPressed: isUnlinking ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                onPressed: isUnlinking
                    ? null
                    : () async {
                        setDlgState(() => isUnlinking = true);
                        final ok = await provider.unlinkAccountFromFlat(flatId: flatId, userFlatId: userFlatId);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Account for $userName unlinked from Flat $flatNo.'
                                    : 'Failed to unlink account for $userName.',
                              ),
                              backgroundColor: ok ? null : AppColors.error,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                child: isUnlinking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Unlink'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddAccountDialog(
    BuildContext context,
    AppStateProvider provider,
    String flatId,
    String flatNo,
    String wing,
  ) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    String selectedRole = 'RESIDENT';
    String? errorMsg;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => AutoDisposeScope(
        resources: [nameCtrl, phoneCtrl],
        child: StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Add Account to Flat $flatNo ($wing)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errorMsg != null) ...[
                  Text(
                    errorMsg!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Resident / Co-tenant Name *',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number *',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'RESIDENT', child: Text('Family Member / Resident')),
                    DropdownMenuItem(value: 'TENANT', child: Text('Co-Tenant')),
                    DropdownMenuItem(value: 'OWNER', child: Text('Co-Owner')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDlgState(() => selectedRole = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              onPressed: isSaving
                  ? null
                  : () async {
                      final trimmedName = nameCtrl.text.trim();
                      final trimmedPhone = phoneCtrl.text.trim();
                      if (trimmedName.isEmpty || trimmedPhone.isEmpty) {
                        setDlgState(() => errorMsg = 'Please enter both name and mobile number.');
                        return;
                      }
                      setDlgState(() {
                        isSaving = true;
                        errorMsg = null;
                      });
                      final err = await provider.addAccountToFlat(
                        flatId: flatId,
                        name: trimmedName,
                        phone: trimmedPhone,
                        role: selectedRole,
                      );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setDlgState(() {
                          isSaving = false;
                          errorMsg = err;
                        });
                        return;
                      }
                      Navigator.pop(ctx);
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Account added & linked for $trimmedName on Flat $flatNo!'),
                            backgroundColor: AppColors.success,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Add & Approve'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
