import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Society Expenses'),
        actions: [
          GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                builder: (context) => Container(
                  padding: const EdgeInsets.all(20),
                  height: 300,
                  child: ListView(
                    children: [
                      const Text('Select Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 16),
                      ListTile(title: const Text('October 2023'), trailing: const Icon(Icons.check, color: AppColors.primary), onTap: () => context.pop()),
                      ListTile(title: const Text('September 2023'), onTap: () => context.pop()),
                      ListTile(title: const Text('August 2023'), onTap: () => context.pop()),
                    ],
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Text('Oct 2023', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary)),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textPrimary),
                ],
              ),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Text('Total Expenses', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 8),
                  const Text('₹1,42,500', style: TextStyle(color: AppColors.textPrimary, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('↓ 12% vs last month', style: TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 32),
                  // Simple Bar visualization
                  Row(
                    children: [
                      Expanded(flex: 5, child: Container(height: 8, decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.horizontal(left: Radius.circular(4))))),
                      const SizedBox(width: 2),
                      Expanded(flex: 3, child: Container(height: 8, color: AppColors.info)),
                      const SizedBox(width: 2),
                      Expanded(flex: 2, child: Container(height: 8, decoration: const BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.horizontal(right: Radius.circular(4))))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildLegend(AppColors.primary, 'Utilities (50%)'),
                      _buildLegend(AppColors.info, 'Maintenance (30%)'),
                      _buildLegend(AppColors.warning, 'Misc (20%)'),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text('Expense Ledger', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _buildExpenseItem(context, Icons.bolt, 'Electricity Bill', 'Common areas & lifts', '₹45,000', 'Paid on Oct 05'),
            const SizedBox(height: 12),
            _buildExpenseItem(context, Icons.water_drop, 'Water Supply', 'Municipal charges', '₹22,000', 'Paid on Oct 08'),
            const SizedBox(height: 12),
            _buildExpenseItem(context, Icons.cleaning_services, 'Housekeeping', 'Monthly salary', '₹35,000', 'Paid on Oct 01'),
            const SizedBox(height: 12),
            _buildExpenseItem(context, Icons.elevator, 'Elevator AMC', 'Quarterly maintenance', '₹15,000', 'Due Oct 15'),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildExpenseItem(BuildContext context, IconData icon, String title, String subtitle, String amount, String date) {
    return GestureDetector(
      onTap: () => context.push('/expense/$title'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(date, style: const TextStyle(color: AppColors.textTertiary, fontSize: 10)),
              ],
            )
          ],
        ),
      ),
    );
  }
}
