import 'package:flutter/material.dart';

import '../models/bidder_profile.dart';
import '../models/uploaded_document.dart';
import '../services/compliance_score_service.dart';
import '../theme/app_theme.dart';
import '../widgets/document_result_card.dart';
import '../widgets/score_gauge.dart';
import 'document_detail_screen.dart';

class ComplianceDashboardScreen extends StatelessWidget {
  final BidderProfile bidder;
  final List<UploadedDocument> documents;

  const ComplianceDashboardScreen({
    super.key,
    required this.bidder,
    required this.documents,
  });

  @override
  Widget build(BuildContext context) {
    final summary = ComplianceScoreService.summarize(documents);

    return Scaffold(
      appBar: AppBar(title: const Text('Compliance Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  ScoreGauge(score: summary.score),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(bidder.companyName.isEmpty ? 'Bidder' : bidder.companyName,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                        const SizedBox(height: 3),
                        Text(bidder.category.label,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                        const SizedBox(height: 10),
                        Text(
                          '${summary.verifiedCount} Verified • ${summary.reviewCount} Review • ${summary.invalidCount} Failed',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        if (summary.pendingCount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '${summary.pendingCount} document(s) not yet uploaded',
                              style: const TextStyle(fontSize: 12, color: AppColors.pending),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Document Checks', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          ...documents.map(
            (doc) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DocumentResultCard(
                document: doc,
                onViewDetails: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DocumentDetailScreen(document: doc)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
