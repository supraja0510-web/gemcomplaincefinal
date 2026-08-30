import 'verification_status.dart';
import 'document_type.dart';

/// Structured, serializable result of verifying one uploaded document.
///
/// This shape is deliberately backend-agnostic: [DocumentVerificationService]
/// fills it in today using on-device OCR + a mock registry fallback, but a
/// real GSTN/Udyam/EPFO/DigiLocker integration could populate the exact same
/// fields from an authoritative API without any UI changes.
class ComplianceResult {
  final DocumentType documentType;
  final VerificationStatus status;

  /// 0-100. How confident the verification pipeline is in [status].
  final int confidence;

  /// Human-readable reasons shown on the card, ordered most-important-first.
  /// e.g. ["GSTIN mismatch", "Entered: 33AAAAA0000A1Z5", "Document: 29BBBBB..."]
  final List<String> reasons;

  /// Key fields pulled out of the document by OCR, e.g. {"GSTIN": "29AB..."}.
  final Map<String, String> extractedFields;

  /// Which document type the OCR text actually looked like, when that
  /// differs from what was expected (drives the "wrong document" message).
  final DocumentType? detectedType;

  final DateTime lastChecked;

  /// True only when an authoritative backend (not the on-device/mock
  /// pipeline) confirmed this result. Drives whether the UI is allowed to
  /// say a government registration was "verified" outright.
  final bool authoritative;

  const ComplianceResult({
    required this.documentType,
    required this.status,
    required this.confidence,
    required this.reasons,
    required this.extractedFields,
    required this.lastChecked,
    this.detectedType,
    this.authoritative = false,
  });

  factory ComplianceResult.notUploaded(DocumentType type) => ComplianceResult(
        documentType: type,
        status: VerificationStatus.notUploaded,
        confidence: 0,
        reasons: const [],
        extractedFields: const {},
        lastChecked: DateTime.now(),
      );

  ComplianceResult copyWith({
    VerificationStatus? status,
    int? confidence,
    List<String>? reasons,
    Map<String, String>? extractedFields,
    DocumentType? detectedType,
    DateTime? lastChecked,
    bool? authoritative,
  }) {
    return ComplianceResult(
      documentType: documentType,
      status: status ?? this.status,
      confidence: confidence ?? this.confidence,
      reasons: reasons ?? this.reasons,
      extractedFields: extractedFields ?? this.extractedFields,
      detectedType: detectedType ?? this.detectedType,
      lastChecked: lastChecked ?? this.lastChecked,
      authoritative: authoritative ?? this.authoritative,
    );
  }
}
