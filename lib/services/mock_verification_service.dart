import '../models/bidder_profile.dart';
import '../models/compliance_result.dart';
import '../models/document_type.dart';
import '../models/verification_status.dart';

/// Fallback/demo-mode only. [DocumentVerificationService] calls into this
/// solely when real on-device OCR could not run at all (e.g. an unreadable
/// or corrupt file) - never as a substitute for the real checks. This is
/// also the seam where a future authoritative backend (real GSTN/Udyam/
/// EPFO/DigiLocker APIs) would plug in, without the UI changing.
class MockVerificationService {
  ComplianceResult unreadableResult(DocumentType type, {required String reason}) {
    return ComplianceResult(
      documentType: type,
      status: VerificationStatus.review,
      confidence: 15,
      extractedFields: const {},
      lastChecked: DateTime.now(),
      reasons: [
        'Document could not be read clearly',
        reason,
        'Please upload a higher quality document',
      ],
    );
  }

  /// Convenience presets so the form can be demoed instantly without
  /// needing real documents on hand. Purely local UI sugar - never claims
  /// to be a verified outcome by itself.
  static List<BidderProfile> demoBidders() => [
        BidderProfile(
          companyName: 'Anantha Precision Tools Pvt Ltd',
          udyamNumber: 'UDYAM-TN-03-0012345',
          gstin: '33AAAAA0000A1Z5',
          pan: 'AAAAA0000A',
          category: BidderCategory.small,
        ),
        BidderProfile(
          companyName: 'Bharat Fabrication Works',
          udyamNumber: 'UDYAM-KA-02-0054321',
          gstin: '29BBBBB1111B2Z6',
          pan: 'BBBBB1111B',
          category: BidderCategory.medium,
        ),
        BidderProfile(
          companyName: 'Comet Robotics Startup',
          udyamNumber: 'UDYAM-DL-01-0099887',
          gstin: '07CCCCC2222C3Z7',
          pan: 'CCCCC2222C',
          category: BidderCategory.startup,
        ),
      ];
}
