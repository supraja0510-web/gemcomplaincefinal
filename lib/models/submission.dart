import 'bidder_profile.dart';
import 'uploaded_document.dart';

class Submission {
  final BidderProfile bidder;
  final List<UploadedDocument> documents;
  final DateTime submittedAt;

  Submission({
    required this.bidder,
    required this.documents,
    required this.submittedAt,
  });
}

/// In-memory only, same as the original prototype - resets on app restart.
/// Swap for sqflite/hive/a backend to persist real submissions (see README).
class SubmissionStore {
  static final List<Submission> submissions = [];
}
