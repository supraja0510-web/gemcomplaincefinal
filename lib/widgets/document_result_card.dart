import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

import '../models/document_type.dart';
import '../models/uploaded_document.dart';
import '../models/verification_status.dart';
import '../theme/app_theme.dart';
import 'status_chip.dart';

class DocumentResultCard extends StatelessWidget {
  final UploadedDocument document;
  final VoidCallback? onViewDetails;
  final VoidCallback? onReplace;

  /// When true, renders without its own Card/title - for use inside
  /// [DocumentUploadWidget], which already shows the document title in its
  /// own Card. When false (default), renders as a standalone card - used
  /// in the officer dashboard's read-only document list.
  final bool embedded;

  const DocumentResultCard({
    super.key,
    required this.document,
    this.onViewDetails,
    this.onReplace,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final info = kDocumentTypeInfo[document.type]!;
    final result = document.result;
    final showReplace = result.status == VerificationStatus.invalid ||
        result.status == VerificationStatus.review;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!embedded)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  info.label,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(status: result.status),
            ],
          )
        else
          Align(alignment: Alignment.centerLeft, child: StatusChip(status: result.status)),
        if (result.status != VerificationStatus.notUploaded) ...[
          const SizedBox(height: 10),
          if (result.reasons.isNotEmpty)
            ...result.reasons.take(2).map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '•  $r',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  ),
                ),
          const SizedBox(height: 8),
          Row(
            children: [
              _MetaPill(label: 'Confidence', value: '${result.confidence}%'),
              const SizedBox(width: 8),
              _MetaPill(
                label: 'Checked',
                value: DateFormat('h:mm a').format(result.lastChecked),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (onViewDetails != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: onViewDetails,
                    child: const Text('View Details'),
                  ),
                ),
              if (onViewDetails != null && showReplace && onReplace != null)
                const SizedBox(width: 8),
              if (showReplace && onReplace != null)
                Expanded(
                  child: ElevatedButton(
                    onPressed: onReplace,
                    child: const Text('Replace Document'),
                  ),
                ),
            ],
          ),
        ],
      ],
    );

    if (embedded) return content;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: content,
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final String value;
  const _MetaPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
      ),
    );
  }
}
