import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

import '../models/document_type.dart';
import '../models/uploaded_document.dart';
import '../theme/app_theme.dart';
import '../widgets/status_chip.dart';

class DocumentDetailScreen extends StatelessWidget {
  final UploadedDocument document;

  const DocumentDetailScreen({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    final info = kDocumentTypeInfo[document.type]!;
    final result = document.result;

    return Scaffold(
      appBar: AppBar(title: Text(info.shortLabel)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(info.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              StatusChip(status: result.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'File: ${document.fileName ?? '-'}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          _sectionTitle('Validation reasons'),
          if (result.reasons.isEmpty) _emptyNote('No issues reported.'),
          ...result.reasons.map((r) => _bullet(r)),
          const SizedBox(height: 18),
          _sectionTitle('Extracted information'),
          if (result.extractedFields.isEmpty) _emptyNote('No fields could be extracted from this document.'),
          ...result.extractedFields.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                  Expanded(child: Text(e.value, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          ),
          if (document.result.detectedType != null) ...[
            const SizedBox(height: 8),
            Text(
              'Detected document type: ${kDocumentTypeInfo[document.result.detectedType]!.label}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 18),
          _sectionTitle('Confidence & timing'),
          _kv('Confidence score', '${result.confidence}%'),
          _kv('Last checked', DateFormat('d MMM yyyy, h:mm a').format(result.lastChecked)),
          _kv('Verification source', result.authoritative
              ? 'Authoritative government API'
              : 'On-device OCR check (demo mode - not an authoritative government verification)'),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.primary)),
      );

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text('•  $text', style: const TextStyle(fontSize: 13.5)),
      );

  Widget _emptyNote(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
      );

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 140, child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13))),
          ],
        ),
      );
}
