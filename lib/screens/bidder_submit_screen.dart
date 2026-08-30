import 'package:flutter/material.dart';

import '../models/bidder_profile.dart';
import '../models/document_type.dart';
import '../models/submission.dart';
import '../models/uploaded_document.dart';
import '../services/compliance_score_service.dart';
import '../services/document_verification_service.dart';
import '../services/mock_verification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/document_upload_widget.dart';
import '../widgets/score_gauge.dart';
import 'document_detail_screen.dart';
import 'verification_processing_screen.dart';

class BidderSubmitScreen extends StatefulWidget {
  const BidderSubmitScreen({super.key});

  @override
  State<BidderSubmitScreen> createState() => _BidderSubmitScreenState();
}

class _BidderSubmitScreenState extends State<BidderSubmitScreen> {
  final _bidder = BidderProfile();
  final _companyCtrl = TextEditingController();
  final _udyamCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _panCtrl = TextEditingController();

  final _verificationService = DocumentVerificationService();

  // Always keep all 8 slots alive so switching category never loses an
  // already-uploaded document; only the *displayed/scored* subset changes.
  late final Map<DocumentType, UploadedDocument> _allDocuments = {
    for (final type in kDocumentTypeInfo.keys) type: UploadedDocument(type: type),
  };

  @override
  void dispose() {
    _companyCtrl.dispose();
    _udyamCtrl.dispose();
    _gstinCtrl.dispose();
    _panCtrl.dispose();
    _verificationService.dispose();
    super.dispose();
  }

  void _loadDemoData() {
    final demo = MockVerificationService.demoBidders().first;
    setState(() {
      _bidder.companyName = demo.companyName;
      _bidder.udyamNumber = demo.udyamNumber;
      _bidder.gstin = demo.gstin;
      _bidder.pan = demo.pan;
      _bidder.category = demo.category;
      _companyCtrl.text = demo.companyName;
      _udyamCtrl.text = demo.udyamNumber;
      _gstinCtrl.text = demo.gstin;
      _panCtrl.text = demo.pan;
    });
  }

  List<UploadedDocument> get _applicableDocuments =>
      applicableDocumentTypes(_bidder.category).map((t) => _allDocuments[t]!).toList();

  void _submit() {
    if (!_bidder.hasBasicDetails) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all bid details before submitting.')),
      );
      return;
    }
    final docs = _applicableDocuments;
    SubmissionStore.submissions.add(
      Submission(bidder: _bidder, documents: docs, submittedAt: DateTime.now()),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerificationProcessingScreen(bidder: _bidder, documents: docs),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = _applicableDocuments;
    final summary = ComplianceScoreService.summarize(docs);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Bid Details'),
        actions: [
          IconButton(
            tooltip: 'Load demo bidder',
            icon: const Icon(Icons.auto_fix_high),
            onPressed: _loadDemoData,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          if (summary.totalRequired > 0) _liveSummaryCard(summary),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Bid Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 14),
                  _field('Company Name', _companyCtrl, (v) => _bidder.companyName = v),
                  const SizedBox(height: 12),
                  _field('Udyam Registration Number', _udyamCtrl, (v) => _bidder.udyamNumber = v,
                      hint: 'UDYAM-XX-00-0000000'),
                  const SizedBox(height: 12),
                  _field('GSTIN', _gstinCtrl, (v) => _bidder.gstin = v, hint: '22AAAAA0000A1Z5'),
                  const SizedBox(height: 12),
                  _field('PAN', _panCtrl, (v) => _bidder.pan = v, hint: 'AAAAA0000A'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<BidderCategory>(
                    value: _bidder.category,
                    decoration: const InputDecoration(labelText: 'Bidder Category'),
                    items: BidderCategory.values
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _bidder.category = v ?? _bidder.category),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Compliance Documents', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          const Text(
            'Upload each document below. Every upload is read and validated automatically.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ...docs.map(
            (doc) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DocumentUploadWidget(
                key: ValueKey(doc.type),
                document: doc,
                bidder: _bidder,
                verificationService: _verificationService,
                onChanged: (_) => setState(() {}),
                onViewDetails: (d, _) => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DocumentDetailScreen(document: d)),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _submit,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 3),
              child: Text('Submit Bid for Compliance Review'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _liveSummaryCard(ComplianceSummary summary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ScoreGauge(score: summary.score, size: 84),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Live Compliance Score', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 6),
                  Text(
                    '${summary.verifiedCount} Verified • ${summary.reviewCount} Review • ${summary.invalidCount} Failed',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  if (summary.pendingCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '${summary.pendingCount} document(s) remaining',
                        style: const TextStyle(fontSize: 12, color: AppColors.pending),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, ValueChanged<String> onChanged, {String? hint}) {
    return TextField(
      controller: ctrl,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}
