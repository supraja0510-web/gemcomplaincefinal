import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Raw result of running OCR over a file: the extracted text plus a rough
/// quality signal we derive from how much recognizable text ML Kit found
/// per block (used as a stand-in "is this blurry/unreadable" heuristic
/// since ML Kit doesn't expose a single confidence score per document).
class OcrOutput {
  final String text;
  final double qualityScore; // 0.0 - 1.0
  final bool extractionFailed;

  const OcrOutput({
    required this.text,
    required this.qualityScore,
    this.extractionFailed = false,
  });

  static const empty = OcrOutput(text: '', qualityScore: 0, extractionFailed: true);
}

/// Wraps on-device OCR (images, via Google ML Kit) and PDF text extraction
/// (via Syncfusion) behind one simple API. This is the only place that
/// talks to those packages directly, so swapping in a cloud OCR/DigiLocker
/// backend later only means rewriting this file.
class OCRService {
  final TextRecognizer _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrOutput> extractFromFile(File file) async {
    final path = file.path.toLowerCase();
    try {
      if (path.endsWith('.pdf')) {
        return await _extractFromPdf(file);
      }
      return await _extractFromImage(file);
    } catch (_) {
      return OcrOutput.empty;
    }
  }

  Future<OcrOutput> _extractFromImage(File file) async {
    final inputImage = InputImage.fromFile(file);
    final RecognizedText recognized = await _recognizer.processImage(inputImage);

    final text = recognized.text;
    if (text.trim().isEmpty) {
      return OcrOutput.empty;
    }

    // Heuristic quality signal: genuine, sharp documents tend to yield many
    // multi-word lines. Blurry/unreadable scans yield very few blocks or
    // mostly single fragmented characters.
    final lines = recognized.blocks.expand((b) => b.lines).toList();
    final wordyLines = lines.where((l) => l.text.trim().split(RegExp(r'\s+')).length >= 2).length;
    final quality = lines.isEmpty ? 0.0 : (wordyLines / lines.length).clamp(0.0, 1.0);

    return OcrOutput(text: text, qualityScore: quality);
  }

  Future<OcrOutput> _extractFromPdf(File file) async {
    late final PdfDocument document;
    try {
      document = PdfDocument(inputBytes: await file.readAsBytes());
    } catch (_) {
      return OcrOutput.empty;
    }
    try {
      final text = PdfTextExtractor(document).extractText();
      if (text.trim().isEmpty) {
        // Likely a scanned/image-only PDF with no embedded text layer.
        return const OcrOutput(text: '', qualityScore: 0.2, extractionFailed: true);
      }
      // PDFs with a real text layer are inherently "readable" - no blur risk.
      return OcrOutput(text: text, qualityScore: 1.0);
    } finally {
      document.dispose();
    }
  }

  void dispose() => _recognizer.close();
}
