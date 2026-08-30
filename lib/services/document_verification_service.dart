import 'dart:io';

import '../models/bidder_profile.dart';
import '../models/compliance_result.dart';
import '../models/document_type.dart';
import '../models/verification_status.dart';
import 'mock_verification_service.dart';
import 'ocr_service.dart';

/// Performs transparent, rule-based document verification on the device.
///
/// This service intentionally does NOT claim government verification. It can
/// validate what the uploaded file contains (OCR, document type, identifiers,
/// required phrases, basic validity dates and readability). An authoritative
/// backend can later replace/augment this service without changing the UI.
class DocumentVerificationService {
  final OCRService ocrService;
  final MockVerificationService mockFallback;

  DocumentVerificationService({OCRService? ocrService, MockVerificationService? mockFallback})
      : ocrService = ocrService ?? OCRService(),
        mockFallback = mockFallback ?? MockVerificationService();

  Future<ComplianceResult> verify({
    required DocumentType expectedType,
    required File file,
    required BidderProfile bidder,
  }) async {
    final info = kDocumentTypeInfo[expectedType]!;

    // Validate the typed identifier before spending time on OCR.
    final declaredValidation = _validateDeclaredValue(expectedType, bidder);
    if (declaredValidation != null) return declaredValidation;

    OcrOutput ocr;
    try {
      ocr = await ocrService.extractFromFile(file);
    } catch (_) {
      ocr = OcrOutput.empty;
    }

    if (ocr.extractionFailed && ocr.text.trim().isEmpty) {
      return mockFallback.unreadableResult(
        expectedType,
        reason: 'The file could not be opened or no readable text layer was found.',
      );
    }

    if (ocr.text.trim().length < 15) {
      return _reviewResult(expectedType, confidence: 20, reasons: const [
        'Document could not be read clearly',
        'Please upload a higher quality document',
      ]);
    }

    final normalized = _normalizeText(ocr.text);

    // 1) Detect the actual document type from OCR text.
    final scores = <DocumentType, int>{
      for (final entry in kDocumentTypeInfo.entries)
        entry.key: _keywordScore(normalized, entry.value.signatureKeywords),
    };
    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = ranked.first;
    final expectedScore = scores[expectedType] ?? 0;

    if (best.value == 0) {
      return _reviewResult(expectedType,
          confidence: _qualityConfidence(ocr.qualityScore, 25, 15), reasons: const [
        'Document type could not be confirmed',
        'No recognizable compliance-document details were found in the text',
        'Please upload a clearer copy of the correct document',
      ]);
    }

    // Require a meaningful advantage before declaring a different known type.
    if (best.key != expectedType && best.value >= expectedScore + 1) {
      final detectedInfo = kDocumentTypeInfo[best.key]!;
      return ComplianceResult(
        documentType: expectedType,
        status: VerificationStatus.invalid,
        confidence: (60 + best.value * 7).clamp(0, 97),
        detectedType: best.key,
        extractedFields: const {},
        lastChecked: DateTime.now(),
        reasons: [
          'Invalid Document',
          'Expected ${info.label}',
          'Uploaded document appears to be ${detectedInfo.label}',
          'Please upload the correct document',
        ],
      );
    }

    // 2) Extract canonical identifiers and compare with bidder input.
    final extractedFields = <String, String>{};
    final extractedNumber = _extractIdentifier(expectedType, ocr.text);
    final identifierLabel = _numberFieldLabel(expectedType);
    if (extractedNumber != null) extractedFields[identifierLabel] = extractedNumber;

    if (info.numberPattern != null) {
      if (extractedNumber == null) {
        return _reviewResult(expectedType,
            confidence: _qualityConfidence(ocr.qualityScore, 40, 20), reasons: [
              '$identifierLabel could not be located in the document',
              'Please ensure the number is printed clearly and try again',
            ],
            extractedFields: extractedFields);
      }

      final declared = _enteredValueFor(expectedType, bidder);
      if (declared != null && declared.trim().isNotEmpty) {
        final enteredNorm = _normalizeIdentifier(expectedType, declared);
        final extractedNorm = _normalizeIdentifier(expectedType, extractedNumber);
        if (enteredNorm != extractedNorm) {
          return ComplianceResult(
            documentType: expectedType,
            status: VerificationStatus.invalid,
            confidence: 96,
            extractedFields: extractedFields,
            lastChecked: DateTime.now(),
            reasons: [
              '$identifierLabel mismatch',
              'Entered: ${declared.trim().toUpperCase()}',
              'Document: ${extractedNumber.toUpperCase()}',
            ],
          );
        }
      }
    }

    // 3) Required-content checks for documents without a canonical number.
    final missingRequired = _missingRequiredSignals(expectedType, normalized);
    if (missingRequired.isNotEmpty) {
      return _reviewResult(expectedType,
          confidence: _qualityConfidence(ocr.qualityScore, 45, 15),
          reasons: [
            'Required information could not be confirmed',
            ...missingRequired,
          ],
          extractedFields: extractedFields);
    }

    // 4) Basic expiry/validity checks where an explicit date is present.
    final expiryReason = _checkExpiry(expectedType, ocr.text);
    if (expiryReason != null) {
      return ComplianceResult(
        documentType: expectedType,
        status: VerificationStatus.invalid,
        confidence: 90,
        extractedFields: extractedFields,
        lastChecked: DateTime.now(),
        reasons: ['Document has expired', expiryReason],
      );
    }

    // 5) OCR readability check. We never turn weak OCR into a confident pass.
    if (ocr.qualityScore < 0.30) {
      return _reviewResult(expectedType,
          confidence: (ocr.qualityScore * 100).round().clamp(15, 55),
          reasons: const [
            'Document could not be read clearly',
            'Please upload a higher quality document',
          ],
          extractedFields: extractedFields);
    }

    final confidence = _confidenceFor(best.value, ocr.qualityScore, extractedNumber != null);
    return ComplianceResult(
      documentType: expectedType,
      status: VerificationStatus.verified,
      confidence: confidence,
      extractedFields: extractedFields,
      lastChecked: DateTime.now(),
      authoritative: false,
      reasons: [
        'Verified',
        if (extractedNumber != null) '$identifierLabel matched',
        'Document type confirmed',
        'Required information detected',
        'Validated by on-device OCR and rule checks; not an authoritative government verification',
      ],
    );
  }

