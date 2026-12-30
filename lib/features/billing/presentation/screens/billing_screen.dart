import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/features/billing/presentation/screens/bill_detail_screen.dart';
import 'package:maintain_x/features/billing/presentation/widgets/billing_summary_card.dart';
import 'package:maintain_x/features/billing/presentation/widgets/paid_bill_card.dart';
import 'package:maintain_x/features/billing/presentation/widgets/pending_bill_card.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';
import 'package:maintain_x/features/payments/presentation/screens/payment_screen.dart';
import 'package:maintain_x/models/user_flat.dart';

enum _BillingViewFilter { all, pending, paid }

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  static const int _paidPageStep = 25;
  String _searchQuery = '';
  String _selectedYear = 'All';
  _BillingViewFilter _activeFilter = _BillingViewFilter.all;
  int _paidVisibleLimit = _paidPageStep;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppStateProvider>().fetchBills();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToBillDetail(BuildContext context, PaymentHistoryItem payment, UserFlat flat) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/bill-detail', extra: {'payment': payment, 'flat': flat});
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BillDetailScreen(payment: payment, flat: flat),
        ),
      );
    }
  }

  void _navigateToPayment(
    BuildContext context, {
    required String amount,
    required String description,
    required String type,
    String? billId,
  }) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        '/payment',
        extra: {
          'amount': amount,
          'description': description,
          'type': type,
          if (billId != null) 'billId': billId,
        },
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            customAmount: amount,
            customDescription: description,
            paymentType: type,
            billId: billId,
          ),
        ),
      );
    }
  }

  void _openOutstandingBill(BuildContext context, OutstandingDetail detail, UserFlat flat) {
    final double base = detail.effectiveBaseAmount;
    final items = BillingFormatters.resolveBreakdown(detail.breakdown, base);
    final paymentItem = PaymentHistoryItem(
      billId: detail.id,
      monthNumber: detail.monthNumber,
      yearNumber: detail.yearNumber,
      month: detail.month,
      amount: detail.amount,
      paidDate: detail.dueDate,
      dueDate: detail.dueDate,
      transactionId: 'PENDING-${detail.id.length > 6 ? detail.id.substring(0, 6) : detail.id}',
      paymentMode: detail.isOverdue ? 'OVERDUE' : 'DUE',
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
      status: detail.isOverdue ? 'OVERDUE' : 'PENDING',
    );
    _navigateToBillDetail(context, paymentItem, flat);
  }

  List<String> _extractAvailableYears(List<PaymentHistoryItem> history) {
    final yearsSet = <String>{};
    for (final payment in history) {
      if (payment.yearNumber > 0) {
        yearsSet.add(payment.yearNumber.toString());
        continue;
      }
      final matchMonth = RegExp(r'\b(20\d{2})\b').firstMatch(payment.month);
      if (matchMonth != null) {
        yearsSet.add(matchMonth.group(0)!);
        continue;
      }
      final matchDate = RegExp(r'\b(20\d{2})\b').firstMatch(payment.paidDate);
      if (matchDate != null) {
        yearsSet.add(matchDate.group(0)!);
      }
    }
    final sortedYears = yearsSet.toList()..sort((a, b) => b.compareTo(a));
    return ['All', ...sortedYears];
  }

  List<PaymentHistoryItem> _filterHistory(List<PaymentHistoryItem> history) {
    return history.where((payment) {
      if (_selectedYear != 'All') {
        final matchesYearNum = payment.yearNumber.toString() == _selectedYear;
        final matchesText =
            payment.month.contains(_selectedYear) || payment.paidDate.contains(_selectedYear);
        if (!matchesYearNum && !matchesText) return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchesMonth = payment.month.toLowerCase().contains(query);
        final matchesTxn = payment.transactionId.toLowerCase().contains(query);
        final matchesMode = payment.paymentMode.toLowerCase().contains(query);
        final matchesAmount = payment.amount.toLowerCase().contains(query);
        final matchesBillNo = payment.billNo.toLowerCase().contains(query);
        final matchesDate = payment.paidDate.toLowerCase().contains(query);
        if (!matchesMonth &&
            !matchesTxn &&
            !matchesMode &&
            !matchesAmount &&
            !matchesBillNo &&
            !matchesDate) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final activeFlat = stateProvider.activeFlat;

    final List<OutstandingDetail> allPending = activeFlat.outstandingDetails;
    final List<OutstandingDetail> previousBills = allPending.where((d) => d.isOverdue).toList();
    final List<OutstandingDetail> currentBills = allPending.where((d) => !d.isOverdue).toList();

    final availableYears = _extractAvailableYears(activeFlat.paymentHistory);
    if (!availableYears.contains(_selectedYear)) {
      _selectedYear = 'All';
    }
    final filteredHistory = _filterHistory(activeFlat.paymentHistory);

    final int pendingCount = allPending.length;
    final int paidCount = activeFlat.paymentHistory.length;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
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
              child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 22),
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
                    'Flat ${activeFlat.flatNo}${activeFlat.city.isNotEmpty ? " • ${activeFlat.city}" : ""}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: stateProvider.isBillsLoading ? null : () => stateProvider.fetchBills(),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.refresh_rounded, color: AppColors.textPrimary, size: 20),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => stateProvider.fetchBills(),
        color: AppColors.primary,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stateProvider.isBillsLoading) ...[
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
                const SizedBox(height: 16),
              ],

              const Text(
                'Maintenance Dues',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Check your current month bill, older pending bills, and past payment receipts clearly in one place.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

              // 1. Clear At-A-Glance Summary Card
              BillingSummaryCard(
                flat: activeFlat,
                previousBills: previousBills,
                currentBills: currentBills,
                onPayAll: () => _navigateToPayment(
                  context,
                  amount: activeFlat.dues,
                  description: 'All Pending Maintenance Dues',
                  type: 'all',
                ),
              ),

              const SizedBox(height: 22),

              // 2. Large, Easy-to-Tap Filter Bar
              _buildFilterBar(pendingCount, paidCount),

              const SizedBox(height: 24),

              // 3. Pending Bills Section (Previous Pending + Current Month)
              if (_activeFilter == _BillingViewFilter.all ||
                  _activeFilter == _BillingViewFilter.pending) ...[
                if (previousBills.isNotEmpty) ...[
                  _buildSectionHeader(
                    icon: Icons.warning_amber_rounded,
                    iconColor: AppColors.error,
                    iconBg: AppColors.errorLight,
                    title: 'Previous Pending Bills',
                    subtitle: 'Older bills whose due date has already passed.',
                    badgeText:
                        '${previousBills.length} ${previousBills.length == 1 ? "Bill" : "Bills"} • ${BillingFormatters.formatRupees(previousBills.fold(0.0, (s, b) => s + b.numericAmount))}',
                    badgeColor: AppColors.error,
                    badgeBg: AppColors.errorLight,
                  ),
                  const SizedBox(height: 14),
                  ...previousBills.map(
                    (detail) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: PendingBillCard(
                        detail: detail,
                        initiallyExpanded: allPending.length <= 2,
                        onViewBill: () => _openOutstandingBill(context, detail, activeFlat),
                        onPayBill: () => _navigateToPayment(
                          context,
                          amount: detail.amount,
                          description: '${detail.month} Maintenance Bill',
                          type: 'single',
                          billId: detail.id,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (currentBills.isNotEmpty) ...[
                  _buildSectionHeader(
                    icon: Icons.calendar_today_rounded,
                    iconColor: AppColors.info,
                    iconBg: AppColors.infoLight,
                    title: 'Current Month Bill',
                    subtitle: 'Your latest monthly society maintenance bill.',
                    badgeText:
                        '${currentBills.length} ${currentBills.length == 1 ? "Bill" : "Bills"} • ${BillingFormatters.formatRupees(currentBills.fold(0.0, (s, b) => s + b.numericAmount))}',
                    badgeColor: AppColors.info,
                    badgeBg: AppColors.infoLight,
                  ),
                  const SizedBox(height: 14),
                  ...currentBills.map(
                    (detail) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: PendingBillCard(
                        detail: detail,
                        initiallyExpanded: allPending.length <= 2,
                        onViewBill: () => _openOutstandingBill(context, detail, activeFlat),
                        onPayBill: () => _navigateToPayment(
                          context,
                          amount: detail.amount,
                          description: '${detail.month} Maintenance Bill',
                          type: 'single',
                          billId: detail.id,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                if (_activeFilter == _BillingViewFilter.pending && allPending.isEmpty)
                  _buildEmptyCard(
                    icon: Icons.verified_rounded,
                    iconColor: AppColors.success,
                    iconBg: AppColors.successLight,
                    title: 'No Pending Bills',
                    message: 'All your maintenance bills are paid up to date.',
                    actionLabel: paidCount > 0 ? 'View Old & Paid Bills' : null,
                    onAction: paidCount > 0
                        ? () => setState(() => _activeFilter = _BillingViewFilter.paid)
                        : null,
                  ),
              ],

              // 4. Old & Paid Bills Section
              if (_activeFilter == _BillingViewFilter.all ||
                  _activeFilter == _BillingViewFilter.paid) ...[
                _buildSectionHeader(
                  icon: Icons.history_rounded,
                  iconColor: AppColors.success,
                  iconBg: AppColors.successLight,
                  title: 'Old & Paid Bills',
                  subtitle: 'Tap any past bill below to view or download your official receipt.',
                  badgeText: '$paidCount ${paidCount == 1 ? "Receipt" : "Receipts"}',
                  badgeColor: AppColors.success,
                  badgeBg: AppColors.successLight,
                ),
                const SizedBox(height: 14),

                // Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            hintText: 'Search old bills by month, year, or amount...',
                            hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 13),
                            border: InputBorder.none,
                          ),
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val.trim();
                              _paidVisibleLimit = _paidPageStep;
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
                              _paidVisibleLimit = _paidPageStep;
                            });
                          },
                          child: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Year Filter Chips
                if (availableYears.length > 1) ...[
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: availableYears.length,
                      itemBuilder: (context, index) {
                        final year = availableYears[index];
                        final isSelected = _selectedYear == year;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () => setState(() {
                              _selectedYear = year;
                              _paidVisibleLimit = _paidPageStep;
                            }),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (filteredHistory.isEmpty)
                  _buildEmptyCard(
                    icon: Icons.receipt_long_rounded,
                    iconColor: AppColors.primary,
                    iconBg: AppColors.primaryLight,
                    title: activeFlat.paymentHistory.isEmpty
                        ? 'No Old Paid Bills Yet'
                        : 'No Matching Old Bills',
                    message: activeFlat.paymentHistory.isEmpty
                        ? 'Your paid maintenance bills and receipts will appear here once settled.'
                        : 'Try clearing the search box or selecting "All Years".',
                    actionLabel: (_searchQuery.isNotEmpty || _selectedYear != 'All')
                        ? 'Show All Old Bills'
                        : null,
                    onAction: (_searchQuery.isNotEmpty || _selectedYear != 'All')
                        ? () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedYear = 'All';
                              _paidVisibleLimit = _paidPageStep;
                            });
                          }
                        : null,
                  )
                else ...[
                  Builder(
                    builder: (context) {
                      final visibleHistory = filteredHistory.length > _paidVisibleLimit
                          ? filteredHistory.sublist(0, _paidVisibleLimit)
                          : filteredHistory;
                      final hasMorePaid = filteredHistory.length > visibleHistory.length;

                      return Column(
                        children: [
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: visibleHistory.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final payment = visibleHistory[index];
                              return PaidBillCard(
                                payment: payment,
                                onTap: () => _navigateToBillDetail(context, payment, activeFlat),
                              );
                            },
                          ),
                          if (filteredHistory.length > _paidPageStep) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Showing ${visibleHistory.length} of ${filteredHistory.length} receipts',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          if (hasMorePaid) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                key: const Key('resident_billing_show_more_btn'),
                                onPressed: () {
                                  setState(() {
                                    _paidVisibleLimit += _paidPageStep;
                                  });
                                },
                                icon: const Icon(Icons.expand_more_rounded),
                                label: Text(
                                  'Show More Old Bills (${filteredHistory.length - visibleHistory.length} remaining)',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(color: AppColors.primary),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ],

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFilterBar(int pendingCount, int paidCount) {
    final totalCount = pendingCount + paidCount;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _FilterTabButton(
            label: 'All ($totalCount)',
            isSelected: _activeFilter == _BillingViewFilter.all,
            onTap: () => setState(() => _activeFilter = _BillingViewFilter.all),
          ),
          _FilterTabButton(
            label: 'Pending ($pendingCount)',
            isSelected: _activeFilter == _BillingViewFilter.pending,
            onTap: () => setState(() => _activeFilter = _BillingViewFilter.pending),
          ),
          _FilterTabButton(
            label: 'Old Bills ($paidCount)',
            isSelected: _activeFilter == _BillingViewFilter.paid,
            onTap: () => setState(() => _activeFilter = _BillingViewFilter.paid),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required Color badgeBg,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterTabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
