import 'package:flutter/material.dart';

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
      particulars: json['particulars']?.toString() ?? json['label']?.toString() ?? 'Maintenance Charges',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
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
  });

  factory OutstandingDetail.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['breakdown'] as List<dynamic>? ?? [];
    return OutstandingDetail(
      id: json['id'] ?? '',
      month: json['month'] ?? '',
      amount: json['amount'] ?? '',
      dueDate: json['dueDate'] ?? '',
      status: json['status'] ?? '',
      billNo: json['billNo']?.toString() ?? '',
      billDate: json['billDate']?.toString() ?? '',
      amountInWords: json['amountInWords']?.toString() ?? '',
      baseAmount: (json['baseAmount'] as num?)?.toDouble() ?? 0.0,
      breakdown: rawBreakdown.map((b) => BillBreakdownItem.fromJson(Map<String, dynamic>.from(b))).toList(),
      lateFee: (json['lateFee'] as num?)?.toDouble() ?? 0.0,
      fineAmount: (json['fineAmount'] as num?)?.toDouble() ?? 0.0,
      fineReason: json['fineReason'] ?? '',
      deductionAmount: (json['deductionAmount'] as num?)?.toDouble() ?? 0.0,
      deductionReason: json['deductionReason'] ?? '',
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
    };
  }
}

class UserFlat {
  final String? flatId;
  final String flatNo;
  final String buildingName;
  final String buildingCode;
  final String city;
  final String dues;
  final String dueDateText;
  final String status; // 'Paid', 'Unpaid'
  final String approvalStatus; // 'PENDING', 'APPROVED', 'REJECTED'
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

  UserFlat({
    this.flatId,
    required this.flatNo,
    required this.buildingName,
    required this.buildingCode,
    required this.city,
    required this.dues,
    required this.dueDateText,
    required this.status,
    this.approvalStatus = 'APPROVED',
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
    String? flatId,
    String? flatNo,
    String? buildingName,
    String? buildingCode,
    String? city,
    String? dues,
    String? dueDateText,
    String? status,
    String? approvalStatus,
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
      flatId: flatId ?? this.flatId,
      flatNo: flatNo ?? this.flatNo,
      buildingName: buildingName ?? this.buildingName,
      buildingCode: buildingCode ?? this.buildingCode,
      city: city ?? this.city,
      dues: dues ?? this.dues,
      dueDateText: dueDateText ?? this.dueDateText,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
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
  });
}
