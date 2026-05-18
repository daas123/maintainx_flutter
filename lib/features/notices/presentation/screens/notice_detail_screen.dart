import 'package:flutter/material.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class NoticeDetailScreen extends StatelessWidget {
  final String title;

  const NoticeDetailScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notice Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('Urgent', style: TextStyle(color: AppColors.error, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  const Text('Oct 10, 2023 • 10:00 AM', style: TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 24),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 16),
              const Text(
                'Dear Residents,\n\nPlease be informed that the water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning. \n\nWe request you to store sufficient water for your daily needs during this period. We apologize for any inconvenience caused.\n\nRegards,\nSociety Management',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
