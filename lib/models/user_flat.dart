import 'package:flutter/material.dart';

const List<String> _kFullMonthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

double _parseJsonNum(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  final cleaned = value
      .toString()
      .replaceAll('₹', '')
      .replaceAll('RS', '')
      .replaceAll('Rs.', '')
      .replaceAll(',', '')
      .trim();
  return double.tryParse(cleaned) ?? 0.0;
}

String _formatRupeesFromDouble(double amount) {
  final rounded = amount.round();
  final isNeg = rounded < 0;
  final digits = rounded.abs().toString();
  if (digits.length <= 3) {
    return '${isNeg ? '-' : ''}₹$digits';
  }
  final lastThree = digits.substring(digits.length - 3);
  final rest = digits.substring(0, digits.length - 3);
  final formattedRest = rest.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{2})+$)'),
    (m) => '${m[1]},',
  );
  return '${isNeg ? '-' : ''}₹$formattedRest,$lastThree';
}

String _normalizeIsoDateOnly(dynamic raw) {
  if (raw == null) return '';
  final s = raw.toString().trim();
  if (s.isEmpty) return '';
  if (s.contains('T') && RegExp(r'^\d{4}-\d{2}-\d{2}T').hasMatch(s)) {
    return s.split('T').first;
  }
  return s;
}

class BillBreakdownItem {
  final int sr;
  final String particulars;
  final double amount;
  final String category;

  BillBreakdownItem({
    required this.sr,
    required this.particulars,
    required this.amount,
    this.category = 'OTHER',
  });

  factory BillBreakdownItem.fromJson(Map<String, dynamic> json) {
    return BillBreakdownItem(
      sr: json['sr'] != null ? int.tryParse(json['sr'].toString()) ?? 1 : 1,
      particulars: json['particulars']?.toString() ??
          json['label']?.toString() ??
          json['head']?.toString() ??
          'Maintenance Charges',
      amount: _parseJsonNum(json['amount']),
      category: json['category']?.toString() ?? 'OTHER',
    );
  }

  Map<String, dynamic> toJson() => {
    'sr': sr,
    'particulars': particulars,
    'amount': amount,
    'category': category,
  };
}

class OutstandingDetail {
  final String id;
  final String month;
  final String amount;
  final String dueDate;
  final String status; // 'Current', 'Overdue'
  final String billNo;
  final String billDate;
  final String amountInWords;
  final double baseAmount;
  final List<BillBreakdownItem> breakdown;
  final double lateFee;
  final double fineAmount;
  final String fineReason;
  final double deductionAmount;
  final String deductionReason;
  final int monthNumber;
  final int yearNumber;
  final String rawStatus;

  OutstandingDetail({
    required this.id,
    required this.month,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.billNo = '',
    this.billDate = '',
    this.amountInWords = '',
    this.baseAmount = 0.0,
    this.breakdown = const [],
    this.lateFee = 0.0,
    this.fineAmount = 0.0,
    this.fineReason = '',
    this.deductionAmount = 0.0,
    this.deductionReason = '',
    this.monthNumber = 0,
    this.yearNumber = 0,
    this.rawStatus = '',
  });

  bool get isOverdue =>
      status.toLowerCase() == 'overdue' ||
      rawStatus.toUpperCase() == 'OVERDUE';

  double get numericAmount => _parseJsonNum(amount);

  double get effectiveBaseAmount => baseAmount > 0 ? baseAmount : numericAmount;

  factory OutstandingDetail.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['breakdown'] as List<dynamic>? ?? [];
    final rawMonth = json['month'];
    final int? parsedYear = json['year'] != null ? int.tryParse(json['year'].toString()) : null;
    final int? parsedMonthInt = rawMonth is int
        ? rawMonth
        : (rawMonth != null && RegExp(r'^\d{1,2}$').hasMatch(rawMonth.toString().trim())
            ? int.tryParse(rawMonth.toString().trim())
            : null);

