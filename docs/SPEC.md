# Plant Doctor: iOS App Project Specification

> **For Claude Code:** Read this whole file first, then build the app milestone by milestone (Section 12). After each milestone, build the project, run the tests, and summarize what you did before moving on. Ask me before changing anything in Section 3 (Decisions).

---

## 1. Project Overview

**Plant Doctor** is an offline iPhone app. The user takes or picks a photo of a plant leaf, and the app identifies the plant and any disease on it. It then shows a plain-language explanation, symptoms, treatment steps and prevention tips. Every scan is saved to a history list.

- **Target user:** farmers, home gardeners, students.
- **Core promise:** fast (under 1 second), private (nothing leaves the phone) and works with no internet.
- **Part of a larger portfolio:** the Core ML model is trained separately in a Python project (computer vision on the PlantVillage dataset). A Roman Urdu plant-care chatbot (fine-tuned LLM) may be added later. This document covers **only the iOS app**.

## 2. Goals and Non-Goals

**Goals (v1)**
1. Scan a leaf with the camera or choose a photo from the library.
2. Run on-device classification with Core ML and show the top 3 predictions with confidence.
3. Show a disease details page (symptoms, cause, treatment, prevention).
4. Save scan history locally with search and delete.
5. Support English and Urdu UI text (Urdu is right-to-left).
6. Clean, accessible, polished UI that works in light and dark mode.

**Non-Goals (v1)**
- No user accounts, no backend, no cloud sync.
- No chatbot yet (leave a clearly marked placeholder screen and protocol, see Section 10).
- No in-app model training.
- No ads or payments.

## 3. Decisions (do not change without asking)

| Area | Decision |
|---|---|
| Language | **Swift 5.9+** (Swift 6 mode is optional) |
| UI | **SwiftUI** |
| Minimum iOS | **iOS 17.0** |
| Architecture | **MVVM** with small services behind protocols |
| Persistence | **SwiftData** |
| ML | **Core ML + Vision** (`VNCoreMLRequest`) |
| Camera | `AVFoundation` wrapped in a SwiftUI view, plus `PhotosUI` `PhotosPicker` |
| Charts | None needed in v1 |
| Dependencies | **None.** Use only Apple frameworks (no CocoaPods or SPM packages) |
| Localization | `String Catalog` (`Localizable.xcstrings`) with `en` and `ur` |
| Tests | `XCTest` / Swift Testing for logic, `XCUITest` for one smoke test |
| Bundle ID | `com.example.PlantDoctor` (I will change it to my own) |

## 4. Tech Stack and Requirements

- Mac with **Xcode 16 or newer**.
- Camera features need a **real iPhone**. The Simulator has no camera, so the photo picker and sample images must work in the Simulator.
- The trained model file `PlantDiseaseClassifier.mlpackage` (or `.mlmodel`) arrives from the Python project. **It may not exist yet**, so build with the mock classifier first (Section 7.3).

## 5. Features in Detail

### 5.1 Scan
- Home screen has two big buttons: **Take Photo** and **Choose from Library**.
- Camera screen shows a live preview, a framing guide (centered rounded rectangle with the hint "Place the leaf inside the frame"), a shutter button and a flash toggle.
- After capture, show the image with an **Analyze** action. Run inference off the main thread and show a progress indicator.
- Handle permission states: not determined, denied (show a friendly explanation and an "Open Settings" button), restricted.

### 5.2 Result
- Show the photo, the top prediction (plant name, condition and confidence %), and the next 2 predictions as smaller rows.
- Color-coded status chip: **Healthy** (green), **Disease detected** (orange or red), **Not sure** (gray).
- **Low-confidence rule:** if the top confidence is below **0.60**, show "Not sure" with advice to retake the photo in better light, closer, with the leaf filling the frame. Do not present a disease as certain.
- Buttons: **Save to History** (auto-saved by default, see 5.3), **View Details**, **Scan Again**.
- Always show a short disclaimer: "This is an AI estimate, not a professional diagnosis."

### 5.3 History
- List of past scans, newest first: thumbnail, plant, condition, confidence, date.
- Tap to reopen the result and details. Swipe to delete. Search by plant or disease name. "Clear all" with confirmation.
- Store the image as a downsized JPEG (max 1024 px on the long side, quality 0.8) to keep storage small.

### 5.4 Disease Details
- Data comes from a bundled JSON file (Section 8), not hard-coded in views.
- Sections: Overview, Symptoms, Causes, Treatment (numbered steps), Prevention (bullets), Severity.
- Add a "Healthy plant care tips" page for healthy classes.

