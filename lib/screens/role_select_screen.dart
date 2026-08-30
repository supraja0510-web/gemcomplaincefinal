import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'bidder_submit_screen.dart';
import 'officer_dashboard_screen.dart';

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GeM ComplianceAI')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.verified_user_outlined, size: 64, color: AppColors.primary),
            const SizedBox(height: 16),
            const Text(
              'AI-Assisted Bid Compliance Verification',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Prototype for SIH26100 - GeM Procurement. Uploaded documents are read and validated on-device; this is a demo pipeline, not an authoritative government check.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 36),
            _RoleCard(
              icon: Icons.assignment_ind_outlined,
              title: 'I am a Bidder',
              subtitle: 'Submit bid details and upload compliance documents',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BidderSubmitScreen()),
              ),
            ),
            const SizedBox(height: 14),
            _RoleCard(
              icon: Icons.dashboard_customize_outlined,
              title: 'I am a Procurement Officer',
              subtitle: 'Review submitted bidders and their compliance scores',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OfficerDashboardScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.processingBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
