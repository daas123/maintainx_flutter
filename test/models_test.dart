import 'package:flutter_test/flutter_test.dart';
import 'package:maintain_x/features/billing/utils/billing_formatters.dart';
import 'package:maintain_x/models/user_flat.dart';

void main() {
  group('Models & Statutory Breakdown Deserialization Tests', () {
    test('BillBreakdownItem parses correctly from JSON', () {
      final json = {
        'sr': 1,
        'particulars': 'MAINTENANCE CHARGES (Electricity, Water, Cleaning, Security)',
        'amount': 1800,
        'category': 'MAINTENANCE',
      };

      final item = BillBreakdownItem.fromJson(json);
      expect(item.sr, equals(1));
      expect(item.particulars, contains('MAINTENANCE CHARGES'));
      expect(item.amount, equals(1800.0));
      expect(item.category, equals('MAINTENANCE'));

      // Test toJson
      final exported = item.toJson();
      expect(exported['sr'], equals(1));
      expect(exported['amount'], equals(1800.0));
    });

    test('OutstandingDetail deserializes with statutory breakdown & amount in words', () {
      final json = {
        'id': 'bill-101',
        'month': 'May 2026',
        'amount': '₹3,500',
        'dueDate': '25-05-2026',
        'status': 'PENDING',
        'billNo': '124\\26-27',
        'billDate': '2026-05-01T00:00:00.000Z',
        'amountInWords': 'Rs. Three Thousand Five Hundred Only',
        'baseAmount': 3000.0,
        'breakdown': [
          {'sr': 1, 'particulars': 'MAINTENANCE CHARGES', 'amount': 1800.0},
          {'sr': 2, 'particulars': 'SINKING FUND', 'amount': 150.0},
          {'sr': 3, 'particulars': 'REPAIRS & MAINTENANCE FUND', 'amount': 450.0},
          {'sr': 4, 'particulars': 'TWO WHEELER PARKING CHARGES', 'amount': 150.0},
          {'sr': 5, 'particulars': 'FOUR WHEELER PARKING CHARGES', 'amount': 450.0},
          {'sr': 6, 'particulars': 'PENALTY / FINE: Corridor Obstruction', 'amount': 500.0},
        ],
        'fineAmount': 500.0,
        'fineReason': 'Corridor Obstruction',
      };

      final detail = OutstandingDetail.fromJson(json);
      expect(detail.id, equals('bill-101'));
      expect(detail.month, equals('May 2026'));
      expect(detail.amount, equals('₹3,500'));
      expect(detail.billNo, equals('124\\26-27'));
      expect(detail.amountInWords, equals('Rs. Three Thousand Five Hundred Only'));
      expect(detail.baseAmount, equals(3000.0));
      expect(detail.fineAmount, equals(500.0));
      expect(detail.fineReason, equals('Corridor Obstruction'));
      expect(detail.breakdown.length, equals(6));

      // Verify fine is strictly at the end
      final lastItem = detail.breakdown.last;
      expect(lastItem.sr, equals(6));
      expect(lastItem.particulars, contains('PENALTY / FINE'));
      expect(lastItem.amount, equals(500.0));
    });

    test('PaymentHistoryItem constructs with statutory fields correctly', () {
      final payment = PaymentHistoryItem(
        month: 'May 2026',
        amount: '₹3,500',
        paidDate: '25-05-2026',
        transactionId: 'TXN-987654',
        paymentMode: 'UPI',
        receiptNo: 'REC-987654',
        billNo: '101\\26-27',
        billDate: '01-05-2026',
        amountInWords: 'Rs. Three Thousand Five Hundred Only',
        baseAmount: 3000.0,
        fineAmount: 500.0,
        fineReason: 'Corridor Obstruction',
        breakdown: [
          BillBreakdownItem(sr: 1, particulars: 'MAINTENANCE CHARGES', amount: 1800.0),
          BillBreakdownItem(sr: 2, particulars: 'SINKING FUND', amount: 150.0),
        ],
      );

      expect(payment.billNo, equals('101\\26-27'));
      expect(payment.amountInWords, equals('Rs. Three Thousand Five Hundred Only'));
      expect(payment.breakdown.length, equals(2));
      expect(payment.receiptNo, equals('REC-987654'));
    });

    test('OutstandingDetail deserializes raw /bills/my response with int month and decimal strings', () {
      final rawApiJson = {
        'id': 'bill-uuid-1',
        'month': 9,
        'year': 2024,
        'baseAmount': '2000.00',
        'lateFee': '100.00',
        'fineAmount': '500.00',
        'fineReason': 'Late payment',
        'deductionAmount': '0.00',
        'totalAmount': '2600.00',
        'amount': 2600,
        'dueDate': '2024-09-25T00:00:00.000Z',
        'billDate': '2024-09-01T00:00:00.000Z',
        'billNo': '105\\24-25',
        'status': 'PENDING',
        'breakdown': [
          {'sr': 1, 'particulars': 'MAINTENANCE CHARGES', 'amount': '1200.00'},
        ],
      };

      final detail = OutstandingDetail.fromJson(rawApiJson);
      expect(detail.month, equals('September 2024'));
      expect(detail.monthNumber, equals(9));
      expect(detail.yearNumber, equals(2024));
      expect(detail.amount, equals('₹2,600'));
      expect(detail.baseAmount, equals(2000.0));
      expect(detail.lateFee, equals(100.0));
      expect(detail.fineAmount, equals(500.0));
      expect(detail.dueDate, equals('2024-09-25'));
      expect(detail.billDate, equals('2024-09-01'));
      expect(detail.isOverdue, isTrue);
      expect(detail.breakdown.first.amount, equals(1200.0));
    });

    test('BillingFormatters formats Indian currency, friendly dates, and methods cleanly', () {
      expect(BillingFormatters.formatRupees(125000), equals('₹1,25,000'));
      expect(BillingFormatters.formatRupees(2500), equals('₹2,500'));
      expect(BillingFormatters.formatFriendlyDate('2024-09-25T00:00:00.000Z'), equals('25 Sep 2024'));
      expect(BillingFormatters.formatPaymentMethod('NET_BANKING'), equals('Net Banking'));
      expect(BillingFormatters.resolveBreakdown([], 2000.0).length, equals(5));
    });
  });
}
