import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/core/network/api_service.dart';
import 'package:maintain_x/features/admin/presentation/widgets/admin_building_switcher.dart';
import 'package:maintain_x/shared/widgets/auto_dispose_scope.dart';

class AdminExpensesScreen extends StatefulWidget {
  final List<dynamic>? initialExpenses;
  const AdminExpensesScreen({super.key, this.initialExpenses});

  @override
  State<AdminExpensesScreen> createState() => _AdminExpensesScreenState();
}

class _AdminExpensesScreenState extends State<AdminExpensesScreen> with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabController;
  bool _isLoading = false;

  List<dynamic> _expenses = [];
  Map<String, dynamic> _metadata = {};
  List<String> _availableMonths = [];

  String? _selectedMonthStr; // "Oct 2026"
  int? _selectedYear;
  String _incomeSubTab = 'Maintenance'; // 'Maintenance' or 'Others'

  @override
  void initState() {
    super.initState();
    if (widget.initialExpenses != null) {
      _expenses = List<dynamic>.from(widget.initialExpenses!);
    }
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });

    _loadExpenses();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sp = Provider.of<AppStateProvider>(context, listen: false);
      sp.fetchIncomes();
      sp.fetchAdminBills();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses({String? monthName, int? year}) async {
    setState(() => _isLoading = true);
    try {
      final queryParams = <String, dynamic>{};
      if (monthName != null) {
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

  IconData _getIncomeIcon(String category) {
    switch (category.toUpperCase()) {
      case 'SHOP_RENT':
        return Icons.storefront_rounded;
      case 'TERRACE_RENT':
        return Icons.cell_tower_rounded;
      case 'COMMUNITY_HALL':
        return Icons.meeting_room_rounded;
      case 'PARKING_RENT':
        return Icons.local_parking_rounded;
      case 'ADVERTISEMENT':
        return Icons.campaign_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  void _showAddExpenseBottomSheet() {
    final now = DateTime.now();
    String selectedCategory = 'CLEANING';
    int selectedMonth = now.month;
    int selectedYear = now.year;
    bool isRecurring = false;
    final TextEditingController amountController = TextEditingController();
    final TextEditingController descController = TextEditingController();
    final messenger = ScaffoldMessenger.of(this.context);
    String? inlineError;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [amountController, descController],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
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
                        const Expanded(
                          child: Text(
                            'Record New Expense',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const Divider(),
                    if (inlineError != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Text(
                          inlineError!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text('Expense Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'CLEANING', child: Text('Housekeeping / Cleaning')),
                        DropdownMenuItem(value: 'ELECTRICITY', child: Text('Electricity Bill')),
                        DropdownMenuItem(value: 'WATER', child: Text('Water Supply')),
                        DropdownMenuItem(value: 'SECURITY', child: Text('Security Personnel')),
                        DropdownMenuItem(value: 'LIFT', child: Text('Lift / Elevator Service')),
                        DropdownMenuItem(value: 'AMC', child: Text('General AMC Maintenance')),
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
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                                isExpanded: true,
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
                                isExpanded: true,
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
                    const SizedBox(height: 14),
                    _buildRecurringToggleCard(
                      value: isRecurring,
                      onChanged: (val) => setSheetState(() => isRecurring = val),
                      accentColor: AppColors.primary,
                      subtitle: 'Auto-renews monthly (e.g. Security, Lift AMC, Housekeeping)',
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final double? amt = double.tryParse(amountController.text.trim());
                                final desc = descController.text.trim();
                                if (amt == null || amt <= 0) {
                                  setSheetState(() => inlineError = 'Please enter a valid amount');
                                  return;
                                }
                                if (desc.isEmpty) {
                                  setSheetState(() => inlineError = 'Description is required');
                                  return;
                                }

                                setSheetState(() {
                                  isSaving = true;
                                  inlineError = null;
                                });
                                if (mounted) setState(() => _isLoading = true);

                                try {
                                  final res = await _api.post('/admin/expenses', data: {
                                    'category': selectedCategory,
                                    'amount': amt,
                                    'description': desc,
                                    'month': selectedMonth,
                                    'year': selectedYear,
                                    'isRecurring': isRecurring,
                                  });

                                  if (res.data != null && res.data['success'] == true) {
                                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(content: Text('Expense added successfully!'), backgroundColor: AppColors.success),
                                      );
                                    }
                                    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                                    final targetMonthStr = '${months[selectedMonth - 1]} $selectedYear';
                                    await _loadExpenses(monthName: targetMonthStr);
                                    if (mounted) {
                                      await Provider.of<AppStateProvider>(this.context, listen: false).fetchExpenses();
                                    }
                                  } else {
                                    if (sheetCtx.mounted) {
                                      setSheetState(() {
                                        isSaving = false;
                                        inlineError = res.data?['message']?.toString() ?? 'Failed to post expense';
                                      });
                                    }
                                  }
                                } catch (e) {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() {
                                      isSaving = false;
                                      inlineError = 'Failed to post expense';
                                    });
                                  }
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Failed to post expense'), backgroundColor: AppColors.error),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _isLoading = false);
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Post Expense', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    );
  }

  void _showEditExpenseBottomSheet(dynamic item) {
    String selectedCategory = (item['category'] ?? 'OTHER').toString().toUpperCase();
    if (!['CLEANING', 'ELECTRICITY', 'WATER', 'SECURITY', 'LIFT', 'AMC', 'REPAIRS', 'OTHER'].contains(selectedCategory)) {
      selectedCategory = 'OTHER';
    }
    bool isRecurring = item['isRecurring'] == true;
    bool isSaving = false;
    final messenger = ScaffoldMessenger.of(this.context);
    String? inlineError;

    final rawAmt = item['rawAmount']?.toString() ??
        item['amount'].toString().replaceAll(RegExp(r'[^0-9.]'), '');
    final TextEditingController amountController = TextEditingController(text: rawAmt);
    final existingDesc = item['description'] != null
        ? item['description'].toString()
        : (item['subtitle']?.toString() ?? '');
    final TextEditingController descController = TextEditingController(text: existingDesc);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [amountController, descController],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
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
                        const Row(
                          children: [
                            Icon(Icons.edit_note_rounded, color: AppColors.primary, size: 22),
                            SizedBox(width: 8),
                            Text(
                              'Edit Expense',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: isSaving ? null : () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.successLight.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Current Month (Unbilled): Editable before this month closes & bills are generated. Once billed, only Super Admin can edit.',
                              style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    const Text('Expense Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'CLEANING', child: Text('Housekeeping / Cleaning')),
                        DropdownMenuItem(value: 'ELECTRICITY', child: Text('Electricity Bill')),
                        DropdownMenuItem(value: 'WATER', child: Text('Water Supply')),
                        DropdownMenuItem(value: 'SECURITY', child: Text('Security Personnel')),
                        DropdownMenuItem(value: 'LIFT', child: Text('Lift / Elevator Service')),
                        DropdownMenuItem(value: 'AMC', child: Text('General AMC Maintenance')),
                        DropdownMenuItem(value: 'REPAIRS', child: Text('Repairs & Plumbing')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Other Miscellaneous')),
                      ],
                      onChanged: isSaving ? null : (val) {
                        if (val != null) setSheetState(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                      enabled: !isSaving,
                      decoration: InputDecoration(
                        hintText: 'e.g., Common area lighting or lift repair',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildRecurringToggleCard(
                      value: isRecurring,
                      onChanged: (val) {
                        if (!isSaving) setSheetState(() => isRecurring = val);
                      },
                      accentColor: AppColors.primary,
                      subtitle: 'Auto-renews monthly (turn off to stop repeating in future months)',
                    ),
                    if (inlineError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        inlineError!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        // Delete Button
                        OutlinedButton.icon(
                          onPressed: isSaving ? null : () async {
                            final confirm = await showDialog<bool>(
                              context: sheetCtx,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Delete Expense?'),
                                content: const Text('Are you sure you want to permanently delete this expense? This action cannot be undone.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dCtx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(dCtx, true),
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                    child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              if (!sheetCtx.mounted) return;
                              setSheetState(() {
                                isSaving = true;
                                inlineError = null;
                              });
                              try {
                                final res = await _api.delete('/admin/expenses/${item['id']}');
                                if (res.data != null && res.data['success'] == true) {
                                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Expense deleted successfully!'), backgroundColor: AppColors.success),
                                    );
                                    await _loadExpenses(monthName: _selectedMonthStr, year: _selectedYear);
                                    if (mounted) {
                                      await Provider.of<AppStateProvider>(this.context, listen: false).fetchExpenses();
                                    }
                                  }
                                } else {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() {
                                      isSaving = false;
                                      inlineError = res.data?['message']?.toString() ?? 'Failed to delete expense.';
                                    });
                                  }
                                }
                              } catch (e) {
                                String errMsg = 'Failed to delete expense.';
                                if (e is DioException && e.response?.data is Map) {
                                  errMsg = e.response?.data['message']?.toString() ?? errMsg;
                                }
                                if (sheetCtx.mounted) {
                                  setSheetState(() {
                                    isSaving = false;
                                    inlineError = errMsg;
                                  });
                                } else if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(errMsg), backgroundColor: AppColors.error),
                                  );
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                          label: const Text('Delete', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Save Button
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving ? null : () async {
                              final amt = double.tryParse(amountController.text.trim());
                              final desc = descController.text.trim();
                              if (amt == null || amt <= 0) {
                                setSheetState(() => inlineError = 'Please enter a valid amount');
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                                inlineError = null;
                              });

                              try {
                                final res = await _api.put('/admin/expenses/${item['id']}', data: {
                                  'category': selectedCategory,
                                  'amount': amt,
                                  'description': desc,
                                  'isRecurring': isRecurring,
                                });

                                if (res.data != null && res.data['success'] == true) {
                                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                  if (mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(content: Text('Expense updated successfully!'), backgroundColor: AppColors.success),
                                    );
                                    await _loadExpenses(
                                      monthName: _selectedMonthStr,
                                      year: _selectedYear,
                                    );
                                    if (mounted) {
                                      await Provider.of<AppStateProvider>(this.context, listen: false).fetchExpenses();
                                    }
                                  }
                                } else {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() {
                                      isSaving = false;
                                      inlineError = res.data?['message']?.toString() ?? 'Failed to update expense.';
                                    });
                                  }
                                }
                              } catch (e) {
                                String errMsg = 'Failed to update expense.';
                                if (e is DioException && e.response?.data is Map) {
                                  errMsg = e.response?.data['message']?.toString() ?? errMsg;
                                }
                                if (sheetCtx.mounted) {
                                  setSheetState(() {
                                    isSaving = false;
                                    inlineError = errMsg;
                                  });
                                } else if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(errMsg), backgroundColor: AppColors.error),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: isSaving
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    );
  }

  void _showAddIncomeBottomSheet({dynamic existingItem}) {
    final bool isEdit = existingItem != null;
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(this.context);
    final now = DateTime.now();
    String selectedCategory = (existingItem?['category'] ?? 'SHOP_RENT').toString().toUpperCase();
    String selectedPaymentMethod = (existingItem?['paymentMethod'] ?? 'NET_BANKING').toString().toUpperCase();
    int selectedMonth = int.tryParse(existingItem?['month']?.toString() ?? '') ?? now.month;
    int selectedYear = int.tryParse(existingItem?['year']?.toString() ?? '') ?? now.year;
    bool isRecurring = existingItem?['isRecurring'] == true;
    String? inlineError;
    final TextEditingController titleController = TextEditingController(
      text: existingItem?['title']?.toString() ?? '',
    );
    final TextEditingController amountController = TextEditingController(
      text: existingItem?['amount']?.toString() ?? '',
    );
    final TextEditingController payerController = TextEditingController(
      text: existingItem?['payerName']?.toString() ?? '',
    );
    final TextEditingController notesController = TextEditingController(
      text: existingItem?['notes']?.toString() ?? '',
    );
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [titleController, amountController, payerController, notesController],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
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
                        Expanded(
                          child: Text(
                            isEdit ? 'Edit Society Revenue' : 'Record Other Society Revenue',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const Text(
                      'Log commercial shop rent, terrace/tower lease, or community hall rent.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const Divider(height: 24),

                    // Income Category
                    const Text('Revenue Source / Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'SHOP_RENT', child: Text('Society Commercial Shop Rent')),
                        DropdownMenuItem(value: 'TERRACE_RENT', child: Text('Terrace / Mobile Tower Lease')),
                        DropdownMenuItem(value: 'COMMUNITY_HALL', child: Text('Community Hall / Space Rent')),
                        DropdownMenuItem(value: 'PARKING_RENT', child: Text('Extra Parking Slot Rent')),
                        DropdownMenuItem(value: 'ADVERTISEMENT', child: Text('Hoarding / Advertisement')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Other Miscellaneous Revenue')),
                      ],
                      onChanged: (val) {
                        if (val != null) setSheetState(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Title
                    const Text('Title / Purpose', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'e.g. Shop #1 Ground Floor Monthly Rent',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Amount & Payer Name
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              TextField(
                                controller: amountController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  hintText: '15000',
                                  prefixText: '₹ ',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Payer / Company Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              const SizedBox(height: 6),
                              TextField(
                                controller: payerController,
                                decoration: InputDecoration(
                                  hintText: 'e.g. Airtel / Patel Store',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Month & Year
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
                                isExpanded: true,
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
                                isExpanded: true,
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
                    const SizedBox(height: 14),

                    // Payment Method & Notes
                    const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedPaymentMethod,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'NET_BANKING', child: Text('Bank Transfer (NEFT/RTGS)')),
                        DropdownMenuItem(value: 'UPI', child: Text('UPI / QR Code')),
                        DropdownMenuItem(value: 'CHEQUE', child: Text('Cheque')),
                        DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                      ],
                      onChanged: (val) {
                        if (val != null) setSheetState(() => selectedPaymentMethod = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    const Text('Notes / Remarks (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Agreement renewed till 2027',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildRecurringToggleCard(
                      value: isRecurring,
                      onChanged: (val) => setSheetState(() => isRecurring = val),
                      accentColor: Colors.green,
                      subtitle: 'Auto-renews monthly (e.g. Commercial shop rent, Mobile tower lease)',
                    ),
                    if (inlineError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        inlineError!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                final double? amt = double.tryParse(amountController.text.trim());
                                if (title.isEmpty) {
                                  setSheetState(() => inlineError = 'Please enter a title');
                                  return;
                                }
                                if (amt == null || amt <= 0) {
                                  setSheetState(() => inlineError = 'Please enter a valid amount');
                                  return;
                                }

                                setSheetState(() {
                                  isSaving = true;
                                  inlineError = null;
                                });

                                final bool success = isEdit
                                    ? await state.updateIncome(
                                        existingItem['id'].toString(),
                                        title: title,
                                        amount: amt,
                                        category: selectedCategory,
                                        payerName: payerController.text.trim(),
                                        paymentMethod: selectedPaymentMethod,
                                        notes: notesController.text.trim(),
                                        isRecurring: isRecurring,
                                      )
                                    : await state.createIncome(
                                        title: title,
                                        amount: amt,
                                        category: selectedCategory,
                                        payerName: payerController.text.trim().isNotEmpty ? payerController.text.trim() : null,
                                        month: selectedMonth,
                                        year: selectedYear,
                                        paymentMethod: selectedPaymentMethod,
                                        notes: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
                                        isRecurring: isRecurring,
                                      );

                                if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        success
                                            ? (isEdit ? 'Society revenue updated!' : 'Society revenue recorded successfully!')
                                            : 'Failed to save revenue.',
                                      ),
                                      backgroundColor: success ? AppColors.success : AppColors.error,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Text(isEdit ? 'Save Revenue Changes' : 'Record Revenue', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final breakdown = _metadata['breakdown'] as List<dynamic>? ?? [];
    final totalExpenses = _metadata['totalExpenses']?.toString() ?? '₹0';
    final comparisonText = _metadata['comparisonText']?.toString() ?? '0% vs last month';
    final filterPeriod = _metadata['filterPeriod']?.toString() ?? 'This Period';
    final isTrendDown = comparisonText.contains('↓');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AdminAppBarTitle(title: 'Society Accounts'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textTertiary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Expenses'),
            Tab(text: 'Incomes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ─── TAB 1: Expenses ────────────────────────────────────────────────
          RefreshIndicator(
            onRefresh: () => _loadExpenses(monthName: _selectedMonthStr, year: _selectedYear),
            child: _isLoading && _expenses.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_isLoading && _expenses.isNotEmpty) ...[
                          const LinearProgressIndicator(
                            minHeight: 3,
                            color: AppColors.primary,
                            backgroundColor: AppColors.primaryLight,
                          ),
                          const SizedBox(height: 12),
                        ],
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
                                    value: _availableMonths.contains(_selectedMonthStr) ? _selectedMonthStr : null,
                                    hint: Text(filterPeriod, style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary)),
                                    isExpanded: true,
                                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary, size: 18),
                                    items: _availableMonths.map((m) {
                                      return DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 12.5)));
                                    }).toList(),
                                    onChanged: _isLoading
                                        ? null
                                        : (val) {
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
                                          if (item['isRecurring'] == true) ...[
                                            const SizedBox(height: 4),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.repeat, size: 11, color: AppColors.primary),
                                                  SizedBox(width: 3),
                                                  Text(
                                                    'Monthly Recurring',
                                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          item['amount'] ?? '₹0',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                        ),
                                        const SizedBox(height: 4),
                                        if (item['isEditable'] == true)
                                          InkWell(
                                            onTap: () => _showEditExpenseBottomSheet(item),
                                            borderRadius: BorderRadius.circular(6),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary.withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.edit_outlined, size: 11, color: AppColors.primary),
                                                  SizedBox(width: 3),
                                                  Text(
                                                    'Edit',
                                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                        else
                                          Tooltip(
                                            message: item['isBilled'] == true
                                                ? 'Locked: Bills already generated. Only Super Admin can edit.'
                                                : 'Locked: Closed month expense. Only Super Admin can edit.',
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.background,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.lock_outline, size: 10, color: AppColors.textTertiary),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    item['isBilled'] == true ? 'Billed' : 'Locked',
                                                    style: const TextStyle(fontSize: 9.5, color: AppColors.textTertiary, fontWeight: FontWeight.bold),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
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

          // ─── TAB 2: Incomes (Maintenance & Others) ─────────────────────────
          RefreshIndicator(
            onRefresh: () async {
              final sp = Provider.of<AppStateProvider>(context, listen: false);
              await Future.wait([
                sp.fetchIncomes(),
                sp.fetchAdminBills(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sub-tab Pill Switcher: Maintenance vs Others
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _incomeSubTab = 'Maintenance'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _incomeSubTab == 'Maintenance' ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.receipt_long_rounded,
                                    size: 15,
                                    color: _incomeSubTab == 'Maintenance' ? Colors.white : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Maintenance',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: _incomeSubTab == 'Maintenance' ? Colors.white : AppColors.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _incomeSubTab = 'Others'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _incomeSubTab == 'Others' ? AppColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.storefront_rounded,
                                    size: 15,
                                    color: _incomeSubTab == 'Others' ? Colors.white : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Others',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: _incomeSubTab == 'Others' ? Colors.white : AppColors.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SUB-TAB VIEW: Maintenance or Others
                  if (stateProvider.isAuthenticated &&
                      ((_incomeSubTab == 'Maintenance' && stateProvider.isAdminBillsLoading) ||
                          (_incomeSubTab == 'Others' && stateProvider.isIncomesLoading))) ...[
                    const LinearProgressIndicator(
                      minHeight: 3,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryLight,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_incomeSubTab == 'Maintenance')
                    _buildMaintenanceIncomeSection(stateProvider)
                  else
                    _buildOtherIncomeSection(stateProvider),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tabController.index == 0
            ? _showAddExpenseBottomSheet
            : (_incomeSubTab == 'Others'
                ? _showAddIncomeBottomSheet
                : () {
                    final router = GoRouter.maybeOf(context);
                    if (router != null) {
                      router.go('/admin/billing');
                    } else {
                      StatefulNavigationShell.maybeOf(context)?.goBranch(1);
                    }
                  }),
        backgroundColor: _tabController.index == 0
            ? AppColors.primary
            : (_incomeSubTab == 'Others' ? Colors.green[700] : AppColors.primary),
        foregroundColor: Colors.white,
        icon: Icon(_tabController.index == 0
            ? Icons.add
            : (_incomeSubTab == 'Others' ? Icons.add : Icons.receipt_long_rounded)),
        label: Text(
          _tabController.index == 0
              ? 'Add Expense'
              : (_incomeSubTab == 'Others' ? 'Record Income' : 'Manage Bills'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildMaintenanceIncomeSection(AppStateProvider stateProvider) {
    if (stateProvider.isAdminBillsLoading && stateProvider.adminBills.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final bills = stateProvider.adminBills;
    final paidBills = bills.where((b) => b['status']?.toString().toUpperCase() == 'PAID').toList();
    final double totalCollected = paidBills.fold(
      0.0,
      (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0),
    );
    final double totalBilled = bills.fold(
      0.0,
      (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0),
    );
    final double collectionRate = totalBilled > 0 ? (totalCollected / totalBilled) * 100 : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Total Maintenance Collection Meter Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E88E5).withValues(alpha: 0.25),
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
                      'Society Maintenance Revenue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${collectionRate.toStringAsFixed(0)}% Collected',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '₹${totalCollected.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}',
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Total Billed: ₹${totalBilled.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Paid Bills: ${paidBills.length}/${bills.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Paid Collections Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Maintenance Collections (${paidBills.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (paidBills.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Column(
              children: [
                Icon(Icons.receipt_long_outlined, color: AppColors.primary.withValues(alpha: 0.4), size: 48),
                const SizedBox(height: 12),
                const Text(
                  'No Maintenance Collected Yet',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Paid maintenance payments from residents will appear here automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: paidBills.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final bill = paidBills[index];
              final flat = bill['flat'];
              final flatNo = flat != null ? flat['flatNumber'] ?? 'N/A' : 'N/A';
              final wing = flat != null ? flat['wing'] ?? 'Main' : 'Main';
              final owner = flat != null ? flat['owner'] : null;
              final ownerName = (owner != null ? owner['name'] : null) ?? (flat != null ? flat['ownerName'] : null) ?? 'Flat Resident';
              final double amt = double.tryParse(bill['totalAmount']?.toString() ?? '0') ?? 0.0;

              final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
              final m = bill['month'] != null && bill['month'] >= 1 && bill['month'] <= 12
                  ? months[bill['month'] - 1]
                  : '';
              final period = m.isNotEmpty ? '$m ${bill['year'] ?? ''}' : '';

              return Container(
                padding: const EdgeInsets.all(14),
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
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.verified_rounded, color: Colors.green[700], size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Flat $flatNo ($wing)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Paid by $ownerName • $period',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Maintenance Paid',
                              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.green[800]),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+₹${amt.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildOtherIncomeSection(AppStateProvider stateProvider) {
    if (stateProvider.isIncomesLoading && stateProvider.incomes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Total Other Revenue Meter Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.2),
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
                      'Other Society Revenue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Non-Maintenance',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '₹${stateProvider.totalIncomes.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}',
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Shop rent, mobile tower lease, community hall & common space earnings',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Incomes List Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Revenue Ledger Log (${stateProvider.incomes.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (stateProvider.incomes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            alignment: Alignment.center,
            child: Column(
              children: [
                Icon(Icons.storefront_outlined, color: AppColors.primary.withValues(alpha: 0.4), size: 48),
                const SizedBox(height: 12),
                const Text(
                  'No Other Revenue Recorded',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "+ Record Income" below to add shop rent, terrace/tower lease, or community hall rent.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: stateProvider.incomes.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = stateProvider.incomes[index];
              final icon = _getIncomeIcon(item['category'] ?? '');
              final double amt = double.tryParse(item['amount']?.toString() ?? '0') ?? 0.0;
              final payer = item['payerName'] ?? 'Direct';
              final receipt = item['receiptNo'] ?? '';
              final title = item['title'] ?? 'Society Income';
              final notes = item['notes'] ?? '';

              final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
              final m = item['month'] != null && item['month'] >= 1 && item['month'] <= 12
                  ? months[item['month'] - 1]
                  : '';
              final period = m.isNotEmpty ? '$m ${item['year'] ?? ''}' : '';

              return Container(
                padding: const EdgeInsets.all(14),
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
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: Colors.green[700], size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Payer: $payer • $period',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                          if (receipt.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Receipt: $receipt',
                              style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                            ),
                          ],
                          if (notes.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              notes,
                              style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppColors.textSecondary),
                            ),
                          ],
                          if (item['isRecurring'] == true) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.repeat, size: 11, color: Colors.green[800]),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Monthly Recurring',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green[800]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '+₹${amt.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.green[700],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.only(right: 6),
                              constraints: const BoxConstraints(),
                              tooltip: 'Edit Income',
                              onPressed: () => _showAddIncomeBottomSheet(existingItem: item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              tooltip: 'Delete Income',
                              onPressed: () {
                                final messenger = ScaffoldMessenger.of(this.context);
                                final incomeId = item['id']?.toString() ?? '';
                                showDialog(
                                  context: context,
                                  builder: (ctx) {
                                    bool isDeleting = false;
                                    return StatefulBuilder(
                                      builder: (ctx, setDlgState) => AlertDialog(
                                        title: const Text('Delete Revenue Record?'),
                                        content: Text('Are you sure you want to delete "$title" (₹$amt)?'),
                                        actions: [
                                          TextButton(
                                            onPressed: isDeleting ? null : () => Navigator.pop(ctx),
                                            child: const Text('Cancel'),
                                          ),
                                          ElevatedButton(
                                            onPressed: isDeleting
                                                ? null
                                                : () async {
                                                    if (incomeId.isEmpty) {
                                                      Navigator.pop(ctx);
                                                      return;
                                                    }
                                                    setDlgState(() => isDeleting = true);
                                                    final ok = await stateProvider.deleteIncome(incomeId);
                                                    if (ctx.mounted) Navigator.pop(ctx);
                                                    if (mounted) {
                                                      messenger.showSnackBar(
                                                        SnackBar(
                                                          content: Text(ok ? 'Income record deleted!' : 'Failed to delete income record.'),
                                                          backgroundColor: ok ? AppColors.success : AppColors.error,
                                                        ),
                                                      );
                                                    }
                                                  },
                                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                            child: isDeleting
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                                  )
                                                : const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  /// Renders the monthly recurring switch card with its own Material ancestor
  /// so SwitchListTile ink splashes paint cleanly above the card background.
  Widget _buildRecurringToggleCard({
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color accentColor,
    required String subtitle,
  }) {
    return Material(
      color: value ? accentColor.withValues(alpha: 0.08) : Colors.grey[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: value ? accentColor : AppColors.border,
          width: value ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        title: Row(
          children: [
            Icon(Icons.repeat, size: 18, color: accentColor),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Repeat Every Month',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        activeThumbColor: accentColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }
}
