import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/bidder_profile.dart';
import '../models/compliance_result.dart';
import '../models/document_type.dart';
import '../models/uploaded_document.dart';
import '../models/verification_status.dart';
import '../services/document_verification_service.dart';
import '../theme/app_theme.dart';
import 'document_result_card.dart';

/// One "Compliance Documents" section entry: upload/camera buttons -> live
/// processing steps -> result card. All verification logic lives in
/// [DocumentVerificationService]; this widget only orchestrates picking a
/// file and displaying whatever that service returns.
class DocumentUploadWidget extends StatefulWidget {
  final UploadedDocument document;
  final BidderProfile bidder;
  final DocumentVerificationService verificationService;
  final ValueChanged<UploadedDocument> onChanged;
  final void Function(UploadedDocument doc, OcrDetailPayload payload)? onViewDetails;

  const DocumentUploadWidget({
    super.key,
    required this.document,
    required this.bidder,
    required this.verificationService,
    required this.onChanged,
    this.onViewDetails,
  });

  @override
  State<DocumentUploadWidget> createState() => _DocumentUploadWidgetState();
}

/// Minimal payload passed to a "View Details" screen/dialog.
class OcrDetailPayload {
  final ComplianceResult result;
  final String fileName;
  const OcrDetailPayload({required this.result, required this.fileName});
}

class _DocumentUploadWidgetState extends State<DocumentUploadWidget> {
  static const _stageDelay = Duration(milliseconds: 420);

 Future<void> _pickFile() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
  );

  if (result.isEmpty || result.first.path == null) return;

  await _process(
    File(result.first.path!),
    result.first.name,
  );
}
  Future<void> _pickFromCamera() async {
    final picker = ImagePicker();
    final shot = await picker.pickImage(source: ImageSource.camera, imageQuality: 90);
    if (shot == null) return;
    await _process(File(shot.path), shot.name);
  }

  Future<void> _process(File file, String fileName) async {
    final doc = widget.document;
    doc.file = file;
    doc.fileName = fileName;
    doc.isProcessing = true;
    doc.stage = ProcessingStage.uploading;
    doc.result = doc.result.copyWith(status: VerificationStatus.processing);
    widget.onChanged(doc);
    if (!mounted) return;
    setState(() {});

    final verifyFuture = widget.verificationService.verify(
      expectedType: doc.type,
      file: file,
      bidder: widget.bidder,
    );

    for (final stage in [
      ProcessingStage.reading,
      ProcessingStage.detectingType,
      ProcessingStage.extracting,
      ProcessingStage.validating,
    ]) {
      await Future.delayed(_stageDelay);
      if (!mounted) return;
      setState(() => doc.stage = stage);
    }

    final result = await verifyFuture;

    if (!mounted) return;
    setState(() {
      doc.stage = ProcessingStage.complete;
      doc.isProcessing = false;
      doc.result = result;
    });
    widget.onChanged(doc);
  }

  void _removeDocument() {
    final doc = widget.document;
    doc.file = null;
    doc.fileName = null;
    doc.isProcessing = false;
    doc.result = ComplianceResult.notUploaded(doc.type);
    widget.onChanged(doc);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final info = kDocumentTypeInfo[doc.type]!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    info.label,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
                if (info.isConditional)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.pendingBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('If applicable', style: TextStyle(fontSize: 10.5, color: AppColors.pending)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (doc.file == null) _buildPickButtons(),
            if (doc.file != null) _buildFilePreviewRow(doc),
            if (doc.isProcessing) ...[
              const SizedBox(height: 12),
              _buildProcessingIndicator(doc.stage),
            ],
            if (!doc.isProcessing && doc.result.status != VerificationStatus.notUploaded) ...[
              const SizedBox(height: 12),
              _buildInlineResult(doc),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPickButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload File'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _pickFromCamera,
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Camera'),
          ),
        ),
      ],
    );
  }

  Widget _buildFilePreviewRow(UploadedDocument doc) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: doc.isImage
              ? Image.file(doc.file!, width: 46, height: 46, fit: BoxFit.cover)
              : Container(
                  width: 46,
                  height: 46,
                  color: AppColors.processingBg,
                  child: const Icon(Icons.picture_as_pdf, color: AppColors.primary),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            doc.fileName ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        if (!doc.isProcessing)
          IconButton(
            tooltip: 'Remove document',
            icon: const Icon(Icons.close, size: 19, color: AppColors.textSecondary),
            onPressed: _removeDocument,
          ),
      ],
    );
  }

  Widget _buildProcessingIndicator(ProcessingStage stage) {
    return Row(
      children: [
        const SizedBox(
          width: 15,
          height: 15,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.processing),
        ),
        const SizedBox(width: 10),
        Text(
          stage.label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.processing, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildInlineResult(UploadedDocument doc) {
    return DocumentResultCard(
      document: doc,
      embedded: true,
      onViewDetails: widget.onViewDetails == null
          ? null
          : () => widget.onViewDetails!(
                doc,
                OcrDetailPayload(result: doc.result, fileName: doc.fileName ?? ''),
              ),
      onReplace: _removeDocument,
    );
  }
}
