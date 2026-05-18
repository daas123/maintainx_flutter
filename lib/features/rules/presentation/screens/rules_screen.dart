import 'package:flutter/material.dart';
import 'package:maintain_x/core/theme/app_colors.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Society Rules'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildRuleItem('1. Parking Rules', 'Park vehicles only in the designated slots allocated to your flat. Visitor parking is strictly for guests for a maximum of 4 hours.'),
          const SizedBox(height: 12),
          _buildRuleItem('2. Noise Restrictions', 'Avoid loud music and construction work between 10:00 PM and 7:00 AM to respect neighbors.'),
          const SizedBox(height: 12),
          _buildRuleItem('3. Waste Management', 'Segregate wet and dry waste before disposal. Trash is collected every morning at 8:00 AM.'),
          const SizedBox(height: 12),
          _buildRuleItem('4. Pet Policy', 'Pets must be leashed in common areas. Owners are responsible for cleaning up after their pets immediately.'),
          const SizedBox(height: 12),
          _buildRuleItem('5. Common Areas', 'Do not leave personal items like shoes or bicycles in corridors or staircases.'),
        ],
      ),
    );
  }

  Widget _buildRuleItem(String title, String description) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text(description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }
}
