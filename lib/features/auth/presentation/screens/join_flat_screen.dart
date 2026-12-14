import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class JoinFlatScreen extends StatefulWidget {
  final int societyId;
  final String buildingName;
  final String buildingCode;

  const JoinFlatScreen({
    super.key,
    required this.societyId,
    required this.buildingName,
    required this.buildingCode,
  });

  @override
  State<JoinFlatScreen> createState() => _JoinFlatScreenState();
}

class _JoinFlatScreenState extends State<JoinFlatScreen> {
  bool _isLoadingArchitecture = true;
  String? _loadError;
  List<Map<String, dynamic>> _wings = [];
  int _selectedWingIndex = 0;
  Map<String, dynamic>? _selectedUnit;
  String _preferredApprovalTarget = 'FLAT_OWNER';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadArchitecture();
    });
  }

  Future<void> _loadArchitecture() async {
    setState(() {
      _isLoadingArchitecture = true;
      _loadError = null;
    });

    final state = Provider.of<AppStateProvider>(context, listen: false);
    final payload = await state.fetchSocietyArchitecture(widget.societyId);

    if (!mounted) return;

    if (payload == null) {
      setState(() {
        _isLoadingArchitecture = false;
        _loadError = 'Could not load building architecture. Please try again.';
      });
      return;
    }

    final rawWings = payload['wings'] as List<dynamic>? ?? [];
    final parsedWings = rawWings
        .whereType<Map>()
        .map((w) => Map<String, dynamic>.from(w))
        .toList();

    setState(() {
      _wings = parsedWings;
      _selectedWingIndex = 0;
      _selectedUnit = null;
      _isLoadingArchitecture = false;
    });
  }

  void _selectUnit(Map<String, dynamic> unit) {
    final userStatus = unit['userStatus']?.toString().toUpperCase();
    final isFull = unit['isFull'] == true;
    if (userStatus == 'APPROVED' || userStatus == 'PENDING' || isFull) {
      return;
    }
    final hasOwner = unit['hasOwner'] == true;
    setState(() {
      _selectedUnit = unit;
      _preferredApprovalTarget = hasOwner ? 'FLAT_OWNER' : 'BUILDING_ADMIN';
    });
  }

  Future<void> _handleSubmitRequest() async {
    final unit = _selectedUnit;
    if (unit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your flat from the building layout.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final flatId = unit['id']?.toString() ?? '';
    if (flatId.isEmpty) return;

    final hasOwner = unit['hasOwner'] == true;
    final ownerMatched = unit['ownerPhoneMatched'] == true;
    final String? target = ownerMatched
        ? null
        : (hasOwner ? _preferredApprovalTarget : 'BUILDING_ADMIN');

    setState(() => _isSubmitting = true);

    final state = Provider.of<AppStateProvider>(context, listen: false);
    final hadApprovedBefore = state.hasApprovedFlat;
    final success = await state.requestJoinFlat(
      flatId: flatId,
      buildingCode: widget.buildingCode,
      preferredApprovalTarget: target,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      final msg = state.lastJoinFlatMessage.isNotEmpty
          ? state.lastJoinFlatMessage
          : (state.lastJoinApprovalTarget == 'FLAT_OWNER'
              ? 'Join request submitted! Pending approval from Flat Owner.'
              : 'Join request submitted! Pending approval from Building Admin.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.success,
        ),
      );

      if (state.lastJoinApprovalStatus == 'APPROVED') {
        context.go('/dashboard');
      } else if (hadApprovedBefore) {
        context.go('/profile');
      } else {
        context.go('/verification');
      }
    } else {
      final errMsg = state.lastJoinFlatMessage.isNotEmpty
          ? state.lastJoinFlatMessage
          : 'Failed to submit join request. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Select Your Flat',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _isLoadingArchitecture
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _loadError != null
              ? _buildErrorState()
              : _wings.isEmpty
                  ? _buildEmptyArchitectureState()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildBuildingCard(),
                          const SizedBox(height: 14),
                          _buildApplicantIdentityCard(state),
                          const SizedBox(height: 20),
                          _buildArchitectureSelector(),
                          if (_selectedUnit != null) ...[
                            const SizedBox(height: 20),
                            _buildSelectedUnitAndApprovalCard(),
                          ],
                        ],
                      ),
                    ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 52, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadArchitecture,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyArchitectureState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment_outlined, size: 56, color: AppColors.textTertiary),
            const SizedBox(height: 14),
            const Text(
              'No Units Configured Yet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.buildingName} does not have any active flats configured in its building architecture yet. Please contact your Society Admin.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuildingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.location_city, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.buildingName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5, color: AppColors.textPrimary),
                ),
                if (widget.buildingCode.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Building Code: ${widget.buildingCode}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantIdentityCard(AppStateProvider state) {
    final displayName = state.userName.trim().isNotEmpty ? state.userName.trim() : 'Resident';
    final displayPhone = state.userPhone.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.primary,
            child: Text(
              displayName[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Requesting Approval As',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  displayPhone.isNotEmpty ? '$displayName • $displayPhone' : displayName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_user_outlined, color: AppColors.primary, size: 18),
        ],
      ),
    );
  }

  Widget _buildArchitectureSelector() {
    final safeWingIdx = _selectedWingIndex.clamp(0, _wings.length - 1);
    final currentWing = _wings[safeWingIdx];
    final floors = (currentWing['floors'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((f) => Map<String, dynamic>.from(f))
        .toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Building Architecture',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap on your flat/unit below to request access.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 14),

          // Wing Selector
          if (_wings.length > 1) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _wings.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final w = _wings[idx];
                  final wingName = w['wing']?.toString() ?? 'Main';
                  final unitCount = w['unitCount'] ?? 0;
                  final isSelected = idx == safeWingIdx;
                  return ChoiceChip(
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _selectedWingIndex = idx;
                        _selectedUnit = null;
                      });
                    },
                    label: Text(
                      wingName.toLowerCase() == 'main' ? 'Main ($unitCount)' : 'Wing $wingName ($unitCount)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.background,
                    side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
                    showCheckmark: false,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Wing: ${currentWing['wing'] ?? 'Main'}',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Floors & Units
          ...floors.map((fl) {
            final floorName = fl['floorName']?.toString() ?? 'Units';
            final units = (fl['units'] as List<dynamic>? ?? [])
                .whereType<Map>()
                .map((u) => Map<String, dynamic>.from(u))
                .toList();

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.layers_outlined, size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        floorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: units.map((unit) => _buildUnitTile(unit)).toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildUnitTile(Map<String, dynamic> unit) {
    final unitId = unit['id']?.toString() ?? '';
    final flatNo = unit['flatNumber']?.toString() ?? '';
    final unitType = (unit['type']?.toString() ?? 'FLAT').toUpperCase();
    final userStatus = unit['userStatus']?.toString().toUpperCase();
    final isFull = unit['isFull'] == true;
    final ownerMatched = unit['ownerPhoneMatched'] == true;
    final hasOwner = unit['hasOwner'] == true;
    final isSelected = _selectedUnit?['id']?.toString() == unitId;

    final bool isDisabled = userStatus == 'APPROVED' || userStatus == 'PENDING' || isFull;

    String? tagText;
    Color tagColor = AppColors.textSecondary;
    if (userStatus == 'APPROVED') {
      tagText = 'Linked';
      tagColor = AppColors.success;
    } else if (userStatus == 'PENDING') {
      tagText = 'Pending';
      tagColor = AppColors.warning;
    } else if (userStatus == 'REJECTED') {
      tagText = 'Re-apply';
      tagColor = AppColors.error;
    } else if (isFull) {
      tagText = 'Full';
      tagColor = AppColors.textTertiary;
    } else if (ownerMatched) {
      tagText = 'Instant';
      tagColor = AppColors.success;
    } else if (unitType != 'FLAT') {
      tagText = unitType;
      tagColor = AppColors.primary;
    } else if (hasOwner) {
      tagText = 'Owner';
      tagColor = AppColors.info;
    }

    final bgColor = isSelected
        ? AppColors.primary
        : isDisabled
            ? AppColors.background.withValues(alpha: 0.7)
            : Colors.white;
    final borderColor = isSelected
        ? AppColors.primary
        : isDisabled
            ? AppColors.border.withValues(alpha: 0.6)
            : AppColors.border;

    return GestureDetector(
      onTap: isDisabled ? null : () => _selectUnit(unit),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minWidth: 84),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: isSelected ? 1.8 : 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              flatNo,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isSelected
                    ? Colors.white
                    : isDisabled
                        ? AppColors.textTertiary
                        : AppColors.textPrimary,
              ),
            ),
            if (tagText != null) ...[
              const SizedBox(height: 3),
              Text(
                tagText,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white.withValues(alpha: 0.9) : tagColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedUnitAndApprovalCard() {
    final unit = _selectedUnit!;
    final flatNo = unit['flatNumber']?.toString() ?? '';
    final wing = unit['wing']?.toString() ?? 'Main';
    final floorName = unit['floorName']?.toString() ?? '';
    final unitType = unit['type']?.toString() ?? 'FLAT';
    final hasOwner = unit['hasOwner'] == true;
    final ownerMatched = unit['ownerPhoneMatched'] == true;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.home_work_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wing.toLowerCase() == 'main' ? 'Flat $flatNo' : 'Flat $flatNo • Wing $wing',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$floorName • $unitType',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (ownerMatched)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.bolt_rounded, color: AppColors.success, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your mobile number matches the registered owner of this flat. Access will be approved instantly!',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.success),
                    ),
                  ),
                ],
              ),
            )
          else if (hasOwner) ...[
            const Text(
              'Choose Who Should Approve',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            const Text(
              'This flat already has a registered owner. Choose where to send your approval request:',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
            ),
            const SizedBox(height: 10),
            _buildApproverOption(
              value: 'FLAT_OWNER',
              icon: Icons.person_outline_rounded,
              title: 'Flat Owner',
              subtitle: 'Approve from the flat owner\'s account (e.g. your other mobile number)',
            ),
            const SizedBox(height: 8),
            _buildApproverOption(
              value: 'BUILDING_ADMIN',
              icon: Icons.admin_panel_settings_outlined,
              title: 'Building Admin',
              subtitle: 'Request society admin to verify and grant access to this flat',
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.admin_panel_settings_outlined, color: AppColors.info, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No owner is registered on this flat yet. Your approval request will be sent to the Building Admin.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.info),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _handleSubmitRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 3,
              shadowColor: AppColors.primary.withValues(alpha: 0.35),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ownerMatched ? 'Claim & Link Flat' : 'Send Approval Request',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.send_rounded, size: 17, color: Colors.white),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildApproverOption({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _preferredApprovalTarget == value;
    return GestureDetector(
      onTap: () => setState(() => _preferredApprovalTarget = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight.withValues(alpha: 0.45) : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.primary : AppColors.textTertiary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Icon(icon, color: isSelected ? AppColors.primary : AppColors.textSecondary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
