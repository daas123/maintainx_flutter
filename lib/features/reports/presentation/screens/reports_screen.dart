import 'package:flutter/material.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Reports & Documents'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Collection Summary
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('YTD Collection', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14)),
                  const SizedBox(height: 8),
                  const Text('₹12,40,000', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Collected', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                            const SizedBox(height: 4),
                            const Text('92%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 30, color: Colors.white.withValues(alpha: 0.2)),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Pending', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                              const SizedBox(height: 4),
                              const Text('8%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text('Financial Reports', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _buildReportRow(context, 'September 2023 Expenses', 'PDF • 2.4 MB', 'Oct 01, 2023'),
            const SizedBox(height: 12),
            _buildReportRow(context, 'August 2023 Expenses', 'PDF • 2.1 MB', 'Sep 01, 2023'),
            const SizedBox(height: 12),
            _buildReportRow(context, 'FY 2022-2023 Audit Report', 'PDF • 8.5 MB', 'Apr 15, 2023'),
            const SizedBox(height: 32),
            const Text('Society Documents', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _buildReportRow(context, 'Society By-Laws (Updated)', 'PDF • 1.2 MB', 'Jan 10, 2023'),
            const SizedBox(height: 12),
            _buildReportRow(context, 'Fire Safety Certificate', 'PDF • 0.8 MB', 'Mar 22, 2023'),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildReportRow(BuildContext context, String title, String meta, String date) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Downloading $title...')));
      },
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
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.picture_as_pdf, color: AppColors.error),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(meta, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      const SizedBox(width: 8),
                      Container(width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.textTertiary, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(date, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.download, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}
