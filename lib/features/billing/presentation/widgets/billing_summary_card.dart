import 'package:flutter/material.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';
import 'package:maintain_x/models/user_flat.dart';

class BillingSummaryCard extends StatelessWidget {
  final UserFlat flat;
  final List<OutstandingDetail> previousBills;
  final List<OutstandingDetail> currentBills;
  final VoidCallback onPayAll;

  const BillingSummaryCard({
    super.key,
    required this.flat,
    required this.previousBills,
    required this.currentBills,
    required this.onPayAll,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasAnyPending =
        previousBills.isNotEmpty || currentBills.isNotEmpty || (flat.dues != '₹0' && flat.dues.isNotEmpty && flat.outstandingDetails.isNotEmpty);

    if (!hasAnyPending && (flat.dues == '₹0' || flat.dues.isEmpty)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              'All Bills Paid!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '₹0 Pending',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'All maintenance bills for Flat ${flat.flatNo} are completely settled. You can view your past bills and receipts below.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    final double prevSum = previousBills.fold(0.0, (s, b) => s + b.numericAmount);
    final double curSum = currentBills.fold(0.0, (s, b) => s + b.numericAmount);
    final double totalSum = prevSum + curSum;
    final String totalText = totalSum > 0 ? BillingFormatters.formatRupees(totalSum) : flat.dues;
    final String prevText = prevSum > 0
        ? BillingFormatters.formatRupees(prevSum)
        : (flat.arrears.isNotEmpty ? flat.arrears : '₹0');
    final String curText = curSum > 0
        ? BillingFormatters.formatRupees(curSum)
        : (flat.currentDues.isNotEmpty ? flat.currentDues : '₹0');

    final bool hasPrevious = previousBills.isNotEmpty || (flat.arrears != '₹0' && flat.arrears.isNotEmpty);
    final Color bannerColor = hasPrevious ? AppColors.error : AppColors.primary;
    final Color bannerBg = hasPrevious ? AppColors.errorLight : AppColors.primaryLight;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasPrevious ? AppColors.error.withValues(alpha: 0.35) : AppColors.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Status Strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: bannerBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Icon(
                  hasPrevious ? Icons.warning_amber_rounded : Icons.schedule_rounded,
                  color: bannerColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasPrevious ? 'OVERDUE & PENDING BILLS' : 'CURRENT BILL DUE',
                    style: TextStyle(
                      color: bannerColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      flat.dueDateText,
                      style: TextStyle(
                        color: bannerColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Amount to Pay',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  totalText,
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 18),

                // Side-by-side breakdown: Previous Pending vs Current Month
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMiniBox(
                        title: 'Previous Pending',
                        amount: prevText,
                        subtitle: previousBills.isEmpty
                            ? 'No old pending'
                            : '${previousBills.length} ${previousBills.length == 1 ? 'old bill' : 'old bills'}',
                        isHighlighted: hasPrevious,
                        accentColor: AppColors.error,
                        bgColor: AppColors.errorLight.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryMiniBox(
                        title: 'Current Month',
                        amount: curText,
                        subtitle: currentBills.isEmpty
                            ? 'No current bill'
                            : '${currentBills.length} ${currentBills.length == 1 ? 'bill' : 'bills'}',
                        isHighlighted: currentBills.isNotEmpty,
                        accentColor: AppColors.info,
                        bgColor: AppColors.infoLight,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: onPayAll,
                    icon: const Icon(Icons.payment_rounded, size: 22),
                    label: Text(
                      'Pay All Pending ($totalText)',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniBox extends StatelessWidget {
  final String title;
  final String amount;
  final String subtitle;
  final bool isHighlighted;
  final Color accentColor;
  final Color bgColor;

  const _SummaryMiniBox({
    required this.title,
    required this.amount,
    required this.subtitle,
    required this.isHighlighted,
    required this.accentColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isHighlighted ? bgColor : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted ? accentColor.withValues(alpha: 0.35) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isHighlighted ? accentColor : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            amount,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: isHighlighted ? AppColors.textPrimary : AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
