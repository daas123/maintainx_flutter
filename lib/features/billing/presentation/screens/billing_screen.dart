import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/models/user_flat.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  String _searchQuery = '';
  String _selectedYear = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppStateProvider>().fetchBills();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final activeFlat = stateProvider.activeFlat;

    // Dynamically collect years from the payment history
    final yearsSet = <String>{};
    for (var payment in activeFlat.paymentHistory) {
      final match = RegExp(r'\b(20\d{2})\b').firstMatch(payment.paidDate);
      if (match != null) {
        yearsSet.add(match.group(0)!);
      } else {
        final matchMonth = RegExp(r'\b(20\d{2})\b').firstMatch(payment.month);
        if (matchMonth != null) {
          yearsSet.add(matchMonth.group(0)!);
        }
      }
    }
    final List<String> availableYears = ['All'] + (yearsSet.toList()..sort((a, b) => b.compareTo(a)));

    // Filter payments based on year and query
    final filteredHistory = activeFlat.paymentHistory.where((payment) {
      if (_selectedYear != 'All') {
        final yearMatch = payment.paidDate.contains(_selectedYear) || payment.month.contains(_selectedYear);
        if (!yearMatch) return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesMonth = payment.month.toLowerCase().contains(query);
        final matchesTxn = payment.transactionId.toLowerCase().contains(query);
        final matchesMode = payment.paymentMode.toLowerCase().contains(query);
        final matchesAmount = payment.amount.toLowerCase().contains(query);
        if (!matchesMonth && !matchesTxn && !matchesMode && !matchesAmount) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.business_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeFlat.buildingName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Flat ${activeFlat.flatNo} • ${activeFlat.city}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => stateProvider.fetchBills(),
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Maintenance Dues',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Track monthly maintenance bills, view past paid transaction records, and access verified digital receipts.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 24),
  
              // Personal Flat Maintenance Dues Card
              _buildDuesCard(context, activeFlat),
  
              const SizedBox(height: 36),
  
              // Payment History Section Title
              const Row(
                children: [
                  Icon(Icons.history_rounded, color: AppColors.textPrimary, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Past Payments History',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
  
              // Receipts Search Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppColors.textTertiary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Search by month, TXN, mode, or amount...',
                          hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 13),
                          border: InputBorder.none,
                        ),
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val.trim();
                          });
                        },
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        child: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
  
              // Dynamic Year Folders Strip
              if (availableYears.length > 1) ...[
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: availableYears.length,
                    itemBuilder: (context, index) {
                      final year = availableYears[index];
                      final isSelected = _selectedYear == year;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedYear = year;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primaryLight : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                year == 'All' ? Icons.folder_open_rounded : Icons.folder_rounded,
                                size: 14,
                                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                year == 'All' ? 'All Years' : year,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
  
              if (filteredHistory.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.history_rounded, color: AppColors.primary, size: 26),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No Matching Receipts',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Try adjusting your search queries or year folder filters.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredHistory.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final payment = filteredHistory[index];
                    return _buildPaymentRow(context, payment, activeFlat);
                  },
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDuesCard(BuildContext context, UserFlat activeFlat) {
    if (activeFlat.dues == '₹0' || activeFlat.dues.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'Dues Fully Cleared',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.success),
            ),
            const SizedBox(height: 6),
            Text(
              'Excellent! All maintenance payments for Flat ${activeFlat.flatNo} are fully settled with no outstanding arrears.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.success.withValues(alpha: 0.8), height: 1.4),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Outstanding Balance',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      activeFlat.dues,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  activeFlat.dueDateText,
                  style: const TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
          if (activeFlat.arrears != '₹0' && activeFlat.arrears.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Includes ${activeFlat.arrears} outstanding arrears from ${activeFlat.arrearsMonth}.',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (activeFlat.outstandingDetails.isNotEmpty) ...[
            const SizedBox(height: 16),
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
                      const Row(
                        children: [
                          Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Itemized Particulars (Statutory Bill)',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                      Text(
                        activeFlat.outstandingDetails.first.month,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  ...activeFlat.outstandingDetails.map((detail) {
                    final double base = detail.baseAmount > 0
                        ? detail.baseAmount
                        : (double.tryParse(detail.amount.replaceAll('₹', '').replaceAll(',', '').trim()) ?? 0.0);

                    // Statutory Particulars Breakdown
                    List<BillBreakdownItem> items = List.from(detail.breakdown);
                    if (items.isEmpty) {
                      final double mCharge = (base * 0.60).roundToDouble();
                      final double sFund = (base * 0.05).roundToDouble();
                      final double rFund = (base * 0.15).roundToDouble();
                      final double p2w = (base * 0.05).roundToDouble();
                      final double p4w = base - (mCharge + sFund + rFund + p2w);

                      items = [
                        BillBreakdownItem(sr: 1, particulars: 'Maintenance Charges (Elec, Water, Cleaning)', amount: mCharge),
                        BillBreakdownItem(sr: 2, particulars: 'Sinking Fund', amount: sFund),
                        BillBreakdownItem(sr: 3, particulars: 'Repairs & Maintenance Fund', amount: rFund),
                        BillBreakdownItem(sr: 4, particulars: 'Two Wheeler Parking Charges', amount: p2w),
                        BillBreakdownItem(sr: 5, particulars: 'Four Wheeler Parking Charges', amount: p4w),
                      ];
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Particulars Items
                        ...items.map((it) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.5),
                          child: Row(
                            children: [
                              Text('${it.sr}. ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                              Expanded(
                                child: Text(it.particulars, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ),
                              Text('₹${it.amount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            ],
                          ),
                        )),
                        const SizedBox(height: 4),
                        const Divider(height: 10, thickness: 0.8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Subtotal Base Maintenance', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                            Text('₹${base.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          ],
                        ),

                        // Adjustments
                        if (detail.lateFee > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Add: Interest / Late Fee', style: TextStyle(fontSize: 11, color: AppColors.warning)),
                                Text('+ ₹${detail.lateFee.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning)),
                              ],
                            ),
                          ),
                        if (detail.deductionAmount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Less: Advance / Deduction${detail.deductionReason.isNotEmpty ? " (" + detail.deductionReason + ")" : ""}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.success),
                                  ),
                                ),
                                Text('- ₹${detail.deductionAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                              ],
                            ),
                          ),

                        // Fine added at the end!
                        if (detail.fineAmount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.error),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Fine / Penalty: ${detail.fineReason.isNotEmpty ? detail.fineReason : "Admin Impose"}',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.error),
                                  ),
                                ),
                                Text('+ ₹${detail.fineAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.error)),
                              ],
                            ),
                          ),

                        const SizedBox(height: 10),
                        // View Full Statutory Bill button
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              final p = PaymentHistoryItem(
                                month: detail.month,
                                amount: detail.amount,
                                paidDate: detail.dueDate,
                                transactionId: 'PENDING-${detail.id.length > 6 ? detail.id.substring(0, 6) : detail.id}',
                                paymentMode: 'DUE',
                                receiptNo: detail.billNo.isNotEmpty ? detail.billNo : '124\\23-24',
                                billNo: detail.billNo,
                                billDate: detail.billDate,
                                amountInWords: detail.amountInWords,
                                baseAmount: detail.baseAmount,
                                breakdown: items,
                                lateFee: detail.lateFee,
                                fineAmount: detail.fineAmount,
                                fineReason: detail.fineReason,
                                deductionAmount: detail.deductionAmount,
                                deductionReason: detail.deductionReason,
                              );
                              context.push('/bill-detail', extra: {'payment': p, 'flat': activeFlat});
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 14),
                            label: const Text('View Official Bill Format', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.push(
                '/payment',
                extra: {
                  'amount': activeFlat.dues,
                  'description': 'Maintenance Dues',
                  'type': 'all',
                },
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.payment_rounded, size: 18),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Pay Outstanding Bills',
                      style: TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPaymentRow(BuildContext context, PaymentHistoryItem payment, UserFlat flat) {
    return GestureDetector(
      onTap: () => context.push(
        '/bill-detail',
        extra: {
          'payment': payment,
          'flat': flat,
        },
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: AppColors.success, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    payment.month,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Paid ${payment.paidDate}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: const BoxDecoration(color: AppColors.textTertiary, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          payment.paymentMode,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  payment.amount,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'Receipt',
                      style: TextStyle(color: AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