    int mNum = parsedMonthInt ?? 0;
    int yNum = parsedYear ?? 0;
    String monthLabel;
    if (mNum >= 1 && mNum <= 12 && yNum > 0) {
      monthLabel = '${_kFullMonthNames[mNum - 1]} $yNum';
    } else {
      monthLabel = rawMonth?.toString() ?? '';
      if (yNum == 0) {
        final ym = RegExp(r'\b(20\d{2})\b').firstMatch(monthLabel);
        if (ym != null) yNum = int.tryParse(ym.group(0)!) ?? 0;
      }
      if (mNum == 0) {
        final lower = monthLabel.toLowerCase();
        for (int i = 0; i < _kFullMonthNames.length; i++) {
          if (lower.contains(_kFullMonthNames[i].toLowerCase()) ||
              lower.contains(_kFullMonthNames[i].substring(0, 3).toLowerCase())) {
            mNum = i + 1;
            break;
          }
        }
      }
    }

    final rawAmount = json['amount'] ?? json['totalAmount'];
    final String amountStr;
    if (rawAmount is String && rawAmount.trim().startsWith('₹')) {
      amountStr = rawAmount.trim();
    } else if (rawAmount != null) {
      amountStr = _formatRupeesFromDouble(_parseJsonNum(rawAmount));
    } else {
      amountStr = '₹0';
    }

    final String dueStr = _normalizeIsoDateOnly(json['dueDate']);
    final String rawStatusStr = json['status']?.toString() ?? '';
    String resolvedStatus = rawStatusStr;
    final upperStatus = rawStatusStr.toUpperCase();
    if (upperStatus == 'OVERDUE') {
      resolvedStatus = 'Overdue';
    } else if (upperStatus == 'PENDING') {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final parsedDue = DateTime.tryParse(dueStr);
      final bool isPastDue = parsedDue != null && parsedDue.isBefore(today);
      final bool isPastMonth = yNum > 0 && mNum > 0 && (yNum * 12 + mNum) < (now.year * 12 + now.month);
      resolvedStatus = (isPastDue || isPastMonth) ? 'Overdue' : 'Current';
    }

    return OutstandingDetail(
      id: json['id']?.toString() ?? '',
      month: monthLabel,
      amount: amountStr,
      dueDate: dueStr,
      status: resolvedStatus,
      billNo: json['billNo']?.toString() ?? '',
      billDate: _normalizeIsoDateOnly(json['billDate']),
      amountInWords: json['amountInWords']?.toString() ?? '',
      baseAmount: _parseJsonNum(json['baseAmount']),
      breakdown: rawBreakdown
          .whereType<Map>()
          .map((b) => BillBreakdownItem.fromJson(Map<String, dynamic>.from(b)))
          .toList(),
      lateFee: _parseJsonNum(json['lateFee']),
      fineAmount: _parseJsonNum(json['fineAmount']),
      fineReason: json['fineReason']?.toString() ?? '',
      deductionAmount: _parseJsonNum(json['deductionAmount']),
      deductionReason: json['deductionReason']?.toString() ?? '',
      monthNumber: mNum,
      yearNumber: yNum,
      rawStatus: rawStatusStr,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'month': month,
      'amount': amount,
      'dueDate': dueDate,
      'status': status,
      'billNo': billNo,
      'billDate': billDate,
      'amountInWords': amountInWords,
      'baseAmount': baseAmount,
      'breakdown': breakdown.map((b) => b.toJson()).toList(),
      'lateFee': lateFee,
      'fineAmount': fineAmount,
      'fineReason': fineReason,
      'deductionAmount': deductionAmount,
      'deductionReason': deductionReason,
      if (monthNumber > 0) 'monthNumber': monthNumber,
      if (yearNumber > 0) 'yearNumber': yearNumber,
      if (rawStatus.isNotEmpty) 'rawStatus': rawStatus,
    };
  }
}

