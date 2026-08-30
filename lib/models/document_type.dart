import 'bidder_profile.dart';

/// Every compliance document the bidder flow can request.
///
/// Each type carries the metadata [DocumentVerificationService] needs to:
///  - recognise the document from its OCR text (`signatureKeywords`)
///  - tell it apart from a similar-looking document (`conflictingWith`)
///  - pull out the registration number to cross-check (`numberPattern`)
///  - know whether it can legitimately be absent (`isConditional`)
enum DocumentType {
  udyam,
  gst,
  pan,
  itr,
  epfo,
  esic,
  makeInIndia,
  startupIndia,
}

class DocumentTypeInfo {
  final DocumentType type;
  final String label;
  final String shortLabel;
  final bool isConditional; // e.g. Startup India / NSIC only applies sometimes
  final String conditionalNote;

  /// Phrases we'd expect to see in genuine OCR text for this document.
  /// Matching is case-insensitive and tolerant of OCR noise (see
  /// DocumentVerificationService._keywordScore).
  final List<String> signatureKeywords;

  /// documentType -> keywords that indicate the upload is actually a
  /// *different* known document (used to name the wrong-document reason).
  final Map<DocumentType, List<String>> distinguishingKeywords;

  /// Regex used to pull the registration/ID number out of the OCR text.
  /// Null when the document has no single canonical number to cross-check.
  final RegExp? numberPattern;

  const DocumentTypeInfo({
    required this.type,
    required this.label,
    required this.shortLabel,
    required this.signatureKeywords,
    required this.distinguishingKeywords,
    this.numberPattern,
    this.isConditional = false,
    this.conditionalNote = '',
  });
}

final Map<DocumentType, DocumentTypeInfo> kDocumentTypeInfo = {
  DocumentType.udyam: DocumentTypeInfo(
    type: DocumentType.udyam,
    label: 'Udyam Registration Certificate',
    shortLabel: 'Udyam Certificate',
    signatureKeywords: const [
      'udyam registration certificate',
      'udyam registration number',
      'ministry of msme',
      'udyam reg',
      'udyam-',
    ],
    distinguishingKeywords: const {
      DocumentType.gst: ['goods and services tax', 'gstin', 'certificate of registration'],
      DocumentType.pan: ['income tax department', 'permanent account number'],
    },
    numberPattern: RegExp(r'UDYAM-[A-Z]{2}-\d{2}-\d{7}', caseSensitive: false),
  ),
  DocumentType.gst: DocumentTypeInfo(
    type: DocumentType.gst,
    label: 'GST Registration Certificate',
    shortLabel: 'GST Certificate',
    signatureKeywords: const [
      'goods and services tax',
      'certificate of registration',
      'gstin',
      'form gst reg',
    ],
    distinguishingKeywords: const {
      DocumentType.udyam: ['udyam registration certificate', 'ministry of msme'],
      DocumentType.pan: ['income tax department', 'permanent account number'],
    },
    numberPattern: RegExp(r'\b\d{2}[A-Z]{5}\d{4}[A-Z]{1}\d[Z]{1}[A-Z\d]{1}\b'),
  ),
  DocumentType.pan: DocumentTypeInfo(
    type: DocumentType.pan,
    label: 'PAN Card',
    shortLabel: 'PAN Card',
    signatureKeywords: const [
      'income tax department',
      'permanent account number',
      'govt of india',
      'income tax pan services',
    ],
    distinguishingKeywords: const {
      DocumentType.gst: ['goods and services tax', 'gstin'],
      DocumentType.udyam: ['udyam registration certificate'],
    },
    numberPattern: RegExp(r'\b[A-Z]{5}\d{4}[A-Z]{1}\b'),
  ),
  DocumentType.itr: DocumentTypeInfo(
    type: DocumentType.itr,
    label: 'Income Tax / ITR Document',
    shortLabel: 'ITR Document',
    signatureKeywords: const [
      'income tax return',
      'acknowledgement number',
      'itr-',
      'assessment year',
      'e-filing',
    ],
    distinguishingKeywords: const {
      DocumentType.pan: ['permanent account number card'],
    },
  ),
  DocumentType.epfo: DocumentTypeInfo(
    type: DocumentType.epfo,
    label: 'EPFO Document',
    shortLabel: 'EPFO Document',
    signatureKeywords: const [
      'employees provident fund',
      'epfo',
      'establishment code',
      'uan',
    ],
    distinguishingKeywords: const {
      DocumentType.esic: ['employees state insurance', 'esic'],
    },
  ),
  DocumentType.esic: DocumentTypeInfo(
    type: DocumentType.esic,
    label: 'ESIC Document',
    shortLabel: 'ESIC Document',
    signatureKeywords: const [
      'employees state insurance',
      'esic',
      'esi corporation',
    ],
    distinguishingKeywords: const {
      DocumentType.epfo: ['employees provident fund', 'epfo'],
    },
  ),
  DocumentType.makeInIndia: DocumentTypeInfo(
    type: DocumentType.makeInIndia,
    label: 'Make in India / Local Content Declaration',
    shortLabel: 'Local Content Declaration',
    signatureKeywords: const [
      'local content',
      'make in india',
      'self-declaration',
      'country of origin',
      'domestic value addition',
    ],
    distinguishingKeywords: const {},
  ),
  DocumentType.startupIndia: DocumentTypeInfo(
    type: DocumentType.startupIndia,
    label: 'Startup India / NSIC / OEM Authorization',
    shortLabel: 'Startup India / NSIC / OEM',
    signatureKeywords: const [
      'startup india',
      'dpiit',
      'nsic',
      'original equipment manufacturer',
      'authorization letter',
    ],
    distinguishingKeywords: const {},
    isConditional: true,
    conditionalNote: 'Only required if applicable to your bidder category.',
  ),
};

/// The document set relevant to a given bidder category - drops the
/// Startup India / NSIC / OEM slot unless it applies, so the compliance
/// score isn't penalized for a document that was never required.
List<DocumentType> applicableDocumentTypes(BidderCategory category) {
  return kDocumentTypeInfo.keys.where((type) {
    final info = kDocumentTypeInfo[type]!;
    if (info.isConditional) return category.needsStartupOrOemDoc;
    return true;
  }).toList();
}
