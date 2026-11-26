import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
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

  // Dynamic state management variables
  Map<String, dynamic>? _dashboardData;
  Map<String, dynamic>? get dashboardData => _dashboardData;
  
  bool _isDashboardLoading = false;
  bool get isDashboardLoading => _isDashboardLoading;

  List<String> _rules = [];
  List<String> get rules => _rules;
  List<dynamic> _rawRules = [];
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

  List<OutstandingDetail> _bills = [];
  List<OutstandingDetail> get bills => _bills;
  bool _isBillsLoading = false;
  bool get isBillsLoading => _isBillsLoading;

  // Admin-specific state variables
  List<dynamic> _pendingRequests = [];
  List<dynamic> get pendingRequests => _pendingRequests;
  bool _isPendingRequestsLoading = false;
  bool get isPendingRequestsLoading => _isPendingRequestsLoading;

  List<dynamic> _adminBills = [];
  List<dynamic> get adminBills => _adminBills;
  Map<String, dynamic>? _adminBillsSummary;
  Map<String, dynamic>? get adminBillsSummary => _adminBillsSummary;
  bool _isAdminBillsLoading = false;
  bool get isAdminBillsLoading => _isAdminBillsLoading;

  List<dynamic> _adminFlats = [];
  List<dynamic> get adminFlats => _adminFlats;
  bool _isAdminFlatsLoading = false;
  bool get isAdminFlatsLoading => _isAdminFlatsLoading;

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
    checkExistingSession();
  }

  // Dynamic Authentication actions
  Future<bool> login(String emailOrPhone, String password) async {
    try {
      final response = await _authService.login(emailOrPhone, password);

      if (response.data != null && response.data['success'] == true) {
        final token = response.data['data']['token'];
        final userJson = response.data['data']['user'];

        await _apiService.saveToken(token);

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

        await _apiService.saveToken(token);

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
              flatId: f['flatId']?.toString(),
              flatNo: f['flatNo'] ?? 'N/A',
              buildingName: f['buildingName'] ?? 'Unknown Building',
              buildingCode: f['buildingCode'] ?? '',
              city: f['city'] ?? '',
              dues: f['dues'] ?? '₹0',
              dueDateText: f['dueDateText'] ?? 'No Outstanding Dues',
              status: f['status'] ?? 'Paid',
              approvalStatus: f['approvalStatus'] ?? 'APPROVED',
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

        // Find active flat index
        _activeFlatIndex = 0;
        for (int i = 0; i < flatsJson.length; i++) {
          if (flatsJson[i]['isActive'] == true) {
            _activeFlatIndex = i;
            break;
          }
        }

        // Trigger real database fetches immediately
        fetchDashboard();
        fetchRules();
        fetchNotices();
        fetchExpenses();
        fetchBills();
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

          return NoticeItem(
            tag: typeStr == 'ALERT' ? 'Urgent' : typeStr == 'ANNOUNCEMENT' ? 'Maintenance' : 'Event',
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

  Future<void> fetchExpenses() async {
    _isExpensesLoading = true;
    notifyListeners();
    try {
      final response = await _expenseService.getExpenses();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'] ?? [];
        _expenses = data.map((e) {
          IconData icon = Icons.bolt;
          String cat = e['category'] ?? 'OTHER';
          if (cat == 'WATER') icon = Icons.water_drop;
          else if (cat == 'CLEANING') icon = Icons.cleaning_services;
          else if (cat == 'SECURITY') icon = Icons.security;
          else if (cat == 'LIFT' || cat == 'AMC') icon = Icons.elevator;
          else if (cat == 'REPAIRS') icon = Icons.build;

          final amt = _parseFloat(e['amount']) ?? 0.0;
          final formattedAmt = '₹${amt.toStringAsFixed(0).replaceAllMapped(RegExp(r"(\d{1,3})(?=(\d{3})+(?!\d))"), (Match m) => "${m[1]},")}';

          String dateStr = 'Paid';
          final mInt = e['month'] ?? 10;
          final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
          dateStr = 'Paid on ${months[mInt - 1]} ${e['year'] ?? 2023}';

          return ExpenseItem(
            icon: icon,
            title: '${e['category'] ?? 'Society'} Expense',
            subtitle: e['description'] ?? 'Routine building charge',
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
    _isBillsLoading = true;
    notifyListeners();
    try {
      final response = await _billService.getMyBills();
      if (response.data != null && response.data['success'] == true) {
        final List<dynamic> data = response.data['data'] ?? [];
        _bills = data.map((b) => OutstandingDetail.fromJson(b)).toList();
        
        final idx = activeFlatIndex;
        if (idx >= 0 && idx < _flats.length) {
          _flats[idx] = _flats[idx].copyWith(outstandingDetails: _bills);
        }
      }

      final payResponse = await _paymentService.getMyPayments();
      if (payResponse.data != null && payResponse.data['success'] == true) {
        final List<dynamic> payData = payResponse.data['data'] ?? [];
        final history = payData.map((p) => PaymentHistoryItem(
          month: p['month'] ?? '',
          amount: p['amount'] ?? '',
          paidDate: p['paidDate'] ?? '',
          transactionId: p['transactionId'] ?? '',
          paymentMode: p['method'] ?? 'UPI',
          receiptNo: p['receiptNo'] ?? '',
          baseAmount: (p['baseAmount'] as num?)?.toDouble() ?? 0.0,
          lateFee: (p['lateFee'] as num?)?.toDouble() ?? 0.0,
          fineAmount: (p['fineAmount'] as num?)?.toDouble() ?? 0.0,
          fineReason: p['fineReason'] ?? '',
          deductionAmount: (p['deductionAmount'] as num?)?.toDouble() ?? 0.0,
          deductionReason: p['deductionReason'] ?? '',
        )).toList();

        final idx = activeFlatIndex;
        if (idx >= 0 && idx < _flats.length) {
          _flats[idx] = _flats[idx].copyWith(paymentHistory: history);
        }
      }
    } catch (e) {
      print('[FETCH BILLS ERROR] $e');
    } finally {
      _isBillsLoading = false;
      notifyListeners();
    }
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
    if (val is double) return val;
    if (val is int) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  Future<void> checkExistingSession() async {
    try {
      final token = await _apiService.getToken();
      if (token != null) {
        final response = await _authService.getProfile();
        if (response.data != null && response.data['success'] == true) {
          final userJson = response.data['data'];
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
    // Try to find the active approved flat
    final approvedFlats = _flats.where((f) => f.approvalStatus == 'APPROVED').toList();
    if (approvedFlats.isEmpty) {
      return _flats.first; // Fallback to first request (even if pending)
    }
    if (_activeFlatIndex < approvedFlats.length) {
      return approvedFlats[_activeFlatIndex];
    }
    return approvedFlats.first;
  }

  Future<bool> requestJoinFlat(String buildingCode, String flatNo, String wing, String ownerName) async {
    try {
      final response = await _authService.joinFlat(buildingCode, flatNo, wing, ownerName);
      if (response.data != null && response.data['success'] == true) {
        await fetchFlats();
        notifyListeners();
        return true;
      }
    } catch (e) {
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
            month: 'September 2023',
            amount: '₹1,500',
            paidDate: 'Sep 04, 2023',
            transactionId: 'TXN98103829',
            paymentMode: 'UPI',
            receiptNo: 'REC-RES-23-09',
          ),
          PaymentHistoryItem(
            month: 'August 2023',
            amount: '₹1,500',
            paidDate: 'Aug 05, 2023',
            transactionId: 'TXN97204928',
            paymentMode: 'Net Banking',
            receiptNo: 'REC-RES-23-08',
          ),
          PaymentHistoryItem(
            month: 'July 2023',
            amount: '₹1,500',
            paidDate: 'Jul 03, 2023',
            transactionId: 'TXN95901928',
            paymentMode: 'UPI',
            receiptNo: 'REC-RES-23-07',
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
      _activeFlatIndex = index;
      notifyListeners();

      final flatId = _flats[index].flatId;
      if (flatId != null) {
        try {
          final response = await _authService.switchFlat(flatId);
          if (response.data != null && response.data['success'] == true) {
            // Re-fetch all dynamic data for the newly active flat
            fetchDashboard();
            fetchRules();
            fetchNotices();
            fetchExpenses();
            fetchBills();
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

  // Adding Notice to active flat
  Future<void> addNotice(String category, String title, String description) async {
    String typeStr = 'NOTICE';
    if (category == 'Urgent') {
      typeStr = 'ALERT';
    } else if (category == 'Maintenance') {
      typeStr = 'ANNOUNCEMENT';
    }

    try {
      final response = await _apiService.post('/admin/notices', data: {
        'title': title,
        'body': description,
        'type': typeStr,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchNotices();
      }
    } catch (e) {
      print('[ADD NOTICE ERROR] $e');
    }
  }

  Future<void> deleteNotice(int index) async {
    if (index < 0 || index >= _rawNotices.length) return;
    final noticeObj = _rawNotices[index];
    final String? noticeId = noticeObj['id']?.toString();
    if (noticeId == null) return;

    try {
      final response = await _apiService.delete('/admin/notices/$noticeId');
      if (response.data != null && response.data['success'] == true) {
        await fetchNotices();
      }
    } catch (e) {
      print('[DELETE NOTICE ERROR] $e');
    }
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

  // Process payment of dues (current, arrears, or total)
  Future<void> payActiveFlatDues(String amountPaid, String type) async {
    final active = activeFlat;
    final details = active.outstandingDetails;
    if (details.isEmpty) return;

    final List<OutstandingDetail> billsToPay = [];
    if (type == 'all') {
      billsToPay.addAll(details);
    } else if (type == 'current') {
      final current = details.where((d) => d.status.toLowerCase() == 'current' || d.status.toLowerCase() == 'pending').toList();
      billsToPay.addAll(current);
    } else if (type == 'arrears' || type == 'all_arrears') {
      final overdue = details.where((d) => d.status.toLowerCase() == 'overdue').toList();
      billsToPay.addAll(overdue);
    } else if (type == 'oldest_arrears') {
      final overdue = details.where((d) => d.status.toLowerCase() == 'overdue').toList();
      if (overdue.isNotEmpty) {
        // Find the oldest one based on dueDate
        final sortedOverdue = List<OutstandingDetail>.from(overdue)
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        billsToPay.add(sortedOverdue.first);
      }
    }

    if (billsToPay.isEmpty) return;

    try {
      for (final bill in billsToPay) {
        final double? amt = double.tryParse(bill.amount.replaceAll('₹', '').replaceAll(',', '').trim());
        if (amt != null && bill.id.isNotEmpty) {
          await _paymentService.payBill(bill.id, amt, 'UPI');
        }
      }
      // Re-fetch flats to dynamically update all balances
      await fetchFlats();
    } catch (e) {
      print('[PAY OUTSTANDING DUES ERROR] $e');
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

  // Add an expense to the active flat
  Future<void> addExpenseItem(ExpenseItem item) async {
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

  // Add rule
  Future<void> addRule(String ruleText) async {
    final parts = ruleText.split(':');
    final title = parts.isNotEmpty ? parts[0].trim() : 'Rule';
    final description = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';

    try {
      final response = await _apiService.post('/admin/rules', data: {
        'title': title,
        'description': description,
      });
      if (response.data != null && response.data['success'] == true) {
        await fetchRules();
      }
    } catch (e) {
      print('[ADD RULE ERROR] $e');
    }
  }

  // Delete rule
  Future<void> deleteRule(int index) async {
    if (index < 0 || index >= _rawRules.length) return;
    final ruleObj = _rawRules[index];
    final String? ruleId = ruleObj['id']?.toString();
    if (ruleId == null) return;

    try {
      final response = await _apiService.delete('/admin/rules/$ruleId');
      if (response.data != null && response.data['success'] == true) {
        await fetchRules();
      }
    } catch (e) {
      print('[DELETE RULE ERROR] $e');
    }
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

  Future<void> fetchAdminBills() async {
    _isAdminBillsLoading = true;
    notifyListeners();
    try {
      final response = await _billService.getAllBills();
      if (response.data != null && response.data['success'] == true) {
        _adminBills = response.data['data'] ?? [];
        _adminBillsSummary = response.data['summary'];
      }
    } catch (e) {
      print('[FETCH ADMIN BILLS ERROR] $e');
    } finally {
      _isAdminBillsLoading = false;
      notifyListeners();
    }
  }

  Future<bool> approveJoinRequest(String mappingId) async {
    try {
      final response = await _authService.approveRequest(mappingId);
      if (response.data != null && response.data['success'] == true) {
        await fetchPendingRequests();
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
        await fetchPendingRequests();
        return true;
      }
    } catch (e) {
      print('[REJECT REQUEST ERROR] $e');
    }
    return false;
  }

  Future<bool> generateMonthlyMaintenanceBills(int month, int year, double amount) async {
    try {
      final response = await _billService.generateBills(
        month: month,
        year: year,
        overrideAmount: amount,
      );
      if (response.data != null && response.data['success'] == true) {
        await fetchAdminBills();
        return true;
      }
    } catch (e) {
      print('[GENERATE BILLS ERROR] $e');
    }
    return false;
  }

  Future<void> fetchAdminFlats() async {
    _isAdminFlatsLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.get('/admin/flats');
      if (response.data != null && response.data['success'] == true) {
        _adminFlats = response.data['data'] ?? [];
      }
    } catch (e) {
      print('[FETCH ADMIN FLATS ERROR] $e');
    } finally {
      _isAdminFlatsLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateBillStatus(String billId, String status) async {
    try {
      final response = await _apiService.patch('/admin/bills/$billId/status', data: {'status': status});
      if (response.data != null && response.data['success'] == true) {
        await fetchAdminBills();
        return true;
      }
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
    double? deductionAmount,
    String? deductionReason,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (baseAmount != null) payload['baseAmount'] = baseAmount;
      if (lateFee != null) payload['lateFee'] = lateFee;
      if (fineAmount != null) payload['fineAmount'] = fineAmount;
      if (fineReason != null) payload['fineReason'] = fineReason;
      if (deductionAmount != null) payload['deductionAmount'] = deductionAmount;
      if (deductionReason != null) payload['deductionReason'] = deductionReason;

      final response = await _apiService.patch('/admin/bills/$billId/adjust', data: payload);
      if (response.data != null && response.data['success'] == true) {
        await fetchAdminBills();
        return true;
      }
    } catch (e) {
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

  Future<bool> deleteIncome(int id) async {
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
}