### 5.5 Library (browse)
- A tab listing all supported plants and conditions, searchable, each linking to its details page. Works with no scans.

### 5.6 Settings
- Language: System / English / اردو.
- Clear history, About (version, model name and version, dataset credits), Privacy statement ("All analysis happens on your device").
- Toggle: "Save scans to history" (default on).

### 5.7 Onboarding
- 3 simple pages on first launch (what it does, how to take a good photo, privacy). Skippable. Store the "seen" flag in `@AppStorage`.

## 6. Screens and Navigation

`TabView` with 4 tabs:

1. **Scan** (home): Scan buttons, then Camera or Picker, then Preview, then Result, then Details
2. **History:** list, then Result/Details
3. **Library:** list, then Details
4. **Settings**

Use `NavigationStack` per tab with typed `navigationDestination`. Show onboarding with `.fullScreenCover` on first launch.

Design notes:
- Plant-green accent color, SF Symbols, system fonts with Dynamic Type support, large tap targets (44 pt minimum), VoiceOver labels on every control, and sufficient contrast.
- Provide an `AccentColor` and an app icon placeholder (a simple leaf glyph is fine).

## 7. Architecture

### 7.1 Project structure

```
PlantDoctor/
├── App/
│   ├── PlantDoctorApp.swift          // @main, ModelContainer setup
│   └── RootView.swift                // TabView + onboarding gate
├── Features/
│   ├── Scan/
│   │   ├── ScanHomeView.swift
│   │   ├── CameraView.swift          // UIViewControllerRepresentable or AVCaptureVideoPreviewLayer wrapper
│   │   ├── CameraService.swift       // AVCaptureSession, photo capture, permissions
│   │   ├── ScanViewModel.swift
│   │   └── ResultView.swift
│   ├── History/
│   │   ├── HistoryView.swift
│   │   └── HistoryViewModel.swift
│   ├── Library/
│   │   ├── LibraryView.swift
│   │   └── DiseaseDetailView.swift
│   ├── Settings/
│   │   └── SettingsView.swift
│   └── Onboarding/
│       └── OnboardingView.swift
├── Core/
│   ├── ML/
│   │   ├── PlantClassifier.swift     // protocol + CoreML implementation
│   │   ├── MockPlantClassifier.swift // returns fake results; used until real model exists
│   │   ├── ClassLabelParser.swift    // "Tomato___Early_blight" to (plant, condition)
│   │   └── Prediction.swift
│   ├── Data/
│   │   ├── ScanRecord.swift          // @Model
│   │   ├── DiseaseInfo.swift         // Codable
│   │   └── DiseaseRepository.swift   // loads disease_info.json
│   ├── Utilities/
│   │   ├── ImageResizer.swift
│   │   └── Haptics.swift
│   └── Chat/
│       └── PlantAssistant.swift      // protocol only (future LLM), see Section 10
├── Resources/
│   ├── disease_info.json
│   ├── labels.json                   // class order, copied from the Python project
│   ├── SampleImages/                 // 5 to 10 test leaf images for the Simulator and tests
│   ├── Localizable.xcstrings
│   └── Assets.xcassets
└── Tests/
    ├── PlantDoctorTests/
    └── PlantDoctorUITests/
```

### 7.2 Key types (sketch)

```swift
struct Prediction: Identifiable, Hashable {
    let id = UUID()
    let rawLabel: String      // e.g. "Tomato___Early_blight"
    let plant: String         // "Tomato"
    let condition: String     // "Early blight"
    let isHealthy: Bool
    let confidence: Double    // 0...1
}

protocol PlantClassifier {
    /// Returns predictions sorted by confidence, descending.
    func classify(_ image: UIImage, topK: Int) async throws -> [Prediction]
}

@Model final class ScanRecord {
    var id: UUID
    var date: Date
    @Attribute(.externalStorage) var imageData: Data
    var topLabel: String
    var topConfidence: Double
    var alternativesJSON: Data     // encoded [Prediction-lite]
    var modelVersion: String
}
```