  ComplianceResult? _validateDeclaredValue(DocumentType type, BidderProfile bidder) {
    final value = _enteredValueFor(type, bidder)?.trim() ?? '';
    if (value.isEmpty) return null;
    final pattern = kDocumentTypeInfo[type]!.numberPattern;
    if (pattern == null) return null;
    if (!pattern.hasMatch(value.toUpperCase())) {
      final label = _numberFieldLabel(type);
      return ComplianceResult(
        documentType: type,
        status: VerificationStatus.review,
        confidence: 100,
        extractedFields: const {},
        lastChecked: DateTime.now(),
        reasons: [
          'Entered $label format appears invalid',
          'Please correct the value before uploading the document',
        ],
      );
    }
    return null;
  }

  List<String> _missingRequiredSignals(DocumentType type, String text) {
    switch (type) {
      case DocumentType.itr:
        final missing = <String>[];
        if (!text.contains('income tax')) missing.add('Income Tax reference not found');
        if (!text.contains('assessment year')) missing.add('Assessment Year not found');
        return missing;
      case DocumentType.epfo:
        if (!text.contains('epfo') && !text.contains('employees provident fund')) {
          return ['EPFO / Employees Provident Fund reference not found'];
        }
        return [];
      case DocumentType.esic:
        if (!text.contains('esic') && !text.contains('employees state insurance')) {
          return ['ESIC / Employees State Insurance reference not found'];
        }
        return [];
      case DocumentType.makeInIndia:
        final missing = <String>[];
        if (!text.contains('local content') && !text.contains('domestic value addition')) {
          missing.add('Local Content declaration details not found');
        }
        if (!text.contains('make in india') && !text.contains('country of origin')) {
          missing.add('Make in India / Country of Origin reference not found');
        }
        return missing;
      case DocumentType.startupIndia:
        final missing = <String>[];
        if (!text.contains('startup india') && !text.contains('dpiit') && !text.contains('nsic') && !text.contains('authorization letter')) {
          missing.add('Startup India / NSIC / OEM authorization reference not found');
        }
        return missing;
      default:
        return [];
    }
  }