class UserFlat {
  final int? societyId;
  final String? flatId;
  final String flatNo;
  final String wing;
  final int? floor;
  final String? floorName;
  final String unitType;
  final String buildingName;
  final String buildingCode;
  final String city;
  final String dues;
  final String dueDateText;
  final String status; // 'Paid', 'Unpaid'
  final String approvalStatus; // 'PENDING', 'APPROVED', 'REJECTED'
  final String approvalTarget; // 'BUILDING_ADMIN', 'FLAT_OWNER'
  final bool isPrimaryOwner;
  final int pendingMemberRequestsCount;
  final String? ownerPhone;
  final String? ownerName;
  final String role; // 'OWNER', 'RESIDENT', 'TENANT', 'ADMIN'
  final String committeeRole; // 'SOCIETY_MEMBER', 'CHAIRMAN', 'SECRETARY', 'TREASURER', 'COMMITTEE_MEMBER'
  final bool isBuildingAdmin;
  final List<ExpenseItem> expenses;
  final List<NoticeItem> notices;
  final List<String> rules;
  final List<ActivityItem> activities;
  final List<AppNotification> notifications;
  final List<PaymentHistoryItem> paymentHistory;
  final String currentDues;
  final String arrears;
  final String arrearsMonth;
  final List<OutstandingDetail> outstandingDetails;
  final List<MaintenanceTicket> tickets;

  String get flatDisplayLabel {
    if (flatNo.trim().toLowerCase() == 'admin' && wing.trim().toLowerCase() == 'main') {
      return 'Building Admin';
    }
    return wing.trim().isNotEmpty && wing.trim().toLowerCase() != 'main'
        ? 'Flat $flatNo • Wing $wing'
        : 'Flat $flatNo';
  }

  UserFlat({
    this.societyId,
    this.flatId,
    required this.flatNo,
    this.wing = 'Main',
    this.floor,
    this.floorName,
    this.unitType = 'FLAT',
    required this.buildingName,
    required this.buildingCode,
    required this.city,
    required this.dues,
    required this.dueDateText,
    required this.status,
    this.approvalStatus = 'APPROVED',
    this.approvalTarget = 'BUILDING_ADMIN',
    this.isPrimaryOwner = false,
    this.pendingMemberRequestsCount = 0,
    this.ownerPhone,
    this.ownerName,
    this.role = 'OWNER',
    this.committeeRole = 'SOCIETY_MEMBER',
    this.isBuildingAdmin = false,
    required this.expenses,
    required this.notices,
    required this.rules,
    required this.activities,
    required this.notifications,
    required this.paymentHistory,
    required this.currentDues,
    required this.arrears,
    required this.arrearsMonth,
    this.outstandingDetails = const [],
    this.tickets = const [],
  });

  UserFlat copyWith({
    int? societyId,
    String? flatId,
    String? flatNo,
    String? wing,
    int? floor,
    String? floorName,
    String? unitType,
    String? buildingName,
    String? buildingCode,
    String? city,
    String? dues,
    String? dueDateText,
    String? status,
    String? approvalStatus,
    String? approvalTarget,
    bool? isPrimaryOwner,
    int? pendingMemberRequestsCount,
    String? ownerPhone,
    String? ownerName,
    String? role,
    String? committeeRole,
    bool? isBuildingAdmin,
    List<ExpenseItem>? expenses,
    List<NoticeItem>? notices,
    List<String>? rules,
    List<ActivityItem>? activities,
    List<AppNotification>? notifications,
    List<PaymentHistoryItem>? paymentHistory,
    String? currentDues,
    String? arrears,
    String? arrearsMonth,
    List<OutstandingDetail>? outstandingDetails,
    List<MaintenanceTicket>? tickets,
  }) {
    return UserFlat(
      societyId: societyId ?? this.societyId,
      flatId: flatId ?? this.flatId,
      flatNo: flatNo ?? this.flatNo,
      wing: wing ?? this.wing,
      floor: floor ?? this.floor,
      floorName: floorName ?? this.floorName,
      unitType: unitType ?? this.unitType,
      buildingName: buildingName ?? this.buildingName,
      buildingCode: buildingCode ?? this.buildingCode,
      city: city ?? this.city,
      dues: dues ?? this.dues,
      dueDateText: dueDateText ?? this.dueDateText,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      approvalTarget: approvalTarget ?? this.approvalTarget,
      isPrimaryOwner: isPrimaryOwner ?? this.isPrimaryOwner,
      pendingMemberRequestsCount: pendingMemberRequestsCount ?? this.pendingMemberRequestsCount,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      ownerName: ownerName ?? this.ownerName,
      role: role ?? this.role,
      committeeRole: committeeRole ?? this.committeeRole,
      isBuildingAdmin: isBuildingAdmin ?? this.isBuildingAdmin,
      expenses: expenses ?? this.expenses,
      notices: notices ?? this.notices,
      rules: rules ?? this.rules,
      activities: activities ?? this.activities,
      notifications: notifications ?? this.notifications,
      paymentHistory: paymentHistory ?? this.paymentHistory,
      currentDues: currentDues ?? this.currentDues,
      arrears: arrears ?? this.arrears,
      arrearsMonth: arrearsMonth ?? this.arrearsMonth,
      outstandingDetails: outstandingDetails ?? this.outstandingDetails,
      tickets: tickets ?? this.tickets,
    );
  }
}

