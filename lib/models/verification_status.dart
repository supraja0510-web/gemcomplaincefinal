/// Outcome of running a document through DocumentVerificationService.
enum VerificationStatus {
  /// No file uploaded yet for this document slot.
  notUploaded,

  /// OCR/verification is actively running.
  processing,

  /// Document type matched, expected number matched, nothing flagged.
  verified,

  /// Readable, but something needs a human look (blurry, unclear, low
  /// confidence, no extractable number, expired-but-uncertain, etc).
  review,

  /// Confirmed wrong document, mismatched number, or expired.
  invalid,
}
