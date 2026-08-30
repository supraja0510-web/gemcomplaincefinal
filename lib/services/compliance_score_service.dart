import '../models/uploaded_document.dart';
import '../models/verification_status.dart';

class ComplianceSummary {
  final int score; // 0-100
  final int verifiedCount;
  final int reviewCount;
  final int invalidCount;
  final int pendingCount; // not uploaded yet
  final int totalRequired;

  const ComplianceSummary({
    required this.score,
    required this.verifiedCount,
    required this.reviewCount,
    required this.invalidCount,
    required this.pendingCount,
    required this.totalRequired,
  });

  static const empty = ComplianceSummary(
    score: 0,
    verifiedCount: 0,
    reviewCount: 0,
    invalidCount: 0,
    pendingCount: 0,
    totalRequired: 0,
  );
}

/// Turns the live list of [UploadedDocument]s into the dashboard's
/// score + counts. Recompute this any time a document is uploaded,
/// replaced, or removed - it never caches a stale number.
class ComplianceScoreService {
  static ComplianceSummary summarize(List<UploadedDocument> documents) {
    if (documents.isEmpty) return ComplianceSummary.empty;

    var verified = 0, review = 0, invalid = 0, pending = 0;
    var weighted = 0.0;

    for (final doc in documents) {
      switch (doc.result.status) {
        case VerificationStatus.verified:
          verified++;
          weighted += 1.0;
          break;
        case VerificationStatus.review:
          review++;
          weighted += 0.5;
          break;
        case VerificationStatus.invalid:
          invalid++;
          break;
        case VerificationStatus.processing:
        case VerificationStatus.notUploaded:
          pending++;
          break;
      }
    }

    final score = ((weighted / documents.length) * 100).round();

    return ComplianceSummary(
      score: score,
      verifiedCount: verified,
      reviewCount: review,
      invalidCount: invalid,
      pendingCount: pending,
      totalRequired: documents.length,
    );
  }
}
