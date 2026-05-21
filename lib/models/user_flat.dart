import 'package:flutter/material.dart';

class UserFlat {
  final String flatNo;
  final String buildingName;
  final String buildingCode;
  final String city;
  final String dues;
  final String dueDateText;
  final String status; // 'Paid', 'Unpaid'
  final List<ExpenseItem> expenses;
  final List<NoticeItem> notices;
  final List<String> rules;
  final List<ActivityItem> activities;
  final List<AppNotification> notifications;
  final List<PaymentHistoryItem> paymentHistory;
  final String currentDues;
  final String arrears;
  final String arrearsMonth;

  UserFlat({
    required this.flatNo,
    required this.buildingName,
    required this.buildingCode,
    required this.city,
    required this.dues,
    required this.dueDateText,
    required this.status,
    required this.expenses,
    required this.notices,
    required this.rules,
    required this.activities,
    required this.notifications,
    required this.paymentHistory,
    required this.currentDues,
    required this.arrears,
    required this.arrearsMonth,
  });

  UserFlat copyWith({
    String? flatNo,
    String? buildingName,
    String? buildingCode,
    String? city,
    String? dues,
    String? dueDateText,
    String? status,
    List<ExpenseItem>? expenses,
    List<NoticeItem>? notices,
    List<String>? rules,
    List<ActivityItem>? activities,
    List<AppNotification>? notifications,
    List<PaymentHistoryItem>? paymentHistory,
    String? currentDues,
    String? arrears,
    String? arrearsMonth,
  }) {
    return UserFlat(
      flatNo: flatNo ?? this.flatNo,
      buildingName: buildingName ?? this.buildingName,
      buildingCode: buildingCode ?? this.buildingCode,
      city: city ?? this.city,
      dues: dues ?? this.dues,
      dueDateText: dueDateText ?? this.dueDateText,
      status: status ?? this.status,
      expenses: expenses ?? this.expenses,
      notices: notices ?? this.notices,
      rules: rules ?? this.rules,
      activities: activities ?? this.activities,
      notifications: notifications ?? this.notifications,
      paymentHistory: paymentHistory ?? this.paymentHistory,
      currentDues: currentDues ?? this.currentDues,
      arrears: arrears ?? this.arrears,
      arrearsMonth: arrearsMonth ?? this.arrearsMonth,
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

  PaymentHistoryItem({
    required this.month,
    required this.amount,
    required this.paidDate,
    required this.transactionId,
    required this.paymentMode,
    required this.receiptNo,
  });
}
