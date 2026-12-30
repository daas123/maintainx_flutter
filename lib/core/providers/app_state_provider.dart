import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/models/society_event.dart';
import 'package:maintain_x/models/committee_member.dart';
import 'package:maintain_x/core/network/api_service.dart';
import 'package:maintain_x/core/network/auth_service.dart';
import 'package:maintain_x/core/network/dashboard_service.dart';
import 'package:maintain_x/core/network/notice_service.dart';
import 'package:maintain_x/core/network/expense_service.dart';
import 'package:maintain_x/core/network/payment_service.dart';
import 'package:maintain_x/core/network/rule_service.dart';
import 'package:maintain_x/core/network/bill_service.dart';
import 'package:maintain_x/core/network/help_service.dart';
import 'package:maintain_x/core/network/committee_service.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';

class AppStateProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();
  final DashboardService _dashboardService = DashboardService();
  final NoticeService _noticeService = NoticeService();
  final ExpenseService _expenseService = ExpenseService();
  final PaymentService _paymentService = PaymentService();
  final RuleService _ruleService = RuleService();
  final BillService _billService = BillService();
  final HelpService _helpService = HelpService();
  final CommitteeService _committeeService = CommitteeService();

  // Dynamic state management variables
  Map<String, dynamic>? _dashboardData;
  Map<String, dynamic>? get dashboardData => _dashboardData;
  
  bool _isDashboardLoading = false;
  bool get isDashboardLoading => _isDashboardLoading;

  List<String> _rules = [];
  List<String> get rules => _rules;
  List<dynamic> _rawRules = [];
  List<dynamic> get rawRules => _rawRules;
  bool _isRulesLoading = false;
  bool get isRulesLoading => _isRulesLoading;

  List<NoticeItem> _notices = [];
  List<NoticeItem> get notices => _notices;
  List<dynamic> _rawNotices = [];
  List<dynamic> get rawNotices => _rawNotices;
  bool _isNoticesLoading = false;
  bool get isNoticesLoading => _isNoticesLoading;

  List<ExpenseItem> _expenses = [];
  List<ExpenseItem> get expenses => _expenses;
  bool _isExpensesLoading = false;
  bool get isExpensesLoading => _isExpensesLoading;
  int? _selectedExpenseMonth;
  int? get selectedExpenseMonth => _selectedExpenseMonth;
  int? _selectedExpenseYear;
  int? get selectedExpenseYear => _selectedExpenseYear;
  String _expenseFilterPeriod = '';
  String get expenseFilterPeriod => _expenseFilterPeriod;
  String _expenseComparisonText = '';
  String get expenseComparisonText => _expenseComparisonText;
  List<Map<String, dynamic>> _expenseBreakdown = [];
  List<Map<String, dynamic>> get expenseBreakdown => _expenseBreakdown;
  List<String> _availableExpenseMonths = [];
  List<String> get availableExpenseMonths => _availableExpenseMonths;
  List<int> _availableExpenseYears = [];
  List<int> get availableExpenseYears => _availableExpenseYears;

  List<OutstandingDetail> _bills = [];
  List<OutstandingDetail> get bills => _bills;
  bool _isBillsLoading = false;
  bool get isBillsLoading => _isBillsLoading;

  // Admin-specific state variables
  List<dynamic> _pendingRequests = [];
  List<dynamic> get pendingRequests => _pendingRequests;
  bool _isPendingRequestsLoading = false;
  bool get isPendingRequestsLoading => _isPendingRequestsLoading;

  // Flat Owner pending member join requests
  List<dynamic> _flatPendingRequests = [];
  List<dynamic> get flatPendingRequests => _flatPendingRequests;
  bool _isFlatPendingLoading = false;
  bool get isFlatPendingLoading => _isFlatPendingLoading;
  String _lastJoinFlatMessage = '';
  String get lastJoinFlatMessage => _lastJoinFlatMessage;
  String _lastJoinApprovalTarget = 'BUILDING_ADMIN';
  String get lastJoinApprovalTarget => _lastJoinApprovalTarget;
  String _lastJoinApprovalStatus = 'PENDING';
  String get lastJoinApprovalStatus => _lastJoinApprovalStatus;
  String? _lastJoinedFlatId;
  String? get lastJoinedFlatId => _lastJoinedFlatId;

  List<dynamic> flatPendingRequestsForFlat(String? flatId) {
    if (flatId == null || flatId.isEmpty) return const [];
    return _flatPendingRequests
        .where((r) => r['flatId']?.toString() == flatId || r['flat']?['id']?.toString() == flatId)
        .toList();
  }

  List<dynamic> _adminBills = [];
  List<dynamic> get adminBills => _adminBills;
  Map<String, dynamic>? _adminBillsSummary;
  Map<String, dynamic>? get adminBillsSummary => _adminBillsSummary;
  Map<String, dynamic>? _adminBillingMeta;
  Map<String, dynamic>? get adminBillingMeta => _adminBillingMeta;
  Map<String, dynamic>? _adminBillsPagination;
  Map<String, dynamic>? get adminBillsPagination => _adminBillsPagination;
  List<dynamic> _adminWingSummary = [];
  List<dynamic> get adminWingSummary => _adminWingSummary;
  String _lastBillActionMessage = '';
  String get lastBillActionMessage => _lastBillActionMessage;
  bool _isAdminBillsLoading = false;
  bool get isAdminBillsLoading => _isAdminBillsLoading;
  bool _isLoadingMoreAdminBills = false;
  bool get isLoadingMoreAdminBills => _isLoadingMoreAdminBills;
  bool get hasMoreAdminBills => _adminBillsPagination?['hasMore'] == true;
  int? _activeAdminBillMonth;
  int? _activeAdminBillYear;
  String? _activeAdminBillStatus;
  String? _activeAdminBillWing;
  String? _activeAdminBillSearch;
  int _activeAdminBillLimit = 100;

  List<String> get adminAvailableWings {
    final raw = _adminBillingMeta?['availableWings'];
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((w) => w.isNotEmpty).toList();
    }
    return const [];
  }

  // Bill status change audit logs: map of billId -> List of log maps
  Map<String, List<Map<String, dynamic>>> _billStatusLogs = {};
  Map<String, List<Map<String, dynamic>>> get billStatusLogs => _billStatusLogs;

  List<Map<String, dynamic>> get allBillStatusLogs {
    final List<Map<String, dynamic>> all = [];
    for (final list in _billStatusLogs.values) {
      all.addAll(list);
    }
    for (final bill in _adminBills) {
      if (bill is! Map) continue;
      final billId = bill['id']?.toString() ?? '';
      final flat = bill['flat'];
      final flatNo = flat is Map ? (flat['flatNumber']?.toString() ?? 'N/A') : 'N/A';
      final wing = flat is Map ? (flat['wing']?.toString() ?? 'Main') : 'Main';
      final ownerName = flat is Map
          ? (flat['owner']?['name']?.toString() ?? flat['ownerName']?.toString() ?? 'Resident')
          : 'Resident';
      final history = bill['statusHistory'];
      if (history is List) {
        for (final entry in history) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          map.putIfAbsent('billId', () => billId);
          map.putIfAbsent('flatNumber', () => flatNo);
          map.putIfAbsent('wing', () => wing);
          map.putIfAbsent('ownerName', () => ownerName);
          final exists = all.any((cl) =>
              (cl['id'] != null && cl['id'] == map['id']) ||
              (cl['timestamp'] != null &&
                  cl['timestamp'] == map['timestamp'] &&
                  (cl['billId']?.toString() ?? '') == billId));
          if (!exists) {
            all.add(map);
          }
        }
      }
    }
    all.sort((a, b) => (b['timestamp'] ?? '').toString().compareTo((a['timestamp'] ?? '').toString()));
    return all;
  }

  List<Map<String, dynamic>> getLogsForBill(
    String billId, {
    Map<String, dynamic>? billHint,
  }) {
    final localLogs = _billStatusLogs[billId] ?? [];
    final dynamic billObj = billHint ??
        _adminBills.firstWhere(
          (b) => b['id']?.toString() == billId,
          orElse: () => null,
        );
    if (billObj != null && billObj['statusHistory'] is List) {
      final backendLogs = (billObj['statusHistory'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final combined = <Map<String, dynamic>>[...localLogs];
      for (final bl in backendLogs) {
        final exists = combined.any((cl) =>
            (cl['id'] != null && cl['id'] == bl['id']) ||
            (cl['timestamp'] != null && cl['timestamp'] == bl['timestamp']));
        if (!exists) {
          combined.add(bl);
        }
      }
      combined.sort((a, b) => (b['timestamp'] ?? '').compareTo(a['timestamp'] ?? ''));
      return combined;
    }
    return localLogs;
  }

  List<dynamic> _adminFlats = [];
  List<dynamic> get adminFlats => _adminFlats;
  bool _isAdminFlatsLoading = false;
  bool get isAdminFlatsLoading => _isAdminFlatsLoading;

  // Live Committee & Access Management state
  List<CommitteeMember> _committeeMembers = [];
  bool _hasFetchedCommittee = false;
  bool _isCommitteeLoading = false;
  bool get isCommitteeLoading => _isCommitteeLoading;
  Map<String, dynamic>? _committeeSummary;
  Map<String, dynamic>? get committeeSummary => _committeeSummary;

  List<Map<String, dynamic>> _adminCommitteeFlats = [];
  List<Map<String, dynamic>> get adminCommitteeFlats => _adminCommitteeFlats;
  Map<String, dynamic>? _adminCommitteeSummary;
  Map<String, dynamic>? get adminCommitteeSummary => _adminCommitteeSummary;
  bool _isAdminCommitteeLoading = false;
  bool get isAdminCommitteeLoading => _isAdminCommitteeLoading;

  int get appRegisteredFlatsCount {
    if (_adminFlats.isEmpty) return 0;
    return _adminFlats.where((f) => f['isAppRegistered'] == true || f['registrationSource'] == 'APP_SELF' || f['owner'] != null).length;
  }

  int get appTenantsCount {
    if (_adminFlats.isEmpty) return 0;
    return _adminFlats.where((f) {
      final isTenant = (f['residentType']?.toString().toUpperCase() == 'TENANT' || f['role']?.toString().toUpperCase() == 'TENANT' || f['type']?.toString().toUpperCase() == 'TENANT');
      final isOnApp = f['isAppRegistered'] == true || f['registrationSource'] == 'APP_SELF' || f['owner'] != null;
      return isTenant && isOnApp;
    }).length;
  }

  int get appOwnersCount {
    if (_adminFlats.isEmpty) return 0;
    return _adminFlats.where((f) {
      final isTenant = (f['residentType']?.toString().toUpperCase() == 'TENANT' || f['role']?.toString().toUpperCase() == 'TENANT' || f['type']?.toString().toUpperCase() == 'TENANT');
      final isOnApp = f['isAppRegistered'] == true || f['registrationSource'] == 'APP_SELF' || f['owner'] != null;
      return !isTenant && isOnApp;
    }).length;
  }

  int get preApprovedFlatsCount {
    if (_adminFlats.isEmpty) return 0;
    return _adminFlats.where((f) => f['registrationSource'] == 'ADMIN_MANUAL' || (f['registrationNo'] != null && f['registrationNo'].toString().isNotEmpty)).length;
  }

  List<dynamic> _incomes = [];
  List<dynamic> get incomes => _incomes;
  double _totalIncomes = 0.0;
  double get totalIncomes => _totalIncomes;
  bool _isIncomesLoading = false;
  bool get isIncomesLoading => _isIncomesLoading;

  // User profile information
  String _userName = 'Saad';
  String _userEmail = 'saad.v@example.com';
  String _userPhone = '+91 98765 43210';
  String? _profileImagePath;
  bool _isAdminMode = false;
  bool _isSessionChecked = false;
  bool _isAuthenticated = false;
  bool _isUserAdmin = false;

  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userPhone => _userPhone;
  String? get profileImagePath => _profileImagePath;
  bool get isAdminMode => _isAdminMode;
  bool get isSessionChecked => _isSessionChecked;
  bool get isAuthenticated => _isAuthenticated;
  bool get isUserAdmin => _isUserAdmin;

  // Selected flat tracking
  int _activeFlatIndex = 0;
  int get activeFlatIndex => _activeFlatIndex;

  // The list of user flats / building connections
  final List<UserFlat> _flats = [];

  // Core Committee Members helper getter
  List<CommitteeMember> get activeCommitteeMembers {
    if (_hasFetchedCommittee) {
      return _committeeMembers;
    }
    final building = activeFlat.buildingName;
    if (building.contains('Residenta')) {
      return [
        CommitteeMember(
          id: 'res_pres',
          name: 'Dr. Neela Shah',
          flatNo: 'A501',
          designation: 'President',
          phone: '+91 98555 66666',
          email: 'neela.shah@residenta.com',
        ),
        CommitteeMember(
          id: 'res_sec',
          name: 'Amit Patil',
          flatNo: 'A302',
          designation: 'Secretary',
          phone: '+91 98111 22222',
          email: 'amit.patil@residenta.com',
        ),
        CommitteeMember(
          id: 'res_tres',
          name: 'Vikram Sawant',
          flatNo: 'A105',
          designation: 'Treasurer',
          phone: '+91 98333 44445',
          email: 'vikram.sawant@residenta.com',
        ),
      ];
    } else if (building.contains('Green Valley')) {
      return [
        CommitteeMember(
          id: 'gv_pres',
          name: 'Rajeev Mehta',
          flatNo: 'B802',
          designation: 'President',
          phone: '+91 91222 33333',
          email: 'rajeev.mehta@greenvalley.com',
        ),
        CommitteeMember(
          id: 'gv_sec',
          name: 'Anita Sen',
          flatNo: 'B401',
          designation: 'Secretary',
          phone: '+91 91444 55555',
          email: 'anita.sen@greenvalley.com',
        ),
        CommitteeMember(
          id: 'gv_tres',
          name: 'Devendra Joshi',
          flatNo: 'B204',
          designation: 'Treasurer',
          phone: '+91 91666 77777',
          email: 'devendra.joshi@greenvalley.com',
        ),
      ];
    } else {
      return [
        CommitteeMember(
          id: 'st_pres',
          name: 'Col. S.P. Sharma',
          flatNo: 'C1401',
          designation: 'President',
          phone: '+91 90333 90333',
          email: 'sp.sharma@sunrisetowers.com',
        ),
        CommitteeMember(
          id: 'st_sec',
          name: 'Karthik Naidu',
          flatNo: 'C904',
          designation: 'Secretary',
          phone: '+91 90111 90111',
          email: 'karthik.naidu@sunrisetowers.com',
        ),
        CommitteeMember(
          id: 'st_tres',
          name: 'Shalini Hegde',
          flatNo: 'C1102',
          designation: 'Treasurer',
          phone: '+91 90222 90222',
          email: 'shalini.hegde@sunrisetowers.com',
        ),
      ];
    }
  }

  final List<SocietyEvent> _events = [
    SocietyEvent(
      id: 'diwali',
      title: 'Diwali Cultural Night',
      date: 'Oct 29, 2026',
      time: '6:00 PM - 10:00 PM',
      location: 'Main Clubhouse',
      description: 'All residents are invited to the clubhouse to enjoy live music, dance performances, and a premium traditional dinner buffet.',
      attendingCount: 42,
      userRSVPStatus: 'none',
      isUpcoming: true,
    ),
    SocietyEvent(
      id: 'agm',
      title: 'Annual General Meeting (AGM)',
      date: 'Nov 05, 2026',
      time: '10:00 AM - 1:00 PM',
      location: 'Conference Room',
      description: 'Review of the annual society expenses audit, maintenance budget adjustments, and voting for the new management committee.',
      attendingCount: 18,
      userRSVPStatus: 'none',
      isUpcoming: true,
    ),
    SocietyEvent(
      id: 'sports',
      title: 'Monsoon Kids Sports Gala',
      date: 'Nov 12, 2026',
      time: '8:00 AM - 2:00 PM',
      location: 'Central Lawn & Gardens',
      description: 'Fun field games, relay races, and badminton matches for children under 16. Refreshments and medals will be provided.',
      attendingCount: 24,
      userRSVPStatus: 'none',
      isUpcoming: true,
    ),
    SocietyEvent(
      id: 'independence',
      title: 'Independence Day Flag Hoisting',
      date: 'Aug 15, 2026',
      time: '9:00 AM - 11:30 AM',
      location: 'Main Lawn flagpole',
      description: 'Flag hoisting ceremony followed by patriotic songs by society kids, tea, and traditional breakfast sweets.',
      attendingCount: 120,
      userRSVPStatus: 'going',
      isUpcoming: false,
    ),
    SocietyEvent(
      id: 'blood',
      title: 'Mega Blood Donation Camp',
      date: 'Sep 03, 2026',
      time: '10:00 AM - 4:00 PM',
      location: 'Society Health Clinic',
      description: 'In collaboration with Red Cross Society. Donors will receive healthy snacks and a donation certificate.',
      attendingCount: 65,
      userRSVPStatus: 'going',
      isUpcoming: false,
    ),
  ];

  AppStateProvider() {
    _initializeDefaultFlats();
    _initializeDefaultAdminFlats();
    loadBillStatusLogs();
    checkExistingSession();
  }

  void initializeFromCache({
    required bool isAuthenticated,
    required bool isAdminMode,
    String? name,
    String? phone,
  }) {
    _isAuthenticated = isAuthenticated;
    _isAdminMode = isAdminMode;
    _isUserAdmin = isAdminMode;
    if (name != null && name.isNotEmpty) _userName = name;
    if (phone != null && phone.isNotEmpty) _userPhone = phone;
    _isSessionChecked = true;
    loadBillStatusLogs();
    notifyListeners();
  }

  // Dynamic Authentication actions
  Future<bool> login(String emailOrPhone, String password) async {
    try {
      final response = await _authService.login(emailOrPhone, password);

      if (response.data != null && response.data['success'] == true) {
        final token = response.data['data']['token'];
        final userJson = response.data['data']['user'];

        await _apiService.saveToken(
          token,
          role: userJson['role'],
          name: userJson['name'],
          phone: userJson['phone'],
        );

        _userName = userJson['name'] ?? '';
        _userEmail = userJson['email'] ?? '';
        _userPhone = userJson['phone'] ?? '';
        _isAdminMode = userJson['role'] == 'ADMIN';
        _isUserAdmin = userJson['role'] == 'ADMIN';

        _flats.clear(); // Clear mock/previous flats immediately
        await fetchFlats();
        _isAuthenticated = true;
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('[LOGIN ERROR] $e');
    }
    return false;
  }

  Future<bool> loginWithOtp(String phone, String otp) async {
    try {
      final response = await _authService.otpLogin(phone, otp);

      if (response.data != null && response.data['success'] == true) {
        final token = response.data['data']['token'];
        final userJson = response.data['data']['user'];

        await _apiService.saveToken(
          token,
          role: userJson['role'],
          name: userJson['name'],
          phone: userJson['phone'],
        );

        _userName = userJson['name'] ?? '';
        _userEmail = userJson['email'] ?? '';
        _userPhone = userJson['phone'] ?? '';
        _isAdminMode = userJson['role'] == 'ADMIN';
        _isUserAdmin = userJson['role'] == 'ADMIN';

        _flats.clear(); // Clear mock/previous flats immediately
        await fetchFlats();
        _isAuthenticated = true;
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('[OTP LOGIN ERROR] $e');
    }
    return false;
  }

  Future<void> fetchFlats() async {
    try {
      final response = await _authService.getMyFlats();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> flatsJson = response.data['data'];
        
        _flats.clear();
        for (var f in flatsJson) {
          final List<dynamic> detailsJson = f['outstandingDetails'] ?? [];
          final outstanding = detailsJson.map((d) => OutstandingDetail.fromJson(d)).toList();

          _flats.add(
            UserFlat(
              societyId: f['societyId'] != null ? int.tryParse(f['societyId'].toString()) : null,
              flatId: f['flatId']?.toString(),
              flatNo: f['flatNo'] ?? 'N/A',
              wing: f['wing']?.toString() ?? 'Main',
              floor: f['floor'] != null ? int.tryParse(f['floor'].toString()) : null,
              floorName: f['floorName']?.toString(),
              unitType: f['unitType']?.toString() ?? 'FLAT',
              buildingName: f['buildingName'] ?? 'Unknown Building',
              buildingCode: f['buildingCode'] ?? '',
              city: f['city'] ?? '',
              dues: f['dues'] ?? '₹0',
              dueDateText: f['dueDateText'] ?? 'No Outstanding Dues',
              status: f['status'] ?? 'Paid',
              approvalStatus: f['approvalStatus'] ?? 'APPROVED',
              approvalTarget: f['approvalTarget']?.toString() ?? 'BUILDING_ADMIN',
              isPrimaryOwner: f['isPrimaryOwner'] == true,
              pendingMemberRequestsCount: int.tryParse(f['pendingMemberRequestsCount']?.toString() ?? '0') ?? 0,
              ownerPhone: f['ownerPhone']?.toString(),
              ownerName: f['ownerName']?.toString(),
              role: f['role']?.toString() ?? 'OWNER',
              committeeRole: f['committeeRole']?.toString() ?? 'SOCIETY_MEMBER',
              isBuildingAdmin: f['isBuildingAdmin'] == true,
              currentDues: f['currentDues'] ?? '₹0',
              arrears: f['arrears'] ?? '₹0',
              arrearsMonth: f['arrearsMonth'] ?? '',
              outstandingDetails: outstanding,
              expenses: _initializeMockExpenses(),
              notices: _initializeMockNotices(),
              rules: _initializeMockRules(),
              activities: _initializeMockActivities(),
              notifications: _initializeMockNotifications(),
              paymentHistory: _initializeMockPaymentHistory(),
              tickets: _initializeMockTickets(),
            ),
          );
        }

        // Find active approved flat index inside _flats
        int resolvedIdx = -1;
        for (int i = 0; i < flatsJson.length; i++) {
          if (flatsJson[i]['isActive'] == true && _flats[i].approvalStatus == 'APPROVED') {
            resolvedIdx = i;
            break;
          }
        }
        if (resolvedIdx == -1) {
          resolvedIdx = _flats.indexWhere((f) => f.approvalStatus == 'APPROVED');
        }
        _activeFlatIndex = resolvedIdx >= 0 ? resolvedIdx : 0;

        if (_flats.isNotEmpty &&
            _activeFlatIndex >= 0 &&
            _activeFlatIndex < _flats.length) {
          final active = _flats[_activeFlatIndex];
          _isUserAdmin = active.approvalStatus == 'APPROVED' && active.isBuildingAdmin;
          if (!_isUserAdmin) {
            _isAdminMode = false;
          }
        }
        notifyListeners();

        // Trigger real database fetches immediately
        fetchDashboard();
        fetchRules();
        fetchNotices();
        fetchExpenses();
        fetchBills();
        fetchFlatPendingRequests();
      }
    } catch (e) {
      print('[FETCH FLATS ERROR] $e');
    }
  }

  Future<void> fetchDashboard() async {
    _isDashboardLoading = true;
    notifyListeners();
    try {
      final response = await _dashboardService.getDashboardData();
      if (response.data != null && response.data['success'] == true) {
        _dashboardData = response.data['data'];
        
        if (_dashboardData != null) {
          final active = activeFlat;
          
          // Format notices inside dashboard
          final List<dynamic> annJson = _dashboardData!['announcements'] ?? [];
          final formattedNotices = annJson.map((n) {
            Color tagColor = AppColors.primary;
            Color tagBg = AppColors.primaryLight;
            if (n['tag'] == 'Urgent') {
              tagColor = AppColors.error;
              tagBg = AppColors.errorLight;
            } else if (n['tag'] == 'Maintenance') {
              tagColor = AppColors.warning;
              tagBg = AppColors.warningLight;
            }
            return NoticeItem(
              tag: n['tag'] ?? 'Notice',
              tagColor: tagColor,
              tagBg: tagBg,
              date: n['timestamp'] ?? 'Today',
              title: n['title'] ?? '',
              description: n['description'] ?? '',
            );
          }).toList();
          
          final idx = activeFlatIndex;
          if (idx >= 0 && idx < _flats.length) {
            _flats[idx] = active.copyWith(notices: formattedNotices);
          }
        }
      }
    } catch (e) {
      print('[FETCH DASHBOARD ERROR] $e');
    } finally {
      _isDashboardLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchRules() async {
    _isRulesLoading = true;
    notifyListeners();
    try {
      final response = await _ruleService.getRules();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'] ?? [];
        _rawRules = data;
        _rules = data.map((r) => "${r['title']}: ${r['description']}").toList();
        
        final idx = activeFlatIndex;
        if (idx >= 0 && idx < _flats.length) {
          _flats[idx] = _flats[idx].copyWith(rules: _rules);
        }
      }
    } catch (e) {
      print('[FETCH RULES ERROR] $e');
    } finally {
      _isRulesLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchNotices() async {
    _isNoticesLoading = true;
    notifyListeners();
    try {
      final response = await _noticeService.getNotices();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'] ?? [];
        _rawNotices = data;
        _notices = data.map((n) {
          Color tagColor = AppColors.primary;
          Color tagBg = AppColors.primaryLight;
          String typeStr = n['type'] ?? 'NOTICE';
          
          if (typeStr == 'ALERT') {
            tagColor = AppColors.error;
            tagBg = AppColors.errorLight;
          } else if (typeStr == 'ANNOUNCEMENT') {
            tagColor = AppColors.warning;
            tagBg = AppColors.warningLight;
          }

          String timestamp = 'Today';
          final createdAtStr = n['createdAt'];
          if (createdAtStr != null) {
            final date = DateTime.parse(createdAtStr);
            final diff = DateTime.now().difference(date);
            if (diff.inDays == 0) {
              timestamp = 'Today';
            } else if (diff.inDays == 1) {
              timestamp = 'Yesterday';
            } else {
              timestamp = '${date.day}/${date.month}/${date.year}';
            }
          }

          String resolvedTag = n['tag']?.toString().trim() ?? '';
          if (resolvedTag.isEmpty) {
            resolvedTag = typeStr == 'ALERT'
                ? 'Urgent'
                : typeStr == 'ANNOUNCEMENT'
                    ? 'Maintenance'
                    : typeStr == 'EVENT'
                        ? 'Event'
                        : 'Notice';
          }

          return NoticeItem(
            tag: resolvedTag,
            tagColor: tagColor,
            tagBg: tagBg,
            date: timestamp,
            title: n['title'] ?? '',
            description: n['body'] ?? '',
          );
        }).toList();

        final idx = activeFlatIndex;
        if (idx >= 0 && idx < _flats.length) {
          _flats[idx] = _flats[idx].copyWith(notices: _notices);
        }
      }
    } catch (e) {
      print('[FETCH NOTICES ERROR] $e');
    } finally {
      _isNoticesLoading = false;
      notifyListeners();
    }
  }

  String _formatExpenseFilterPeriod(int? month, int? year) {
    if (month != null && month >= 1 && month <= 12 && year != null) {
      return '${BillingFormatters.shortMonthNames[month - 1]} $year';
    }
    if (year != null) {
      return '$year';
    }
    final now = DateTime.now();
    return '${BillingFormatters.shortMonthNames[now.month - 1]} ${now.year}';
  }

  void _syncExpensePeriodFromLabel(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    final parts = trimmed.split(' ');
    if (parts.length == 2) {
      final mIdx = BillingFormatters.shortMonthNames.indexOf(parts[0]);
      final y = int.tryParse(parts[1]);
      if (mIdx != -1 && y != null) {
        _selectedExpenseMonth = mIdx + 1;
        _selectedExpenseYear = y;
        return;
      }
    }
    final yOnly = int.tryParse(trimmed);
    if (yOnly != null) {
      _selectedExpenseMonth = null;
      _selectedExpenseYear = yOnly;
    }
  }

  void _resetExpenseFilterState() {
    _selectedExpenseMonth = null;
    _selectedExpenseYear = null;
    _expenseFilterPeriod = '';
    _expenseComparisonText = '';
    _expenseBreakdown = [];
    _availableExpenseMonths = [];
    _availableExpenseYears = [];
  }

  Future<void> fetchExpenses({int? month, int? year, bool clearMonth = false}) async {
    if (clearMonth) {
      _selectedExpenseMonth = null;
      _selectedExpenseYear = year;
      _expenseFilterPeriod = _formatExpenseFilterPeriod(_selectedExpenseMonth, _selectedExpenseYear);
    } else if (month != null || year != null) {
      _selectedExpenseMonth = month;
      _selectedExpenseYear = year;
      _expenseFilterPeriod = _formatExpenseFilterPeriod(_selectedExpenseMonth, _selectedExpenseYear);
    }

    _isExpensesLoading = true;
    notifyListeners();
    try {
      final response = await _expenseService.getExpenses(
        month: _selectedExpenseMonth,
        year: _selectedExpenseYear,
      );
      if (response.data != null && response.data['success'] == true) {
        final metadata = response.data['metadata'];
        if (metadata is Map) {
          final periodFromApi = metadata['filterPeriod']?.toString().trim() ?? '';
          if (periodFromApi.isNotEmpty) {
            _expenseFilterPeriod = periodFromApi;
            if (_selectedExpenseMonth == null && _selectedExpenseYear == null) {
              _syncExpensePeriodFromLabel(periodFromApi);
            }
          } else {
            _expenseFilterPeriod = _formatExpenseFilterPeriod(_selectedExpenseMonth, _selectedExpenseYear);
          }
          _expenseComparisonText = metadata['comparisonText']?.toString() ?? '';
          _expenseBreakdown = (metadata['breakdown'] as List<dynamic>? ?? [])
              .whereType<Map>()
              .map((b) => Map<String, dynamic>.from(b))
              .toList();
        }
        _availableExpenseMonths = List<String>.from(response.data['availableMonths'] ?? []);
        _availableExpenseYears = (response.data['availableYears'] as List<dynamic>? ?? [])
            .map((y) => int.tryParse(y.toString()))
            .whereType<int>()
            .toList();

        final List<dynamic> data = response.data['data'] ?? [];
        _expenses = data.map((e) {
          IconData icon = Icons.bolt;
          String cat = e['category'] ?? 'OTHER';
          if (cat == 'WATER') icon = Icons.water_drop;
          else if (cat == 'CLEANING') icon = Icons.cleaning_services;
          else if (cat == 'SECURITY') icon = Icons.security;
          else if (cat == 'LIFT' || cat == 'AMC') icon = Icons.elevator;
          else if (cat == 'REPAIRS') icon = Icons.build;

          final amt = _parseFloat(e['rawAmount'] ?? e['amount']) ?? 0.0;
          final formattedAmt = BillingFormatters.formatRupees(amt);

          final mRaw = int.tryParse(e['month']?.toString() ?? '') ?? 10;
          final mInt = mRaw.clamp(1, 12);
          final months = BillingFormatters.shortMonthNames;
          final dateStr = 'Paid on ${months[mInt - 1]} ${e['year'] ?? 2023}';

          final rawTitle = e['title']?.toString().trim() ?? '';
          final title = rawTitle.isNotEmpty ? rawTitle : '${e['category'] ?? 'Society'} Expense';

          return ExpenseItem(
            icon: icon,
            title: title,
            subtitle: e['description']?.toString().isNotEmpty == true
                ? e['description'].toString()
                : (e['subtitle']?.toString() ?? 'Routine building charge'),
            amount: formattedAmt,
            date: dateStr,
          );
        }).toList();

        final idx = activeFlatIndex;
        if (idx >= 0 && idx < _flats.length) {
          _flats[idx] = _flats[idx].copyWith(expenses: _expenses);
        }
      }
    } catch (e) {
      print('[FETCH EXPENSES ERROR] $e');
    } finally {
      _isExpensesLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchBills() async {
    final active = activeFlat;
    if (active.flatId == null || active.flatId!.isEmpty) {
      // Offline / mock flat: keep pre-populated local bills & history intact
      return;
    }

    _isBillsLoading = true;
    notifyListeners();
    try {
      List<OutstandingDetail> unpaidBills = List<OutstandingDetail>.from(active.outstandingDetails);
      final List<PaymentHistoryItem> paidFromBillsApi = [];
      bool gotBillsResponse = false;

      try {
        final response = await _billService.getMyBills();
        if (response.data != null && response.data['success'] == true) {
          gotBillsResponse = true;
          final List<dynamic> data = response.data['data'] ?? [];
          final List<OutstandingDetail> nextUnpaid = [];

          for (final item in data) {
            if (item is! Map) continue;
            final map = Map<String, dynamic>.from(item);
            final statusUpper = (map['status'] ?? '').toString().toUpperCase();

            if (statusUpper == 'PAID') {
              final rawBreakdown = map['breakdown'] as List<dynamic>? ?? [];
              final paymentObj = map['payment'] is Map
                  ? Map<String, dynamic>.from(map['payment'] as Map)
                  : null;
              final int mNum = int.tryParse(map['month']?.toString() ?? '') ?? 0;
              final int yNum = int.tryParse(map['year']?.toString() ?? '') ?? 0;
              final monthLabel = (mNum >= 1 && mNum <= 12 && yNum > 0)
                  ? BillingFormatters.formatMonthYear(mNum, yNum)
                  : (map['month']?.toString() ?? '');
              final double totalAmt = BillingFormatters.parseAmount(
                map['amount'] ?? map['totalAmount'],
              );
              final String paidAtRaw = paymentObj?['paidAt']?.toString() ??
                  map['updatedAt']?.toString() ??
                  map['billDate']?.toString() ??
                  '';
              final String friendlyPaid = BillingFormatters.formatFriendlyDate(paidAtRaw);
              final String txnId = paymentObj?['transactionId']?.toString() ?? '';
              final String billId = map['id']?.toString() ?? '';

              paidFromBillsApi.add(
                PaymentHistoryItem(
                  billId: billId,
                  monthNumber: mNum,
                  yearNumber: yNum,
                  month: monthLabel,
                  amount: BillingFormatters.formatRupees(totalAmt),
                  paidDate: friendlyPaid.isNotEmpty ? 'Paid $friendlyPaid' : 'Marked Paid',
                  dueDate: map['dueDate']?.toString().split('T').first ?? '',
                  transactionId: txnId.isNotEmpty
                      ? txnId
                      : 'ADMIN-${billId.length > 6 ? billId.substring(0, 6).toUpperCase() : billId}',
                  paymentMode: paymentObj?['method']?.toString() ?? 'ADMIN',
                  receiptNo: txnId.isNotEmpty
                      ? 'REC-PAY-${txnId.replaceAll('TXN-', '')}'
                      : (map['billNo']?.toString().isNotEmpty == true
                          ? 'REC-${map['billNo']}'
                          : 'REC-${billId.length > 6 ? billId.substring(0, 6).toUpperCase() : billId}'),
                  billNo: map['billNo']?.toString() ?? '',
                  billDate: map['billDate']?.toString().split('T').first ?? '',
                  amountInWords: map['amountInWords']?.toString() ?? '',
                  baseAmount: BillingFormatters.parseAmount(map['baseAmount']),
                  breakdown: rawBreakdown
                      .whereType<Map>()
                      .map((b) => BillBreakdownItem.fromJson(Map<String, dynamic>.from(b)))
                      .toList(),
                  lateFee: BillingFormatters.parseAmount(map['lateFee']),
                  fineAmount: BillingFormatters.parseAmount(map['fineAmount']),
                  fineReason: map['fineReason']?.toString() ?? '',
                  deductionAmount: BillingFormatters.parseAmount(map['deductionAmount']),
                  deductionReason: map['deductionReason']?.toString() ?? '',
                  status: 'PAID',
                ),
              );
            } else {
              nextUnpaid.add(OutstandingDetail.fromJson(map));
            }
          }

          // Sort unpaid: overdue oldest first, then current
          nextUnpaid.sort((a, b) {
            final int aKey = a.yearNumber * 12 + a.monthNumber;
            final int bKey = b.yearNumber * 12 + b.monthNumber;
            if (aKey != 0 && bKey != 0 && aKey != bKey) {
              return aKey.compareTo(bKey);
            }
            return a.dueDate.compareTo(b.dueDate);
          });
          unpaidBills = nextUnpaid;
          _bills = nextUnpaid;
        }
      } catch (e) {
        print('[FETCH MY BILLS ERROR] $e');
      }

      List<PaymentHistoryItem> mergedHistory = List<PaymentHistoryItem>.from(active.paymentHistory);
      try {
        final payResponse = await _paymentService.getMyPayments();
        if (payResponse.data != null && payResponse.data['success'] == true) {
          final List<dynamic> payData = payResponse.data['data'] ?? [];
          final List<PaymentHistoryItem> fromPaymentsApi = payData.whereType<Map>().map((raw) {
            final p = Map<String, dynamic>.from(raw);
            final rawBreakdown = p['breakdown'] as List<dynamic>? ?? [];
            final monthStr = p['month']?.toString() ?? '';
            final (mNum, yNum) = BillingFormatters.extractMonthYear(
              monthStr,
              fallbackDate: p['billDate']?.toString() ?? p['paidDate']?.toString() ?? '',
            );
            return PaymentHistoryItem(
              billId: p['billId']?.toString() ?? '',
              monthNumber: mNum,
              yearNumber: yNum,
              month: monthStr,
              amount: p['amount']?.toString() ?? '₹0',
              paidDate: p['paidDate']?.toString() ?? '',
              transactionId: p['transactionId']?.toString() ?? '',
              paymentMode: p['method']?.toString() ?? 'UPI',
              receiptNo: p['receiptNo']?.toString() ?? '',
              billNo: p['billNo']?.toString() ?? '',
              billDate: p['billDate']?.toString() ?? '',
              amountInWords: p['amountInWords']?.toString() ?? '',
              baseAmount: BillingFormatters.parseAmount(p['baseAmount']),
              breakdown: rawBreakdown
                  .whereType<Map>()
                  .map((b) => BillBreakdownItem.fromJson(Map<String, dynamic>.from(b)))
                  .toList(),
              lateFee: BillingFormatters.parseAmount(p['lateFee']),
              fineAmount: BillingFormatters.parseAmount(p['fineAmount']),
              fineReason: p['fineReason']?.toString() ?? '',
              deductionAmount: BillingFormatters.parseAmount(p['deductionAmount']),
              deductionReason: p['deductionReason']?.toString() ?? '',
              status: 'PAID',
            );
          }).toList();

          // Merge in any admin-marked-paid bills from /bills/my not already in /payments/my
          final combined = <PaymentHistoryItem>[...fromPaymentsApi];
          for (final billPaid in paidFromBillsApi) {
            final alreadyPresent = combined.any((existing) =>
                (existing.transactionId.isNotEmpty &&
                    existing.transactionId == billPaid.transactionId) ||
                (existing.month.toLowerCase() == billPaid.month.toLowerCase() &&
                    existing.billNo == billPaid.billNo));
            if (!alreadyPresent) {
              combined.add(billPaid);
            }
          }

          combined.sort((a, b) {
            final int aKey = a.yearNumber * 12 + a.monthNumber;
            final int bKey = b.yearNumber * 12 + b.monthNumber;
            if (aKey != bKey) return bKey.compareTo(aKey);
            return b.paidDate.compareTo(a.paidDate);
          });
          mergedHistory = combined;
        } else if (paidFromBillsApi.isNotEmpty) {
          mergedHistory = paidFromBillsApi;
        }
      } catch (e) {
        print('[FETCH MY PAYMENTS ERROR] $e');
        if (paidFromBillsApi.isNotEmpty) {
          mergedHistory = paidFromBillsApi;
        }
      }

      final int realIdx = _flats.indexWhere((f) => f.flatId == active.flatId);
      if (realIdx >= 0 && realIdx < _flats.length) {
        if (gotBillsResponse) {
          final summary = _computeFlatDuesSummary(unpaidBills);
          _flats[realIdx] = _flats[realIdx].copyWith(
            outstandingDetails: unpaidBills,
            paymentHistory: mergedHistory,
            dues: summary['dues'],
            currentDues: summary['currentDues'],
            arrears: summary['arrears'],
            arrearsMonth: summary['arrearsMonth'],
            dueDateText: summary['dueDateText'],
            status: summary['status'],
          );
        } else {
          _flats[realIdx] = _flats[realIdx].copyWith(
            paymentHistory: mergedHistory,
          );
        }
      }
    } catch (e) {
      print('[FETCH BILLS ERROR] $e');
    } finally {
      _isBillsLoading = false;
      notifyListeners();
    }
  }

  Map<String, String> _computeFlatDuesSummary(List<OutstandingDetail> unpaidBills) {
    if (unpaidBills.isEmpty) {
      return {
        'dues': '₹0',
        'currentDues': '₹0',
        'arrears': '₹0',
        'arrearsMonth': '',
        'dueDateText': 'No Outstanding Dues',
        'status': 'Paid',
      };
    }

    double total = 0;
    double currentSum = 0;
    double arrearsSum = 0;
    final List<OutstandingDetail> overdueList = [];

    for (final b in unpaidBills) {
      final amt = b.numericAmount;
      total += amt;
      if (b.isOverdue) {
        arrearsSum += amt;
        overdueList.add(b);
      } else {
        currentSum += amt;
      }
    }

    String arrearsMonth = '';
    if (overdueList.isNotEmpty) {
      final labels = overdueList.map((b) {
        if (b.monthNumber > 0 && b.yearNumber > 0) {
          return BillingFormatters.formatShortMonthYear(b.monthNumber, b.yearNumber);
        }
        return b.month;
      }).toList();
      arrearsMonth = labels.length > 1 ? '${labels.first} - ${labels.last}' : labels.first;
    }

    String dueDateText = 'Payment Pending';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sortedDates = unpaidBills
        .map((b) => BillingFormatters.tryParseDate(b.dueDate))
        .whereType<DateTime>()
        .toList()
      ..sort();
    if (sortedDates.isNotEmpty) {
      final earliest = DateTime(sortedDates.first.year, sortedDates.first.month, sortedDates.first.day);
      final diffDays = earliest.difference(today).inDays;
      if (diffDays < 0) {
        dueDateText = 'Overdue by ${diffDays.abs()} days';
      } else if (diffDays == 0) {
        dueDateText = 'Due Today';
      } else {
        dueDateText = 'Due in $diffDays days';
      }
    }

    return {
      'dues': BillingFormatters.formatRupees(total),
      'currentDues': BillingFormatters.formatRupees(currentSum),
      'arrears': BillingFormatters.formatRupees(arrearsSum),
      'arrearsMonth': arrearsMonth,
      'dueDateText': dueDateText,
      'status': 'Unpaid',
    };
  }

  Future<bool> castVote(String pollId, int optionIndex) async {
    try {
      final response = await _dashboardService.castVote(pollId, optionIndex);
      if (response.data != null && response.data['success'] == true) {
        await fetchDashboard();
        return true;
      }
    } catch (e) {
      print('[CAST VOTE ERROR] $e');
    }
    return false;
  }

  double? _parseFloat(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    if (val is String) {
      final cleaned = val
          .replaceAll('₹', '')
          .replaceAll('Rs.', '')
          .replaceAll('RS', '')
          .replaceAll(',', '')
          .trim();
      return double.tryParse(cleaned);
    }
    return null;
  }

  Future<void> checkExistingSession() async {
    try {
      final token = await _apiService.getToken();
      if (token != null) {
        final response = await _authService.getProfile();
        if (response.data != null && response.data['success'] == true) {
          final userJson = response.data['data'];
          final effectiveToken = response.data['token']?.toString() ?? token;
          await _apiService.saveToken(
            effectiveToken,
            role: userJson['role'],
            name: userJson['name'],
            phone: userJson['phone'],
          );
          _userName = userJson['name'] ?? '';
          _userEmail = userJson['email'] ?? '';
          _userPhone = userJson['phone'] ?? '';
          _isAdminMode = userJson['role'] == 'ADMIN';
          _isUserAdmin = userJson['role'] == 'ADMIN';

          _flats.clear(); // Clear mock/previous flats immediately
          await fetchFlats();
          _isAuthenticated = true;
        } else {
          await logout();
        }
      }
    } catch (e) {
      print('[AUTO-LOGIN ERROR] $e');
      if (e is DioException) {
        final statusCode = e.response?.statusCode;
        if (statusCode == 401 || statusCode == 403) {
          await logout();
        }
      }
    } finally {
      _isSessionChecked = true;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _apiService.clearToken();
    _userName = 'Saad';
    _userEmail = 'saad.v@example.com';
    _userPhone = '+91 98765 43210';
    _isAdminMode = false;
    _isUserAdmin = false;
    _isAuthenticated = false;
    _activeFlatIndex = 0;
    _flats.clear();
    _adminFlats.clear();
    _adminBills.clear();
    _adminBillsSummary = null;
    _adminBillingMeta = null;
    _adminBillsPagination = null;
    _adminWingSummary = [];
    _activeAdminBillMonth = null;
    _activeAdminBillYear = null;
    _activeAdminBillStatus = null;
    _activeAdminBillWing = null;
    _activeAdminBillSearch = null;
    _pendingRequests.clear();
    _flatPendingRequests.clear();
    _incomes.clear();
    _totalIncomes = 0.0;
    _billStatusLogs.clear();
    _committeeMembers.clear();
    _committeeSummary = null;
    _hasFetchedCommittee = false;
    _adminCommitteeFlats.clear();
    _adminCommitteeSummary = null;
    _lastBillActionMessage = '';
    _resetExpenseFilterState();
    _initializeDefaultFlats();
    notifyListeners();
  }

  List<ExpenseItem> _initializeMockExpenses() {
    return [
      ExpenseItem(
        icon: Icons.bolt,
        title: 'Electricity Bill',
        subtitle: 'Common areas & lifts',
        amount: '₹45,000',
        date: 'Paid on Oct 05',
      ),
      ExpenseItem(
        icon: Icons.water_drop,
        title: 'Water Supply',
        subtitle: 'Municipal charges',
        amount: '₹22,000',
        date: 'Paid on Oct 08',
      ),
      ExpenseItem(
        icon: Icons.cleaning_services,
        title: 'Housekeeping',
        subtitle: 'Monthly salary',
        amount: '₹35,000',
        date: 'Paid on Oct 01',
      ),
      ExpenseItem(
        icon: Icons.elevator,
        title: 'Elevator AMC',
        subtitle: 'Quarterly maintenance',
        amount: '₹15,000',
        date: 'Due Oct 15',
      ),
    ];
  }

  List<NoticeItem> _initializeMockNotices() {
    return [
      NoticeItem(
        tag: 'Urgent',
        tagColor: AppColors.error,
        tagBg: AppColors.errorLight,
        date: 'Today, 10:00 AM',
        title: 'Water Supply Interruption',
        description: 'Water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning. Please store water accordingly.',
      ),
      NoticeItem(
        tag: 'Maintenance',
        tagColor: AppColors.warning,
        tagBg: AppColors.warningLight,
        date: 'Yesterday',
        title: 'Lift A Servicing',
        description: 'Lift A in the main wing will be under routine maintenance on Saturday. Please use Lift B.',
      ),
      NoticeItem(
        tag: 'Event',
        tagColor: AppColors.primary,
        tagBg: AppColors.primaryLight,
        date: 'Oct 10, 2023',
        title: 'Diwali Celebration Meeting',
        description: 'All residents are invited to the clubhouse to discuss the upcoming Diwali celebrations and cultural events.',
      ),
    ];
  }

  List<String> _initializeMockRules() {
    return [
      '1. Parking Rules: Park vehicles only in the designated slots allocated to your flat. Visitor parking is strictly for guests for a maximum of 4 hours.',
      '2. Noise Restrictions: Avoid loud music and construction work between 10:00 PM and 7:00 AM to respect neighbors.',
      '3. Waste Management: Segregate wet and dry waste before disposal. Trash is collected every morning at 8:00 AM.',
    ];
  }

  List<ActivityItem> _initializeMockActivities() {
    return [
      ActivityItem(
        icon: Icons.check_circle,
        color: AppColors.success,
        title: 'Maintenance Paid',
        subtitle: 'Sep 2023 dues cleared',
        date: 'Oct 02',
      ),
    ];
  }

  List<AppNotification> _initializeMockNotifications() {
    return [
      AppNotification(
        id: 'res_1',
        title: 'Water Supply Interruption',
        description: 'Water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning.',
        time: '10:00 AM',
        icon: Icons.water_drop,
        iconColor: AppColors.error,
        bgColor: AppColors.errorLight,
        category: 'Maintenance',
        isRead: false,
      ),
    ];
  }

  List<PaymentHistoryItem> _initializeMockPaymentHistory() {
    return [
      PaymentHistoryItem(
        month: 'September 2023',
        amount: '₹1,500',
        paidDate: 'Sep 04, 2023',
        transactionId: 'TXN98103829',
        paymentMode: 'UPI',
        receiptNo: 'REC-RES-23-09',
      ),
    ];
  }

  List<MaintenanceTicket> _initializeMockTickets() {
    return [
      MaintenanceTicket(
        id: '#TK-1024',
        title: 'Water seepage in bathroom ceiling',
        category: 'Plumbing',
        description: 'There is continuous dampness and water leaking from the flat above.',
        priority: 'High',
        status: 'In Progress',
        dateRaised: 'Yesterday, 02:30 PM',
      ),
    ];
  }

  List<UserFlat> get flats => List.unmodifiable(_flats);

  /// Unique approved buildings/flats where the current user holds Building Admin rights.
  List<UserFlat> get adminBuildingFlats {
    final seen = <String>{};
    final List<UserFlat> list = [];
    for (final f in _flats) {
      if (f.approvalStatus != 'APPROVED' || !f.isBuildingAdmin) continue;
      final key = f.societyId != null ? 'soc-${f.societyId}' : f.buildingName;
      if (seen.add(key)) {
        list.add(f);
      }
    }
    if (list.isEmpty && _isUserAdmin && _flats.isNotEmpty) {
      final current = activeFlat;
      if (current.approvalStatus == 'APPROVED') {
        list.add(current);
      }
    }
    return list;
  }

  /// True if the user is Admin of the active flat OR any connected building.
  bool get hasAnyAdminAccess => _isUserAdmin || adminBuildingFlats.isNotEmpty;

  /// True only if the CURRENTLY SELECTED building grants Admin access.
  bool get hasActiveBuildingAdminAccess {
    if (_flats.isEmpty) return _isUserAdmin;
    final current = activeFlat;
    return current.approvalStatus == 'APPROVED' && current.isBuildingAdmin;
  }

  /// Returns the active building if it has Admin access, otherwise the first Admin building.
  UserFlat get adminActiveFlat {
    final current = activeFlat;
    if (current.isBuildingAdmin || (_flats.isEmpty && _isUserAdmin)) return current;
    final admins = adminBuildingFlats;
    return admins.isNotEmpty ? admins.first : current;
  }

  bool get hasApprovedFlat => _flats.any((f) => f.approvalStatus == 'APPROVED');

  UserFlat get activeFlat {
    if (_flats.isEmpty) {
      return UserFlat(
        flatNo: 'N/A',
        buildingName: 'No Active Building',
        buildingCode: '',
        city: '',
        dues: '₹0',
        dueDateText: 'No Outstanding Dues',
        status: 'Paid',
        approvalStatus: 'PENDING',
        expenses: const [],
        notices: const [],
        rules: const [],
        activities: const [],
        notifications: const [],
        paymentHistory: const [],
        currentDues: '₹0',
        arrears: '₹0',
        arrearsMonth: '',
        outstandingDetails: const [],
        tickets: const [],
      );
    }
    if (_activeFlatIndex >= 0 &&
        _activeFlatIndex < _flats.length &&
        _flats[_activeFlatIndex].approvalStatus == 'APPROVED') {
      return _flats[_activeFlatIndex];
    }
    final approvedFlats = _flats.where((f) => f.approvalStatus == 'APPROVED').toList();
    if (approvedFlats.isEmpty) {
      return _flats.first; // Fallback to first request (even if pending)
    }
    return approvedFlats.first;
  }

  Future<Map<String, dynamic>?> fetchSocietyArchitecture(int societyId) async {
    try {
      final response = await _authService.getSocietyArchitecture(societyId);
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map) {
          return Map<String, dynamic>.from(data);
        }
      }
    } catch (e) {
      print('[FETCH SOCIETY ARCHITECTURE ERROR] $e');
    }
    return null;
  }

  Future<bool> requestJoinFlat({
    required String flatId,
    String? buildingCode,
    String? preferredApprovalTarget,
  }) async {
    _lastJoinFlatMessage = '';
    _lastJoinApprovalTarget = 'BUILDING_ADMIN';
    _lastJoinApprovalStatus = 'PENDING';
    _lastJoinedFlatId = null;
    try {
      final response = await _authService.joinFlat(
        flatId: flatId,
        buildingCode: buildingCode,
        preferredApprovalTarget: preferredApprovalTarget,
      );
      if (response.data != null && response.data['success'] == true) {
        _lastJoinFlatMessage = response.data['message']?.toString() ?? '';
        final resData = response.data['data'];
        if (resData is Map) {
          if (resData['approvalTarget'] != null) {
            _lastJoinApprovalTarget = resData['approvalTarget'].toString();
          }
          if (resData['approvalStatus'] != null) {
            _lastJoinApprovalStatus = resData['approvalStatus'].toString();
          }
          if (resData['flatId'] != null) {
            _lastJoinedFlatId = resData['flatId'].toString();
          }
        }
        await fetchFlats();
        notifyListeners();
        return true;
      }
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        _lastJoinFlatMessage = e.response?.data['message']?.toString() ?? '';
      }
      print('[REQUEST JOIN FLAT ERROR] $e');
    }
    return false;
  }

  Future<List<dynamic>> searchSocieties(String query) async {
    try {
      final response = await _apiService.get('/societies', queryParameters: {'search': query});
      if (response.data != null && response.data['success'] == true) {
        return response.data['data'] as List<dynamic>;
      }
    } catch (e) {
      print('[SEARCH SOCIETIES ERROR] $e');
    }
    return const [];
  }

  List<SocietyEvent> get events => List.unmodifiable(_events);

  void setProfileImagePath(String? path) {
    _profileImagePath = path;
    notifyListeners();
  }

  void _initializeDefaultFlats() {
    // 1. Residenta, Flat A101 (Mumbai)
    _flats.add(
      UserFlat(
        flatNo: 'A101',
        buildingName: 'Residenta',
        buildingCode: '123456',
        city: 'Mumbai',
        dues: '₹2,500',
        dueDateText: 'Due in 5 days',
        status: 'Unpaid',
        currentDues: '₹1,500',
        arrears: '₹1,000',
        arrearsMonth: 'Sep 2023',
        outstandingDetails: [
          OutstandingDetail(
            id: 'mock-res-sep-2023',
            month: 'September 2023',
            amount: '₹1,000',
            dueDate: '2023-09-25',
            status: 'Overdue',
            billNo: '101\\23-24',
            billDate: '2023-09-01',
            baseAmount: 1000.0,
            monthNumber: 9,
            yearNumber: 2023,
            rawStatus: 'OVERDUE',
          ),
          OutstandingDetail(
            id: 'mock-res-oct-2023',
            month: 'October 2023',
            amount: '₹1,500',
            dueDate: '2023-10-25',
            status: 'Current',
            billNo: '102\\23-24',
            billDate: '2023-10-01',
            baseAmount: 1500.0,
            monthNumber: 10,
            yearNumber: 2023,
            rawStatus: 'PENDING',
          ),
        ],
        expenses: [
          ExpenseItem(
            icon: Icons.bolt,
            title: 'Electricity Bill',
            subtitle: 'Common areas & lifts',
            amount: '₹45,000',
            date: 'Paid on Oct 05',
          ),
          ExpenseItem(
            icon: Icons.water_drop,
            title: 'Water Supply',
            subtitle: 'Municipal charges',
            amount: '₹22,000',
            date: 'Paid on Oct 08',
          ),
          ExpenseItem(
            icon: Icons.cleaning_services,
            title: 'Housekeeping',
            subtitle: 'Monthly salary',
            amount: '₹35,000',
            date: 'Paid on Oct 01',
          ),
          ExpenseItem(
            icon: Icons.elevator,
            title: 'Elevator AMC',
            subtitle: 'Quarterly maintenance',
            amount: '₹15,000',
            date: 'Due Oct 15',
          ),
        ],
        notices: [
          NoticeItem(
            tag: 'Urgent',
            tagColor: AppColors.error,
            tagBg: AppColors.errorLight,
            date: 'Today, 10:00 AM',
            title: 'Water Supply Interruption',
            description: 'Water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning. Please store water accordingly.',
          ),
          NoticeItem(
            tag: 'Maintenance',
            tagColor: AppColors.warning,
            tagBg: AppColors.warningLight,
            date: 'Yesterday',
            title: 'Lift A Servicing',
            description: 'Lift A in the main wing will be under routine maintenance on Saturday. Please use Lift B.',
          ),
          NoticeItem(
            tag: 'Event',
            tagColor: AppColors.primary,
            tagBg: AppColors.primaryLight,
            date: 'Oct 10, 2023',
            title: 'Diwali Celebration Meeting',
            description: 'All residents are invited to the clubhouse to discuss the upcoming Diwali celebrations and cultural events.',
          ),
        ],
        rules: [
          '1. Parking Rules: Park vehicles only in the designated slots allocated to your flat. Visitor parking is strictly for guests for a maximum of 4 hours.',
          '2. Noise Restrictions: Avoid loud music and construction work between 10:00 PM and 7:00 AM to respect neighbors.',
          '3. Waste Management: Segregate wet and dry waste before disposal. Trash is collected every morning at 8:00 AM.',
          '4. Pet Policy: Pets must be leashed in common areas. Owners are responsible for cleaning up after their pets immediately.',
          '5. Common Areas: Do not leave personal items like shoes or bicycles in corridors or staircases.',
        ],
        activities: [
          ActivityItem(
            icon: Icons.check_circle,
            color: AppColors.success,
            title: 'Maintenance Paid',
            subtitle: 'Sep 2023 dues cleared',
            date: 'Oct 02',
          ),
          ActivityItem(
            icon: Icons.build,
            color: AppColors.warning,
            title: 'Ticket Raised',
            subtitle: 'Plumbing issue in kitchen',
            date: 'Sep 28',
          ),
        ],
        notifications: [
          AppNotification(
            id: 'res_1',
            title: 'Water Supply Interruption',
            description: 'Water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning. Please store water.',
            time: '10:00 AM',
            icon: Icons.water_drop,
            iconColor: AppColors.error,
            bgColor: AppColors.errorLight,
            category: 'Maintenance',
            isRead: false,
          ),
          AppNotification(
            id: 'res_2',
            title: 'Maintenance Bill Generated',
            description: 'Monthly dues of ₹2,500 generated for Flat A101.',
            time: '2 days ago',
            icon: Icons.receipt_long,
            iconColor: AppColors.primary,
            bgColor: AppColors.primaryLight,
            category: 'Billing',
            isRead: true,
          ),
          AppNotification(
            id: 'res_3',
            title: 'Courier Approved',
            description: 'Security approved entry of Amazon Delivery Partner.',
            time: '3 hours ago',
            icon: Icons.local_shipping,
            iconColor: AppColors.success,
            bgColor: AppColors.successLight,
            category: 'Security',
            isRead: false,
          ),
          AppNotification(
            id: 'res_4',
            title: 'Diwali Celebration Meeting',
            description: 'Join society meeting at clubhouse tonight at 8:00 PM.',
            time: 'Yesterday',
            icon: Icons.groups,
            iconColor: AppColors.info,
            bgColor: AppColors.infoLight,
            category: 'Event',
            isRead: true,
          ),
        ],
        paymentHistory: [
          PaymentHistoryItem(
            month: 'August 2023',
            amount: '₹1,500',
            paidDate: 'Paid Aug 05, 2023',
            transactionId: 'TXN97204928',
            paymentMode: 'Net Banking',
            receiptNo: 'REC-RES-23-08',
            billNo: '099\\23-24',
            billDate: '2023-08-01',
            baseAmount: 1500.0,
            monthNumber: 8,
            yearNumber: 2023,
          ),
          PaymentHistoryItem(
            month: 'July 2023',
            amount: '₹1,500',
            paidDate: 'Paid Jul 03, 2023',
            transactionId: 'TXN95901928',
            paymentMode: 'UPI',
            receiptNo: 'REC-RES-23-07',
            billNo: '098\\23-24',
            billDate: '2023-07-01',
            baseAmount: 1500.0,
            monthNumber: 7,
            yearNumber: 2023,
          ),
          PaymentHistoryItem(
            month: 'June 2023',
            amount: '₹1,500',
            paidDate: 'Paid Jun 04, 2023',
            transactionId: 'TXN94103829',
            paymentMode: 'UPI',
            receiptNo: 'REC-RES-23-06',
            billNo: '097\\23-24',
            billDate: '2023-06-01',
            baseAmount: 1500.0,
            monthNumber: 6,
            yearNumber: 2023,
          ),
        ],
        tickets: [
          MaintenanceTicket(
            id: '#TK-1024',
            title: 'Water seepage in bathroom ceiling',
            category: 'Plumbing',
            description: 'There is continuous dampness and water leaking from the flat above (A201) near the bathroom pipe junction.',
            priority: 'High',
            status: 'In Progress',
            dateRaised: 'Yesterday, 02:30 PM',
            assignedTechnician: 'Ramesh Kumar',
            technicianPhone: '+91 99887 76655',
          ),
          MaintenanceTicket(
            id: '#TK-0985',
            title: 'Balcony light switch sparking',
            category: 'Electrical',
            description: 'The main toggle switch in the balcony is sparking when turned on. Needs urgent replacement of switch block.',
            priority: 'Medium',
            status: 'Resolved',
            dateRaised: 'May 12, 2026',
            assignedTechnician: 'Suresh Patil',
            technicianPhone: '+91 98765 01234',
          ),
        ],
      ),
    );

    // 2. Green Valley Apartments, Flat B502 (Pune)
    _flats.add(
      UserFlat(
        flatNo: 'B502',
        buildingName: 'Green Valley Apartments',
        buildingCode: '882910',
        city: 'Pune',
        dues: '₹7,400',
        dueDateText: 'Due in 12 days',
        status: 'Unpaid',
        currentDues: '₹1,800',
        arrears: '₹5,600',
        arrearsMonth: 'May - Aug 2023',
        outstandingDetails: [
          OutstandingDetail(
            id: 'mock-gv-may-2023',
            month: 'May 2023',
            amount: '₹1,400',
            dueDate: '2023-05-25',
            status: 'Overdue',
            billNo: '201\\23-24',
            billDate: '2023-05-01',
            baseAmount: 1400.0,
            monthNumber: 5,
            yearNumber: 2023,
            rawStatus: 'OVERDUE',
          ),
          OutstandingDetail(
            id: 'mock-gv-jun-2023',
            month: 'June 2023',
            amount: '₹1,400',
            dueDate: '2023-06-25',
            status: 'Overdue',
            billNo: '202\\23-24',
            billDate: '2023-06-01',
            baseAmount: 1400.0,
            monthNumber: 6,
            yearNumber: 2023,
            rawStatus: 'OVERDUE',
          ),
          OutstandingDetail(
            id: 'mock-gv-jul-2023',
            month: 'July 2023',
            amount: '₹1,400',
            dueDate: '2023-07-25',
            status: 'Overdue',
            billNo: '203\\23-24',
            billDate: '2023-07-01',
            baseAmount: 1400.0,
            monthNumber: 7,
            yearNumber: 2023,
            rawStatus: 'OVERDUE',
          ),
          OutstandingDetail(
            id: 'mock-gv-aug-2023',
            month: 'August 2023',
            amount: '₹1,400',
            dueDate: '2023-08-25',
            status: 'Overdue',
            billNo: '204\\23-24',
            billDate: '2023-08-01',
            baseAmount: 1400.0,
            monthNumber: 8,
            yearNumber: 2023,
            rawStatus: 'OVERDUE',
          ),
          OutstandingDetail(
            id: 'mock-gv-oct-2023',
            month: 'October 2023',
            amount: '₹1,800',
            dueDate: '2023-10-25',
            status: 'Current',
            billNo: '206\\23-24',
            billDate: '2023-10-01',
            baseAmount: 1800.0,
            monthNumber: 10,
            yearNumber: 2023,
            rawStatus: 'PENDING',
          ),
        ],
        expenses: [
          ExpenseItem(
            icon: Icons.security,
            title: 'Security Salaries',
            subtitle: '3 shifts security team',
            amount: '₹50,000',
            date: 'Paid on Oct 02',
          ),
          ExpenseItem(
            icon: Icons.eco,
            title: 'Garden Maintenance',
            subtitle: 'Landscaping services',
            amount: '₹18,000',
            date: 'Paid on Oct 06',
          ),
          ExpenseItem(
            icon: Icons.local_gas_station,
            title: 'Generator Fuel',
            subtitle: 'Diesel for power backup',
            amount: '₹12,000',
            date: 'Paid on Oct 10',
          ),
          ExpenseItem(
            icon: Icons.delete,
            title: 'Garbage Disposal',
            subtitle: 'Municipal waste cleanup',
            amount: '₹8,000',
            date: 'Due Oct 20',
          ),
        ],
        notices: [
          NoticeItem(
            tag: 'Urgent',
            tagColor: AppColors.error,
            tagBg: AppColors.errorLight,
            date: 'Yesterday, 4:00 PM',
            title: 'Generator Maintenance',
            description: 'The backup generator will be offline for servicing on Friday from 1 PM to 3 PM. Expect brief power fluctuations.',
          ),
          NoticeItem(
            tag: 'Event',
            tagColor: AppColors.primary,
            tagBg: AppColors.primaryLight,
            date: 'Oct 12, 2023',
            title: 'Garbage Segregation Workshop',
            description: 'Learn how to segregate wet and dry waste correctly. Joining session this Sunday at 11 AM in the central courtyard.',
          ),
        ],
        rules: [
          '1. Speed Limits: Maximum speed of 10 km/h for all vehicles inside the society gates for resident safety.',
          '2. Club House Booking: Club house must be booked at least 7 days in advance via the manager desk.',
          '3. Dry Waste Only: Please throw only recyclable items in the community blue bins.',
        ],
        activities: [
          ActivityItem(
            icon: Icons.event,
            color: AppColors.info,
            title: 'Club House Booked',
            subtitle: 'Reserved for birthday party',
            date: 'Oct 09',
          ),
          ActivityItem(
            icon: Icons.check_circle,
            color: AppColors.success,
            title: 'Maintenance Paid',
            subtitle: 'Aug 2023 dues cleared',
            date: 'Sep 30',
          ),
        ],
        notifications: [
          AppNotification(
            id: 'gv_1',
            title: 'Generator Servicing Friday',
            description: 'The backup generator will be offline Friday from 1 PM to 3 PM.',
            time: 'Yesterday',
            icon: Icons.bolt,
            iconColor: AppColors.warning,
            bgColor: AppColors.warningLight,
            category: 'Maintenance',
            isRead: false,
          ),
          AppNotification(
            id: 'gv_2',
            title: 'Maintenance Dues Outstanding',
            description: 'Please clear your outstanding maintenance dues of ₹3,200.',
            time: '5 days ago',
            icon: Icons.receipt_long,
            iconColor: AppColors.error,
            bgColor: AppColors.errorLight,
            category: 'Billing',
            isRead: false,
          ),
          AppNotification(
            id: 'gv_3',
            title: 'Garbage Segregation Workshop',
            description: 'Learn waste segregation this Sunday at 11 AM in the central courtyard.',
            time: 'Oct 12',
            icon: Icons.recycling,
            iconColor: AppColors.primary,
            bgColor: AppColors.primaryLight,
            category: 'Event',
            isRead: true,
          ),
        ],
        paymentHistory: [
          PaymentHistoryItem(
            month: 'September 2023',
            amount: '₹1,800',
            paidDate: 'Sep 02, 2023',
            transactionId: 'TXN73928190',
            paymentMode: 'UPI',
            receiptNo: 'REC-GRN-23-09',
          ),
          PaymentHistoryItem(
            month: 'August 2023',
            amount: '₹1,800',
            paidDate: 'Aug 04, 2023',
            transactionId: 'TXN72901928',
            paymentMode: 'Card',
            receiptNo: 'REC-GRN-23-08',
          ),
        ],
        tickets: [
          MaintenanceTicket(
            id: '#TK-2035',
            title: 'Elevator auto-door stuck repeatedly',
            category: 'Other',
            description: 'The automatic sliding doors of Lift B are stalling on the 5th floor. Needs servicing.',
            priority: 'Medium',
            status: 'Pending',
            dateRaised: '2 days ago',
          ),
        ],
      ),
    );

    // 3. Sunrise Towers, Flat C1204 (Bangalore)
    _flats.add(
      UserFlat(
        flatNo: 'C1204',
        buildingName: 'Sunrise Towers',
        buildingCode: '552199',
        city: 'Bangalore',
        dues: '₹0',
        dueDateText: 'No Outstanding Dues',
        status: 'Paid',
        currentDues: '₹0',
        arrears: '₹0',
        arrearsMonth: '',
        expenses: [
          ExpenseItem(
            icon: Icons.pool,
            title: 'Pool Cleaning',
            subtitle: 'Chemical treatment & labor',
            amount: '₹10,000',
            date: 'Paid on Oct 04',
          ),
          ExpenseItem(
            icon: Icons.videocam,
            title: 'CCTV Camera Repairs',
            subtitle: 'Main gate camera replacement',
            amount: '₹8,500',
            date: 'Paid on Oct 07',
          ),
          ExpenseItem(
            icon: Icons.fire_extinguisher,
            title: 'Fire Safety Drill',
            subtitle: 'Annual safety certification',
            amount: '₹25,000',
            date: 'Paid on Oct 09',
          ),
        ],
        notices: [
          NoticeItem(
            tag: 'Event',
            tagColor: AppColors.primary,
            tagBg: AppColors.primaryLight,
            date: 'Oct 08, 2023',
            title: 'Poolside BBQ Night',
            description: 'Join us this Saturday at 7 PM for a resident get-together by the swimming pool. Snacks and beverages provided.',
          ),
          NoticeItem(
            tag: 'Maintenance',
            tagColor: AppColors.warning,
            tagBg: AppColors.warningLight,
            date: 'Oct 05, 2023',
            title: 'CCTV Installation',
            description: 'New high-definition cameras are being installed across all lift lobbies to enhance building security.',
          ),
        ],
        rules: [
          '1. Pool Timings: The swimming pool is open from 6:00 AM to 9:00 PM only. Wearing proper swimwear is mandatory.',
          '2. Balcony Safety: Do not hang heavy objects or plant pots outside the balcony safety grill.',
        ],
        activities: [
          ActivityItem(
            icon: Icons.check_circle,
            color: AppColors.success,
            title: 'Maintenance Paid',
            subtitle: 'Oct 2023 dues cleared',
            date: 'Oct 04',
          ),
          ActivityItem(
            icon: Icons.directions_car,
            color: AppColors.info,
            title: 'Guest Parking Approved',
            subtitle: 'Slot V-4 reserved for guest',
            date: 'Oct 11',
          ),
        ],
        notifications: [
          AppNotification(
            id: 'st_1',
            title: 'Maintenance Paid Successfully',
            description: 'Dues of ₹1,800 received and cleared for Flat C1204.',
            time: 'Oct 04',
            icon: Icons.check_circle,
            iconColor: AppColors.success,
            bgColor: AppColors.successLight,
            category: 'Billing',
            isRead: true,
          ),
          AppNotification(
            id: 'st_2',
            title: 'Poolside BBQ Event RSVP',
            description: 'BBQ event scheduled this Saturday at 7 PM. Join the fun!',
            time: 'Oct 08',
            icon: Icons.local_fire_department,
            iconColor: AppColors.primary,
            bgColor: AppColors.primaryLight,
            category: 'Event',
            isRead: false,
          ),
        ],
        paymentHistory: [
          PaymentHistoryItem(
            month: 'September 2023',
            amount: '₹2,200',
            paidDate: 'Sep 05, 2023',
            transactionId: 'TXN58291038',
            paymentMode: 'Net Banking',
            receiptNo: 'REC-SUN-23-09',
          ),
          PaymentHistoryItem(
            month: 'August 2023',
            amount: '₹2,200',
            paidDate: 'Aug 05, 2023',
            transactionId: 'TXN57291029',
            paymentMode: 'UPI',
            receiptNo: 'REC-SUN-23-08',
          ),
          PaymentHistoryItem(
            month: 'July 2023',
            amount: '₹2,200',
            paidDate: 'Jul 04, 2023',
            transactionId: 'TXN56291018',
            paymentMode: 'UPI',
            receiptNo: 'REC-SUN-23-07',
          ),
        ],
        tickets: [],
      ),
    );
  }

  // Profile Edit
  void updateProfile(String name, String email, String phone) {
    _userName = name;
    _userEmail = email;
    _userPhone = phone;
    notifyListeners();
  }

  // Switching Flats
  Future<void> switchActiveFlat(int index) async {
    if (index >= 0 && index < _flats.length) {
      if (_flats[index].approvalStatus != 'APPROVED') {
        return;
      }
      final targetFlat = _flats[index];
      final isTargetAdmin =
          targetFlat.approvalStatus == 'APPROVED' && targetFlat.isBuildingAdmin;
      _activeFlatIndex = index;
      _isUserAdmin = isTargetAdmin;
      if (!isTargetAdmin) {
        _isAdminMode = false;
        _adminFlats.clear();
        _adminBills.clear();
        _adminBillsSummary = null;
        _adminBillingMeta = null;
        _adminBillsPagination = null;
        _adminWingSummary = [];
        _pendingRequests.clear();
        _adminCommitteeFlats.clear();
        _adminCommitteeSummary = null;
        _incomes.clear();
        _totalIncomes = 0.0;
      }
      notifyListeners();

      final flatId = targetFlat.flatId;
      if (flatId != null) {
        try {
          final response = await _authService.switchFlat(flatId);
          if (response.data != null && response.data['success'] == true) {
            final resData = response.data['data'];
            if (resData is Map && resData['token'] != null) {
              final userJson = resData['user'] as Map<String, dynamic>?;
              await _apiService.saveToken(
                resData['token'].toString(),
                role: userJson?['role']?.toString(),
                name: userJson?['name']?.toString(),
                phone: userJson?['phone']?.toString(),
              );
              if (userJson != null) {
                final isAdmin = (userJson['role'] == 'ADMIN') && isTargetAdmin;
                _isUserAdmin = isAdmin;
                if (!isAdmin) {
                  _isAdminMode = false;
                  _adminFlats.clear();
                  _adminBills.clear();
                  _adminBillsSummary = null;
                  _adminBillingMeta = null;
                  _adminBillsPagination = null;
                  _adminWingSummary = [];
                  _pendingRequests.clear();
                  _adminCommitteeFlats.clear();
                  _adminCommitteeSummary = null;
                  _incomes.clear();
                  _totalIncomes = 0.0;
                } else {
                  fetchAdminFlats();
                  fetchAdminBills();
                  fetchPendingRequests();
                  fetchAdminCommitteeFlats();
                  fetchIncomes();
                }
              }
            }
            // Re-fetch all dynamic data for the newly active flat
            _resetExpenseFilterState();
            fetchDashboard();
            fetchRules();
            fetchNotices();
            fetchExpenses();
            fetchBills();
            fetchCommitteeMembers();
            fetchFlatPendingRequests();
          }
        } catch (e) {
          print('[SWITCH FLAT ERROR] $e');
        }
      }
    }
  }

  // Adding building / flat address
  void addFlat(String buildingName, String city, String flatNo, String buildingCode) {
    // Generate some default dummy data for the newly added building address
    _flats.add(
      UserFlat(
        flatNo: flatNo,
        buildingName: buildingName,
        buildingCode: buildingCode,
        city: city,
        dues: '₹1,800',
        dueDateText: 'Due in 15 days',
        status: 'Unpaid',
        currentDues: '₹1,800',
        arrears: '₹0',
        arrearsMonth: '',
        expenses: [
          ExpenseItem(
            icon: Icons.bolt,
            title: 'Utility Bills',
            subtitle: 'Pumping and common lights',
            amount: '₹12,000',
            date: 'Paid on Oct 11',
          ),
          ExpenseItem(
            icon: Icons.security,
            title: 'Security Fees',
            subtitle: 'Day shift guard salary',
            amount: '₹15,000',
            date: 'Due Oct 25',
          ),
        ],
        notices: [
          NoticeItem(
            tag: 'Maintenance',
            tagColor: AppColors.warning,
            tagBg: AppColors.warningLight,
            date: 'Today',
            title: 'Building Maintenance Notice',
            description: 'Standard annual elevator safety inspection will take place this Thursday. Briefly offline 1PM - 3PM.',
          ),
        ],
        rules: [
          '1. Common Area Etiquette: Keep common areas clean and free of litter.',
          '2. Guest Parking: Guests can park only in the visitor zone for up to 6 hours.',
        ],
        activities: [
          ActivityItem(
            icon: Icons.add_home,
            color: AppColors.primary,
            title: 'Flat Registered',
            subtitle: 'Added Flat $flatNo in $buildingName',
            date: 'Just now',
          ),
        ],
        notifications: [
          AppNotification(
            id: 'new_flat_${_flats.length + 1}',
            title: 'Welcome to $buildingName',
            description: 'Flat $flatNo registered under Saad\'s profile.',
            time: 'Just now',
            icon: Icons.add_home,
            iconColor: AppColors.primary,
            bgColor: AppColors.primaryLight,
            category: 'Billing',
            isRead: false,
          ),
        ],
        paymentHistory: [],
        tickets: [],
      ),
    );
    // Switch to the newly added flat automatically!
    _activeFlatIndex = _flats.length - 1;
    notifyListeners();
  }

  // Adding / Updating / Deleting Notice on active society
  Future<bool> addNotice(String category, String title, String description) async {
    String typeStr = 'NOTICE';
    final catUpper = category.trim().toUpperCase();
    if (catUpper == 'URGENT' || catUpper == 'ALERT') {
      typeStr = 'ALERT';
    } else if (catUpper == 'MAINTENANCE' || catUpper == 'ANNOUNCEMENT') {
      typeStr = 'ANNOUNCEMENT';
    } else if (catUpper == 'EVENT') {
      typeStr = 'EVENT';
    }

    try {
      final response = await _apiService.post('/admin/notices', data: {
        'title': title,
        'body': description,
        'type': typeStr,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchNotices();
        return true;
      }
    } catch (e) {
      print('[ADD NOTICE ERROR] $e');
    }
    return false;
  }

  Future<bool> updateNotice(String noticeId, String category, String title, String description) async {
    String typeStr = 'NOTICE';
    final catUpper = category.trim().toUpperCase();
    if (catUpper == 'URGENT' || catUpper == 'ALERT') {
      typeStr = 'ALERT';
    } else if (catUpper == 'MAINTENANCE' || catUpper == 'ANNOUNCEMENT') {
      typeStr = 'ANNOUNCEMENT';
    } else if (catUpper == 'EVENT') {
      typeStr = 'EVENT';
    }

    try {
      final response = await _apiService.put('/admin/notices/$noticeId', data: {
        'title': title,
        'body': description,
        'type': typeStr,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchNotices();
        return true;
      }
    } catch (e) {
      print('[UPDATE NOTICE ERROR] $e');
    }
    return false;
  }

  Future<bool> deleteNotice(int index, {String? noticeId}) async {
    String? targetId = noticeId;
    if (targetId == null || targetId.isEmpty) {
      if (index < 0 || index >= _rawNotices.length) return false;
      targetId = _rawNotices[index]['id']?.toString();
    }
    if (targetId == null || targetId.isEmpty) return false;

    try {
      final response = await _apiService.delete('/admin/notices/$targetId');
      if (response.data != null && response.data['success'] == true) {
        await fetchNotices();
        return true;
      }
    } catch (e) {
      print('[DELETE NOTICE ERROR] $e');
    }
    return false;
  }

  // Mark all notifications as read for the active flat
  void markAllNotificationsAsRead() {
    final active = activeFlat;
    final updatedNotifications = active.notifications.map((notif) {
      return notif.copyWith(isRead: true);
    }).toList();

    _flats[_activeFlatIndex] = active.copyWith(notifications: updatedNotifications);
    notifyListeners();
  }

  // Mark specific notification as read
  void markNotificationAsRead(String id) {
    final active = activeFlat;
    final updatedNotifications = active.notifications.map((notif) {
      if (notif.id == id) {
        return notif.copyWith(isRead: true);
      }
      return notif;
    }).toList();

    _flats[_activeFlatIndex] = active.copyWith(notifications: updatedNotifications);
    notifyListeners();
  }

  // Process payment of dues (single bill, current, arrears, or total)
  Future<bool> payActiveFlatDues(
    String amountPaid,
    String type, {
    String? billId,
    String method = 'UPI',
  }) async {
    final active = activeFlat;
    final details = active.outstandingDetails;
    if (details.isEmpty) return false;

    final List<OutstandingDetail> billsToPay = [];
    if (billId != null && billId.isNotEmpty) {
      final matched = details.where((d) => d.id == billId).toList();
      billsToPay.addAll(matched);
    } else if (type == 'all') {
      billsToPay.addAll(details);
    } else if (type == 'current') {
      billsToPay.addAll(details.where((d) => !d.isOverdue));
    } else if (type == 'arrears' || type == 'all_arrears') {
      billsToPay.addAll(details.where((d) => d.isOverdue));
    } else if (type == 'oldest_arrears') {
      final overdue = details.where((d) => d.isOverdue).toList();
      if (overdue.isNotEmpty) {
        final sortedOverdue = List<OutstandingDetail>.from(overdue)
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        billsToPay.add(sortedOverdue.first);
      }
    }

    if (billsToPay.isEmpty) return false;

    // Offline / mock flat simulation when no backend flatId exists
    if (active.flatId == null || active.flatId!.isEmpty) {
      final paidIds = billsToPay.map((b) => b.id).toSet();
      final remaining = details.where((d) => !paidIds.contains(d.id)).toList();
      final now = DateTime.now();
      final paidLabel = 'Paid ${BillingFormatters.formatFriendlyDate(now.toIso8601String())}';
      final newReceipts = billsToPay.map((b) {
        final txn = 'TXN-${now.millisecondsSinceEpoch.toString().substring(7)}';
        return PaymentHistoryItem(
          billId: b.id,
          monthNumber: b.monthNumber,
          yearNumber: b.yearNumber,
          month: b.month,
          amount: b.amount,
          paidDate: paidLabel,
          transactionId: txn,
          paymentMode: method,
          receiptNo: 'REC-$txn',
          billNo: b.billNo,
          billDate: b.billDate,
          amountInWords: b.amountInWords,
          baseAmount: b.baseAmount,
          breakdown: b.breakdown,
          lateFee: b.lateFee,
          fineAmount: b.fineAmount,
          fineReason: b.fineReason,
          deductionAmount: b.deductionAmount,
          deductionReason: b.deductionReason,
        );
      }).toList();

      final summary = _computeFlatDuesSummary(remaining);
      final realIdx = _flats.indexOf(active);
      if (realIdx >= 0) {
        _flats[realIdx] = active.copyWith(
          outstandingDetails: remaining,
          paymentHistory: [...newReceipts, ...active.paymentHistory],
          dues: summary['dues'],
          currentDues: summary['currentDues'],
          arrears: summary['arrears'],
          arrearsMonth: summary['arrearsMonth'],
          dueDateText: summary['dueDateText'],
          status: summary['status'],
        );
        notifyListeners();
      }
      return true;
    }

    try {
      for (final bill in billsToPay) {
        final double amt = bill.numericAmount;
        if (amt > 0 && bill.id.isNotEmpty) {
          await _paymentService.payBill(bill.id, amt, method);
        }
      }
      // Re-fetch flats & bills to dynamically update all balances and receipts
      await fetchFlats();
      return true;
    } catch (e) {
      print('[PAY OUTSTANDING DUES ERROR] $e');
      return false;
    }
  }

  // Raise a new maintenance ticket
  void raiseMaintenanceTicket(String title, String type, String description, String priority) {
    final active = activeFlat;
    final ticketId = '#TK-${1000 + DateTime.now().millisecondsSinceEpoch % 9000}';

    final newTicket = MaintenanceTicket(
      id: ticketId,
      title: title,
      category: type,
      description: description,
      priority: priority,
      status: 'Pending',
      dateRaised: 'Today, Just now',
    );
    final updatedTickets = List<MaintenanceTicket>.from(active.tickets)..insert(0, newTicket);

    // Add activity log
    final newActivity = ActivityItem(
      icon: Icons.handyman,
      color: priority == 'High' 
          ? AppColors.error 
          : (priority == 'Medium' ? Colors.orange : AppColors.primary),
      title: 'Ticket Raised $ticketId',
      subtitle: '$type: $title',
      date: 'Just now',
    );
    final updatedActivities = List<ActivityItem>.from(active.activities)..insert(0, newActivity);

    // Add notification card
    final newNotification = AppNotification(
      id: 'ticket_${DateTime.now().millisecondsSinceEpoch}',
      title: 'New Support Ticket Raised',
      description: 'Your ticket $ticketId ($type) has been registered with priority $priority.',
      time: 'Just now',
      icon: Icons.assignment_outlined,
      iconColor: AppColors.primary,
      bgColor: AppColors.primaryLight,
      category: 'Maintenance',
      isRead: false,
    );
    final updatedNotifications = List<AppNotification>.from(active.notifications)..insert(0, newNotification);

    _flats[_activeFlatIndex] = active.copyWith(
      tickets: updatedTickets,
      activities: updatedActivities,
      notifications: updatedNotifications,
    );
    
    notifyListeners();
  }





  // Toggle event RSVP status
  void toggleEventRSVP(String eventId, String status) {
    final eventIndex = _events.indexWhere((e) => e.id == eventId);
    if (eventIndex == -1) return;

    final event = _events[eventIndex];
    final oldRSVP = event.userRSVPStatus;
    
    int newCount = event.attendingCount;
    if (oldRSVP == 'going' && status != 'going') {
      newCount = (newCount - 1).clamp(0, 10000);
    } else if (oldRSVP != 'going' && status == 'going') {
      newCount += 1;
    }

    _events[eventIndex] = event.copyWith(
      userRSVPStatus: status,
      attendingCount: newCount,
    );

    // Log to notification/activity
    final active = activeFlat;
    if (status == 'going') {
      final newActivity = ActivityItem(
        icon: Icons.star,
        color: AppColors.primary,
        title: 'RSVP: Attending Event',
        subtitle: event.title,
        date: 'Just now',
      );
      final updatedActivities = List<ActivityItem>.from(active.activities)..insert(0, newActivity);

      final newNotification = AppNotification(
        id: 'rsvp_${DateTime.now().millisecondsSinceEpoch}',
        title: 'RSVP Confirmed',
        description: 'You are marked as attending: "${event.title}". See you there!',
        time: 'Just now',
        icon: Icons.star,
        iconColor: AppColors.primary,
        bgColor: AppColors.primaryLight,
        category: 'Event',
        isRead: false,
      );
      final updatedNotifications = List<AppNotification>.from(active.notifications)..insert(0, newNotification);

      _flats[_activeFlatIndex] = active.copyWith(
        activities: updatedActivities,
        notifications: updatedNotifications,
      );
    }

    notifyListeners();
  }

  // Toggle Admin Mode
  void toggleAdminMode() {
    _isAdminMode = !_isAdminMode;
    notifyListeners();
  }

  // Set Admin Mode directly
  void setAdminMode(bool value) {
    _isAdminMode = value;
    notifyListeners();
  }

  /// Switches active flat context to an Admin building (for multi-building admins
  /// or switching from a resident-only building into an administered building) and activates Admin Mode.
  Future<bool> switchToAdminBuilding(UserFlat targetFlat) async {
    int idx = -1;
    if (targetFlat.flatId != null) {
      idx = _flats.indexWhere((f) => f.flatId == targetFlat.flatId);
    }
    if (idx < 0 && targetFlat.societyId != null) {
      idx = _flats.indexWhere(
        (f) => f.societyId == targetFlat.societyId && f.isBuildingAdmin,
      );
    }
    if (idx < 0) {
      idx = _flats.indexOf(targetFlat);
    }
    if (idx >= 0 && idx != _activeFlatIndex) {
      await switchActiveFlat(idx);
    }
    if (targetFlat.approvalStatus == 'APPROVED' && targetFlat.isBuildingAdmin) {
      _isUserAdmin = true;
      _isAdminMode = true;
      notifyListeners();
      return true;
    }
    if (_flats.isEmpty && _isUserAdmin) {
      _isAdminMode = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  void setAdminBills(List<dynamic> bills) {
    _adminBills = bills;
    _adminBillsPagination = null;
    _adminWingSummary = [];
    notifyListeners();
  }

  void setAdminBillingMeta(Map<String, dynamic>? meta) {
    _adminBillingMeta = meta;
    notifyListeners();
  }

  void setFlatsForTest(List<UserFlat> flats, {int activeIndex = 0}) {
    _flats
      ..clear()
      ..addAll(flats);
    _activeFlatIndex = flats.isEmpty
        ? 0
        : activeIndex.clamp(0, flats.length - 1);
    if (_flats.isNotEmpty) {
      final current = _flats[_activeFlatIndex];
      _isUserAdmin = current.approvalStatus == 'APPROVED' && current.isBuildingAdmin;
      if (!_isUserAdmin) {
        _isAdminMode = false;
      }
    }
    notifyListeners();
  }

  void setFlatPendingRequestsForTest(List<dynamic> requests) {
    _flatPendingRequests = List<dynamic>.from(requests);
    notifyListeners();
  }

  void setAdminFlatsForTest(List<dynamic> flats) {
    _adminFlats = List<dynamic>.from(flats);
    notifyListeners();
  }

  // Add an expense to the active flat
  Future<void> addExpenseItem(ExpenseItem item) async {
    // 1. Optimistic UI update: Immediately insert into the active flat's expense list
    final idx = activeFlatIndex;
    if (idx >= 0 && idx < _flats.length) {
      final currentList = List<ExpenseItem>.from(_flats[idx].expenses);
      currentList.insert(0, item);
      _flats[idx] = _flats[idx].copyWith(expenses: currentList);
      notifyListeners();
    }

    String category = 'OTHER';
    if (item.icon == Icons.water_drop) {
      category = 'WATER';
    } else if (item.icon == Icons.cleaning_services) {
      category = 'CLEANING';
    } else if (item.icon == Icons.security) {
      category = 'SECURITY';
    } else if (item.icon == Icons.elevator) {
      category = 'LIFT';
    } else if (item.icon == Icons.build || item.icon == Icons.handyman) {
      category = 'REPAIRS';
    }

    final double amount = double.tryParse(item.amount.replaceAll('₹', '').replaceAll(',', '').trim()) ?? 0.0;
    final now = DateTime.now();

    try {
      final response = await _expenseService.createExpense(
        category: category,
        amount: amount,
        description: '${item.title}: ${item.subtitle}',
        month: now.month,
        year: now.year,
      );

      if (response.data != null && response.data['success'] == true) {
        await fetchExpenses();
        await fetchDashboard();
      }
    } catch (e) {
      print('[ADD EXPENSE ERROR] $e');
    }
  }

  // Add / Update / Delete rule
  Future<bool> addRule(String ruleText, {String? title, String? description}) async {
    String resolvedTitle;
    String resolvedDescription;
    if (title != null) {
      resolvedTitle = title.trim();
      resolvedDescription = (description ?? '').trim();
    } else {
      final parts = ruleText.split(':');
      resolvedTitle = parts.isNotEmpty ? parts[0].trim() : 'Rule';
      resolvedDescription = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';
    }

    try {
      final response = await _apiService.post('/admin/rules', data: {
        'title': resolvedTitle,
        'description': resolvedDescription,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchRules();
        return true;
      }
    } catch (e) {
      print('[ADD RULE ERROR] $e');
    }
    return false;
  }

  Future<bool> updateRule(String ruleId, {required String title, required String description}) async {
    try {
      final response = await _apiService.put('/admin/rules/$ruleId', data: {
        'title': title.trim(),
        'description': description.trim(),
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchRules();
        return true;
      }
    } catch (e) {
      print('[UPDATE RULE ERROR] $e');
    }
    return false;
  }

  // Delete rule
  Future<bool> deleteRule(int index, {String? ruleId}) async {
    String? targetId = ruleId;
    if (targetId == null || targetId.isEmpty) {
      if (index < 0 || index >= _rawRules.length) return false;
      targetId = _rawRules[index]['id']?.toString();
    }
    if (targetId == null || targetId.isEmpty) return false;

    try {
      final response = await _apiService.delete('/admin/rules/$targetId');
      if (response.data != null && response.data['success'] == true) {
        await fetchRules();
        return true;
      }
    } catch (e) {
      print('[DELETE RULE ERROR] $e');
    }
    return false;
  }

  // Generate monthly bills for flat owners
  void generateMonthlyBills(String monthName, int flatMaintenanceFee, int arrearsFee) {
    final active = activeFlat;
    
    int total = flatMaintenanceFee + arrearsFee;
    
    String updatedDues = '₹${total.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
    String updatedCurrentDues = '₹${flatMaintenanceFee.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';
    String updatedArrears = arrearsFee > 0 
        ? '₹${arrearsFee.toString().replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}'
        : '₹0';
    String updatedArrearsMonth = arrearsFee > 0 ? 'Previous Balance' : '';
    String updatedStatus = 'Unpaid';
    String updatedDueDateText = 'Due in 15 days';

    // Log to activity
    final newActivity = ActivityItem(
      icon: Icons.campaign,
      color: AppColors.primary,
      title: 'Monthly Bills Generated',
      subtitle: 'Generated $updatedDues for $monthName',
      date: 'Just now',
    );
    final updatedActivities = List<ActivityItem>.from(active.activities)..insert(0, newActivity);

    // Log to notification
    final newNotification = AppNotification(
      id: 'gen_bill_${DateTime.now().millisecondsSinceEpoch}',
      title: 'New Maintenance Bill Generated',
      description: 'Maintenance dues of $updatedDues generated for $monthName for Flat ${active.flatNo}.',
      time: 'Just now',
      icon: Icons.receipt_long,
      iconColor: AppColors.primary,
      bgColor: AppColors.primaryLight,
      category: 'Billing',
      isRead: false,
    );
    final updatedNotifications = List<AppNotification>.from(active.notifications)..insert(0, newNotification);

    _flats[_activeFlatIndex] = active.copyWith(
      dues: updatedDues,
      currentDues: updatedCurrentDues,
      arrears: updatedArrears,
      arrearsMonth: updatedArrearsMonth,
      status: updatedStatus,
      dueDateText: updatedDueDateText,
      activities: updatedActivities,
      notifications: updatedNotifications,
    );

    notifyListeners();
  }

  Future<void> fetchPendingRequests() async {
    _isPendingRequestsLoading = true;
    notifyListeners();
    try {
      final response = await _authService.getPendingRequests();
      if (response.data != null && response.data['success'] == true) {
        _pendingRequests = response.data['data'] ?? [];
      }
    } catch (e) {
      print('[FETCH PENDING REQUESTS ERROR] $e');
    } finally {
      _isPendingRequestsLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAdminBills({
    int? month,
    int? year,
    String? status,
    String? wing,
    String? search,
    int page = 1,
    int limit = 100,
    bool append = false,
    bool preserveActiveFilters = false,
  }) async {
    final int? effectiveMonth = preserveActiveFilters ? _activeAdminBillMonth : month;
    final int? effectiveYear = preserveActiveFilters ? _activeAdminBillYear : year;
    final String? effectiveStatus = preserveActiveFilters ? _activeAdminBillStatus : status;
    final String? effectiveWing = preserveActiveFilters ? _activeAdminBillWing : wing;
    final String? effectiveSearch = preserveActiveFilters ? _activeAdminBillSearch : search;
    final int effectiveLimit = preserveActiveFilters ? _activeAdminBillLimit : limit;

    if (append) {
      if (_isLoadingMoreAdminBills || _isAdminBillsLoading) return;
      _isLoadingMoreAdminBills = true;
    } else {
      _isAdminBillsLoading = true;
      if (!preserveActiveFilters) {
        _activeAdminBillMonth = month;
        _activeAdminBillYear = year;
        _activeAdminBillStatus = status;
        _activeAdminBillWing = wing;
        _activeAdminBillSearch = search;
        _activeAdminBillLimit = limit;
      }
    }
    notifyListeners();
    try {
      final response = await _billService.getAllBills(
        month: effectiveMonth,
        year: effectiveYear,
        status: effectiveStatus,
        wing: effectiveWing,
        search: effectiveSearch,
        page: page,
        limit: effectiveLimit,
      );
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> fetched = List<dynamic>.from(response.data['data'] ?? const []);
        if (append) {
          final existingIds = _adminBills.map((b) => b['id']?.toString()).toSet();
          final merged = List<dynamic>.from(_adminBills);
          for (final item in fetched) {
            final id = item['id']?.toString();
            if (id == null || !existingIds.contains(id)) {
              merged.add(item);
            }
          }
          _adminBills = merged;
        } else {
          _adminBills = fetched;
        }
        _adminBillsSummary = response.data['summary'];
        if (response.data['wingSummary'] is List) {
          _adminWingSummary = List<dynamic>.from(response.data['wingSummary'] as List);
        } else if (!append) {
          _adminWingSummary = [];
        }
        if (response.data['pagination'] is Map) {
          _adminBillsPagination = Map<String, dynamic>.from(response.data['pagination'] as Map);
        } else if (!append) {
          _adminBillsPagination = null;
        }
        if (response.data['billingMeta'] is Map) {
          _adminBillingMeta = Map<String, dynamic>.from(response.data['billingMeta'] as Map);
        }
      }
    } catch (e) {
      print('[FETCH ADMIN BILLS ERROR] $e');
    } finally {
      if (append) {
        _isLoadingMoreAdminBills = false;
      } else {
        _isAdminBillsLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> fetchMoreAdminBills() async {
    if (!hasMoreAdminBills || _isLoadingMoreAdminBills || _isAdminBillsLoading) return;
    final currentPage = int.tryParse(_adminBillsPagination?['page']?.toString() ?? '1') ?? 1;
    await fetchAdminBills(
      month: _activeAdminBillMonth,
      year: _activeAdminBillYear,
      status: _activeAdminBillStatus,
      wing: _activeAdminBillWing,
      search: _activeAdminBillSearch,
      page: currentPage + 1,
      limit: _activeAdminBillLimit,
      append: true,
    );
  }

  Future<bool> approveJoinRequest(String mappingId) async {
    try {
      final response = await _authService.approveRequest(mappingId);
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchPendingRequests(),
          fetchAdminFlats(),
          fetchAdminCommitteeFlats(),
        ]);
        return true;
      }
    } catch (e) {
      print('[APPROVE REQUEST ERROR] $e');
    }
    return false;
  }

  Future<bool> rejectJoinRequest(String mappingId) async {
    try {
      final response = await _authService.rejectRequest(mappingId);
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchPendingRequests(),
          fetchAdminFlats(),
          fetchAdminCommitteeFlats(),
        ]);
        return true;
      }
    } catch (e) {
      print('[REJECT REQUEST ERROR] $e');
    }
    return false;
  }

  // ─── Flat Owner Approval & Member Management Actions ──────────────────────
  Future<void> fetchFlatPendingRequests() async {
    if (!_isAuthenticated && _flats.every((f) => f.flatId == null || f.flatId!.isEmpty)) {
      return;
    }
    _isFlatPendingLoading = true;
    notifyListeners();
    try {
      final response = await _authService.getFlatPendingRequests();
      if (response.data != null && response.data['success'] == true) {
        _flatPendingRequests = response.data['data'] ?? [];
      }
    } catch (e) {
      print('[FETCH FLAT PENDING REQUESTS ERROR] $e');
    } finally {
      _isFlatPendingLoading = false;
      notifyListeners();
    }
  }

  Future<bool> approveFlatMemberRequest(String userFlatId) async {
    try {
      final response = await _authService.approveFlatMemberRequest(userFlatId);
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([fetchFlatPendingRequests(), fetchFlats()]);
        return true;
      }
    } catch (e) {
      print('[APPROVE FLAT MEMBER ERROR] $e');
    }
    return false;
  }

  Future<bool> rejectFlatMemberRequest(String userFlatId) async {
    try {
      final response = await _authService.rejectFlatMemberRequest(userFlatId);
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([fetchFlatPendingRequests(), fetchFlats()]);
        return true;
      }
    } catch (e) {
      print('[REJECT FLAT MEMBER ERROR] $e');
    }
    return false;
  }

  Future<Map<String, dynamic>?> fetchMyFlatMembers(String flatId) async {
    try {
      final response = await _authService.getMyFlatMembers(flatId);
      if (response.data != null && response.data['success'] == true) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      print('[FETCH MY FLAT MEMBERS ERROR] $e');
    }
    return null;
  }

  Future<bool> unlinkMyFlatMember(String flatId, String userFlatId) async {
    try {
      final response = await _authService.unlinkMyFlatMember(flatId, userFlatId);
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([fetchFlatPendingRequests(), fetchFlats()]);
        return true;
      }
    } catch (e) {
      print('[UNLINK MY FLAT MEMBER ERROR] $e');
    }
    return false;
  }

  Future<bool> updateAdminFlatOwnerDetails({
    required String flatId,
    String? ownerName,
    String? ownerPhone,
    String? residentType,
    String? tenantName,
  }) async {
    final flatIndex = _adminFlats.indexWhere(
      (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatId,
    );
    Map<String, dynamic>? prevFlatBackup;
    if (flatIndex >= 0 && _adminFlats[flatIndex] is Map) {
      prevFlatBackup = Map<String, dynamic>.from(_adminFlats[flatIndex] as Map);
      if (ownerName != null) _adminFlats[flatIndex]['ownerName'] = ownerName.trim().isEmpty ? null : ownerName.trim();
      if (ownerPhone != null) _adminFlats[flatIndex]['ownerPhone'] = ownerPhone.trim().isEmpty ? null : ownerPhone.trim();
      if (residentType != null) _adminFlats[flatIndex]['residentType'] = residentType;
      final nextType = (_adminFlats[flatIndex]['residentType'] ?? 'OWNER').toString().toUpperCase();
      if (nextType != 'TENANT') {
        _adminFlats[flatIndex]['tenantName'] = null;
      } else if (tenantName != null) {
        _adminFlats[flatIndex]['tenantName'] = tenantName.trim().isEmpty ? null : tenantName.trim();
      }
      notifyListeners();
    }

    try {
      final response = await _authService.updateFlatOwnerDetails(
        flatId: flatId,
        ownerName: ownerName,
        ownerPhone: ownerPhone,
        residentType: residentType,
        tenantName: tenantName,
      );
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchAdminFlats(),
          fetchPendingRequests(),
          fetchAdminCommitteeFlats(),
        ]);
        return true;
      }
    } catch (e) {
      print('[UPDATE ADMIN FLAT OWNER ERROR] $e');
    }

    if (flatIndex >= 0 && prevFlatBackup != null) {
      _adminFlats[flatIndex] = prevFlatBackup;
      notifyListeners();
    }
    return false;
  }

  Future<bool> generateMonthlyMaintenanceBills(
    int month,
    int year,
    double amount, {
    String penaltyMode = 'NONE',
    int minUnpaidMonths = 3,
    double defaulterPenaltyAmount = 0,
    String? defaulterPenaltyNote,
  }) async {
    _lastBillActionMessage = '';
    try {
      final response = await _billService.generateBills(
        month: month,
        year: year,
        overrideAmount: amount,
        penaltyMode: penaltyMode,
        minUnpaidMonths: minUnpaidMonths,
        defaulterPenaltyAmount: defaulterPenaltyAmount,
        defaulterPenaltyNote: defaulterPenaltyNote,
      );
      if (response.data != null && response.data['success'] == true) {
        _lastBillActionMessage = response.data['message']?.toString() ?? 'Bills generated successfully!';
        await fetchAdminBills(preserveActiveFilters: true);
        return true;
      }
      _lastBillActionMessage = response.data?['message']?.toString() ?? 'Failed to generate bills.';
    } catch (e) {
      if (e is DioException) {
        final msg = e.response?.data is Map ? e.response?.data['message']?.toString() : null;
        _lastBillActionMessage = msg ?? 'Failed to generate bills.';
      } else {
        _lastBillActionMessage = 'Failed to generate bills.';
      }
      print('[GENERATE BILLS ERROR] $e');
    }
    return false;
  }

  Future<void> fetchAdminFlats() async {
    if (!_isAuthenticated && _adminFlats.isEmpty) {
      _initializeDefaultAdminFlats();
    }
    _isAdminFlatsLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.get('/admin/flats');
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> list = response.data['data'] ?? [];
        _adminFlats = list;
      } else if (!_isAuthenticated && _adminFlats.isEmpty) {
        _initializeDefaultAdminFlats();
      }
    } catch (e) {
      print('[FETCH ADMIN FLATS ERROR] $e');
      if (!_isAuthenticated && _adminFlats.isEmpty) {
        _initializeDefaultAdminFlats();
      }
    } finally {
      _isAdminFlatsLoading = false;
      notifyListeners();
    }
  }

  void _initializeDefaultAdminFlats() {
    if (_adminFlats.isNotEmpty) return;
    _adminFlats = [
      {
        'id': 'flat-101',
        'flatNumber': '101',
        'wing': 'A',
        'floor': 1,
        'residentType': 'OWNER',
        'ownerName': 'Saad Vadanagara',
        'ownerPhone': '8888888888',
        'isAppRegistered': true,
        'registrationSource': 'APP_SELF',
        'maxAccounts': 5,
        'accountsCount': 2,
        'activeAccountsCount': 2,
        'pendingAccountsCount': 0,
        'accounts': [
          {
            'userFlatId': 'uf-101-1',
            'userId': 'u-saad',
            'name': 'Saad Vadanagara',
            'phone': '8888888888',
            'email': 'saad@maintainx.local',
            'role': 'OWNER',
            'status': 'APPROVED',
            'notes': 'Primary Flat Owner',
            'joinedAt': '2026-01-10T10:00:00Z',
          },
          {
            'userFlatId': 'uf-101-2',
            'userId': 'u-priya-fam',
            'name': 'Priya Vadanagara',
            'phone': '8888888889',
            'email': 'priya.v@maintainx.local',
            'role': 'RESIDENT',
            'status': 'APPROVED',
            'notes': 'Family Member Account',
            'joinedAt': '2026-02-15T14:30:00Z',
          },
        ],
        'owner': {'name': 'Saad Vadanagara', 'phone': '8888888888'},
      },
      {
        'id': 'flat-102',
        'flatNumber': '102',
        'wing': 'A',
        'floor': 1,
        'residentType': 'TENANT',
        'ownerName': 'Rahul Verma',
        'ownerPhone': '9876500001',
        'isAppRegistered': true,
        'registrationSource': 'APP_SELF',
        'maxAccounts': 4,
        'accountsCount': 2,
        'activeAccountsCount': 1,
        'pendingAccountsCount': 1,
        'accounts': [
          {
            'userFlatId': 'uf-102-1',
            'userId': 'u-rahul',
            'name': 'Rahul Verma',
            'phone': '9876500001',
            'email': 'rahul@maintainx.local',
            'role': 'TENANT',
            'status': 'APPROVED',
            'notes': 'Primary Tenant',
            'joinedAt': '2026-03-01T11:00:00Z',
          },
          {
            'userFlatId': 'uf-102-2',
            'userId': 'u-ankit',
            'name': 'Ankit Verma',
            'phone': '9876500099',
            'email': 'ankit@maintainx.local',
            'role': 'RESIDENT',
            'status': 'PENDING',
            'notes': 'Co-tenant join request pending admin approval',
            'joinedAt': '2026-11-20T09:15:00Z',
          },
        ],
        'owner': {'name': 'Rahul Verma', 'phone': '9876500001'},
      },
      {
        'id': 'flat-201',
        'flatNumber': '201',
        'wing': 'A',
        'floor': 2,
        'residentType': 'TENANT',
        'ownerName': 'Priya Sen',
        'ownerPhone': '9876500002',
        'isAppRegistered': true,
        'registrationSource': 'APP_SELF',
        'maxAccounts': 3,
        'accountsCount': 1,
        'activeAccountsCount': 1,
        'pendingAccountsCount': 0,
        'accounts': [
          {
            'userFlatId': 'uf-201-1',
            'userId': 'u-priya-sen',
            'name': 'Priya Sen',
            'phone': '9876500002',
            'email': 'priya.sen@maintainx.local',
            'role': 'TENANT',
            'status': 'APPROVED',
            'notes': 'Primary Tenant',
            'joinedAt': '2026-04-12T16:20:00Z',
          },
        ],
        'owner': {'name': 'Priya Sen', 'phone': '9876500002'},
      },
      {
        'id': 'flat-202',
        'flatNumber': '202',
        'wing': 'A',
        'floor': 2,
        'residentType': 'OWNER',
        'ownerName': 'Amit Sharma',
        'ownerPhone': '7777777777',
        'isAppRegistered': true,
        'registrationSource': 'APP_SELF',
        'maxAccounts': 5,
        'accountsCount': 1,
        'activeAccountsCount': 1,
        'pendingAccountsCount': 0,
        'accounts': [
          {
            'userFlatId': 'uf-202-1',
            'userId': 'u-amit',
            'name': 'Amit Sharma',
            'phone': '7777777777',
            'email': 'amit@maintainx.local',
            'role': 'OWNER',
            'status': 'APPROVED',
            'notes': 'Primary Flat Owner',
            'joinedAt': '2026-01-25T13:45:00Z',
          },
        ],
        'owner': {'name': 'Amit Sharma', 'phone': '7777777777'},
      },
      {
        'id': 'flat-301',
        'flatNumber': '301',
        'wing': 'B',
        'floor': 3,
        'residentType': 'TENANT',
        'ownerName': 'Vikram Malhotra',
        'ownerPhone': '9876500003',
        'isAppRegistered': true,
        'registrationSource': 'ADMIN_MANUAL',
        'registrationNo': 'REG-301-B',
        'maxAccounts': 4,
        'accountsCount': 1,
        'activeAccountsCount': 1,
        'pendingAccountsCount': 0,
        'accounts': [
          {
            'userFlatId': 'uf-301-1',
            'userId': 'u-vikram',
            'name': 'Vikram Malhotra',
            'phone': '9876500003',
            'email': 'vikram@maintainx.local',
            'role': 'TENANT',
            'status': 'APPROVED',
            'notes': 'Pre-approved via Admin Onboarding',
            'joinedAt': '2026-05-18T10:30:00Z',
          },
        ],
        'owner': {'name': 'Vikram Malhotra', 'phone': '9876500003'},
      },
      {
        'id': 'flat-302',
        'flatNumber': '302',
        'wing': 'B',
        'floor': 3,
        'residentType': 'OWNER',
        'ownerName': 'Neha Gupta',
        'ownerPhone': '9876500004',
        'isAppRegistered': false,
        'registrationSource': 'ADMIN_MANUAL',
        'registrationNo': 'REG-302-B',
        'maxAccounts': 3,
        'accountsCount': 0,
        'activeAccountsCount': 0,
        'pendingAccountsCount': 0,
        'accounts': [],
        'owner': null,
      },
      {
        'id': 'flat-401',
        'flatNumber': '401',
        'wing': 'B',
        'floor': 4,
        'residentType': 'OWNER',
        'ownerName': 'Suresh Patel',
        'ownerPhone': null,
        'isAppRegistered': false,
        'registrationSource': 'OFFLINE',
        'maxAccounts': 3,
        'accountsCount': 0,
        'activeAccountsCount': 0,
        'pendingAccountsCount': 0,
        'accounts': [],
        'owner': null,
      },
      {
        'id': 'flat-402',
        'flatNumber': '402',
        'wing': 'B',
        'floor': 4,
        'residentType': 'TENANT',
        'ownerName': 'Rajesh Mehta',
        'ownerPhone': '9876500005',
        'isAppRegistered': true,
        'registrationSource': 'APP_SELF',
        'maxAccounts': 5,
        'accountsCount': 1,
        'activeAccountsCount': 1,
        'pendingAccountsCount': 0,
        'accounts': [
          {
            'userFlatId': 'uf-402-1',
            'userId': 'u-rajesh',
            'name': 'Rajesh Mehta',
            'phone': '9876500005',
            'email': 'rajesh@maintainx.local',
            'role': 'TENANT',
            'status': 'APPROVED',
            'notes': 'Primary Tenant',
            'joinedAt': '2026-06-20T17:00:00Z',
          },
        ],
        'owner': {'name': 'Rajesh Mehta', 'phone': '9876500005'},
      },
    ];
  }

  Future<bool> manualRegisterFlat({
    required String flatNumber,
    required String wing,
    required String residentName,
    required String phone,
    required String residentType, // 'TENANT' or 'OWNER'
    required String registrationNo,
    bool preApprove = true,
    bool syncBackend = true,
  }) async {
    final cleanFlatNo = flatNumber.trim();
    final cleanWing = wing.trim().isNotEmpty ? wing.trim() : 'Main';
    final cleanRegNo = registrationNo.trim().isNotEmpty ? registrationNo.trim() : 'REG-$cleanFlatNo-$cleanWing';

    if (syncBackend && _isAuthenticated) {
      try {
        final response = await _apiService.post('/admin/flats/manual-register', data: {
          'flatNumber': cleanFlatNo,
          'wing': cleanWing,
          'residentName': residentName.trim(),
          'phone': phone.trim(),
          'residentType': residentType,
          'registrationNo': cleanRegNo,
          'preApprove': preApprove,
        });
        if (response.data != null && response.data['success'] == true) {
          await Future.wait([
            fetchAdminFlats(),
            fetchPendingRequests(),
            fetchAdminCommitteeFlats(),
          ]);
          return true;
        }
        return false;
      } catch (e) {
        print('[MANUAL REGISTER FLAT NETWORK NOTICE] $e');
        if (_isAuthenticated) return false;
      }
    }

    final existingIndex = _adminFlats.indexWhere(
      (f) => f['flatNumber']?.toString() == cleanFlatNo && (f['wing']?.toString() == cleanWing || wing.isEmpty),
    );

    final newFlatMap = {
      'id': 'flat-$cleanFlatNo-$cleanWing',
      'flatNumber': cleanFlatNo,
      'wing': cleanWing,
      'floor': int.tryParse(cleanFlatNo.length >= 3 ? cleanFlatNo[0] : '1') ?? 1,
      'residentType': residentType,
      'ownerName': residentName.trim(),
      'ownerPhone': phone.trim(),
      'registrationNo': cleanRegNo,
      'isAppRegistered': preApprove,
      'registrationSource': 'ADMIN_MANUAL',
      'owner': phone.trim().isNotEmpty ? {'name': residentName.trim(), 'phone': phone.trim()} : null,
    };

    if (existingIndex >= 0) {
      final existingAccounts = List<Map<String, dynamic>>.from(_adminFlats[existingIndex]['accounts'] ?? []);
      if (phone.trim().isNotEmpty && !existingAccounts.any((a) => a['phone'] == phone.trim())) {
        existingAccounts.add({
          'userFlatId': 'uf-$cleanFlatNo-${existingAccounts.length + 1}',
          'name': residentName.trim(),
          'phone': phone.trim(),
          'role': residentType,
          'status': preApprove ? 'APPROVED' : 'PENDING',
          'notes': 'Manually registered by admin',
          'joinedAt': DateTime.now().toIso8601String(),
        });
      }
      _adminFlats[existingIndex] = {
        ..._adminFlats[existingIndex],
        ...newFlatMap,
        'accounts': existingAccounts,
        'accountsCount': existingAccounts.length,
        'activeAccountsCount': existingAccounts.where((a) => a['status'] == 'APPROVED').length,
        'pendingAccountsCount': existingAccounts.where((a) => a['status'] == 'PENDING').length,
        'maxAccounts': _adminFlats[existingIndex]['maxAccounts'] ?? 5,
      };
    } else {
      final newAccounts = [
        {
          'userFlatId': 'uf-$cleanFlatNo-1',
          'name': residentName.trim(),
          'phone': phone.trim(),
          'role': residentType,
          'status': preApprove ? 'APPROVED' : 'PENDING',
          'notes': 'Manually registered by admin',
          'joinedAt': DateTime.now().toIso8601String(),
        }
      ];
      _adminFlats.insert(0, {
        ...newFlatMap,
        'accounts': newAccounts,
        'accountsCount': 1,
        'activeAccountsCount': preApprove ? 1 : 0,
        'pendingAccountsCount': preApprove ? 0 : 1,
        'maxAccounts': 5,
      });
    }

    notifyListeners();
    return true;
  }

  Future<String?> addAccountToFlat({
    required String flatId,
    required String name,
    required String phone,
    String role = 'RESIDENT',
  }) async {
    try {
      final response = await _authService.addFlatAccount(
        flatId: flatId,
        name: name.trim(),
        phone: phone.trim(),
        role: role,
      );
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchAdminFlats(),
          fetchPendingRequests(),
        ]);
        return null;
      }
      return response.data?['message']?.toString() ?? 'Failed to add account to flat.';
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        return e.response?.data['message']?.toString() ?? 'Failed to add account to flat.';
      }
      if (!_isAuthenticated) {
        final flatIndex = _adminFlats.indexWhere(
          (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatId,
        );
        if (flatIndex >= 0) {
          final accounts = List<Map<String, dynamic>>.from(_adminFlats[flatIndex]['accounts'] ?? []);
          accounts.add({
            'userFlatId': 'uf-$flatId-${accounts.length + 1}',
            'name': name.trim(),
            'phone': phone.trim(),
            'role': role,
            'status': 'APPROVED',
            'isPrimaryOwner': false,
            'joinedAt': DateTime.now().toIso8601String(),
          });
          _adminFlats[flatIndex]['accounts'] = accounts;
          _adminFlats[flatIndex]['accountsCount'] = accounts.length;
          _adminFlats[flatIndex]['activeAccountsCount'] = accounts.where((a) => a['status'] == 'APPROVED').length;
          notifyListeners();
        }
        return null;
      }
      return 'Failed to add account to flat.';
    }
  }

  // ─── Admin Flat Multi-Account Management Methods ────────────────────────────
  List<Map<String, dynamic>> getAccountsForFlat(String flatId) {
    final flat = _adminFlats.firstWhere(
      (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatId,
      orElse: () => null,
    );
    if (flat == null || flat['accounts'] == null) return [];
    return List<Map<String, dynamic>>.from(flat['accounts']);
  }

  Future<bool> unlinkAccountFromFlat({required String flatId, required String userFlatId}) async {
    final flatIndex = _adminFlats.indexWhere(
      (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatId,
    );
    Map<String, dynamic>? prevFlatBackup;
    if (flatIndex >= 0 && _adminFlats[flatIndex] is Map) {
      prevFlatBackup = Map<String, dynamic>.from(_adminFlats[flatIndex] as Map);
      final accounts = List<Map<String, dynamic>>.from(_adminFlats[flatIndex]['accounts'] ?? []);
      accounts.removeWhere((a) => a['userFlatId']?.toString() == userFlatId || a['userId']?.toString() == userFlatId);
      _adminFlats[flatIndex]['accounts'] = accounts;
      _adminFlats[flatIndex]['accountsCount'] = accounts.length;
      _adminFlats[flatIndex]['activeAccountsCount'] = accounts.where((a) => a['status'] == 'APPROVED').length;
      _adminFlats[flatIndex]['pendingAccountsCount'] = accounts.where((a) => a['status'] == 'PENDING').length;
      notifyListeners();
    }

    try {
      final response = await _apiService.delete('/admin/flats/$flatId/accounts/$userFlatId');
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchAdminFlats(),
          fetchPendingRequests(),
          fetchAdminCommitteeFlats(),
        ]);
        return true;
      }
    } catch (e) {
      print('[UNLINK ACCOUNT ERROR] $e');
    }

    if (_isAuthenticated) {
      if (flatIndex >= 0 && prevFlatBackup != null) {
        _adminFlats[flatIndex] = prevFlatBackup;
        notifyListeners();
      }
      return false;
    }
    return true;
  }

  Future<bool> updateFlatMaxAccounts({required String flatId, required int maxAccounts}) async {
    final flatIndex = _adminFlats.indexWhere(
      (f) => f['id']?.toString() == flatId || f['flatNumber']?.toString() == flatId,
    );
    final dynamic prevMax = flatIndex >= 0 ? _adminFlats[flatIndex]['maxAccounts'] : null;
    if (flatIndex >= 0) {
      _adminFlats[flatIndex]['maxAccounts'] = maxAccounts;
      notifyListeners();
    }

    try {
      final response = await _apiService.patch('/admin/flats/$flatId/max-accounts', data: {'maxAccounts': maxAccounts});
      if (response.data != null && response.data['success'] == true) {
        await fetchAdminFlats();
        return true;
      }
    } catch (e) {
      print('[UPDATE MAX ACCOUNTS ERROR] $e');
    }

    if (_isAuthenticated) {
      if (flatIndex >= 0) {
        _adminFlats[flatIndex]['maxAccounts'] = prevMax;
        notifyListeners();
      }
      return false;
    }
    return true;
  }

  Future<void> loadBillStatusLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('bill_status_audit_logs');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _billStatusLogs = decoded.map((key, value) {
          final list = (value as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          return MapEntry(key, list);
        });
        notifyListeners();
      }
    } catch (e) {
      print('[LOAD BILL STATUS LOGS ERROR] $e');
    }
  }

  Future<void> _saveBillStatusLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('bill_status_audit_logs', jsonEncode(_billStatusLogs));
    } catch (e) {
      print('[SAVE BILL STATUS LOGS ERROR] $e');
    }
  }

  Future<bool> updateBillStatus(
    String billId,
    String status, {
    required String reason,
    String? previousStatus,
    String? flatNumber,
    String? wing,
    String? ownerName,
  }) async {
    try {
      final now = DateTime.now();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
      final minute = now.minute.toString().padLeft(2, '0');
      final ampm = now.hour >= 12 ? 'PM' : 'AM';
      final formattedTime = '${now.day} ${months[now.month - 1]} ${now.year}, $hour:$minute $ampm';

      final logEntry = <String, dynamic>{
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'billId': billId,
        'flatNumber': flatNumber ?? 'N/A',
        'wing': wing ?? 'General',
        'ownerName': ownerName ?? 'Resident',
        'previousStatus': previousStatus ?? 'UNKNOWN',
        'newStatus': status,
        'reason': reason,
        'changedBy': _userName,
        'changedByPhone': _userPhone,
        'fromAccount': '$_userName (Admin - $_userPhone)',
        'timestamp': now.toIso8601String(),
        'formattedDate': formattedTime,
      };

      // Backup before optimistic update
      final prevLogSnapshot = List<Map<String, dynamic>>.from(_billStatusLogs[billId] ?? []);
      String? prevBillStatus;
      List<dynamic>? prevBillHistory;
      for (var b in _adminBills) {
        if (b['id']?.toString() == billId) {
          prevBillStatus = b['status']?.toString();
          prevBillHistory = List<dynamic>.from(b['statusHistory'] ?? []);
          break;
        }
      }

      // Optimistically update local logs map & persistent SharedPreferences
      final currentLogs = List<Map<String, dynamic>>.from(_billStatusLogs[billId] ?? []);
      currentLogs.insert(0, logEntry);
      _billStatusLogs[billId] = currentLogs;
      await _saveBillStatusLogs();

      // Optimistically update status in memory
      for (var b in _adminBills) {
        if (b['id']?.toString() == billId) {
          b['status'] = status;
          final history = List<dynamic>.from(b['statusHistory'] ?? []);
          history.insert(0, logEntry);
          b['statusHistory'] = history;
          break;
        }
      }
      notifyListeners();

      // Network sync
      try {
        final payload = <String, dynamic>{
          'status': status,
          'reason': reason,
          'changedBy': _userName,
          'changedByPhone': _userPhone,
          'fromAccount': '$_userName (Admin - $_userPhone)',
        };
        final response = await _apiService.patch('/admin/bills/$billId/status', data: payload);
        if (response.data != null && response.data['success'] == true) {
          await Future.wait([
            fetchAdminBills(preserveActiveFilters: true),
            fetchBills(),
            fetchDashboard(),
          ]);
          return true;
        }
      } catch (e) {
        print('[UPDATE BILL STATUS NETWORK NOTICE] $e');
      }

      if (_isAuthenticated) {
        // Rollback failed mutation for live authenticated sessions
        _billStatusLogs[billId] = prevLogSnapshot;
        await _saveBillStatusLogs();
        for (var b in _adminBills) {
          if (b['id']?.toString() == billId) {
            if (prevBillStatus != null) b['status'] = prevBillStatus;
            if (prevBillHistory != null) b['statusHistory'] = prevBillHistory;
            break;
          }
        }
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      print('[UPDATE BILL STATUS ERROR] $e');
    }
    return false;
  }

  Future<bool> adjustBill(
    String billId, {
    double? baseAmount,
    double? lateFee,
    double? fineAmount,
    String? fineReason,
    bool removeFine = false,
    String? fineNote,
    double? deductionAmount,
    String? deductionReason,
  }) async {
    _lastBillActionMessage = '';
    final payload = <String, dynamic>{};
    if (baseAmount != null) payload['baseAmount'] = baseAmount;
    if (lateFee != null) payload['lateFee'] = lateFee;
    if (fineAmount != null) payload['fineAmount'] = fineAmount;
    if (fineReason != null) payload['fineReason'] = fineReason;
    if (removeFine) payload['removeFine'] = true;
    if (fineNote != null && fineNote.trim().isNotEmpty) {
      payload['fineNote'] = fineNote.trim();
    }
    if (deductionAmount != null) payload['deductionAmount'] = deductionAmount;
    if (deductionReason != null) payload['deductionReason'] = deductionReason;

    if (!_isAuthenticated) {
      for (final b in _adminBills) {
        if (b['id']?.toString() == billId) {
          final double prevFine = double.tryParse(b['fineAmount']?.toString() ?? '0') ?? 0.0;
          final double nextBase = baseAmount ?? (double.tryParse(b['baseAmount']?.toString() ?? '0') ?? 0.0);
          final double nextLateFee = lateFee ?? (double.tryParse(b['lateFee']?.toString() ?? '0') ?? 0.0);
          final double nextDeduction = deductionAmount ?? (double.tryParse(b['deductionAmount']?.toString() ?? '0') ?? 0.0);
          final double nextFine = removeFine ? 0.0 : (fineAmount ?? prevFine);
          final String? nextFineReason = removeFine ? null : (fineReason ?? b['fineReason']?.toString());
          final double nextTotal = (nextBase + nextLateFee + nextFine - nextDeduction).clamp(0.0, double.infinity);

          b['baseAmount'] = nextBase;
          b['lateFee'] = nextLateFee;
          b['deductionAmount'] = nextDeduction;
          if (deductionReason != null) b['deductionReason'] = deductionReason;
          b['fineAmount'] = nextFine;
          if (nextFineReason == null) {
            b.remove('fineReason');
          } else {
            b['fineReason'] = nextFineReason;
          }
          b['totalAmount'] = nextTotal;

          final noteText = fineNote?.trim() ?? '';
          if (removeFine || nextFine != prevFine || noteText.isNotEmpty) {
            final entryType = removeFine
                ? 'FINE_REMOVED'
                : (prevFine > 0 ? 'FINE_EDITED' : 'FINE_IMPOSED');
            final logEntry = <String, dynamic>{
              'id': DateTime.now().millisecondsSinceEpoch.toString(),
              'entryType': entryType,
              'previousStatus': (b['status'] ?? 'PENDING').toString(),
              'newStatus': (b['status'] ?? 'PENDING').toString(),
              'previousFine': prevFine,
              'newFine': nextFine,
              if (nextFineReason != null) 'fineReason': nextFineReason,
              'reason': noteText.isNotEmpty
                  ? noteText
                  : (removeFine
                      ? 'Fine removed by Admin'
                      : 'Fine updated from ₹${prevFine.toStringAsFixed(0)} to ₹${nextFine.toStringAsFixed(0)}'),
              'changedBy': _userName,
              'changedByPhone': _userPhone,
              'fromAccount': '$_userName (Admin - $_userPhone)',
              'timestamp': DateTime.now().toIso8601String(),
            };
            final logs = List<Map<String, dynamic>>.from(_billStatusLogs[billId] ?? []);
            logs.insert(0, logEntry);
            _billStatusLogs[billId] = logs;
            final history = List<dynamic>.from(b['statusHistory'] ?? []);
            history.insert(0, logEntry);
            b['statusHistory'] = history;
          }
          notifyListeners();
          _lastBillActionMessage = removeFine
              ? 'Fine removed with audit note.'
              : 'Bill adjusted successfully.';
          return true;
        }
      }
    }

    try {
      final response = await _apiService.patch('/admin/bills/$billId/adjust', data: payload);
      if (response.data != null && response.data['success'] == true) {
        _lastBillActionMessage = response.data['message']?.toString() ?? 'Bill adjusted successfully.';
        await fetchAdminBills(preserveActiveFilters: true);
        return true;
      }
      _lastBillActionMessage = response.data?['message']?.toString() ?? 'Failed to adjust bill.';
    } catch (e) {
      if (e is DioException) {
        final msg = e.response?.data is Map ? e.response?.data['message']?.toString() : null;
        _lastBillActionMessage = msg ?? 'Failed to adjust bill.';
      }
      print('[ADJUST BILL ERROR] $e');
    }
    return false;
  }

  Future<void> fetchIncomes({int? month, int? year, String? category}) async {
    _isIncomesLoading = true;
    notifyListeners();
    try {
      final queryParams = <String, dynamic>{};
      if (month != null) queryParams['month'] = month;
      if (year != null) queryParams['year'] = year;
      if (category != null) queryParams['category'] = category;

      final response = await _apiService.get('/admin/incomes', queryParameters: queryParams);
      if (response.data != null && response.data['success'] == true) {
        _incomes = response.data['data'] ?? [];
        _totalIncomes = (response.data['totalIncome'] as num?)?.toDouble() ?? 0.0;
      }
    } catch (e) {
      print('[FETCH INCOMES ERROR] $e');
    } finally {
      _isIncomesLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createIncome({
    required String title,
    required double amount,
    required String category,
    String? payerName,
    required int month,
    required int year,
    String? paymentMethod,
    String? notes,
    bool isRecurring = false,
  }) async {
    try {
      final response = await _apiService.post('/admin/incomes', data: {
        'title': title,
        'amount': amount,
        'category': category,
        'payerName': payerName,
        'month': month,
        'year': year,
        'paymentMethod': paymentMethod ?? 'NET_BANKING',
        'notes': notes,
        'isRecurring': isRecurring,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchIncomes();
        return true;
      }
    } catch (e) {
      print('[CREATE INCOME ERROR] $e');
    }
    return false;
  }

  Future<bool> updateIncome(
    String id, {
    String? title,
    double? amount,
    String? category,
    String? payerName,
    String? paymentMethod,
    String? notes,
    bool? isRecurring,
  }) async {
    try {
      final response = await _apiService.put('/admin/incomes/$id', data: {
        if (title != null) 'title': title,
        if (amount != null) 'amount': amount,
        if (category != null) 'category': category,
        if (payerName != null) 'payerName': payerName,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
        if (notes != null) 'notes': notes,
        if (isRecurring != null) 'isRecurring': isRecurring,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchIncomes();
        return true;
      }
    } catch (e) {
      print('[UPDATE INCOME ERROR] $e');
    }
    return false;
  }

  Future<bool> deleteIncome(String id) async {
    try {
      final response = await _apiService.delete('/admin/incomes/$id');
      if (response.data != null && response.data['success'] == true) {
        await fetchIncomes();
        return true;
      }
    } catch (e) {
      print('[DELETE INCOME ERROR] $e');
    }
    return false;
  }

  // ─── Society Committee & Building Admin Access Management ───────────────────

  Future<void> fetchCommitteeMembers() async {
    if (!_isAuthenticated) return;
    _isCommitteeLoading = true;
    notifyListeners();

    try {
      final response = await _committeeService.getSocietyCommittee();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> rawList = response.data['data'] ?? [];
        _committeeMembers = rawList
            .map((e) => CommitteeMember.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (response.data['summary'] is Map) {
          _committeeSummary = Map<String, dynamic>.from(response.data['summary'] as Map);
        }
        if (response.data['canManageCommittee'] is bool) {
          final canManage = response.data['canManageCommittee'] as bool;
          _isUserAdmin = canManage;
          if (!canManage) _isAdminMode = false;
        }
        _hasFetchedCommittee = true;
      }
    } catch (e) {
      debugPrint('[FETCH COMMITTEE ERROR] $e');
    } finally {
      _isCommitteeLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAdminCommitteeFlats() async {
    _isAdminCommitteeLoading = true;
    notifyListeners();

    try {
      final response = await _committeeService.getAdminCommitteeFlats();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> rawList = response.data['data'] ?? [];
        _adminCommitteeFlats = rawList
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (response.data['summary'] is Map) {
          _adminCommitteeSummary = Map<String, dynamic>.from(response.data['summary'] as Map);
        }
      }
    } catch (e) {
      debugPrint('[FETCH ADMIN COMMITTEE ERROR] $e');
    } finally {
      _isAdminCommitteeLoading = false;
      notifyListeners();
    }
  }

  Future<String?> updateCommitteeRole(
    String flatId,
    String committeeRole, {
    bool? isBuildingAdmin,
    bool replaceExisting = false,
  }) async {
    try {
      final response = await _committeeService.updateCommitteeRole(
        flatId,
        committeeRole: committeeRole,
        isBuildingAdmin: isBuildingAdmin,
        replaceExisting: replaceExisting,
      );
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchCommitteeMembers(),
          fetchFlats(),
          checkExistingSession(),
        ]);
        if (_isUserAdmin) {
          await Future.wait([
            fetchAdminCommitteeFlats(),
            fetchAdminFlats(),
          ]);
        }
        return null;
      }
      return response.data?['message']?.toString() ?? 'Failed to update committee role.';
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        return e.response?.data['message']?.toString() ?? 'Failed to update committee role.';
      }
      return 'Failed to update committee role.';
    }
  }

  Future<String?> toggleFlatAdminAccess(String flatId, {bool? isBuildingAdmin}) async {
    try {
      final response = await _committeeService.toggleFlatAdminAccess(
        flatId,
        isBuildingAdmin: isBuildingAdmin,
      );
      if (response.data != null && response.data['success'] == true) {
        await Future.wait([
          fetchCommitteeMembers(),
          fetchFlats(),
          checkExistingSession(),
        ]);
        if (_isUserAdmin) {
          await Future.wait([
            fetchAdminCommitteeFlats(),
            fetchAdminFlats(),
          ]);
        }
        return null;
      }
      return response.data?['message']?.toString() ?? 'Failed to toggle admin access.';
    } catch (e) {
      if (e is DioException && e.response?.data is Map) {
        return e.response?.data['message']?.toString() ?? 'Failed to toggle admin access.';
      }
      return 'Failed to toggle admin access.';
    }
  }
}