  String _normalizeText(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u00A0\t\r\n]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String _normalizeIdentifier(DocumentType type, String value) {
    var result = value.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    // OCR commonly reads UDYAM hyphens inconsistently. Keep semantic parts.
    if (type == DocumentType.udyam) result = result.replaceAll('–', '-');
    return result;
  }

  int _keywordScore(String text, List<String> keywords) {
    var score = 0;
    for (final keyword in keywords) {
      if (text.contains(keyword.toLowerCase())) score++;
    }
    return score;
  }

  String? _extractIdentifier(DocumentType type, String text) {
    final pattern = kDocumentTypeInfo[type]!.numberPattern;
    if (pattern == null) return null;
    return pattern.firstMatch(text.toUpperCase())?.group(0);
  }

  String _numberFieldLabel(DocumentType type) {
    switch (type) {
      case DocumentType.udyam:
        return 'Udyam number';
      case DocumentType.gst:
        return 'GSTIN';
      case DocumentType.pan:
        return 'PAN';
      default:
        return 'Reference number';
    }
  }

  String? _enteredValueFor(DocumentType type, BidderProfile bidder) {
    switch (type) {
      case DocumentType.udyam:
        return bidder.udyamNumber;
      case DocumentType.gst:
        return bidder.gstin;
      case DocumentType.pan:
        return bidder.pan;
      default:
        return null;
    }
  }

  String? _checkExpiry(DocumentType type, String text) {
    if (type != DocumentType.startupIndia && type != DocumentType.epfo && type != DocumentType.esic) return null;
    final match = RegExp(
      r'(?:valid|validity)\s*(?:up\s*to|till|until|through)?[:\-\s]*([0-3]?\d)[\/\-.]([01]?\d)[\/\-.](\d{2,4})',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    try {
      final day = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      var year = int.parse(match.group(3)!);
      if (year < 100) year += 2000;
      final expiry = DateTime(year, month, day);
      if (expiry.year != year || expiry.month != month || expiry.day != day) return null;
      if (expiry.isBefore(DateTime.now())) {
        return 'Validity date on the document (${match.group(0)}) has passed';
      }
    } catch (_) {
      // Ambiguous dates are not used to reject a document.
    }
    return null;
  }

  int _qualityConfidence(double quality, int base, int qualityWeight) =>
      (base + quality * qualityWeight).round().clamp(0, 95);

  int _confidenceFor(int keywordScore, double quality, bool hasNumber) {
    var confidence = 50;
    confidence += (keywordScore * 8).clamp(0, 28);
    confidence += (quality * 16).round();
    if (hasNumber) confidence += 6;
    return confidence.clamp(0, 98);
  }

  ComplianceResult _reviewResult(
    DocumentType type, {
    required int confidence,
    required List<String> reasons,
    Map<String, String> extractedFields = const {},
  }) {
    return ComplianceResult(
      documentType: type,
      status: VerificationStatus.review,
      confidence: confidence.clamp(0, 100),
      extractedFields: extractedFields,
      lastChecked: DateTime.now(),
      reasons: reasons,
      authoritative: false,
    );
  }

  void dispose() => ocrService.dispose();
}
