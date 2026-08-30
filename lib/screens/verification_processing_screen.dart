import 'package:flutter/material.dart';

import '../models/bidder_profile.dart';
import '../models/document_type.dart';
import '../models/uploaded_document.dart';
import '../models/verification_status.dart';
import '../services/compliance_score_service.dart';
import '../theme/app_theme.dart';
import 'compliance_dashboard_screen.dart';

enum _StepState { pending, inProgress, done, failed }

class _ProgressStep {
  final String label;
  final _StepState targetState;
  _StepState state;
  _ProgressStep(this.label, {required this.targetState}) : state = _StepState.pending;
}

/// Shown right after a bidder submits. Every step here reflects the real
/// state of their documents - it does not fabricate outcomes. The GST/PAN/
/// EPFO-ESIC steps read the actual verification results already produced by
/// [DocumentVerificationService] during upload, and the final percentage is
/// the real score from [ComplianceScoreService] - the animation only
/// controls the *reveal order*, never the underlying numbers.
class VerificationProcessingScreen extends StatefulWidget {
  final BidderProfile bidder;
  final List<UploadedDocument> documents;

  const VerificationProcessingScreen({
    super.key,
    required this.bidder,
    required this.documents,
  });

  @override
  State<VerificationProcessingScreen> createState() => _VerificationProcessingScreenState();
}

class _VerificationProcessingScreenState extends State<VerificationProcessingScreen> {
  late final List<_ProgressStep> _steps;
  late final int _finalScore;
  int _displayedPercent = 0;
  bool _complete = false;

  UploadedDocument? _docOf(DocumentType type) {
    for (final d in widget.documents) {
      if (d.type == type) return d;
    }
    return null;
  }

  bool _isOk(UploadedDocument? doc) =>
      doc != null &&
      (doc.result.status == VerificationStatus.verified || doc.result.status == VerificationStatus.review);

  bool _isBad(UploadedDocument? doc) => doc != null && doc.result.status == VerificationStatus.invalid;

  @override
  void initState() {
    super.initState();

    final summary = ComplianceScoreService.summarize(widget.documents);
    _finalScore = summary.score;

    final gstDoc = _docOf(DocumentType.gst);
    final panDoc = _docOf(DocumentType.pan);
    final epfoDoc = _docOf(DocumentType.epfo);
    final esicDoc = _docOf(DocumentType.esic);
    final epfoEsicBad = _isBad(epfoDoc) || _isBad(esicDoc);

    _steps = [
      _ProgressStep('Company details received',
          targetState: widget.bidder.hasBasicDetails ? _StepState.done : _StepState.failed),
      _ProgressStep('Documents uploaded',
          targetState: widget.documents.any((d) => d.file != null) ? _StepState.done : _StepState.failed),
      _ProgressStep('OCR extraction completed',
          targetState: widget.documents.any((d) => d.file != null) ? _StepState.done : _StepState.failed),
      _ProgressStep('Validating GST registration',
          targetState: gstDoc?.file == null
              ? _StepState.failed
              : (_isOk(gstDoc) ? _StepState.done : _StepState.failed)),
      _ProgressStep('Checking PAN',
          targetState:
              panDoc?.file == null ? _StepState.failed : (_isOk(panDoc) ? _StepState.done : _StepState.failed)),
      _ProgressStep('Checking EPFO / ESIC',
          targetState: (epfoDoc?.file == null && esicDoc?.file == null)
              ? _StepState.failed
              : (epfoEsicBad ? _StepState.failed : _StepState.done)),
      _ProgressStep('Calculating compliance score', targetState: _StepState.done),
    ];

    _runSequence();
  }

  Future<void> _runSequence() async {
    for (var i = 0; i < _steps.length; i++) {
      setState(() => _steps[i].state = _StepState.inProgress);
      await Future.delayed(const Duration(milliseconds: 480));
      if (!mounted) return;

      final targetPercent = ((i + 1) / _steps.length * _finalScore).round();
      await _animatePercentTo(targetPercent);

      if (!mounted) return;
      setState(() => _steps[i].state = _steps[i].targetState);
    }

    if (!mounted) return;
    setState(() => _complete = true);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ComplianceDashboardScreen(bidder: widget.bidder, documents: widget.documents),
      ),
    );
  }

  Future<void> _animatePercentTo(int target) async {
    while (_displayedPercent < target) {
      if (!mounted) return;
      setState(() => _displayedPercent = (_displayedPercent + 2).clamp(0, target));
      await Future.delayed(const Duration(milliseconds: 12));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Compliance Verification')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                itemCount: _steps.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) => _buildStepRow(_steps[i]),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '$_displayedPercent%',
              style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 4),
            Text(
              _complete ? 'Verification complete' : 'Verifying...',
              style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(_ProgressStep step) {
    late final Widget icon;
    late final Color color;

    switch (step.state) {
      case _StepState.done:
        color = AppColors.verified;
        icon = Icon(Icons.check_circle, color: color, size: 21);
        break;
      case _StepState.failed:
        color = AppColors.invalid;
        icon = Icon(Icons.cancel, color: color, size: 21);
        break;
      case _StepState.inProgress:
        color = AppColors.processing;
        icon = SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: color),
        );
        break;
      case _StepState.pending:
        color = AppColors.pending;
        icon = Icon(Icons.circle_outlined, color: color, size: 20);
        break;
    }

    return Row(
      children: [
        SizedBox(width: 22, child: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            step.label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: step.state == _StepState.pending ? FontWeight.w500 : FontWeight.w600,
              color: step.state == _StepState.pending ? AppColors.textSecondary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
