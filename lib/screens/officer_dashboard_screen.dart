import 'package:flutter/material.dart';

import '../models/submission.dart';
import '../models/bidder_profile.dart';
import '../services/compliance_score_service.dart';
import '../theme/app_theme.dart';
import 'compliance_dashboard_screen.dart';

class OfficerDashboardScreen extends StatefulWidget {
  const OfficerDashboardScreen({super.key});

  @override
  State<OfficerDashboardScreen> createState() => _OfficerDashboardScreenState();
}

class _OfficerDashboardScreenState extends State<OfficerDashboardScreen> {
  String _query = '';

  String _riskLabel(int score) {
    if (score >= 80) return 'Low Risk';
    if (score >= 50) return 'Medium Risk';
    return 'High Risk';
  }

  Color _riskColor(int score) {
    if (score >= 80) return AppColors.verified;
    if (score >= 50) return AppColors.review;
    return AppColors.invalid;
  }

  @override
  Widget build(BuildContext context) {
    final submissions = SubmissionStore.submissions.where((s) {
      if (_query.trim().isEmpty) return true;
      return s.bidder.companyName.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Procurement Officer Dashboard')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search bidders by company name',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: submissions.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No bids submitted yet. Submissions made from the Bidder flow will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: submissions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final submission = submissions[i];
                      final summary = ComplianceScoreService.summarize(submission.documents);
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          title: Text(
                            submission.bidder.companyName,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${submission.bidder.category.label} • '
                              '${summary.verifiedCount} Verified • ${summary.reviewCount} Review • ${summary.invalidCount} Failed',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${summary.score}/100',
                                style: TextStyle(fontWeight: FontWeight.w800, color: _riskColor(summary.score)),
                              ),
                              Text(
                                _riskLabel(summary.score),
                                style: TextStyle(fontSize: 11, color: _riskColor(summary.score)),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ComplianceDashboardScreen(
                                bidder: submission.bidder,
                                documents: submission.documents,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
