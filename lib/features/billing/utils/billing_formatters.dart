import 'package:maintain_x/models/user_flat.dart';

class BillingFormatters {
  static const List<String> fullMonthNames = [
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

  static const List<String> shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static double parseAmount(dynamic value) {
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

  static String formatRupees(double amount) {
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

  static String formatMonthYear(int month, int year) {
    if (month < 1 || month > 12 || year <= 0) return '';
    return '${fullMonthNames[month - 1]} $year';
  }

  static String formatShortMonthYear(int month, int year) {
    if (month < 1 || month > 12 || year <= 0) return '';
    return '${shortMonthNames[month - 1]} $year';
  }

  static DateTime? tryParseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;

    // Handle DD-MM-YYYY
    final dmyMatch = RegExp(r'^(\d{2})-(\d{2})-(\d{4})$').firstMatch(trimmed);
    if (dmyMatch != null) {
      final d = int.tryParse(dmyMatch.group(1)!);
      final m = int.tryParse(dmyMatch.group(2)!);
      final y = int.tryParse(dmyMatch.group(3)!);
      if (d != null && m != null && y != null) {
        return DateTime(y, m, d);
      }
    }
    return null;
  }

  static String formatFriendlyDate(String rawDate) {
    final cleaned = rawDate.replaceFirst(RegExp(r'^Paid\s+', caseSensitive: false), '').trim();
    if (cleaned.isEmpty) return '';
    final parsed = tryParseDate(cleaned);
    if (parsed == null) return cleaned;
    return '${parsed.day.toString().padLeft(2, '0')} ${shortMonthNames[parsed.month - 1]} ${parsed.year}';
  }

  static String formatPaymentMethod(String mode) {
    final normalized = mode.trim().toUpperCase();
    switch (normalized) {
      case 'UPI':
        return 'UPI';
      case 'NET_BANKING':
      case 'NET BANKING':
        return 'Net Banking';
      case 'CARD':
        return 'Card';
      case 'CASH':
        return 'Cash';
      case 'ADMIN':
      case 'MANUAL':
        return 'Verified by Admin';
      default:
        return mode.isEmpty ? 'Verified' : mode;
    }
  }

  static (int month, int year) extractMonthYear(String label, {String fallbackDate = ''}) {
    final lower = label.toLowerCase();
    int month = 0;
    for (int i = 0; i < fullMonthNames.length; i++) {
      if (lower.contains(fullMonthNames[i].toLowerCase()) ||
          lower.contains(shortMonthNames[i].toLowerCase())) {
        month = i + 1;
        break;
      }
    }
    int year = 0;
    final yearMatch = RegExp(r'\b(20\d{2})\b').firstMatch(label);
    if (yearMatch != null) {
      year = int.tryParse(yearMatch.group(0)!) ?? 0;
    }
    if ((month == 0 || year == 0) && fallbackDate.isNotEmpty) {
      final parsed = tryParseDate(fallbackDate);
      if (parsed != null) {
        if (month == 0) month = parsed.month;
        if (year == 0) year = parsed.year;
      }
    }
    return (month, year);
  }

  static List<BillBreakdownItem> resolveBreakdown(
    List<BillBreakdownItem> existing,
    double baseAmount,
  ) {
    if (existing.isNotEmpty) return List<BillBreakdownItem>.from(existing);
    final double mCharge = (baseAmount * 0.60).roundToDouble();
    final double sFund = (baseAmount * 0.05).roundToDouble();
    final double rFund = (baseAmount * 0.15).roundToDouble();
    final double p2w = (baseAmount * 0.05).roundToDouble();
    final double p4w = baseAmount - (mCharge + sFund + rFund + p2w);

    return [
      BillBreakdownItem(
        sr: 1,
        particulars: 'Maintenance Charges (Elec, Water, Cleaning)',
        amount: mCharge,
        category: 'MAINTENANCE',
      ),
      BillBreakdownItem(
        sr: 2,
        particulars: 'Sinking Fund',
        amount: sFund,
        category: 'SINKING_FUND',
      ),
      BillBreakdownItem(
        sr: 3,
        particulars: 'Repairs & Maintenance Fund',
        amount: rFund,
        category: 'REPAIRS',
      ),
      BillBreakdownItem(
        sr: 4,
        particulars: 'Two Wheeler Parking Charges',
        amount: p2w,
        category: 'PARKING_2W',
      ),
      BillBreakdownItem(
        sr: 5,
        particulars: 'Four Wheeler Parking Charges',
        amount: p4w,
        category: 'PARKING_4W',
      ),
    ];
  }
}
