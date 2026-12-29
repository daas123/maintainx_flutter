import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/shared/widgets/loading_overlay.dart';

/// Shared AppBar title for Admin Portal tabs so the active Building Name
/// is always visible in top navigation, with building switching optionally enabled.
class AdminAppBarTitle extends StatelessWidget {
  final String title;
  final bool allowSwitch;

  const AdminAppBarTitle({
    super.key,
    required this.title,
    this.allowSwitch = false,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppStateProvider>();
    final activeFlat = provider.activeFlat;
    final canSwitch = allowSwitch && (provider.flats.length > 1 || provider.adminBuildingFlats.length > 1);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                activeFlat.buildingName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            if (canSwitch)
              const Icon(
                Icons.arrow_drop_down_rounded,
                size: 16,
                color: AppColors.primary,
              ),
          ],
        ),
      ],
    );

    if (!canSwitch) return content;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showAdminBuildingSwitcherSheet(context, provider),
      child: content,
    );
  }
}

/// Shows connected Admin buildings and Resident flats so a multi-building
/// admin can switch active building context in one tap without losing Admin Mode.
void showAdminBuildingSwitcherSheet(BuildContext context, AppStateProvider provider) {
  final adminFlats = provider.adminBuildingFlats;
  final approvedFlats = provider.flats
      .where((f) => f.approvalStatus == 'APPROVED')
      .toList();
  final residentOnlyFlats = approvedFlats
      .where((f) => !f.isBuildingAdmin)
      .toList();
  final activeFlat = provider.activeFlat;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Switch Building / Portal',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
              if (adminFlats.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'ADMIN BUILDINGS (${adminFlats.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                ...adminFlats.map((flat) {
                  final isCurrent = _isSameFlatOrSociety(flat, activeFlat);
                  return _BuildingTile(
                    flat: flat,
                    isCurrent: isCurrent,
                    isAdminTile: true,
                    onTap: () async {
                      Navigator.pop(sheetCtx);
                      await runWithLoadingOverlay(
                        context,
                        () => provider.switchToAdminBuilding(flat),
                        message: 'Switching building...',
                      );
                      if (context.mounted) {
                        GoRouter.maybeOf(context)?.go('/admin/dashboard');
                      }
                    },
                  );
                }),
              ],
              if (residentOnlyFlats.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'OTHER CONNECTED FLATS (RESIDENT)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ...residentOnlyFlats.map((flat) {
                  final isCurrent = _isSameFlatOrSociety(flat, activeFlat);
                  final idx = provider.flats.indexOf(flat);
                  return _BuildingTile(
                    flat: flat,
                    isCurrent: isCurrent,
                    isAdminTile: false,
                    onTap: () async {
                      Navigator.pop(sheetCtx);
                      if (idx >= 0) {
                        await runWithLoadingOverlay(
                          context,
                          () => provider.switchActiveFlat(idx),
                          message: 'Switching building...',
                        );
                      }
                      provider.setAdminMode(false);
                      if (context.mounted) {
                        GoRouter.maybeOf(context)?.go('/dashboard');
                      }
                    },
                  );
                }),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    provider.setAdminMode(false);
                    GoRouter.maybeOf(context)?.go('/profile');
                  },
                  icon: const Icon(Icons.person_outline, size: 18),
                  label: const Text('Open Full Profile & Connected Buildings'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

bool _isSameFlatOrSociety(UserFlat a, UserFlat b) {
  if (a.flatId != null && b.flatId != null) {
    return a.flatId == b.flatId;
  }
  if (a.societyId != null && b.societyId != null) {
    return a.societyId == b.societyId;
  }
  return a.buildingName == b.buildingName && a.flatNo == b.flatNo;
}

class _BuildingTile extends StatelessWidget {
  final UserFlat flat;
  final bool isCurrent;
  final bool isAdminTile;
  final VoidCallback onTap;

  const _BuildingTile({
    required this.flat,
    required this.isCurrent,
    required this.isAdminTile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isCurrent ? AppColors.primaryLight.withValues(alpha: 0.4) : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isCurrent ? AppColors.primary : AppColors.border,
              width: isCurrent ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isAdminTile ? AppColors.primaryLight : Colors.white,
                child: Icon(
                  isAdminTile ? Icons.shield_rounded : Icons.apartment_rounded,
                  color: isAdminTile ? AppColors.primary : AppColors.textSecondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      flat.buildingName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${flat.flatDisplayLabel}${flat.city.isNotEmpty ? ' • ${flat.city}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAdminTile)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Admin',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              Icon(
                isCurrent ? Icons.check_circle : Icons.chevron_right,
                color: isCurrent ? AppColors.primary : AppColors.textTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