### 7.3 Core ML integration rules
- `CoreMLPlantClassifier` loads the model once (lazy singleton), uses `VNCoreMLModel` and `VNCoreMLRequest`, sets `imageCropAndScaleOption = .centerCrop`, and runs on a background task. It must match how the model was trained (input size, normalization). **Read the actual expected input from the model's metadata. Do not hard-code a size.**
- Read the class list from `labels.json` (or the model's metadata) so label order always matches the trained model.
- Convert the Vision `VNClassificationObservation` results into `Prediction` objects with `ClassLabelParser`.
- **Mock first:** `MockPlantClassifier` returns deterministic fake predictions (for example based on the image hash) so every screen can be built and tested before the real model exists. Choose the implementation in one place (a `ClassifierFactory`): use Core ML if the model file is present, otherwise the mock, and show a small "Demo model" badge when the mock is active.
- Respect EXIF orientation (`CGImagePropertyOrientation`) when creating the `VNImageRequestHandler`.
- Compute units: `.all` by default. Keep inference under 1 second on a modern iPhone.

### 7.4 Concurrency and quality
- Use `async/await`, `@MainActor` for view models, and no force-unwraps in production code.
- Errors are modeled with a `PlantDoctorError` enum and shown in friendly alerts.
- Keep views small. Business logic lives in view models and services, so it can be unit tested.

## 8. Data Files

### 8.1 `labels.json`
An ordered array of the class names exactly as in the trained model. v1 targets the **PlantVillage** dataset (38 classes):

```
Apple___Apple_scab, Apple___Black_rot, Apple___Cedar_apple_rust, Apple___healthy,
Blueberry___healthy, Cherry_(including_sour)___Powdery_mildew, Cherry_(including_sour)___healthy,
Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot, Corn_(maize)___Common_rust_,
Corn_(maize)___Northern_Leaf_Blight, Corn_(maize)___healthy,
Grape___Black_rot, Grape___Esca_(Black_Measles), Grape___Leaf_blight_(Isariopsis_Leaf_Spot), Grape___healthy,
Orange___Haunglongbing_(Citrus_greening), Peach___Bacterial_spot, Peach___healthy,
Pepper,_bell___Bacterial_spot, Pepper,_bell___healthy,
Potato___Early_blight, Potato___Late_blight, Potato___healthy,
Raspberry___healthy, Soybean___healthy, Squash___Powdery_mildew,
Strawberry___Leaf_scorch, Strawberry___healthy,
Tomato___Bacterial_spot, Tomato___Early_blight, Tomato___Late_blight, Tomato___Leaf_Mold,
Tomato___Septoria_leaf_spot, Tomato___Spider_mites Two-spotted_spider_mite, Tomato___Target_Spot,
Tomato___Tomato_Yellow_Leaf_Curl_Virus, Tomato___Tomato_mosaic_virus, Tomato___healthy
```

The final order will be produced by the training project. Generate this file from the real model when it arrives. Until then, use the order above for the mock.

### 8.2 `disease_info.json`
One entry per class label, in English and Urdu:

```json
{
  "Tomato___Early_blight": {
    "plantName":   { "en": "Tomato", "ur": "ٹماٹر" },
    "displayName": { "en": "Early blight", "ur": "ابتدائی جھلساؤ" },
    "severity": "moderate",
    "overview":   { "en": "...", "ur": "..." },
    "symptoms":   { "en": ["..."], "ur": ["..."] },
    "causes":     { "en": ["..."], "ur": ["..."] },
    "treatment":  { "en": ["..."], "ur": ["..."] },
    "prevention": { "en": ["..."], "ur": ["..."] }
  }
}
```

**Task for you:** write complete, accurate entries for **all 38 classes** in English. For Urdu, provide your best translation and mark the file or a README note with "Urdu text needs native-speaker review". Content rules: general agronomy guidance only, no specific chemical brand names or dosages, and recommend contacting a local agricultural extension officer for severe cases. Healthy classes get a care-tips entry instead of treatment.

`ClassLabelParser` rules: split on `___`, replace `_` with spaces, trim, treat any label whose condition equals `healthy` as healthy, and use `disease_info.json` for display names when present.

## 9. Localization (English and Urdu)

- Use a String Catalog. Every user-facing string must be localized, with no hard-coded strings in views.
- Urdu must render right-to-left correctly. Test with the Urdu pseudo-language in the scheme options.
- The in-app language picker in Settings overrides the system language (use `.environment(\.locale, ...)` and `.environment(\.layoutDirection, ...)`).
- Use an Urdu-capable system font (the default is fine, and Noto Nastaliq is optional and not bundled in v1).

## 10. Future Hook: Plant Assistant (do NOT implement the LLM now)

Add only the seam so the chatbot can be plugged in later:

```swift
protocol PlantAssistant {
    func reply(to question: String,
               context: Prediction?,
               language: AppLanguage) async throws -> String
}
```

- Provide `PlaceholderAssistant` that returns a "Coming soon" message.
- Add an "Ask about this disease" button on the details screen, hidden behind a feature flag `FeatureFlags.assistantEnabled = false`.
- Future implementation will call the fine-tuned Roman Urdu model (hosted API or on-device). Keep this isolated so no other code changes are needed.

## 11. Privacy, Security and App Store Readiness

- `Info.plist` keys: `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` (or use `PhotosPicker`, which needs no permission), with clear, honest text.
- No networking in v1, no analytics, no third-party SDKs. State this in the Privacy screen.
- Add a `PrivacyInfo.xcprivacy` manifest declaring no tracking and no collected data.
- Provide app icon (1024 px placeholder), launch screen, and accessibility labels.
- Include an "AI estimate, not a professional diagnosis" disclaimer on result screens.

## 12. Build Milestones (do them in order)

| # | Milestone | Done when |
|---|---|---|
| **M0** | Create the Xcode project (SwiftUI, SwiftData, iOS 17), folder structure, `.gitignore`, `README.md` | Project builds and runs an empty tab app |
| **M1** | Models and data: `Prediction`, `ScanRecord`, `DiseaseInfo`, `DiseaseRepository`, `ClassLabelParser`, `labels.json`, `disease_info.json` (all 38 entries) | Unit tests for parser and repository pass |
| **M2** | `PlantClassifier` protocol, `MockPlantClassifier`, `ClassifierFactory` | A test passes a sample image and gets sorted top-3 predictions |
| **M3** | Scan flow with photo picker (works in Simulator), Analyze, Result screen, low-confidence rule | Pick a sample photo, see a result |
| **M4** | Camera capture with permission handling, framing guide, flash | Works on a real iPhone, permission-denied state is handled |
| **M5** | History (SwiftData) with search, delete, clear all, and image downsizing | Scans persist across relaunch |
| **M6** | Disease details screen and Library tab | All 38 classes browsable and searchable |
| **M7** | Settings, onboarding, English/Urdu localization with RTL | Language switches live, no clipped text in Urdu |
| **M8** | Real Core ML model integration (when the file is available): drop in, read labels, verify preprocessing | Real predictions on sample images match the Python project's results |
| **M9** | Polish: accessibility audit, Dynamic Type, dark mode, haptics, empty states, error alerts, app icon, privacy manifest | Checklist in Section 14 passes |
| **M10** | Tests and docs: unit tests, one UI smoke test, final README with screenshots and setup steps | `xcodebuild test` passes |

After each milestone: build, run tests, and give me a 3-line summary. Commit with a clear message if git is initialized.

## 13. Model Hand-off Contract (from the Python training project)

When the trained model is ready, I will give you:
- `PlantDiseaseClassifier.mlpackage`, an image classifier with a class label output.
- `labels.json`, the class order.
- A short note with the input size, normalization and model version.

What the app must do with it:
1. Add the file to the Xcode target and let Xcode generate the class (or load it by URL at runtime).
2. Confirm the preprocessing matches training. If predictions look wrong on known images, **check the input scaling and normalization first** before anything else.
3. Show the model name and version in Settings, About.
4. Compare the app's predictions to the Python project's on 10 reference images (put them in `SampleImages/` with an `expected.json`) and add a test that checks the top-1 label matches.

**Known limitation to surface honestly:** PlantVillage photos are taken in lab conditions (single leaf, plain background). Accuracy on messy real-world photos will be lower, so the low-confidence rule and the disclaimer are important. Do not hide this.

## 14. Acceptance Checklist

- [ ] Builds with zero errors and no warnings from my code.
- [ ] Works fully offline (airplane mode test).
- [ ] Photo picker flow works in the Simulator, camera flow works on a device.
- [ ] Inference completes in under 1 second on a recent iPhone (log the timing in debug builds).
- [ ] History persists after relaunch, and delete and clear-all work.
- [ ] All 38 classes have details in English and Urdu.
- [ ] Urdu mode displays right-to-left with no truncation.
- [ ] VoiceOver can complete the main flow, and Dynamic Type at the largest size does not break layouts.
- [ ] Light and dark mode both look right.
- [ ] Denied-camera and no-photo-access states are handled gracefully.
- [ ] Low-confidence results never claim a disease with certainty.
- [ ] No force-unwraps or `try!` in app code, and no third-party dependencies.
- [ ] Unit tests and the UI smoke test pass.

## 15. How to Work With Me

- Start with **M0 and M1**, then pause and show me a summary.
- Prefer small, reviewable commits.
- If something here is ambiguous or a better option exists, **propose it in one short message and wait**, rather than silently deviating.
- Keep code simple and readable. I am learning from this project, so add brief comments where the logic is not obvious.
- At the end, produce a `README.md` with: what the app does, how to run it, how to swap in a new model, and known limitations.
