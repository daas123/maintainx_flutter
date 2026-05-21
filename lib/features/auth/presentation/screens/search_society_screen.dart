import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class SearchSocietyScreen extends StatefulWidget {
  const SearchSocietyScreen({super.key});

  @override
  State<SearchSocietyScreen> createState() => _SearchSocietyScreenState();
}

class _SearchSocietyScreenState extends State<SearchSocietyScreen> {
  bool isFlatOwner = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Search Society'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Role Selection
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => isFlatOwner = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: isFlatOwner ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isFlatOwner ? AppColors.primary : AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.home, color: isFlatOwner ? Colors.white : AppColors.textSecondary),
                          const SizedBox(height: 8),
                          Text('Flat Owner', style: TextStyle(color: isFlatOwner ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => isFlatOwner = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: !isFlatOwner ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: !isFlatOwner ? AppColors.primary : AppColors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.admin_panel_settings, color: !isFlatOwner ? Colors.white : AppColors.textSecondary),
                          const SizedBox(height: 8),
                          Text('Admin', style: TextStyle(color: !isFlatOwner ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  icon: Icon(Icons.search, color: AppColors.textTertiary),
                  hintText: 'Enter society name, city, or pincode...',
                  hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 14),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                children: [
                  _buildResultItem(context, 'Residenta', 'Mumbai, Maharashtra', '123456'),
                  const SizedBox(height: 12),
                  _buildResultItem(context, 'Green Valley Apartments', 'Pune, Maharashtra', '882910'),
                  const SizedBox(height: 12),
                  _buildResultItem(context, 'Sunrise Towers', 'Bangalore, Karnataka', '552199'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultItem(BuildContext context, String name, String location, String code) {
    return GestureDetector(
      onTap: () {
        // Automatically proceed to login screen using selected role/society
        Provider.of<AppStateProvider>(context, listen: false).setAdminMode(!isFlatOwner);
        context.push('/login');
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
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.location_city, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(location, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
