import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:maintain_x/core/theme/app_colors.dart';
import 'package:maintain_x/core/providers/app_state_provider.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppStateProvider>().fetchRules();
    });
  }

  @override
  Widget build(BuildContext context) {
    final stateProvider = context.watch<AppStateProvider>();
    final activeFlat = stateProvider.activeFlat;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Society Rules'),
      ),
      body: Column(
        children: [
          if (stateProvider.isAuthenticated && stateProvider.isRulesLoading && activeFlat.rules.isNotEmpty)
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => stateProvider.fetchRules(),
              color: AppColors.primary,
              child: stateProvider.isAuthenticated && stateProvider.isRulesLoading && activeFlat.rules.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : activeFlat.rules.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            Center(
                              child: Padding(
                                padding: EdgeInsets.all(40.0),
                                child: Text(
                                  'No rules published for this building.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(20),
                          itemCount: activeFlat.rules.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final rule = activeFlat.rules[index];
                            final parts = rule.split(':');
                            final title = parts.isNotEmpty ? parts[0].trim() : 'Rule ${index + 1}';
                            final description = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';

                            return _buildRuleItem(title, description);
                          },
                        ),
            ),
          ),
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
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(description,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5)),
          ],
        ],
      ),
    );
  }
}
