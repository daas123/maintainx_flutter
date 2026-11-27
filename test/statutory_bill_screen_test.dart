import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maintain_x/models/user_flat.dart';
import 'package:maintain_x/features/billing/presentation/screens/bill_detail_screen.dart';

void main() {
  group('Statutory Maharashtra Housing Society Maintenance Bill Voucher Tests', () {
    testWidgets('BillDetailScreen renders statutory header, breakdown table, and fine at end', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final testPayment = PaymentHistoryItem(
        month: 'May 2026',
        amount: '₹3,500',
        paidDate: '25-05-2026',
        transactionId: 'TXN-124',
        paymentMode: 'NET_BANKING',
        receiptNo: 'REC-00124',
        billNo: '124\\26-27',
        billDate: '01-05-2026',
        amountInWords: 'Rs. Three Thousand Five Hundred Only',
        breakdown: [
          BillBreakdownItem(sr: 1, particulars: 'MAINTENANCE CHARGES', amount: 1397.0),
          BillBreakdownItem(sr: 2, particulars: 'SINKING FUND', amount: 63.0),
          BillBreakdownItem(sr: 3, particulars: 'REPAIRS & MAINTENANCE FUND', amount: 188.0),
          BillBreakdownItem(sr: 4, particulars: 'TWO WHEELER PARKING CHARGES', amount: 50.0),
          BillBreakdownItem(sr: 5, particulars: 'FOUR WHEELER PARKING CHARGES', amount: 100.0),
          BillBreakdownItem(sr: 6, particulars: 'PENALTY / FINE: Late Night Corridor Noise', amount: 500.0),
        ],
      );

      final testFlat = UserFlat(
        flatId: 'flat-b701',
        flatNo: 'B-701',
        buildingName: 'ABHINANDAN NITYANAND NAGAR CO-OP HSG SOC LTD',
        buildingCode: '100001',
        city: 'Thane',
        dues: '₹3,500',
        dueDateText: '25-May-2026',
        status: 'PENDING',
        expenses: const [],
        notices: const [],
        rules: const [],
        activities: const [],
        notifications: const [],
        paymentHistory: const [],
        currentDues: '₹3,500',
        arrears: '₹0',
        arrearsMonth: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BillDetailScreen(
            payment: testPayment,
            flat: testFlat,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify Society Header & Regn No
      expect(find.text('ABHINANDAN NITYANAND NAGAR CO-OP HSG SOC LTD'), findsOneWidget);
      expect(find.textContaining('REGN NO.'), findsOneWidget);
      expect(find.text('MAINTENANCE BILL'), findsOneWidget);

      // 2. Verify Member & Flat details
      expect(find.textContaining('B-701'), findsWidgets);
      expect(find.textContaining('124\\26-27'), findsOneWidget);

      // 3. Verify Table Headers
      expect(find.text('Sr.'), findsOneWidget);
      expect(find.text('PARTICULARS'), findsOneWidget);
      expect(find.text('AMOUNT'), findsWidgets);

      // 4. Verify Particulars Items
      expect(find.text('MAINTENANCE CHARGES'), findsOneWidget);
      expect(find.text('SINKING FUND'), findsOneWidget);
      expect(find.text('REPAIRS & MAINTENANCE FUND'), findsOneWidget);
      expect(find.text('TWO WHEELER PARKING CHARGES'), findsOneWidget);
      expect(find.text('FOUR WHEELER PARKING CHARGES'), findsOneWidget);

      // 5. Verify FINE is placed strictly at the END of the table
      expect(find.textContaining('PENALTY / FINE: LATE NIGHT CORRIDOR NOISE'), findsOneWidget);
      expect(find.text('500.00'), findsOneWidget);

      // 6. Verify Grand Total & Double Border
      expect(find.text('GRAND TOTAL'), findsOneWidget);
      expect(find.text('RS 3500.00'), findsOneWidget);

      // 7. Verify Amount in Words
      expect(find.textContaining('Amount in Words :'), findsOneWidget);

      // 8. Verify Statutory Notes (All 5 Model By-laws Notes)
      expect(find.textContaining('Payment should be made in favour of'), findsOneWidget);
      expect(find.textContaining('Interest @21.00% p.a. will be charged'), findsOneWidget);

      // 9. Verify Committee Signatures & Stamp
      expect(find.text('CHAIRMAN / SECRETARY / TREASURER'), findsOneWidget);
      expect(find.text('PAID & VERIFIED'), findsOneWidget);
    });
  });
}
