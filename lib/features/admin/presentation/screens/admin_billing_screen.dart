import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class AdminBillingScreen extends StatefulWidget {
  const AdminBillingScreen({super.key});

  @override
  State<AdminBillingScreen> createState() => _AdminBillingScreenState();
}

class _AdminBillingScreenState extends State<AdminBillingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'UNPAID'; // 'UNPAID' or 'ALL'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<AppStateProvider>(context, listen: false);
      state.fetchAdminBills();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showGenerateBillsDialog() {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final now = DateTime.now();
    int selectedMonth = now.month;
    int selectedYear = now.year;
    final TextEditingController amountController = TextEditingController(text: '3000');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.receipt_long, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text('Generate Bills', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Decide base maintenance amount to generate 1 unified bill across all flats in the society.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    const Text('Billing Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      value: selectedMonth,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: List.generate(12, (index) {
                        final months = [
                          'January', 'February', 'March', 'April', 'May', 'June',
                          'July', 'August', 'September', 'October', 'November', 'December'
                        ];
                        return DropdownMenuItem(
                          value: index + 1,
                          child: Text(months[index]),
                        );
                      }),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedMonth = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Billing Year', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      value: selectedYear,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: [now.year - 1, now.year, now.year + 1].map((year) {
                        return DropdownMenuItem(value: year, child: Text(year.toString()));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedYear = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Base Maintenance Fee per Flat (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        hintText: 'e.g. 3000',
                        prefixText: '₹ ',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 12),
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
                          const Text('Statutory Particulars Breakout Preview:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textPrimary)),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('1. Maintenance Charges (60%)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                              Text('₹${((double.tryParse(amountController.text.trim()) ?? 3000) * 0.60).round()}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('2. Sinking Fund (5%)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                              Text('₹${((double.tryParse(amountController.text.trim()) ?? 3000) * 0.05).round()}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('3. Repairs & Maintenance Fund (15%)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                              Text('₹${((double.tryParse(amountController.text.trim()) ?? 3000) * 0.15).round()}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('4. Two Wheeler Parking (5%)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                              Text('₹${((double.tryParse(amountController.text.trim()) ?? 3000) * 0.05).round()}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('5. Four Wheeler Parking (15%)', style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                              Text('₹${((double.tryParse(amountController.text.trim()) ?? 3000) * 0.15).round()}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final double? amt = double.tryParse(amountController.text.trim());
                    if (amt == null || amt <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    Navigator.pop(context);

                    BuildContext? loaderCtx;
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      useRootNavigator: true,
                      builder: (dCtx) {
                        loaderCtx = dCtx;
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
                      success = await state.generateMonthlyMaintenanceBills(selectedMonth, selectedYear, amt);
                    } catch (e) {
                      debugPrint('[GENERATE BILLS ERROR] $e');
                    } finally {
                      if (loaderCtx != null && loaderCtx!.mounted) {
                        Navigator.of(loaderCtx!).pop();
                      } else if (context.mounted) {
                        Navigator.of(context, rootNavigator: true).pop();
                      }
                    }

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'Bills generated successfully for all flats!' : 'Failed to generate bills.'),
                          backgroundColor: success ? AppColors.success : AppColors.error,
                        ),
                      );
                    }
                  },
                  child: const Text('Generate for All Flats'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAdjustBillBottomSheet(dynamic bill) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final ownerName = bill['flat']?['owner']?['name'] ?? 'Flat Owner';

    final double initBase = double.tryParse(bill['baseAmount']?.toString() ?? '') ??
        double.tryParse(bill['totalAmount']?.toString() ?? '3000') ?? 3000.0;
    final double initFine = double.tryParse(bill['fineAmount']?.toString() ?? '0') ?? 0.0;
    final String initFineReason = bill['fineReason']?.toString() ?? '';
    final double initDeduction = double.tryParse(bill['deductionAmount']?.toString() ?? '0') ?? 0.0;
    final String initDeductionReason = bill['deductionReason']?.toString() ?? '';
    final double initLateFee = double.tryParse(bill['lateFee']?.toString() ?? '0') ?? 0.0;

    final baseCtrl = TextEditingController(text: initBase.toStringAsFixed(0));
    final fineCtrl = TextEditingController(text: initFine > 0 ? initFine.toStringAsFixed(0) : '');
    final fineReasonCtrl = TextEditingController(text: initFineReason);
    final deductionCtrl = TextEditingController(text: initDeduction > 0 ? initDeduction.toStringAsFixed(0) : '');
    final deductionReasonCtrl = TextEditingController(text: initDeductionReason);
    final lateFeeCtrl = TextEditingController(text: initLateFee > 0 ? initLateFee.toStringAsFixed(0) : '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final b = double.tryParse(baseCtrl.text.trim()) ?? 0.0;
            final f = double.tryParse(fineCtrl.text.trim()) ?? 0.0;
            final d = double.tryParse(deductionCtrl.text.trim()) ?? 0.0;
            final l = double.tryParse(lateFeeCtrl.text.trim()) ?? 0.0;
            final netTotal = (b + l + f) - d;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Adjust Bill • Flat $flatNo',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            Text(
                              ownerName,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // Calculation Preview Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Adjusted Total Bill:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                              Text(
                                '₹${netTotal < 0 ? 0 : netTotal.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Base: ₹${b.toStringAsFixed(0)} + Late Fee: ₹${l.toStringAsFixed(0)} + Fine: ₹${f.toStringAsFixed(0)} - Deduction: ₹${d.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Base Maintenance
                    const Text('Base Maintenance (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: baseCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 14),

                    // Deduction / Rebate Section
                    Row(
                      children: [
                        const Icon(Icons.remove_circle_outline, size: 16, color: AppColors.success),
                        const SizedBox(width: 6),
                        const Text('Deduction / Concession (Discount)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.success)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: deductionCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              hintText: '0',
                              prefixText: '₹ ',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onChanged: (_) => setSheetState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: deductionReasonCtrl,
                            decoration: InputDecoration(
                              hintText: 'Reason (e.g. Water outage credit)',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Late Fee
                    const Text('Late Fee / Interest (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: lateFeeCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        hintText: '0',
                        prefixText: '₹ ',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 14),

                    // Fine / Penalty Section (Placed at the end as required)
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.error),
                        const SizedBox(width: 6),
                        const Text('Fine / Penalty (Impose Extra - Added At End)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.error)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: fineCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              hintText: '0',
                              prefixText: '₹ ',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onChanged: (_) => setSheetState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: fineReasonCtrl,
                            decoration: InputDecoration(
                              hintText: 'Reason (e.g. Garbage, Late, Damage)',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final double? baseAmt = double.tryParse(baseCtrl.text.trim());
                          if (baseAmt == null || baseAmt < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Invalid base amount'), backgroundColor: AppColors.error),
                            );
                            return;
                          }

                          final double fineAmt = double.tryParse(fineCtrl.text.trim()) ?? 0.0;
                          final String fineReason = fineReasonCtrl.text.trim();
                          final double deductionAmt = double.tryParse(deductionCtrl.text.trim()) ?? 0.0;
                          final String deductionReason = deductionReasonCtrl.text.trim();
                          final double lateFeeAmt = double.tryParse(lateFeeCtrl.text.trim()) ?? 0.0;

                          Navigator.pop(context);

                          final success = await state.adjustBill(
                            bill['id'].toString(),
                            baseAmount: baseAmt,
                            fineAmount: fineAmt,
                            fineReason: fineReason,
                            deductionAmount: deductionAmt,
                            deductionReason: deductionReason,
                            lateFee: lateFeeAmt,
                          );

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success ? 'Bill for Flat $flatNo adjusted successfully!' : 'Failed to adjust bill.'),
                                backgroundColor: success ? AppColors.success : AppColors.error,
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Save Adjustments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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

  void _showChangeBillStatusDialog(dynamic bill, String targetStatus) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final wing = bill['flat']?['wing'] ?? 'General';
    final ownerName = bill['flat']?['owner']?['name'] ?? 'No Owner';
    final amount = bill['totalAmount']?.toString() ?? '0';
    final previousStatus = bill['status']?.toString().toUpperCase() ?? 'PENDING';
    final isMarkingPaid = targetStatus.toUpperCase() == 'PAID';

    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final monthName = bill['month'] != null && bill['month'] >= 1 && bill['month'] <= 12
        ? months[bill['month'] - 1]
        : 'Month';
    final period = '$monthName ${bill['year'] ?? 2026}';

    final reasonController = TextEditingController();
    String? validationError;
    bool isSubmitting = false;
    BuildContext? dialogContext;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        dialogContext = ctx;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final text = reasonController.text.trim();
            final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
            final wordCount = words.length;

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isMarkingPaid ? AppColors.successLight : AppColors.warningLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isMarkingPaid ? Icons.check_circle_rounded : Icons.undo_rounded,
                      color: isMarkingPaid ? AppColors.success : AppColors.warning,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isMarkingPaid ? 'Mark Bill as PAID' : 'Mark Bill as UNPAID',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 6),
                    // Flat and Bill Details Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Flat $flatNo ($wing)',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                              ),
                              Text(
                                '₹$amount',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$ownerName • $period',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: previousStatus == 'PAID' ? AppColors.successLight : AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  previousStatus,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: previousStatus == 'PAID' ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.textTertiary),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isMarkingPaid ? AppColors.successLight : AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  targetStatus,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: isMarkingPaid ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Acting Admin Account Badge
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.shield_outlined, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Acting Admin: ${state.userName} (${state.userPhone})',
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Mandatory Reason Input Label
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Mandatory Reason *',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.textPrimary),
                        ),
                        Text(
                          'Characters: ${text.length} (min 3 required)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: text.length >= 3 ? AppColors.success : AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: isMarkingPaid
                            ? 'e.g. Cash received by secretary or bank transfer'
                            : 'e.g. Wrong entry, cheque bounced, or duplicate payment',
                        hintStyle: const TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.all(12),
                        errorText: validationError,
                        errorMaxLines: 2,
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          validationError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Rule: At least 3 characters. Only letters, numbers, and spaces allowed (no special characters).',
                      style: TextStyle(fontSize: 10, color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final trimmed = reasonController.text.trim();

                          // 1. Mandatory / Empty space validation
                          if (trimmed.isEmpty) {
                            setDialogState(() {
                              validationError = 'Reason is mandatory and cannot be empty.';
                            });
                            return;
                          }

                          // 2. Minimum length validation (at least 3 characters)
                          if (trimmed.length < 3) {
                            setDialogState(() {
                              validationError = 'Reason must be at least 3 characters.';
                            });
                            return;
                          }

                          // 3. Special characters validation (letters, numbers and spaces only)
                          if (!RegExp(r'^[a-zA-Z0-9 ]+$').hasMatch(trimmed)) {
                            setDialogState(() {
                              validationError = 'Special characters are not allowed. Use letters and numbers only.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSubmitting = true;
                            validationError = null;
                          });

                          try {
                            final success = await state.updateBillStatus(
                              bill['id'].toString(),
                              targetStatus,
                              reason: trimmed,
                              previousStatus: previousStatus,
                              flatNumber: flatNo,
                              wing: wing,
                              ownerName: ownerName,
                            );

                            Navigator.pop(ctx);

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    success
                                        ? 'Bill for Flat $flatNo marked as $targetStatus with audit log.'
                                        : 'Failed to update bill status.',
                                  ),
                                  backgroundColor: success ? AppColors.success : AppColors.error,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          } catch (err) {
                            Navigator.pop(ctx);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isMarkingPaid ? AppColors.success : AppColors.warning,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(isMarkingPaid ? 'Mark as Paid' : 'Mark as Unpaid'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showBillAuditLogsBottomSheet(dynamic bill) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final billId = bill['id']?.toString() ?? '';
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final wing = bill['flat']?['wing'] ?? 'General';
    final logs = state.getLogsForBill(billId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (ctx, scrollController) {
            return Column(
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status Audit Logs: Flat $flatNo ($wing)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Recorded status modifications & reasons (${logs.length})',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: logs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history_toggle_off_rounded, size: 48, color: AppColors.textTertiary.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              const Text(
                                'No Status Changes Yet',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'When an admin marks this bill Paid or Unpaid,\nthe audit log with reason will appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: logs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, index) {
                            final log = logs[index];
                            final prev = log['previousStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
                            final next = log['newStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
                            final isPaid = next == 'PAID';
                            final changedBy = log['changedBy'] ?? 'Admin';
                            final fromAcc = log['fromAccount'] ?? '$changedBy (Admin)';
                            final reason = log['reason'] ?? 'No reason provided';
                            final dateStr = log['formattedDate'] ?? log['timestamp'] ?? '';

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: prev == 'PAID' ? AppColors.successLight : AppColors.warningLight,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              prev,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                                color: prev == 'PAID' ? AppColors.success : AppColors.warning,
                                              ),
                                            ),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 5),
                                            child: Icon(Icons.arrow_forward_rounded, size: 12, color: AppColors.textTertiary),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isPaid ? AppColors.successLight : AppColors.warningLight,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              next,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                                color: isPaid ? AppColors.success : AppColors.warning,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        dateStr,
                                        style: const TextStyle(fontSize: 10.5, color: AppColors.textTertiary),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.format_quote_rounded, size: 16, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            reason,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.account_circle_outlined, size: 14, color: AppColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          'Changed from: $fromAcc',
                                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAllAuditLogsBottomSheet() {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final allLogs = state.allBillStatusLogs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (ctx, scrollController) {
            return Column(
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Society Status Change Audit Logs',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'All bill modifications across flats (${allLogs.length})',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: allLogs.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history_toggle_off_rounded, size: 48, color: AppColors.textTertiary.withValues(alpha: 0.5)),
                              const SizedBox(height: 12),
                              const Text(
                                'No Status Changes Recorded',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Status changes with reasons and admin account details\nwill be listed here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: allLogs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, index) {
                            final log = allLogs[index];
                            final flatNo = log['flatNumber'] ?? 'N/A';
                            final wing = log['wing'] ?? 'General';
                            final prev = log['previousStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
                            final next = log['newStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
                            final isPaid = next == 'PAID';
                            final changedBy = log['changedBy'] ?? 'Admin';
                            final fromAcc = log['fromAccount'] ?? '$changedBy (Admin)';
                            final reason = log['reason'] ?? 'No reason provided';
                            final dateStr = log['formattedDate'] ?? log['timestamp'] ?? '';

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Flat $flatNo ($wing)',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                                      ),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: prev == 'PAID' ? AppColors.successLight : AppColors.warningLight,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              prev,
                                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: prev == 'PAID' ? AppColors.success : AppColors.warning),
                                            ),
                                          ),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 4),
                                            child: Icon(Icons.arrow_forward_rounded, size: 10, color: AppColors.textTertiary),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isPaid ? AppColors.successLight : AppColors.warningLight,
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              next,
                                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isPaid ? AppColors.success : AppColors.warning),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.format_quote_rounded, size: 15, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            reason,
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'From: $fromAcc',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                        ),
                                      ),
                                      Text(
                                        dateStr,
                                        style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _copyWhatsAppReminder(dynamic bill) {
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final ownerName = bill['flat']?['owner']?['name'] ?? 'Resident';
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final monthName = bill['month'] != null && bill['month'] >= 1 && bill['month'] <= 12
        ? months[bill['month'] - 1]
        : 'Month';
    final period = '$monthName ${bill['year'] ?? 2026}';
    final amount = bill['totalAmount']?.toString() ?? '0';

    final message = '''Dear $ownerName (Flat $flatNo),
This is a gentle reminder regarding your Society Maintenance bill for $period.
Outstanding Dues: ₹$amount
Status: ${bill['status'] ?? 'PENDING'}

Please clear your maintenance dues via the MaintainX App at your earliest convenience.
Thank you,
Society Management Committee''';

    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('WhatsApp reminder for Flat $flatNo copied to clipboard!')),
          ],
        ),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _showStatutoryBillPreview(dynamic bill) {
    final flat = bill['flat'];
    final flatNo = flat != null ? flat['flatNumber'] ?? 'N/A' : 'N/A';
    final wing = flat != null ? flat['wing'] ?? 'General' : 'General';
    final ownerName = flat != null && flat['owner'] != null ? flat['owner']['name'] ?? 'Resident' : 'Resident';
    final billNo = bill['billNumber'] ?? bill['id']?.toString() ?? '124\\23-24';
    final billDate = bill['billDate'] ?? '01-10-2026';
    final dueDate = bill['dueDate'] ?? '25-10-2026';
    final double totalAmt = double.tryParse(bill['totalAmount']?.toString() ?? '0') ?? 0.0;
    final double baseAmt = double.tryParse(bill['baseAmount']?.toString() ?? bill['amount']?.toString() ?? '0') ?? (totalAmt > 0 ? totalAmt : 3000.0);
    final String amountInWords = bill['amountInWords'] ?? 'Rs. ${totalAmt.toInt()} Only';
    final double fineAmt = double.tryParse(bill['fineAmount']?.toString() ?? '0') ?? 0.0;
    final String fineReason = bill['fineReason']?.toString() ?? '';
    final double lateFee = double.tryParse(bill['lateFee']?.toString() ?? '0') ?? 0.0;
    final double deductionAmt = double.tryParse(bill['deductionAmount']?.toString() ?? '0') ?? 0.0;

    List<dynamic> breakdownRaw = bill['breakdown'] ?? [];
    List<Map<String, dynamic>> items = [];
    if (breakdownRaw.isNotEmpty) {
      for (var it in breakdownRaw) {
        items.add({
          'sr': it['sr'] ?? (items.length + 1),
          'particulars': it['particulars'] ?? '',
          'amount': double.tryParse(it['amount']?.toString() ?? '0') ?? 0.0,
        });
      }
    } else {
      final double mCharge = (baseAmt * 0.60).roundToDouble();
      final double sFund = (baseAmt * 0.05).roundToDouble();
      final double rFund = (baseAmt * 0.15).roundToDouble();
      final double p2w = (baseAmt * 0.05).roundToDouble();
      final double p4w = baseAmt - (mCharge + sFund + rFund + p2w);
      items = [
        {'sr': 1, 'particulars': 'MAINTENANCE CHARGES (Elec, Water, Cleaning)', 'amount': mCharge},
        {'sr': 2, 'particulars': 'SINKING FUND', 'amount': sFund},
        {'sr': 3, 'particulars': 'REPAIRS & MAINTENANCE FUND', 'amount': rFund},
        {'sr': 4, 'particulars': 'TWO WHEELER PARKING CHARGES', 'amount': p2w},
        {'sr': 5, 'particulars': 'FOUR WHEELER PARKING CHARGES', 'amount': p4w},
      ];
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Flat $flatNo • Bill #$billNo',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            )
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Resident: $ownerName (Wing $wing)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text('Bill Date: $billDate • Due Date: $dueDate', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                const Divider(height: 20),
                const Text('STATUTORY PARTICULARS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                ...items.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      Text('${it['sr']}. ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                      Expanded(child: Text(it['particulars'] ?? '', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
                      Text('₹${(it['amount'] as double).toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    ],
                  ),
                )),
                const Divider(height: 16),
                if (lateFee > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Interest on Arrears / Late Fee', style: TextStyle(fontSize: 11, color: AppColors.warning)),
                        Text('+ ₹${lateFee.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning)),
                      ],
                    ),
                  ),
                if (deductionAmt > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Advance / Deduction', style: TextStyle(fontSize: 11, color: AppColors.success)),
                        Text('- ₹${deductionAmt.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                      ],
                    ),
                  ),
                if (fineAmt > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 13, color: AppColors.error),
                        const SizedBox(width: 4),
                        Expanded(child: Text('Fine: ${fineReason.isNotEmpty ? fineReason : "Penalty"}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.error))),
                        Text('+ ₹${fineAmt.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.error)),
                      ],
                    ),
                  ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('GRAND TOTAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                    Text('₹${totalAmt.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Words: $amountInWords', style: const TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _copyWhatsAppReminder(bill);
            },
            icon: const Icon(Icons.chat_outlined, size: 16, color: AppColors.success),
            label: const Text('Share Reminder', style: TextStyle(color: AppColors.success)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final bills = stateProvider.adminBills;

    // 1. Wing-wise stats processing
    final Map<String, List<dynamic>> billsByWing = {};
    for (var b in bills) {
      final String wing = b['flat']?['wing'] ?? 'General';
      billsByWing.putIfAbsent(wing, () => []).add(b);
    }

    final List<Widget> wingCollectionWidgets = [];
    billsByWing.forEach((wing, wingBills) {
      final double billed = wingBills.fold(0.0, (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0));
      final double collected = wingBills
          .where((b) => b['status'] == 'PAID')
          .fold(0.0, (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0));

      final double progress = billed > 0 ? collected / billed : 0.0;

      wingCollectionWidgets.add(
        Container(
          width: 160,
          margin: const EdgeInsets.only(right: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Wing $wing',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.success),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.isFinite ? progress : 0.0,
                  backgroundColor: AppColors.background,
                  color: AppColors.primary,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '₹${collected.toStringAsFixed(0)} / ₹${billed.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    });

    // 2. Filter processing
    final List<dynamic> filteredByStatus = bills.where((b) {
      if (_activeFilter == 'UNPAID') {
        final status = b['status']?.toString().toUpperCase();
        return status == 'PENDING' || status == 'OVERDUE';
      }
      return true; // 'ALL'
    }).toList();

    // 3. Search filter
    final displayBills = filteredByStatus.where((b) {
      final flatNo = b['flat']?['flatNumber']?.toString().toLowerCase() ?? '';
      final ownerName = b['flat']?['owner']?['name']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();
      return flatNo.contains(query) || ownerName.contains(query);
    }).toList();

    final unpaidCount = bills.where((b) {
      final s = b['status']?.toString().toUpperCase();
      return s == 'PENDING' || s == 'OVERDUE';
    }).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Maintenance & Billing', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_history_rounded, color: AppColors.primary),
            tooltip: 'All Status Change Logs',
            onPressed: _showAllAuditLogsBottomSheet,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => await stateProvider.fetchAdminBills(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section 1: Wing-wise Collection Analysis
              if (wingCollectionWidgets.isNotEmpty) ...[
                const Text(
                  'Wing-wise Collections',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 108,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: wingCollectionWidgets,
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Section 2: Defaulters / All Bills Switcher & Search
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Flat Maintenance Bills',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Filter Toggle
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _activeFilter = 'UNPAID'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _activeFilter == 'UNPAID' ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Unpaid ($unpaidCount)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _activeFilter == 'UNPAID' ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _activeFilter = 'ALL'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _activeFilter == 'ALL' ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'All (${bills.length})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _activeFilter == 'ALL' ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by Flat No. or Owner...',
                    hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 13),
                    icon: Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                    border: InputBorder.none,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim();
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Bills List View
              if (displayBills.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline, color: AppColors.success, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        _activeFilter == 'UNPAID' ? 'No Outstanding Defaulters!' : 'No Bills Found',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _searchQuery.isNotEmpty
                            ? 'Try clearing the search query.'
                            : _activeFilter == 'UNPAID'
                                ? 'All flat owners have cleared their maintenance bills.'
                                : 'Tap "Generate Bills" below to generate maintenance for this month.',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: displayBills.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final bill = displayBills[index];
                    final flat = bill['flat'];
                    final owner = flat != null ? flat['owner'] : null;
                    final flatNo = flat != null ? flat['flatNumber'] ?? 'N/A' : 'N/A';
                    final wing = flat != null ? flat['wing'] ?? 'General' : 'General';
                    final floor = flat != null ? flat['floor']?.toString() ?? '' : '';
                    final ownerName = owner != null ? owner['name'] ?? 'No Owner' : 'No Owner';
                    final phone = owner != null ? owner['phone'] ?? '' : '';

                    final months = [
                      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                    ];
                    final monthName = bill['month'] != null && bill['month'] >= 1 && bill['month'] <= 12
                        ? months[bill['month'] - 1]
                        : 'Oct';
                    final period = '$monthName ${bill['year'] ?? 2026}';

                    final double amount = double.tryParse(bill['totalAmount']?.toString() ?? '0') ?? 0.0;
                    final double fineAmount = double.tryParse(bill['fineAmount']?.toString() ?? '0') ?? 0.0;
                    final String fineReason = bill['fineReason']?.toString() ?? '';
                    final double deductionAmount = double.tryParse(bill['deductionAmount']?.toString() ?? '0') ?? 0.0;
                    final String deductionReason = bill['deductionReason']?.toString() ?? '';
                    final double lateFee = double.tryParse(bill['lateFee']?.toString() ?? '0') ?? 0.0;

                    final status = bill['status']?.toString().toUpperCase() ?? 'PENDING';
                    final isOverdue = status == 'OVERDUE';
                    final isPaid = status == 'PAID';
                    final billLogs = stateProvider.getLogsForBill(bill['id']?.toString() ?? '');

                    return GestureDetector(
                      onTap: () => _showStatutoryBillPreview(bill),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          'Flat $flatNo',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'Wing $wing${floor.isNotEmpty ? " • Floor $floor" : ""}',
                                            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      ownerName,
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                                    ),
                                    if (phone.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        phone,
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₹${amount.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isPaid ? AppColors.success : (isOverdue ? AppColors.error : AppColors.textPrimary),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? AppColors.successLight
                                          : (isOverdue ? AppColors.errorLight : AppColors.warningLight),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isPaid ? 'PAID' : (isOverdue ? 'OVERDUE' : 'PENDING'),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                        color: isPaid
                                            ? AppColors.success
                                            : (isOverdue ? AppColors.error : AppColors.warning),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    period,
                                    style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          // Itemized Adjustment Badges
                          if (fineAmount > 0 || deductionAmount > 0 || lateFee > 0) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                if (fineAmount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.errorLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Fine: +₹${fineAmount.toStringAsFixed(0)}${fineReason.isNotEmpty ? " ($fineReason)" : ""}',
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.error),
                                    ),
                                  ),
                                if (deductionAmount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.successLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Deduction: -₹${deductionAmount.toStringAsFixed(0)}${deductionReason.isNotEmpty ? " ($deductionReason)" : ""}',
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.success),
                                    ),
                                  ),
                                if (lateFee > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.warningLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Late Fee: +₹${lateFee.toStringAsFixed(0)}',
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.warning),
                                    ),
                                  ),
                              ],
                            ),
                          ],

                          // Action Buttons
                          const SizedBox(height: 12),
                          const Divider(height: 1),
                          const SizedBox(height: 10),

                          // Row 1: Utility inspection actions (Left) + Adjust/Fine (Right)
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // View Statutory Bill preview
                                  Tooltip(
                                    message: 'View Official Bill',
                                    child: InkWell(
                                      onTap: () => _showStatutoryBillPreview(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: const Icon(Icons.visibility_outlined, color: AppColors.primary, size: 17),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),

                                  // WhatsApp Reminder (1-tap copy)
                                  Tooltip(
                                    message: 'Copy WhatsApp Reminder',
                                    child: InkWell(
                                      onTap: () => _copyWhatsAppReminder(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: AppColors.successLight.withValues(alpha: 0.5),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                        ),
                                        child: const Icon(Icons.chat_outlined, color: AppColors.success, size: 17),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),

                                  // Audit Logs (History)
                                  Tooltip(
                                    message: 'Status Audit Logs (${billLogs.length})',
                                    child: InkWell(
                                      onTap: () => _showBillAuditLogsBottomSheet(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            const Icon(Icons.history_rounded, color: AppColors.primary, size: 17),
                                            if (billLogs.isNotEmpty)
                                              Positioned(
                                                right: -4,
                                                top: -4,
                                                child: Container(
                                                  padding: const EdgeInsets.all(2),
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.error,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
                                                  child: Text(
                                                    '${billLogs.length}',
                                                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Adjust / Fine Button (Admin only)
                              if (!isPaid)
                                OutlinedButton.icon(
                                  onPressed: () => _showAdjustBillBottomSheet(bill),
                                  icon: const Icon(Icons.tune, size: 13),
                                  label: const Text('Adjust / Fine', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.successLight,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Icon(Icons.check_circle, color: AppColors.success, size: 14),
                                      SizedBox(width: 4),
                                      Text('Settled', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Row 2: Prominent Full-Width Status Button (Mark Paid / Mark Unpaid)
                          if (!isPaid)
                            SizedBox(
                              width: double.infinity,
                              height: 38,
                              child: ElevatedButton.icon(
                                onPressed: () => _showChangeBillStatusDialog(bill, 'PAID'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Mark Paid', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                              ),
                            )
                          else
                            SizedBox(
                              width: double.infinity,
                              height: 36,
                              child: OutlinedButton.icon(
                                onPressed: () => _showChangeBillStatusDialog(bill, 'PENDING'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.warning,
                                  side: const BorderSide(color: AppColors.warning),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.undo, size: 14),
                                label: const Text('Mark Unpaid', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showGenerateBillsDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_card),
        label: const Text('Generate Bills', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
