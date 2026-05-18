import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Notices & Events'),
        actions: [
          GestureDetector(
            onTap: () => context.push('/create-notice'),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.add, color: AppColors.textPrimary, size: 20),
            ),
          )
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                _buildFilterChip('All'),
                _buildFilterChip('Urgent'),
                _buildFilterChip('Maintenance'),
                _buildFilterChip('Event'),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                if (_selectedFilter == 'All' || _selectedFilter == 'Urgent')
                  _buildNoticeCard(
                    tag: 'Urgent',
                    tagColor: AppColors.error,
                    tagBg: AppColors.errorLight,
                    date: 'Today, 10:00 AM',
                    title: 'Water Supply Interruption',
                    description: 'Water supply will be suspended tomorrow from 10 AM to 4 PM for overhead tank cleaning. Please store water accordingly.',
                  ),
                const SizedBox(height: 16),
                if (_selectedFilter == 'All' || _selectedFilter == 'Maintenance')
                  _buildNoticeCard(
                    tag: 'Maintenance',
                    tagColor: AppColors.warning,
                    tagBg: AppColors.warningLight,
                    date: 'Yesterday',
                    title: 'Lift A Servicing',
                    description: 'Lift A in the main wing will be under routine maintenance on Saturday. Please use Lift B.',
                  ),
                const SizedBox(height: 16),
                if (_selectedFilter == 'All' || _selectedFilter == 'Event')
                  _buildNoticeCard(
                    tag: 'Event',
                    tagColor: AppColors.primary,
                    tagBg: AppColors.primaryLight,
                    date: 'Oct 10, 2023',
                    title: 'Diwali Celebration Meeting',
                    description: 'All residents are invited to the clubhouse to discuss the upcoming Diwali celebrations and cultural events.',
                  ),
                const SizedBox(height: 40),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.textPrimary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildNoticeCard({
    required String tag,
    required Color tagColor,
    required Color tagBg,
    required String date,
    required String title,
    required String description,
  }) {
    return GestureDetector(
      onTap: () => context.push('/notice/$title'),
      child: Container(
        padding: const EdgeInsets.all(20),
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
                    color: tagBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(tag, style: TextStyle(color: tagColor, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
                Text(date, style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
