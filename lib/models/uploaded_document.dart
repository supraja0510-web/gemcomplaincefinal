import 'dart:io';

import 'compliance_result.dart';
import 'document_type.dart';

/// The real-time steps shown while a document is being verified.
enum ProcessingStage {
  uploading,
  reading,
  detectingType,
  extracting,
  validating,
  complete,
}

extension ProcessingStageLabel on ProcessingStage {
  String get label {
    switch (this) {
      case ProcessingStage.uploading:
        return 'Uploading...';
      case ProcessingStage.reading:
        return 'Reading document...';
      case ProcessingStage.detectingType:
        return 'Detecting document type...';
      case ProcessingStage.extracting:
        return 'Extracting information...';
      case ProcessingStage.validating:
        return 'Validating details...';
      case ProcessingStage.complete:
        return 'Verification complete';
    }
  }
}

/// State for a single document upload slot (e.g. "Udyam Registration
/// Certificate"). Holds the picked file, live processing stage while
/// verification runs, and the final [ComplianceResult].
class UploadedDocument {
  final DocumentType type;
  File? file;
  String? fileName;
  bool isProcessing;
  ProcessingStage stage;
  ComplianceResult result;

  UploadedDocument({
    required this.type,
    this.file,
    this.fileName,
    this.isProcessing = false,
    this.stage = ProcessingStage.uploading,
    ComplianceResult? result,
  }) : result = result ?? ComplianceResult.notUploaded(type);

  bool get isImage {
    final name = fileName?.toLowerCase() ?? '';
    return name.endsWith('.png') || name.endsWith('.jpg') || name.endsWith('.jpeg');
  }

  bool get isPdf => (fileName?.toLowerCase() ?? '').endsWith('.pdf');
}
