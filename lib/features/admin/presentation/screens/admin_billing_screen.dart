import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';
import 'package:maintain_x/features/admin/presentation/widgets/admin_building_switcher.dart';
import 'package:maintain_x/shared/widgets/auto_dispose_scope.dart';

class AdminBillingScreen extends StatefulWidget {
  const AdminBillingScreen({super.key});

  @override
  State<AdminBillingScreen> createState() => _AdminBillingScreenState();
}

class _AdminBillingScreenState extends State<AdminBillingScreen> {
  static const int _pageStep = 50;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  String _activeFilter = 'UNPAID'; // 'UNPAID' or 'ALL'
  String _selectedMonthFilter = 'ALL'; // 'ALL' or 'YYYY-M'
  String _selectedWingFilter = 'ALL'; // 'ALL' or wing name
  int _visibleLimit = _pageStep;
  Timer? _searchDebounce;

  static const List<String> _fullMonthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> _shortMonthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = Provider.of<AppStateProvider>(context, listen: false);
      state.fetchAdminBills(status: _activeFilter == 'UNPAID' ? 'UNPAID' : null);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300) {
      _loadMoreBills();
    }
  }

  void _loadMoreBills({int currentDisplayCount = 0}) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final bool hasMoreLocal = currentDisplayCount > 0
        ? currentDisplayCount > _visibleLimit
        : state.adminBills.length > _visibleLimit;

    if (hasMoreLocal) {
      setState(() {
        _visibleLimit += _pageStep;
      });
    }

    if (state.hasMoreAdminBills && !state.isLoadingMoreAdminBills && !state.isAdminBillsLoading) {
      final int remainingLocal = (currentDisplayCount > 0 ? currentDisplayCount : state.adminBills.length) - _visibleLimit;
      if (remainingLocal < _pageStep) {
        state.fetchMoreAdminBills();
      }
    }
  }

  Future<void> _fetchServerBills() async {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    if (!state.isAuthenticated || state.adminBillsPagination == null) return;

    int? month;
    int? year;
    if (_selectedMonthFilter != 'ALL') {
      final parts = _selectedMonthFilter.split('-');
      if (parts.length == 2) {
        year = int.tryParse(parts[0]);
        month = int.tryParse(parts[1]);
      }
    }

    await state.fetchAdminBills(
      month: month,
      year: year,
      status: _activeFilter == 'UNPAID' ? 'UNPAID' : null,
      wing: _selectedWingFilter == 'ALL' ? null : _selectedWingFilter,
      search: _searchQuery.trim().isEmpty ? null : _searchQuery.trim(),
    );
  }

  void _updateFilterAndReload({
    String? activeFilter,
    String? selectedMonthFilter,
    String? selectedWingFilter,
  }) {
    setState(() {
      if (activeFilter != null) _activeFilter = activeFilter;
      if (selectedMonthFilter != null) _selectedMonthFilter = selectedMonthFilter;
      if (selectedWingFilter != null) _selectedWingFilter = selectedWingFilter;
      _visibleLimit = _pageStep;
    });
    _fetchServerBills();
  }

  int _countQualifyingDefaulterFlats(
    List<dynamic> bills,
    int targetMonth,
    int targetYear,
    int thresholdMonths,
  ) {
    final int targetIdx = targetYear * 12 + targetMonth;
    final Map<String, Set<String>> unpaidPeriodsByFlat = {};
    for (final b in bills) {
      if (b is! Map) continue;
      final st = (b['status'] ?? '').toString().toUpperCase();
      if (st != 'PENDING' && st != 'OVERDUE') continue;
      final int? m = int.tryParse(b['month']?.toString() ?? '');
      final int? y = int.tryParse(b['year']?.toString() ?? '');
      if (m == null || y == null || (y * 12 + m) >= targetIdx) continue;
      final String fid = (b['flatId'] ?? b['flat']?['id'] ?? '').toString();
      if (fid.isEmpty) continue;
      unpaidPeriodsByFlat.putIfAbsent(fid, () => <String>{}).add('$y-$m');
    }
    return unpaidPeriodsByFlat.values.where((periods) => periods.length >= thresholdMonths).length;
  }

  String _resolveDefaultMaintenanceFee(AppStateProvider state) {
    final dynamic metaLast = state.adminBillingMeta?['lastMaintenanceAmount'];
    final double? parsedMetaLast = metaLast != null ? double.tryParse(metaLast.toString()) : null;
    if (parsedMetaLast != null && parsedMetaLast > 0) {
      return parsedMetaLast.toStringAsFixed(0);
    }

    int latestIdx = -1;
    for (final b in state.adminBills) {
      if (b is! Map) continue;
      final int? m = int.tryParse(b['month']?.toString() ?? '');
      final int? y = int.tryParse(b['year']?.toString() ?? '');
      final double? base = double.tryParse(b['baseAmount']?.toString() ?? '');
      if (m == null || y == null || base == null || base <= 0) continue;
      final int idx = y * 12 + m;
      if (idx > latestIdx) latestIdx = idx;
    }
    if (latestIdx >= 0) {
      final Map<double, int> freq = {};
      double? bestAmt;
      int bestCount = 0;
      for (final b in state.adminBills) {
        if (b is! Map) continue;
        final int? m = int.tryParse(b['month']?.toString() ?? '');
        final int? y = int.tryParse(b['year']?.toString() ?? '');
        if (m == null || y == null || (y * 12 + m) != latestIdx) continue;
        final double? base = double.tryParse(b['baseAmount']?.toString() ?? '');
        if (base == null || base <= 0) continue;
        final int count = (freq[base] ?? 0) + 1;
        freq[base] = count;
        if (count > bestCount) {
          bestCount = count;
          bestAmt = base;
        }
      }
      if (bestAmt != null && bestAmt > 0) {
        return bestAmt.toStringAsFixed(0);
      }
    }

    final dynamic defaultAmt = state.adminBillingMeta?['defaultMaintenanceAmount'];
    final double? parsedDefault = defaultAmt != null ? double.tryParse(defaultAmt.toString()) : null;
    if (parsedDefault != null && parsedDefault > 0) {
      return parsedDefault.toStringAsFixed(0);
    }
    return '3000';
  }

  Set<String> _extractGeneratedMonthKeys(AppStateProvider state) {
    final Set<String> generatedKeys = {};
    final dynamic metaGenerated = state.adminBillingMeta?['generatedMonths'];
    if (metaGenerated is List) {
      for (final item in metaGenerated) {
        if (item is Map) {
          final m = int.tryParse(item['month']?.toString() ?? '');
          final y = int.tryParse(item['year']?.toString() ?? '');
          if (m != null && y != null) {
            generatedKeys.add('$y-$m');
          }
        }
      }
    }
    for (final b in state.adminBills) {
      final m = int.tryParse(b['month']?.toString() ?? '');
      final y = int.tryParse(b['year']?.toString() ?? '');
      if (m != null && y != null) {
        generatedKeys.add('$y-$m');
      }
    }
    return generatedKeys;
  }

  void _showGenerateBillsDialog() {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final now = DateTime.now();
    final meta = state.adminBillingMeta;
    final int curMonth = (meta?['currentMonth'] as int?) ?? now.month;
    final int curYear = (meta?['currentYear'] as int?) ?? now.year;
    final int maxMonth = (meta?['maxBillableMonth'] as int?) ?? (curMonth == 1 ? 12 : curMonth - 1);
    final int maxYear = (meta?['maxBillableYear'] as int?) ?? (curMonth == 1 ? curYear - 1 : curYear);
    final int nextCalMonth = curMonth == 12 ? 1 : curMonth + 1;
    final int nextCalYear = curMonth == 12 ? curYear + 1 : curYear;

    final String curLabel = '${_fullMonthNames[curMonth - 1]} $curYear';
    final String maxLabel = '${_fullMonthNames[maxMonth - 1]} $maxYear';
    final String nextCalLabel = '${_fullMonthNames[nextCalMonth - 1]} $nextCalYear';

    final Set<String> generatedKeys = _extractGeneratedMonthKeys(state);

    // Allow Building Admin to select any completed past month/year (including old bills up to 10 years back)
    int minSelectableYear = maxYear - 10;
    if (minSelectableYear < 2000) minSelectableYear = 2000;
    final List<int> selectableYears = [
      for (int y = maxYear; y >= minSelectableYear; y--) y,
    ];

    int selectedYear = maxYear;
    int selectedMonth = maxMonth;
    final int maxIdx = maxYear * 12 + maxMonth;
    for (int offset = 0; offset < 24; offset++) {
      final int idx = maxIdx - offset;
      if (idx <= 0) break;
      final int y = (idx - 1) ~/ 12;
      final int m = ((idx - 1) % 12) + 1;
      if (!generatedKeys.contains('$y-$m') && y >= minSelectableYear) {
        selectedYear = y;
        selectedMonth = m;
        break;
      }
    }

    final initialFeeText = _resolveDefaultMaintenanceFee(state);
    final TextEditingController amountController = TextEditingController(text: initialFeeText);
    final TextEditingController penaltyAmountController = TextEditingController(text: '500');
    final TextEditingController penaltyNoteController = TextEditingController();

    String penaltyMode = 'NONE'; // 'NONE', 'CUSTOM', 'STRICT_3_MONTHS'
    int minUnpaidMonths = 2;

    final messenger = ScaffoldMessenger.of(this.context);
    String? inlineError;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AutoDisposeScope(
          resources: [amountController, penaltyAmountController, penaltyNoteController],
          child: StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final double previewAmt = double.tryParse(amountController.text.trim()) ?? 0;
            final int effectiveThreshold = penaltyMode == 'STRICT_3_MONTHS' ? 3 : minUnpaidMonths;
            final int qualifyingFlats = penaltyMode == 'NONE'
                ? 0
                : _countQualifyingDefaulterFlats(
                    state.adminBills,
                    selectedMonth,
                    selectedYear,
                    effectiveThreshold,
                  );
            final int maxMonthForSelectedYear = selectedYear == maxYear ? maxMonth : 12;
            if (selectedMonth > maxMonthForSelectedYear) {
              selectedMonth = maxMonthForSelectedYear;
            }
            final List<int> validMonths = List<int>.generate(maxMonthForSelectedYear, (i) => i + 1);
            final bool isSelectedGenerated = generatedKeys.contains('$selectedYear-$selectedMonth');
            final String selectedLabel = '${_fullMonthNames[selectedMonth - 1]} $selectedYear';

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.receipt_long, color: AppColors.primary, size: 26),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Generate Bills',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                        ),
                        child: Text(
                          'Select any completed month & year up to $maxLabel (including old bills). $curLabel bills unlock in $nextCalLabel.',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        '1. Select Month',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: KeyedSubtree(
                              key: const Key('bill_month_dropdown'),
                              child: DropdownButtonFormField<int>(
                                key: ValueKey('bill_month_${selectedYear}_$selectedMonth'),
                                initialValue: selectedMonth,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Month',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                items: validMonths.map((m) {
                                  final generated = generatedKeys.contains('$selectedYear-$m');
                                  return DropdownMenuItem<int>(
                                    value: m,
                                    child: Text(
                                      generated ? '${_fullMonthNames[m - 1]} (Done)' : _fullMonthNames[m - 1],
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setDialogState(() {
                                      selectedMonth = val;
                                      inlineError = null;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<int>(
                              key: const Key('bill_year_dropdown'),
                              initialValue: selectedYear,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Year',
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              items: selectableYears.map((y) {
                                return DropdownMenuItem<int>(
                                  value: y,
                                  child: Text(y.toString()),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() {
                                    selectedYear = val;
                                    final int cap = selectedYear == maxYear ? maxMonth : 12;
                                    if (selectedMonth > cap) {
                                      selectedMonth = cap;
                                    }
                                    inlineError = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelectedGenerated ? AppColors.successLight : AppColors.primaryLight.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelectedGenerated
                                ? AppColors.success.withValues(alpha: 0.35)
                                : AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelectedGenerated ? Icons.check_circle : Icons.event_available_rounded,
                              color: isSelectedGenerated ? AppColors.success : AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isSelectedGenerated
                                    ? '$selectedLabel bills are already generated.'
                                    : '$selectedLabel is available to generate.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isSelectedGenerated ? AppColors.success : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isSelectedGenerated ? Colors.white : AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isSelectedGenerated ? 'Already Generated' : 'Ready',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isSelectedGenerated ? AppColors.success : AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '2. Monthly Fee per Flat (₹)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: amountController,
                        enabled: !isSelectedGenerated,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: 'e.g. 3000',
                          prefixText: '₹ ',
                          prefixStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          title: const Text(
                            'View Standard Bill Split (Optional)',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  _buildBreakdownLine('Maintenance Charges (60%)', (previewAmt * 0.60).round()),
                                  _buildBreakdownLine('Repairs Fund (15%)', (previewAmt * 0.15).round()),
                                  _buildBreakdownLine('4-Wheeler Parking (15%)', (previewAmt * 0.15).round()),
                                  _buildBreakdownLine('Sinking Fund (5%)', (previewAmt * 0.05).round()),
                                  _buildBreakdownLine('2-Wheeler Parking (5%)', (previewAmt * 0.05).round()),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '3. Defaulter Penalty Rule (Optional)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Apply society late penalty to flats with prior unpaid bills, or keep zero penalty.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            key: const Key('penalty_mode_none'),
                            label: const Text('No Penalty', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            selected: penaltyMode == 'NONE',
                            onSelected: isSelectedGenerated
                                ? null
                                : (_) => setDialogState(() {
                                      penaltyMode = 'NONE';
                                      inlineError = null;
                                    }),
                          ),
                          ChoiceChip(
                            key: const Key('penalty_mode_custom'),
                            label: const Text('Custom (1–3 Mo)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            selected: penaltyMode == 'CUSTOM',
                            onSelected: isSelectedGenerated
                                ? null
                                : (_) => setDialogState(() {
                                      penaltyMode = 'CUSTOM';
                                      inlineError = null;
                                    }),
                          ),
                          ChoiceChip(
                            key: const Key('penalty_mode_strict_3'),
                            label: const Text('Strict 3+ Months', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            selected: penaltyMode == 'STRICT_3_MONTHS',
                            onSelected: isSelectedGenerated
                                ? null
                                : (_) => setDialogState(() {
                                      penaltyMode = 'STRICT_3_MONTHS';
                                      inlineError = null;
                                    }),
                          ),
                        ],
                      ),
                      if (penaltyMode == 'CUSTOM') ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Minimum Unpaid Prior Months:',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: [1, 2, 3].map((monthsCount) {
                            return ChoiceChip(
                              key: Key('penalty_min_months_$monthsCount'),
                              label: Text(
                                '$monthsCount+ Month${monthsCount > 1 ? 's' : ''}',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                              ),
                              selected: minUnpaidMonths == monthsCount,
                              onSelected: isSelectedGenerated
                                  ? null
                                  : (_) => setDialogState(() => minUnpaidMonths = monthsCount),
                            );
                          }).toList(),
                        ),
                      ],
                      if (penaltyMode != 'NONE') ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '$qualifyingFlats flat(s) match $effectiveThreshold+ unpaid prior month(s) before $selectedLabel.',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('defaulter_penalty_amount_field'),
                          controller: penaltyAmountController,
                          enabled: !isSelectedGenerated,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Defaulter Penalty Amount (₹)',
                            hintText: 'e.g. 500',
                            prefixText: '₹ ',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('defaulter_penalty_note_field'),
                          controller: penaltyNoteController,
                          enabled: !isSelectedGenerated,
                          decoration: InputDecoration(
                            labelText: 'Penalty Reason / Note (Shown on Bill)',
                            hintText: 'e.g. Late Payment Penalty - Overdue 3+ Months',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                      if (inlineError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          inlineError!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSelectedGenerated
                      ? null
                      : () async {
                          final double? amt = double.tryParse(amountController.text.trim());
                          if (amt == null || amt <= 0) {
                            setDialogState(() => inlineError = 'Please enter a valid monthly fee amount.');
                            return;
                          }
                          double penaltyAmt = 0;
                          if (penaltyMode != 'NONE') {
                            penaltyAmt = double.tryParse(penaltyAmountController.text.trim()) ?? 0;
                            if (penaltyAmt <= 0) {
                              setDialogState(() => inlineError = 'Please enter a valid defaulter penalty amount.');
                              return;
                            }
                          }
                          final int m = selectedMonth;
                          final int y = selectedYear;
                          final String selectedPenaltyMode = penaltyMode;
                          final int selectedThreshold = selectedPenaltyMode == 'STRICT_3_MONTHS' ? 3 : minUnpaidMonths;
                          final String penaltyNote = penaltyNoteController.text.trim();
                          Navigator.pop(dialogCtx);

                          BuildContext? loaderCtx;
                          showDialog(
                            context: this.context,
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
                            success = await state.generateMonthlyMaintenanceBills(
                              m,
                              y,
                              amt,
                              penaltyMode: selectedPenaltyMode,
                              minUnpaidMonths: selectedThreshold,
                              defaulterPenaltyAmount: penaltyAmt,
                              defaulterPenaltyNote: penaltyNote,
                            );
                          } catch (e) {
                            debugPrint('[GENERATE BILLS ERROR] $e');
                          } finally {
                            if (loaderCtx != null && loaderCtx!.mounted) {
                              Navigator.of(loaderCtx!).pop();
                            } else if (mounted) {
                              Navigator.of(this.context, rootNavigator: true).pop();
                            }
                          }

                          if (mounted) {
                            final msg = state.lastBillActionMessage.isNotEmpty
                                ? state.lastBillActionMessage
                                : (success
                                    ? 'Bills generated for ${_fullMonthNames[m - 1]} $y!'
                                    : 'Failed to generate bills.');
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
                                backgroundColor: success ? AppColors.success : AppColors.error,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'Generate for All Flats',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
        );
      },
    );
  }

  Widget _buildBreakdownLine(String label, int amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text('₹$amount', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  void _showAdjustBillBottomSheet(dynamic bill) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final ownerName = bill['flat']?['owner']?['name'] ?? bill['flat']?['ownerName'] ?? 'Flat Owner';
    final messenger = ScaffoldMessenger.of(this.context);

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
    final fineNoteCtrl = TextEditingController();
    final deductionCtrl = TextEditingController(text: initDeduction > 0 ? initDeduction.toStringAsFixed(0) : '');
    final deductionReasonCtrl = TextEditingController(text: initDeductionReason);
    final lateFeeCtrl = TextEditingController(text: initLateFee > 0 ? initLateFee.toStringAsFixed(0) : '');

    String? adjustError;
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return AutoDisposeScope(
          resources: [
            baseCtrl,
            fineCtrl,
            fineReasonCtrl,
            fineNoteCtrl,
            deductionCtrl,
            deductionReasonCtrl,
            lateFeeCtrl,
          ],
          child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final b = double.tryParse(baseCtrl.text.trim()) ?? 0.0;
            final f = double.tryParse(fineCtrl.text.trim()) ?? 0.0;
            final d = double.tryParse(deductionCtrl.text.trim()) ?? 0.0;
            final l = double.tryParse(lateFeeCtrl.text.trim()) ?? 0.0;
            final netTotal = (b + l + f) - d;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Adjust Bill • Flat $flatNo',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                ownerName,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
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
                              const Expanded(
                                child: Text(
                                  'Adjusted Total Bill:',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                    const Row(
                      children: [
                        Icon(Icons.remove_circle_outline, size: 16, color: AppColors.success),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Deduction / Concession (Discount)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.success),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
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
                        const Expanded(
                          child: Text(
                            'Fine / Penalty (Edit or Remove)',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.error),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (initFine > 0)
                          TextButton.icon(
                            key: const Key('adjust_remove_fine_button'),
                            onPressed: isSubmitting
                                ? null
                                : () {
                                    Navigator.pop(sheetCtx);
                                    _showRemoveFineDialog(bill);
                                  },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.delete_outline, size: 14),
                            label: const Text('Remove Fine', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        SizedBox(
                          width: 110,
                          child: TextField(
                            key: const Key('adjust_fine_amount_field'),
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
                            key: const Key('adjust_fine_reason_field'),
                            controller: fineReasonCtrl,
                            decoration: InputDecoration(
                              hintText: 'Fine label / reason on bill',
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (initFine > 0 || (double.tryParse(fineCtrl.text.trim()) ?? 0) > 0) ...[
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('adjust_fine_note_field'),
                        controller: fineNoteCtrl,
                        decoration: InputDecoration(
                          labelText: initFine > 0
                              ? 'Admin Note (Required when editing/removing fine)'
                              : 'Admin Note (Optional)',
                          hintText: 'e.g. Waived after arrears paid / revised amount',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    if (adjustError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        adjustError!,
                        style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 22),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final double? baseAmt = double.tryParse(baseCtrl.text.trim());
                                if (baseAmt == null || baseAmt < 0) {
                                  setSheetState(() => adjustError = 'Please enter a valid non-negative base amount.');
                                  return;
                                }

                                final double fineAmt = double.tryParse(fineCtrl.text.trim()) ?? 0.0;
                                final String fineReason = fineReasonCtrl.text.trim();
                                final String fineNote = fineNoteCtrl.text.trim();
                                final double deductionAmt = double.tryParse(deductionCtrl.text.trim()) ?? 0.0;
                                final String deductionReason = deductionReasonCtrl.text.trim();
                                final double lateFeeAmt = double.tryParse(lateFeeCtrl.text.trim()) ?? 0.0;

                                final bool isEditingOrRemovingExistingFine =
                                    initFine > 0 && (fineAmt != initFine || fineReason != initFineReason);
                                if (isEditingOrRemovingExistingFine && fineNote.length < 3) {
                                  setSheetState(() => adjustError = 'Please enter a note (min 3 characters) explaining why the fine was edited or removed.');
                                  return;
                                }

                                setSheetState(() {
                                  isSubmitting = true;
                                  adjustError = null;
                                });

                                final success = await state.adjustBill(
                                  bill['id'].toString(),
                                  baseAmount: baseAmt,
                                  fineAmount: fineAmt,
                                  fineReason: fineReason,
                                  removeFine: initFine > 0 && fineAmt == 0,
                                  fineNote: fineNote,
                                  deductionAmount: deductionAmt,
                                  deductionReason: deductionReason,
                                  lateFee: lateFeeAmt,
                                );

                                if (sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                }
                                if (mounted) {
                                  final msg = state.lastBillActionMessage.isNotEmpty
                                      ? state.lastBillActionMessage
                                      : (success ? 'Bill for Flat $flatNo adjusted successfully!' : 'Failed to adjust bill.');
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: success ? AppColors.success : AppColors.error,
                                    ),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Save Adjustments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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

  void _showRemoveFineDialog(dynamic bill) {
    final state = Provider.of<AppStateProvider>(context, listen: false);
    final flatNo = bill['flat']?['flatNumber'] ?? 'N/A';
    final double currentFine = double.tryParse(bill['fineAmount']?.toString() ?? '0') ?? 0.0;
    final String fineReason = bill['fineReason']?.toString() ?? '';
    final TextEditingController noteCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(this.context);
    String? noteError;
    bool isRemoving = false;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AutoDisposeScope(
          resources: [noteCtrl],
          child: StatefulBuilder(
            builder: (dialogCtx, setDlgState) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                'Remove Fine • Flat $flatNo',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Current Fine: ₹${currentFine.toStringAsFixed(0)}${fineReason.isNotEmpty ? " ($fineReason)" : ""}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Mandatory Removal Note *',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const Key('remove_fine_note_field'),
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'e.g. Owner paid dues in office, penalty waived',
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (noteError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      noteError!,
                      style: const TextStyle(color: AppColors.error, fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isRemoving ? null : () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  key: const Key('confirm_remove_fine_button'),
                  onPressed: isRemoving
                      ? null
                      : () async {
                          final note = noteCtrl.text.trim();
                          if (note.length < 3) {
                            setDlgState(() => noteError = 'Please enter a note (min 3 characters) to remove the fine.');
                            return;
                          }
                          setDlgState(() {
                            isRemoving = true;
                            noteError = null;
                          });
                          final ok = await state.adjustBill(
                            bill['id'].toString(),
                            removeFine: true,
                            fineNote: note,
                          );
                          if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                          if (mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Fine removed for Flat $flatNo with audit note!'
                                      : (state.lastBillActionMessage.isNotEmpty
                                          ? state.lastBillActionMessage
                                          : 'Failed to remove fine.'),
                                ),
                                backgroundColor: ok ? AppColors.success : AppColors.error,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                  child: isRemoving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Remove Fine'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAuditTransitionBadge(Map<String, dynamic> log) {
    final String entryType = (log['entryType'] ?? '').toString().toUpperCase();
    if (entryType == 'FINE_REMOVED' || entryType == 'FINE_EDITED' || entryType == 'FINE_IMPOSED' || entryType == 'PENALTY_APPLIED') {
      final num prevFine = num.tryParse(log['previousFine']?.toString() ?? '0') ?? 0;
      final num newFine = num.tryParse(log['newFine']?.toString() ?? '0') ?? 0;
      final Color badgeColor = entryType == 'FINE_REMOVED'
          ? AppColors.success
          : (entryType == 'FINE_EDITED' ? AppColors.warning : AppColors.error);
      final Color badgeBg = entryType == 'FINE_REMOVED'
          ? AppColors.successLight
          : (entryType == 'FINE_EDITED' ? AppColors.warningLight : AppColors.errorLight);
      final String label = entryType == 'FINE_REMOVED'
          ? 'FINE REMOVED (₹${prevFine.toStringAsFixed(0)} → ₹0)'
          : entryType == 'FINE_EDITED'
              ? 'FINE EDITED (₹${prevFine.toStringAsFixed(0)} → ₹${newFine.toStringAsFixed(0)})'
              : 'PENALTY (₹${newFine.toStringAsFixed(0)})';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(4)),
        child: Text(
          label,
          style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: badgeColor),
        ),
      );
    }

    final prev = log['previousStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
    final next = log['newStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
    final isPaid = next == 'PAID';
    return Row(
      mainAxisSize: MainAxisSize.min,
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
        return AutoDisposeScope(
          resources: [reasonController],
          child: StatefulBuilder(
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
                              Expanded(
                                child: Text(
                                  'Flat $flatNo ($wing)',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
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
                        const Expanded(
                          child: Text(
                            'Mandatory Reason *',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Characters: ${text.length} (min 3 required)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: text.length >= 3 ? AppColors.success : AppColors.textTertiary,
                            ),
                            overflow: TextOverflow.ellipsis,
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
                            final messenger = ScaffoldMessenger.of(this.context);
                            final success = await state.updateBillStatus(
                              bill['id'].toString(),
                              targetStatus,
                              reason: trimmed,
                              previousStatus: previousStatus,
                              flatNumber: flatNo,
                              wing: wing,
                              ownerName: ownerName,
                            );

                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }

                            if (mounted) {
                              messenger.showSnackBar(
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
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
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
        ),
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
                                      _buildAuditTransitionBadge(log),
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Society Status Change Audit Logs',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'All bill modifications across flats (${allLogs.length})',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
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
                                      Expanded(
                                        child: Text(
                                          'Flat $flatNo ($wing)',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: AppColors.textPrimary),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _buildAuditTransitionBadge(log),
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
    final wing = flat != null ? flat['wing'] ?? 'Main' : 'Main';
    final ownerName = (flat != null ? (flat['owner']?['name'] ?? flat['ownerName']) : null)?.toString() ?? 'Resident';
    final billNo = bill['billNo'] ?? bill['billNumber'] ?? bill['id']?.toString() ?? '124\\23-24';
    final rawBillDate = bill['billDate']?.toString() ?? '';
    final rawDueDate = bill['dueDate']?.toString() ?? '';
    final billDate = rawBillDate.isNotEmpty ? rawBillDate.split('T').first : 'N/A';
    final dueDate = rawDueDate.isNotEmpty ? rawDueDate.split('T').first : 'N/A';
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
          'particulars': it['particulars'] ?? it['head'] ?? it['label'] ?? '',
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
    final allBills = stateProvider.adminBills;
    final pagination = stateProvider.adminBillsPagination;
    final bool isServerPaginated = pagination != null;

    // Collect distinct months present in billingMeta and loaded bills (newest first)
    final Map<String, Map<String, int>> billMonthsMap = {};
    final dynamic metaMonthsRaw = stateProvider.adminBillingMeta?['generatedMonths'];
    if (metaMonthsRaw is List) {
      for (final item in metaMonthsRaw) {
        if (item is Map) {
          final int? m = int.tryParse(item['month']?.toString() ?? '');
          final int? y = int.tryParse(item['year']?.toString() ?? '');
          if (m != null && y != null && m >= 1 && m <= 12) {
            billMonthsMap['$y-$m'] = {'month': m, 'year': y};
          }
        }
      }
    }
    for (final b in allBills) {
      final int? m = int.tryParse(b['month']?.toString() ?? '');
      final int? y = int.tryParse(b['year']?.toString() ?? '');
      if (m != null && y != null && m >= 1 && m <= 12) {
        billMonthsMap['$y-$m'] = {'month': m, 'year': y};
      }
    }
    final monthEntries = billMonthsMap.entries.toList()
      ..sort((a, b) => (b.value['year']! * 12 + b.value['month']!) - (a.value['year']! * 12 + a.value['month']!));

    final String activeMonthKey =
        (_selectedMonthFilter != 'ALL' && !billMonthsMap.containsKey(_selectedMonthFilter))
            ? 'ALL'
            : _selectedMonthFilter;

    // 1. Apply month filter first
    final List<dynamic> bills = activeMonthKey == 'ALL'
        ? allBills
        : allBills.where((b) => '${b['year']}-${b['month']}' == activeMonthKey).toList();

    // Collect distinct wings across billingMeta & loaded bills (sorted alphabetically)
    final Set<String> allBuildingWingsSet = {};
    for (final w in stateProvider.adminAvailableWings) {
      allBuildingWingsSet.add(w);
    }
    for (final b in allBills) {
      final rawWing = (b['flat']?['wing'] ?? '').toString().trim();
      if (rawWing.isNotEmpty) {
        allBuildingWingsSet.add(rawWing);
      }
    }
    final List<String> sortedBuildingWings = allBuildingWingsSet.toList()..sort();
    final bool hasBuildingWings = sortedBuildingWings.length > 1;
    final String activeWingFilter =
        (hasBuildingWings && _selectedWingFilter != 'ALL' && sortedBuildingWings.contains(_selectedWingFilter))
            ? _selectedWingFilter
            : 'ALL';

    // 2. Wing-wise stats processing (prefer full-dataset wingSummary when paginated)
    final List<Widget> wingCollectionWidgets = [];
    final serverWingSummary = stateProvider.adminWingSummary;
    if (isServerPaginated && serverWingSummary.isNotEmpty) {
      for (final rawEntry in serverWingSummary) {
        if (rawEntry is! Map) continue;
        final String wing = (rawEntry['wing'] ?? 'Main').toString();
        final double billed = double.tryParse(rawEntry['billed']?.toString() ?? '0') ?? 0.0;
        final double collected = double.tryParse(rawEntry['collected']?.toString() ?? '0') ?? 0.0;
        final double progress = billed > 0 ? collected / billed : 0.0;
        final bool isWingSelected = activeWingFilter == wing;

        wingCollectionWidgets.add(
          GestureDetector(
            onTap: () => _updateFilterAndReload(selectedWingFilter: isWingSelected ? 'ALL' : wing),
            child: Container(
              width: 170,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isWingSelected ? AppColors.primaryLight.withValues(alpha: 0.4) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isWingSelected ? AppColors.primary : AppColors.border,
                  width: isWingSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Wing $wing',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${(progress * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.success),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.isFinite ? progress : 0.0,
                      backgroundColor: AppColors.background,
                      color: AppColors.primary,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${collected.toStringAsFixed(0)} / ₹${billed.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } else {
      final Map<String, List<dynamic>> billsByWing = {};
      for (var b in bills) {
        final String wing = (b['flat']?['wing'] ?? 'Main').toString().trim();
        billsByWing.putIfAbsent(wing.isEmpty ? 'Main' : wing, () => []).add(b);
      }

      if (billsByWing.length > 1) {
        billsByWing.forEach((wing, wingBills) {
          final double billed = wingBills.fold(0.0, (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0));
          final double collected = wingBills
              .where((b) => b['status']?.toString().toUpperCase() == 'PAID')
              .fold(0.0, (sum, b) => sum + (double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0));

          final double progress = billed > 0 ? collected / billed : 0.0;
          final bool isWingSelected = activeWingFilter == wing;

          wingCollectionWidgets.add(
            GestureDetector(
              onTap: () => _updateFilterAndReload(selectedWingFilter: isWingSelected ? 'ALL' : wing),
              child: Container(
                width: 170,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isWingSelected ? AppColors.primaryLight.withValues(alpha: 0.4) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isWingSelected ? AppColors.primary : AppColors.border,
                    width: isWingSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Wing $wing',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.success),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.isFinite ? progress : 0.0,
                        backgroundColor: AppColors.background,
                        color: AppColors.primary,
                        minHeight: 7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${collected.toStringAsFixed(0)} / ₹${billed.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        });
      }
    }

    // 3. Apply Wing filter for active list & status counts
    final List<dynamic> wingFilteredBills = activeWingFilter == 'ALL'
        ? bills
        : bills.where((b) {
            final w = (b['flat']?['wing'] ?? 'Main').toString().trim();
            return (w.isEmpty ? 'Main' : w) == activeWingFilter;
          }).toList();

    // Summary totals for the active month & wing selection
    double totalPendingAmt = 0.0;
    double totalCollectedAmt = 0.0;
    int paidCount = 0;
    int unpaidCount = 0;
    int allScopeCount = wingFilteredBills.length;

    final serverSummary = stateProvider.adminBillsSummary;
    if (isServerPaginated && serverSummary != null) {
      paidCount = int.tryParse(serverSummary['paid']?.toString() ?? '') ?? 0;
      final int pendingCnt = int.tryParse(serverSummary['pending']?.toString() ?? '') ?? 0;
      final int overdueCnt = int.tryParse(serverSummary['overdue']?.toString() ?? '') ?? 0;
      unpaidCount = pendingCnt + overdueCnt;
      totalCollectedAmt = double.tryParse(serverSummary['collectedAmount']?.toString() ?? '0') ?? 0.0;
      final double totalBilledAmt = double.tryParse(serverSummary['totalBilledAmount']?.toString() ?? '0') ?? 0.0;
      totalPendingAmt = (totalBilledAmt - totalCollectedAmt) > 0 ? (totalBilledAmt - totalCollectedAmt) : 0.0;
      allScopeCount = int.tryParse(serverSummary['total']?.toString() ?? '') ?? (paidCount + unpaidCount);
    } else {
      for (final b in wingFilteredBills) {
        final double amt = double.tryParse(b['totalAmount']?.toString() ?? '0') ?? 0.0;
        final String s = b['status']?.toString().toUpperCase() ?? 'PENDING';
        if (s == 'PAID') {
          paidCount++;
          totalCollectedAmt += amt;
        } else {
          unpaidCount++;
          totalPendingAmt += amt;
        }
      }
    }

    // 4. Status filter processing
    final List<dynamic> filteredByStatus = wingFilteredBills.where((b) {
      if (_activeFilter == 'UNPAID') {
        final status = b['status']?.toString().toUpperCase();
        return status == 'PENDING' || status == 'OVERDUE';
      }
      return true; // 'ALL'
    }).toList();

    // 5. Search filter
    final displayBills = filteredByStatus.where((b) {
      final flatNo = b['flat']?['flatNumber']?.toString().toLowerCase() ?? '';
      final wing = b['flat']?['wing']?.toString().toLowerCase() ?? '';
      final ownerName = (b['flat']?['owner']?['name'] ?? b['flat']?['ownerName'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return flatNo.contains(query) || ownerName.contains(query) || wing.contains(query);
    }).toList();

    // 6. Client-side slice + server pagination indicators
    final List<dynamic> visibleBills = displayBills.length > _visibleLimit
        ? displayBills.sublist(0, _visibleLimit)
        : displayBills;
    final bool hasMoreLocal = displayBills.length > visibleBills.length;
    final bool hasMoreServer = isServerPaginated && stateProvider.hasMoreAdminBills;
    final bool hasMoreAny = hasMoreLocal || hasMoreServer;
    final int totalMatchingCount = isServerPaginated
        ? (int.tryParse(pagination['totalRecords']?.toString() ?? '') ?? displayBills.length)
        : displayBills.length;

    final bool isMultiMonthAll = monthEntries.length > 1 && activeMonthKey == 'ALL';
    final String unitLabel = isMultiMonthAll ? 'Bill' : 'Flat';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AdminAppBarTitle(title: 'Maintenance & Billing'),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_history_rounded, color: AppColors.primary),
            tooltip: 'All Status Change Logs',
            onPressed: _showAllAuditLogsBottomSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          if (stateProvider.isAuthenticated && stateProvider.isAdminBillsLoading)
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() => _visibleLimit = _pageStep);
                if (isServerPaginated && stateProvider.isAuthenticated) {
                  await _fetchServerBills();
                } else {
                  await stateProvider.fetchAdminBills();
                }
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
              // Section 1: Clear 2-Card Summary for Elderly Admins
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pending Dues',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${totalPendingAmt.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.error),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$unpaidCount $unitLabel${unpaidCount == 1 ? '' : 's'} Unpaid',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Collected',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${totalCollectedAmt.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.success),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$paidCount $unitLabel${paidCount == 1 ? '' : 's'} Paid',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Optional Wing-wise breakdown when building has multiple wings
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
                const SizedBox(height: 18),
              ],

              // Month Filter Chips (only when bills span multiple months)
              if (monthEntries.length > 1) ...[
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('All Months', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          selected: activeMonthKey == 'ALL',
                          onSelected: (_) => _updateFilterAndReload(selectedMonthFilter: 'ALL'),
                          selectedColor: AppColors.primaryLight,
                          labelStyle: TextStyle(
                            color: activeMonthKey == 'ALL' ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      ...monthEntries.map((entry) {
                        final int m = entry.value['month']!;
                        final int y = entry.value['year']!;
                        final bool isSelected = activeMonthKey == entry.key;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${_shortMonthNames[m - 1]} $y',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            selected: isSelected,
                            onSelected: (_) => _updateFilterAndReload(selectedMonthFilter: entry.key),
                            selectedColor: AppColors.primaryLight,
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.primary : AppColors.textSecondary,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Wing Filter Chips (shown only when building has multiple wings)
              if (hasBuildingWings) ...[
                SizedBox(
                  key: const Key('billing_wing_filter_bar'),
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: const Key('billing_wing_filter_ALL'),
                          label: const Text('All Wings', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                          selected: activeWingFilter == 'ALL',
                          onSelected: (_) => _updateFilterAndReload(selectedWingFilter: 'ALL'),
                          selectedColor: AppColors.primaryLight,
                          labelStyle: TextStyle(
                            color: activeWingFilter == 'ALL' ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      ...sortedBuildingWings.map((wing) {
                        final bool isSelected = activeWingFilter == wing;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key('billing_wing_filter_$wing'),
                            label: Text(
                              'Wing $wing',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            selected: isSelected,
                            onSelected: (_) => _updateFilterAndReload(
                              selectedWingFilter: isSelected ? 'ALL' : wing,
                            ),
                            selectedColor: AppColors.primaryLight,
                            labelStyle: TextStyle(
                              color: isSelected ? AppColors.primary : AppColors.textSecondary,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Filter Toggle
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => _updateFilterAndReload(activeFilter: 'UNPAID'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _activeFilter == 'UNPAID' ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Unpaid ($unpaidCount)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: _activeFilter == 'UNPAID' ? Colors.white : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _updateFilterAndReload(activeFilter: 'ALL'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _activeFilter == 'ALL' ? AppColors.primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'All ($allScopeCount)',
                              style: TextStyle(
                                fontSize: 12.5,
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 14.5),
                  decoration: const InputDecoration(
                    hintText: 'Search by Flat No. or Owner Name...',
                    hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 14),
                    icon: Icon(Icons.search, color: AppColors.textSecondary, size: 22),
                    border: InputBorder.none,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim();
                      _visibleLimit = _pageStep;
                    });
                    if (isServerPaginated && stateProvider.isAuthenticated) {
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(const Duration(milliseconds: 350), _fetchServerBills);
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
              if (visibleBills.isNotEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Showing ${visibleBills.length} of $totalMatchingCount bills',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (hasMoreAny)
                      InkWell(
                        key: const Key('admin_billing_top_load_more_btn'),
                        onTap: stateProvider.isLoadingMoreAdminBills
                            ? null
                            : () => _loadMoreBills(currentDisplayCount: displayBills.length),
                        child: Text(
                          stateProvider.isLoadingMoreAdminBills ? 'Loading...' : 'Load +$_pageStep',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),

                  // Bills Empty State vs Virtualized SliverList
                  if (visibleBills.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      sliver: SliverToBoxAdapter(
                        child: Container(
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
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.builder(
                        itemCount: visibleBills.length,
                        itemBuilder: (context, index) {
                          final bill = visibleBills[index];
                          final flat = bill['flat'];
                          final owner = flat != null ? flat['owner'] : null;
                          final flatNo = flat != null ? flat['flatNumber'] ?? 'N/A' : 'N/A';
                          final wing = flat != null ? flat['wing'] ?? 'Main' : 'Main';
                          final floor = flat != null ? flat['floor']?.toString() ?? '' : '';
                          final ownerName = (owner != null ? owner['name'] : null) ?? (flat != null ? flat['ownerName'] : null) ?? 'No Owner';
                          final phone = (owner != null ? owner['phone'] : null) ?? (flat != null ? flat['ownerPhone'] : null) ?? '';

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
                          final billLogs = stateProvider.getLogsForBill(
                            bill['id']?.toString() ?? '',
                            billHint: bill is Map<String, dynamic> ? bill : Map<String, dynamic>.from(bill as Map),
                          );

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GestureDetector(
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
                                if (fineAmount > 0) ...[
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
                                  if (!isPaid) ...[
                                    InkWell(
                                      onTap: () => _showAdjustBillBottomSheet(bill),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
                                        ),
                                        child: const Text(
                                          'Edit Fine',
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => _showRemoveFineDialog(bill),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
                                        ),
                                        child: const Text(
                                          'Remove Fine',
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.error),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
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
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  // View Statutory Bill preview
                                  Tooltip(
                                    message: 'View Official Bill',
                                    child: InkWell(
                                      onTap: () => _showStatutoryBillPreview(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.visibility_outlined, color: AppColors.primary, size: 16),
                                            SizedBox(width: 4),
                                            Text('View', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  // WhatsApp Reminder (1-tap copy)
                                  Tooltip(
                                    message: 'Copy WhatsApp Reminder',
                                    child: InkWell(
                                      onTap: () => _copyWhatsAppReminder(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: AppColors.successLight.withValues(alpha: 0.5),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.chat_outlined, color: AppColors.success, size: 16),
                                            SizedBox(width: 4),
                                            Text('Remind', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.success)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Audit Logs (History)
                                  Tooltip(
                                    message: 'Status Audit Logs (${billLogs.length})',
                                    child: InkWell(
                                      onTap: () => _showBillAuditLogsBottomSheet(bill),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.history_rounded, color: AppColors.primary, size: 16),
                                            const SizedBox(width: 4),
                                            Text(
                                              billLogs.isNotEmpty ? 'Logs (${billLogs.length})' : 'Logs',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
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
                  ),
                );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      sliver: SliverToBoxAdapter(
                        child: hasMoreAny
                            ? SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  key: const Key('admin_billing_load_more_btn'),
                                  onPressed: stateProvider.isLoadingMoreAdminBills
                                      ? null
                                      : () => _loadMoreBills(currentDisplayCount: displayBills.length),
                                  icon: stateProvider.isLoadingMoreAdminBills
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.expand_more_rounded),
                                  label: Text(
                                    stateProvider.isLoadingMoreAdminBills
                                        ? 'Loading more bills...'
                                        : 'Load More Bills (${visibleBills.length} / $totalMatchingCount)',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(color: AppColors.primary),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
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
