# GeM ComplianceAI (Prototype for SIH26100)

A Flutter prototype for **"AI-Powered Integrated Bid Compliance Verification
Platform for GeM Procurement."** This version implements a real-time
**document verification workflow**: bidders upload actual document files
(camera or file/PDF), the app runs on-device OCR, and compliance status is
computed dynamically from what OCR actually finds - not hard-coded outcomes.

This is intentionally NOT wired to real GSTN/Udyam/EPFO/DigiLocker
government APIs (those need official access/MoUs) - see "What to extend
next." Nothing in this app claims a government registration has been
verified by an authoritative source; every result explicitly says it's an
on-device/demo check (`ComplianceResult.authoritative` is always `false`
until a real backend is wired in).

## How verification actually works

For every uploaded document:

1. **Read** - `OCRService` extracts text: Google ML Kit on-device OCR for
   photos/images, Syncfusion PDF text extraction for PDFs.
2. **Detect type** - the extracted text is scored against every known
   document's signature keywords (`models/document_type.dart`). If it
   scores higher for a *different* known document than the one expected,
   that's an **Invalid Document** ("uploaded document appears to be X").
3. **Extract & cross-check** - for documents with a canonical number
   (Udyam number, GSTIN, PAN), a regex pulls it out of the OCR text and
   compares it against what the bidder typed. A mismatch is **Invalid**,
   showing both the entered and extracted values.
4. **Expiry check** - documents that carry a validity date are checked
   against the current date.
5. **Read-quality check** - if the OCR output is too sparse/garbled to
   trust (a blurry photo, a scanned PDF with no real text layer), the
   result is **Review Required**, even if everything else looks fine.
6. Otherwise: **Verified**, with a confidence score reflecting how strong
   the keyword match, number match, and OCR quality signals were.

All of this logic lives in `services/document_verification_service.dart`,
completely separate from the UI. `services/mock_verification_service.dart`
is used *only* as a fallback when OCR genuinely can't run at all (corrupt
file, unsupported format) - it never fabricates a verified outcome.

## Project structure

```
lib/
  main.dart
  theme/app_theme.dart
  models/
    document_type.dart         # the 8 document types + their OCR signatures/regex
    verification_status.dart   # notUploaded / processing / verified / review / invalid
    compliance_result.dart     # structured output of one verification run
    bidder_profile.dart        # bid details form data + category
    uploaded_document.dart     # one document slot's live state
    submission.dart            # in-memory bidder submission store
  services/
    ocr_service.dart                  # ML Kit (images) + Syncfusion (PDFs)
    document_verification_service.dart # the real validation logic
    compliance_score_service.dart      # aggregates documents -> score/counts
    mock_verification_service.dart     # fallback only, + demo bidder presets
  widgets/
    document_upload_widget.dart  # upload/camera buttons, live processing steps, preview
    document_result_card.dart    # status, extracted fields, reasons, confidence
    status_chip.dart
    score_gauge.dart
  screens/
    role_select_screen.dart
    bidder_submit_screen.dart        # bid details + compliance documents + live score
    compliance_dashboard_screen.dart # score + all document cards (bidder & officer views)
    officer_dashboard_screen.dart
    document_detail_screen.dart      # "View Details" destination
```

---

## Option A - Build the APK with zero local install (GitHub Actions)

1. Create a new empty GitHub repo (public or private).
2. Push everything in this folder to it:
   ```bash
   git init
   git add .
   git commit -m "GeM ComplianceAI - real-time document verification"
   git branch -M main
   git remote add origin https://github.com/<you>/<repo>.git
   git push -u origin main
   ```
3. On GitHub, open the **Actions** tab. The "Build APK" workflow
   (`.github/workflows/build_apk.yml`) runs automatically on push. It:
   - installs Flutter + Java on a GitHub-hosted runner
   - runs `flutter create --platforms=android .` to generate the missing
     `android/` folder (only `lib/` and `pubspec.yaml` are committed)
   - patches `AndroidManifest.xml` to add camera/storage permissions
     (needed for the document upload flow)
   - runs `flutter pub get` and `flutter build apk --release`
   - uploads the APK as a build artifact
4. When the run finishes (green check), open it, scroll to **Artifacts**,
   and download `gem-compliance-ai-apk` - unzip it to get
   `app-release.apk`.
5. Transfer the APK to an Android phone and install it (allow "install
   unknown apps" for whichever app you use to open the file).

## Option B - Build locally

1. Install Flutter: https://docs.flutter.dev/get-started/install
2. `flutter doctor` and resolve anything marked ✗.
3. From this folder:
   ```bash
   flutter create --platforms=android .
   ```
4. **Manually add these permissions** to
   `android/app/src/main/AndroidManifest.xml` (inside `<manifest ...>`,
   before `<application ...>`) - the GitHub Actions workflow does this
   automatically, but a local build needs it added by hand once:
   ```xml
   <uses-permission android:name="android.permission.CAMERA"/>
   <uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
   <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
   <uses-feature android:name="android.hardware.camera" android:required="false"/>
   ```
5. ```bash
   flutter pub get
   flutter run            # test on a device/emulator
   flutter build apk --release
   ```
6. Find the APK at `build/app/outputs/flutter-apk/app-release.apk`.

> Note: Syncfusion's PDF package is free under their Community License for
> qualifying use. If you see a licensing warning in the console, register a
> free key from syncfusion.com and call
> `SyncfusionLicense.registerLicense('YOUR_KEY')` in `main()`. It doesn't
> block this prototype from building or running.

---

## What to extend first

1. **Real portal integrations** - replace the OCR-based checks in
   `DocumentVerificationService` with actual calls to GSTN, Udyam,
   PAN/IT, EPFO/ESIC, DigiLocker, MCA21 APIs (most require registered
   API access / government MoUs). Keep the same `ComplianceResult`
   shape and flip `authoritative: true` once a real backend confirms
   the result - the UI already reads that flag.
2. **Real AI reasoning** - today's document-type detection is
   keyword-scoring; a real LLM call (e.g. the Claude API) fed the OCR
   text could give more nuanced type detection and a genuinely
   generated recommendation summary.
3. **Persistence** - submissions currently live only in memory
   (`SubmissionStore`) and reset on restart. Add `sqflite`/`hive` or a
   backend.
4. **Authentication & roles** - real login so bidders only see their
   own submissions.
5. **Better OCR for low-quality scans** - add a manual-crop/rotate step
   before OCR, and a cloud OCR fallback for documents ML Kit can't read.
6. **Audit trail export** - let officers export the compliance report
   per bidder as a PDF.
