import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';

class ExpenseFilterScreen extends StatefulWidget {
  final int? initialMonth;
  final int? initialYear;

  const ExpenseFilterScreen({
    super.key,
    this.initialMonth,
    this.initialYear,
  });

  @override
  State<ExpenseFilterScreen> createState() => _ExpenseFilterScreenState();
}

class _ExpenseFilterScreenState extends State<ExpenseFilterScreen> {
  int? _selectedMonth; // 1..12, or null for full year
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppStateProvider>();
    final now = DateTime.now();
    _selectedMonth = widget.initialMonth ?? state.selectedExpenseMonth;
    _selectedYear = widget.initialYear ?? state.selectedExpenseYear ?? now.year;

    // If neither month nor year was explicitly set yet and no period label is loaded,
    // default to current month so the user starts with a concrete selection.
    if (widget.initialYear == null &&
        state.selectedExpenseYear == null &&
        state.expenseFilterPeriod.isEmpty) {
      _selectedMonth = now.month;
    }
  }

  List<int> _buildYearOptions(List<int> availableYears) {
    final nowYear = DateTime.now().year;
    final years = <int>{
      nowYear,
      nowYear - 1,
      nowYear - 2,
      _selectedYear,
      ...availableYears,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    return years;
  }

  bool _hasRecordedDataForMonth(int month, int year, List<String> availableMonths) {
    final label = '${BillingFormatters.shortMonthNames[month - 1]} $year';
    return availableMonths.contains(label);
  }

  String _selectedSummaryLabel() {
    if (_selectedMonth != null && _selectedMonth! >= 1 && _selectedMonth! <= 12) {
      return '${BillingFormatters.fullMonthNames[_selectedMonth! - 1]} $_selectedYear';
    }
    return 'All Months ($_selectedYear)';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final years = _buildYearOptions(state.availableExpenseYears);
    final availableMonths = state.availableExpenseMonths;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Select Month & Year'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Year',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: years.map((year) {
                      final isSelected = year == _selectedYear;
                      return ChoiceChip(
                        label: Text(
                          year.toString(),
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        showCheckmark: false,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedYear = year;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Select Month',
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _selectedSummaryLabel(),
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        _selectedMonth = null;
                      });
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: _selectedMonth == null
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selectedMonth == null ? AppColors.primary : AppColors.border,
                          width: _selectedMonth == null ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_view_month_rounded,
                            color: _selectedMonth == null
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'All Months in $_selectedYear',
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _selectedMonth == null
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (_selectedMonth == null)
                            const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.1,
                    ),
                    itemBuilder: (context, index) {
                      final monthNum = index + 1;
                      final isSelected = _selectedMonth == monthNum;
                      final hasData = _hasRecordedDataForMonth(
                        monthNum,
                        _selectedYear,
                        availableMonths,
                      );
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          setState(() {
                            _selectedMonth = monthNum;
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.border,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                BillingFormatters.shortMonthNames[index],
                                style: textTheme.titleSmall?.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                              if (hasData) ...[
                                const SizedBox(height: 3),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected ? Colors.white : AppColors.success,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (availableMonths.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Months with recorded expenses',
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop<Map<String, dynamic>>({
                      'month': _selectedMonth,
                      'year': _selectedYear,
                    });
                  },
                  child: Text('Show Expenses for ${_selectedSummaryLabel()}'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
