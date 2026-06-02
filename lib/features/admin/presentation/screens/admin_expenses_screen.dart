import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/network/api_service.dart';

class AdminExpensesScreen extends StatefulWidget {
  const AdminExpensesScreen({super.key});

  @override
  State<AdminExpensesScreen> createState() => _AdminExpensesScreenState();
}

class _AdminExpensesScreenState extends State<AdminExpensesScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = false;

  List<dynamic> _expenses = [];
  Map<String, dynamic> _metadata = {};
  List<String> _availableMonths = [];

  String? _selectedMonthStr; // "Oct 2026"
  int? _selectedYear;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses({String? monthName, int? year}) async {
    setState(() => _isLoading = true);
    try {
      final queryParams = <String, dynamic>{};
      if (monthName != null) {
        // Parse "Oct 2026" or similar
        final parts = monthName.split(' ');
        if (parts.length == 2) {
          final monthIndex = _getMonthIndex(parts[0]);
          if (monthIndex != -1) {
            queryParams['month'] = monthIndex;
            queryParams['year'] = int.tryParse(parts[1]) ?? DateTime.now().year;
          }
        }
      } else if (year != null) {
        queryParams['year'] = year;
      }

      final response = await _api.get('/admin/expenses', queryParameters: queryParams);
      if (response.data != null && response.data['success'] == true) {
        setState(() {
          _expenses = response.data['data'] ?? [];
          _metadata = response.data['metadata'] ?? {};
          _availableMonths = List<String>.from(response.data['availableMonths'] ?? []);
          
          if (monthName != null) {
            _selectedMonthStr = monthName;
            _selectedYear = null;
          } else if (year != null) {
            _selectedYear = year;
            _selectedMonthStr = null;
          } else {
            // default from response metadata
            _selectedMonthStr = response.data['metadata']?['filterPeriod'];
            _selectedYear = null;
          }
        });
      }
    } catch (e) {
      print('[LOAD EXPENSES ERROR] $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  int _getMonthIndex(String name) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months.indexOf(name) + 1;
  }

  IconData _getCategoryIcon(String category) {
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
        return Icons.pie_chart;
    }
  }

  void _showAddExpenseBottomSheet() {
    final now = DateTime.now();
    String selectedCategory = 'CLEANING';
    int selectedMonth = now.month;
    int selectedYear = now.year;
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descController = TextEditingController();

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
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                top: 24,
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
                        const Text(
                          'Record New Expense',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 12),
                    const Text('Expense Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'CLEANING', child: Text('Housekeeping / Cleaning')),
                        DropdownMenuItem(value: 'ELECTRICITY', child: Text('Electricity Bill')),
                        DropdownMenuItem(value: 'WATER', child: Text('Water Supply')),
                        DropdownMenuItem(value: 'SECURITY', child: Text('Security Personnel')),
                        DropdownMenuItem(value: 'AMC', child: Text('Elevator / AMC Maintenance')),
                        DropdownMenuItem(value: 'REPAIRS', child: Text('Repairs & Plumbing')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Other Miscellaneous')),
                      ],
                      onChanged: (val) {
                        if (val != null) setSheetState(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Enter expense amount',
                        prefixText: '₹ ',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'e.g. Monthly garden landscaping cost',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<int>(
                                value: selectedMonth,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                items: List.generate(12, (idx) {
                                  final names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                                  return DropdownMenuItem(value: idx + 1, child: Text(names[idx]));
                                }),
                                onChanged: (val) {
                                  if (val != null) setSheetState(() => selectedMonth = val);
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Year', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<int>(
                                value: selectedYear,
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                items: [now.year - 1, now.year, now.year + 1].map((y) {
                                  return DropdownMenuItem(value: y, child: Text(y.toString()));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setSheetState(() => selectedYear = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final double? amt = double.tryParse(amountController.text.trim());
                          final desc = descController.text.trim();
                          if (amt == null || amt <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid amount'), backgroundColor: AppColors.error),
                            );
                            return;
                          }
                          if (desc.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Description is required'), backgroundColor: AppColors.error),
                            );
                            return;
                          }

                          Navigator.pop(context);
                          setState(() => _isLoading = true);

                          try {
                            final res = await _api.post('/admin/expenses', data: {
                              'category': selectedCategory,
                              'amount': amt,
                              'description': desc,
                              'month': selectedMonth,
                              'year': selectedYear,
                            });

                            if (res.data != null && res.data['success'] == true) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Expense added successfully!'), backgroundColor: AppColors.success),
                                );
                              }
                              _loadExpenses();
                              // Sync to main app state provider as well
                              Provider.of<AppStateProvider>(context, listen: false).fetchExpenses();
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Failed to post expense'), backgroundColor: AppColors.error),
                              );
                            }
                            setState(() => _isLoading = false);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Post Expense', style: TextStyle(fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final breakdown = _metadata['breakdown'] as List<dynamic>? ?? [];
    final totalExpenses = _metadata['totalExpenses']?.toString() ?? '₹0';
    final comparisonText = _metadata['comparisonText']?.toString() ?? '0% vs last month';
    final filterPeriod = _metadata['filterPeriod']?.toString() ?? 'This Period';

    final isTrendDown = comparisonText.contains('↓');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Expense Analytics', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadExpenses(monthName: _selectedMonthStr, year: _selectedYear),
        child: _isLoading && _expenses.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Filter dropdowns
                    Row(
                      children: [
                        const Text(
                          'Filter Period:',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedMonthStr,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary, size: 18),
                                items: _availableMonths.map((m) {
                                  return DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 12.5)));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    _loadExpenses(monthName: val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Total Expense Meter Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, Color(0xFF637066)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Expenses ($filterPeriod)',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            totalExpenses,
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  comparisonText,
                                  style: TextStyle(
                                    color: isTrendDown ? Colors.greenAccent : Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'compared to previous period',
                                  style: TextStyle(color: Colors.white70, fontSize: 10.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Category Breakdown Cards
                    if (breakdown.isNotEmpty) ...[
                      const Text(
                        'Category Breakdown',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: breakdown.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final b = breakdown[index];
                            final label = b['label'] ?? '';
                            final amount = b['amount'] != null ? double.parse(b['amount'].toString()) : 0.0;
                            final percentage = b['percentage'] ?? 0;
                            final icon = _getCategoryIcon(b['category'] ?? '');

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(icon, color: AppColors.primary, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.textPrimary),
                                      ),
                                    ),
                                    Text(
                                      '₹${amount.toStringAsFixed(0)} ($percentage%)',
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: percentage / 100,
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
                      const SizedBox(height: 24),
                    ],

                    // Expenses Ledger List
                    const Text(
                      'Expense Ledger Log',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    if (_expenses.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        alignment: Alignment.center,
                        child: const Text('No expenses recorded for this period.', style: TextStyle(color: AppColors.textSecondary)),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _expenses.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _expenses[index];
                          final icon = _getCategoryIcon(item['category'] ?? '');

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.1),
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
                                        item['title'] ?? 'Expense',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item['subtitle'] ?? 'Maintenance cost',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item['date'] ?? 'Paid',
                                        style: const TextStyle(fontSize: 10.5, color: AppColors.textTertiary),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  item['amount'] ?? '₹0',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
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
        onPressed: _showAddExpenseBottomSheet,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
