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

                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    );

                    final success = await state.generateMonthlyMaintenanceBills(selectedMonth, selectedYear, amt);

                    if (mounted) {
                      Navigator.pop(context);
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

                    // Fine / Penalty Section
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.error),
                        const SizedBox(width: 6),
                        const Text('Fine / Penalty (Impose Extra)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.error)),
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
                    const Text('Late Fee (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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

  void _showMarkPaidConfirmDialog(dynamic bill) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final ownerName = bill['flat']?['owner']?['name'] ?? 'No Owner';
    final amount = bill['totalAmount']?.toString() ?? '0';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Confirm Payment', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to mark flat $flatNo ($ownerName) dues of ₹$amount as PAID manually?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                final success = await state.updateBillStatus(bill['id'].toString(), 'PAID');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Bill updated to PAID.' : 'Failed to update bill.'),
                      backgroundColor: success ? AppColors.success : AppColors.error,
                    ),
                  );
                }
              },
              child: const Text('Confirm'),
            ),
          ],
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
          padding: const EdgeInsets.all(14),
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
                  height: 100,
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
                  const Text(
                    'Flat Maintenance Bills',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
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

                    return Container(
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
                                    Row(
                                      children: [
                                        Text(
                                          'Flat $flatNo',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                                        ),
                                        const SizedBox(width: 8),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // WhatsApp Reminder (1-tap copy)
                              IconButton(
                                icon: const Icon(Icons.chat_outlined, color: AppColors.success, size: 20),
                                tooltip: 'Copy WhatsApp Reminder',
                                onPressed: () => _copyWhatsAppReminder(bill),
                                visualDensity: VisualDensity.compact,
                              ),
                              const SizedBox(width: 4),

                              // Adjust / Fine Button (Admin only)
                              if (!isPaid) ...[
                                OutlinedButton.icon(
                                  onPressed: () => _showAdjustBillBottomSheet(bill),
                                  icon: const Icon(Icons.tune, size: 14),
                                  label: const Text('Adjust / Fine', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Mark Paid Button
                                ElevatedButton(
                                  onPressed: () => _showMarkPaidConfirmDialog(bill),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: const Text('Mark Paid', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ] else ...[
                                Row(
                                  children: const [
                                    Icon(Icons.check_circle, color: AppColors.success, size: 16),
                                    SizedBox(width: 4),
                                    Text('Settled', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.success)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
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
