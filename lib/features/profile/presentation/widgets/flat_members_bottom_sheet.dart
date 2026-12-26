import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/models/user_flat.dart';

class FlatMembersBottomSheet extends StatefulWidget {
  final UserFlat flat;

  const FlatMembersBottomSheet({super.key, required this.flat});

  static void show(BuildContext context, UserFlat flat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FlatMembersBottomSheet(flat: flat),
    );
  }

  @override
  State<FlatMembersBottomSheet> createState() => _FlatMembersBottomSheetState();
}

class _FlatMembersBottomSheetState extends State<FlatMembersBottomSheet> {
  bool _loadingMembers = false;
  bool _isSubmitting = false;
  bool _isPrimaryOwner = false;
  int _maxAccounts = 5;
  List<Map<String, dynamic>> _members = [];

  @override
  void initState() {
    super.initState();
    _isPrimaryOwner = widget.flat.isPrimaryOwner;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final flatId = widget.flat.flatId;
    if (flatId == null || flatId.isEmpty) return;

    setState(() => _loadingMembers = true);
    final provider = context.read<AppStateProvider>();
    await provider.fetchFlatPendingRequests();
    final membersPayload = await provider.fetchMyFlatMembers(flatId);
    if (!mounted) return;
    setState(() {
      _loadingMembers = false;
      if (membersPayload != null) {
        _isPrimaryOwner = membersPayload['isPrimaryOwner'] == true || _isPrimaryOwner;
        _maxAccounts = int.tryParse(membersPayload['maxAccounts']?.toString() ?? '5') ?? 5;
        final rawList = membersPayload['data'] as List<dynamic>? ?? [];
        _members = rawList.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    });
  }

  Future<void> _handleDecision(String userFlatId, bool approve, String applicantName) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final provider = context.read<AppStateProvider>();
    final ok = approve
        ? await provider.approveFlatMemberRequest(userFlatId)
        : await provider.rejectFlatMemberRequest(userFlatId);

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    await _loadData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (approve
                    ? '$applicantName approved for Flat ${widget.flat.flatNo}!'
                    : 'Request from $applicantName rejected.')
                : 'Could not update request. Please try again.',
          ),
          backgroundColor: ok ? (approve ? AppColors.success : AppColors.error) : AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleUnlink(String userFlatId, String memberName) async {
    final flatId = widget.flat.flatId;
    if (flatId == null || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    final ok = await context.read<AppStateProvider>().unlinkMyFlatMember(flatId, userFlatId);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    await _loadData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '$memberName removed from Flat ${widget.flat.flatNo}.' : 'Failed to remove member.'),
          backgroundColor: ok ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppStateProvider>();
    final pendingRequests = provider.flatPendingRequestsForFlat(widget.flat.flatId);
    final approvedMembers = _members.where((m) => (m['status'] ?? '').toString().toUpperCase() == 'APPROVED').toList();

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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flat ${widget.flat.flatNo} • Access & Requests',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.flat.buildingName} • Max $_maxAccounts accounts',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                if (_loadingMembers)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryLight,
                    ),
                  ),

                // 1. Pending Join Requests (Owned by Flat Owner)
                Row(
                  children: [
                    const Icon(Icons.person_add_alt_1_rounded, color: AppColors.warning, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pending Join Requests (${pendingRequests.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (pendingRequests.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'No pending join requests right now. When someone requests to join your flat, you can approve or reject them here.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                    ),
                  )
                else
                  ...pendingRequests.map((req) {
                    final reqId = req['id']?.toString() ?? '';
                    final applicantName = req['user']?['name']?.toString() ?? 'Resident';
                    final applicantPhone = req['user']?['phone']?.toString() ?? '';
                    final notes = req['notes']?.toString() ?? '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  applicantName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Needs Your Approval',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (applicantPhone.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Mobile: $applicantPhone',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                          if (notes.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              notes,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : () => _handleDecision(reqId, false, applicantName),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : () => _handleDecision(reqId, true, applicantName),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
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
                  }),

                const SizedBox(height: 22),

                // 2. Approved Members on This Flat
                Row(
                  children: [
                    const Icon(Icons.group_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Approved Flat Members (${approvedMembers.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (approvedMembers.isEmpty && !_loadingMembers)
                  const Text(
                    'Only your primary owner account is currently linked.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  )
                else
                  ...approvedMembers.map((m) {
                    final ufId = m['userFlatId']?.toString() ?? '';
                    final name = m['name']?.toString() ?? 'Resident';
                    final phone = m['phone']?.toString() ?? '';
                    final isPrimary = m['isPrimaryOwner'] == true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: isPrimary ? AppColors.primaryLight : Colors.white,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'R',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isPrimary ? AppColors.primary : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (phone.isNotEmpty)
                                  Text(
                                    phone,
                                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                  ),
                              ],
                            ),
                          ),
                          if (isPrimary)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Primary Owner',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else if (_isPrimaryOwner)
                            TextButton(
                              onPressed: _isSubmitting ? null : () => _handleUnlink(ufId, name),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Remove', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
