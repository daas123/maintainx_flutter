import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';
import 'package:maintain_x/features/expenses/presentation/screens/expense_filter_screen.dart';
import 'package:maintain_x/models/user_flat.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppStateProvider>().fetchExpenses();
    });
  }

  Future<void> _openFilterScreen(AppStateProvider stateProvider) async {
    final router = GoRouter.maybeOf(context);
    final Map<String, dynamic>? result = router != null
        ? await router.push<Map<String, dynamic>>('/expenses/filter')
        : await Navigator.of(context).push<Map<String, dynamic>>(
            MaterialPageRoute(
              builder: (_) => const ExpenseFilterScreen(),
            ),
          );

    if (result != null && mounted) {
      final int? month = result['month'] as int?;
      final int? year = result['year'] as int?;
      await stateProvider.fetchExpenses(
        month: month,
        year: year,
        clearMonth: month == null,
      );
    }
  }

  String _resolvePeriodLabel(AppStateProvider stateProvider) {
    if (stateProvider.expenseFilterPeriod.isNotEmpty) {
      return stateProvider.expenseFilterPeriod;
    }
    final m = stateProvider.selectedExpenseMonth;
    final y = stateProvider.selectedExpenseYear;
    if (m != null && m >= 1 && m <= 12 && y != null) {
      return '${BillingFormatters.shortMonthNames[m - 1]} $y';
    }
    if (y != null) {
      return '$y';
    }
    final now = DateTime.now();
    return '${BillingFormatters.shortMonthNames[now.month - 1]} ${now.year}';
  }

  List<_BreakdownSlice> _buildBreakdownSlices(
    AppStateProvider stateProvider,
    List<ExpenseItem> expenses,
    double totalExpenseVal,
  ) {
    if (stateProvider.expenseBreakdown.isNotEmpty) {
      return stateProvider.expenseBreakdown.map((b) {
        final pct = int.tryParse(b['percentage']?.toString() ?? '') ?? 0;
        final amt = BillingFormatters.parseAmount(b['amount']);
        return _BreakdownSlice(
          label: b['label']?.toString() ?? b['category']?.toString() ?? 'Other',
          amountText: BillingFormatters.formatRupees(amt),
          percentage: pct.clamp(0, 100),
          icon: _iconForCategory(b['category']?.toString() ?? ''),
        );
      }).toList();
    }

    if (expenses.isEmpty || totalExpenseVal <= 0) {
      return const [];
    }

    return expenses.take(4).map((exp) {
      final amt = BillingFormatters.parseAmount(exp.amount);
      final pct = ((amt / totalExpenseVal) * 100).round().clamp(0, 100);
      return _BreakdownSlice(
        label: exp.title,
        amountText: BillingFormatters.formatRupees(amt),
        percentage: pct,
        icon: exp.icon,
      );
    }).toList();
  }

  IconData _iconForCategory(String category) {
    switch (category.toUpperCase()) {
      case 'ELECTRICITY':
        return Icons.bolt;
      case 'WATER':
        return Icons.water_drop;
      case 'CLEANING':
        return Icons.cleaning_services;
      case 'SECURITY':
        return Icons.security;
      case 'AMC':
      case 'LIFT':
        return Icons.elevator;
      case 'REPAIRS':
        return Icons.build;
      default:
        return Icons.pie_chart_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final activeFlat = stateProvider.activeFlat;
    final periodLabel = _resolvePeriodLabel(stateProvider);
    final textTheme = Theme.of(context).textTheme;

    // Dynamically calculate sum of expenses
    double totalExpenseVal = 0.0;
    for (var exp in activeFlat.expenses) {
      totalExpenseVal += BillingFormatters.parseAmount(exp.amount);
    }

    final String totalExpenseText = totalExpenseVal > 0
        ? BillingFormatters.formatRupees(totalExpenseVal)
        : '₹0';

    final comparisonText = stateProvider.expenseComparisonText.trim();
    final isIncrease = comparisonText.startsWith('↑');
    final breakdownSlices = _buildBreakdownSlices(
      stateProvider,
      activeFlat.expenses,
      totalExpenseVal,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Society Expenses'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              key: const Key('expense_period_filter_button'),
              borderRadius: BorderRadius.circular(20),
              onTap: stateProvider.isExpensesLoading
                  ? null
                  : () => _openFilterScreen(stateProvider),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      periodLabel,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => stateProvider.fetchExpenses(),
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stateProvider.isExpensesLoading) ...[
                const LinearProgressIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                  minHeight: 3,
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Monthly society maintenance expenses for ${activeFlat.buildingName}.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Summary Card (matches AdminExpensesScreen & Sage Green brand palette)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF637066)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Total Expenses ($periodLabel)',
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      totalExpenseText,
                      style: textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (comparisonText.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isIncrease ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                comparisonText,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (breakdownSlices.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Category Breakdown',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: breakdownSlices.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final slice = breakdownSlices[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(slice.icon, color: AppColors.primary, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  slice.label,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '${slice.amountText} (${slice.percentage}%)',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: slice.percentage / 100,
                              backgroundColor: AppColors.background,
                              color: AppColors.primary,
                              minHeight: 6,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Expense Ledger Logs',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (activeFlat.expenses.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${activeFlat.expenses.length} ${activeFlat.expenses.length == 1 ? 'Item' : 'Items'}',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),

              if (activeFlat.expenses.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No expenses recorded for $periodLabel.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeFlat.expenses.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final exp = activeFlat.expenses[index];
                    return _buildExpenseItem(
                      context,
                      exp.icon,
                      exp.title,
                      exp.subtitle,
                      exp.amount,
                      exp.date,
                    );
                  },
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    String amount,
    String date,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: () => context.push('/expense/$title'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  date,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownSlice {
  final String label;
  final String amountText;
  final int percentage;
  final IconData icon;

  const _BreakdownSlice({
    required this.label,
    required this.amountText,
    required this.percentage,
    required this.icon,
  });
}