class MaintenanceTicket {
  final String id;
  final String title;
  final String category;
  final String description;
  final String priority; // 'Low', 'Medium', 'High'
  final String status; // 'Pending', 'In Progress', 'Resolved'
  final String dateRaised;
  final String? assignedTechnician;
  final String? technicianPhone;

  MaintenanceTicket({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.priority,
    required this.status,
    required this.dateRaised,
    this.assignedTechnician,
    this.technicianPhone,
  });

  MaintenanceTicket copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    String? priority,
    String? status,
    String? dateRaised,
    String? assignedTechnician,
    String? technicianPhone,
  }) {
    return MaintenanceTicket(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dateRaised: dateRaised ?? this.dateRaised,
      assignedTechnician: assignedTechnician ?? this.assignedTechnician,
      technicianPhone: technicianPhone ?? this.technicianPhone,
    );
  }
}


class AppNotification {
  final String id;
  final String title;
  final String description;
  final String time;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String category; // 'Billing', 'Security', 'Event', 'Maintenance'
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.time,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.category,
    this.isRead = false,
  });

  AppNotification copyWith({
    String? id,
    String? title,
    String? description,
    String? time,
    IconData? icon,
    Color? iconColor,
    Color? bgColor,
    String? category,
    bool? isRead,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      time: time ?? this.time,
      icon: icon ?? this.icon,
      iconColor: iconColor ?? this.iconColor,
      bgColor: bgColor ?? this.bgColor,
      category: category ?? this.category,
      isRead: isRead ?? this.isRead,
    );
  }
}

class ExpenseItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;
  final String date;

  ExpenseItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
  });
}

class NoticeItem {
  final String tag;
  final Color tagColor;
  final Color tagBg;
  final String date;
  final String title;
  final String description;

  NoticeItem({
    required this.tag,
    required this.tagColor,
    required this.tagBg,
    required this.date,
    required this.title,
    required this.description,
  });
}

class ActivityItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String date;

  ActivityItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.date,
  });
}

class PaymentHistoryItem {
  final String month;
  final String amount;
  final String paidDate;
  final String transactionId;
  final String paymentMode;
  final String receiptNo;
  final String billNo;
  final String billDate;
  final String amountInWords;
  final double baseAmount;
  final List<BillBreakdownItem> breakdown;
  final double lateFee;
  final double fineAmount;
  final String fineReason;
  final double deductionAmount;
  final String deductionReason;
  final String billId;
  final int monthNumber;
  final int yearNumber;
  final String dueDate;
  final String status;

  PaymentHistoryItem({
    required this.month,
    required this.amount,
    required this.paidDate,
    required this.transactionId,
    required this.paymentMode,
    required this.receiptNo,
    this.billNo = '',
    this.billDate = '',
    this.amountInWords = '',
    this.baseAmount = 0.0,
    this.breakdown = const [],
    this.lateFee = 0.0,
    this.fineAmount = 0.0,
    this.fineReason = '',
    this.deductionAmount = 0.0,
    this.deductionReason = '',
    this.billId = '',
    this.monthNumber = 0,
    this.yearNumber = 0,
    this.dueDate = '',
    this.status = 'PAID',
  });

  double get numericAmount => _parseJsonNum(amount);
}
