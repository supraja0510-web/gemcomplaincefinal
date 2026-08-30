# GeM ComplianceAI - Build and Verification Notes

This project keeps the existing GeM-style Flutter UI and implements a live document-verification workflow.

## Verification architecture

- `OCRService`: Google ML Kit OCR for images and Syncfusion PDF text extraction.
- `DocumentVerificationService`: document-type detection, identifier extraction, format checks, mismatch checks, required-content checks, readability checks and basic validity-date checks.
- `ComplianceScoreService`: recalculates score/counts from the current document states whenever a file is uploaded, replaced or removed.
- `ComplianceResult`: backend-agnostic result model containing status, confidence, extracted fields, reasons, timestamp and authoritative flag.
- `MockVerificationService`: fallback only when OCR cannot process the file. It never fabricates a successful government verification.

The app's `authoritative` flag remains false until an actual backend/API confirms a government registration. Local OCR/rule checks must not be presented as official GSTN/Udyam/EPFO/ESIC verification.

## Local Android build on Windows

From the project folder:

```text
BUILD_APK.bat
```

The script will:

1. Generate the Android platform folder if it is missing.
2. Add camera/media permissions.
3. Run `flutter pub get`.
4. Run `flutter clean`.
5. Build the release APK.

The output is:

```text
build\app\outputs\flutter-apk\app-release.apk
```

If you prefer the terminal:

```text
flutter create --platforms=android .
flutter pub get
flutter build apk --release
```

## GitHub Actions

`.github/workflows/build_apk.yml` pins Flutter 3.44.8, generates the missing Android platform folder, installs dependencies, builds the release APK and uploads `gem-compliance-ai-apk` as a workflow artifact.

## Important limitation

The current implementation is a genuine on-device document-content verification prototype, not an authoritative government registry integration. A production deployment should connect `DocumentVerificationService` to a secure backend that has the required official APIs/authorizations. The UI and `ComplianceResult` model can remain unchanged when that backend is added.
