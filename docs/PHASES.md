# Build phases

The 11 milestones in [SPEC.md](SPEC.md) (M0 to M10) are grouped into 6 phases, with one commit per phase.

| Phase | What it adds | Milestones | Status |
|---|---|---|---|
| 1. Foundation | Xcode project, app icon, artwork, data models, content for 38 classes in English and Urdu | M0, M1 | Done |
| 2. Scan | Classifier (Core ML and mock), photo picker, camera, result screen, low-confidence rule | M2, M3, M4, code for M8 | Done |
| 3. History and Library | Saved scans, search, delete, disease details | M5, M6 | Done |
| 4. Experience | Splash screen, onboarding, settings, live English/Urdu switching | M7 | Done |
| 5. Release quality | Large-text layouts, privacy manifest, full tests, documentation | M9, M10 | Code done, device checks left |
| 6. Real model | Trained Core ML model, reference photos and test, photo credits | M8 | Done |

## How it was checked

Phases 1 to 5 were written before Xcode was installed, so the app code was compiled against the Mac Catalyst SDK with strict concurrency checks, and run on the Mac. SwiftData's `@Model`, `@Query` and `#Predicate` macros ship only with Xcode, so hand-written equivalents were used for that check. The app has since been built and tested in Xcode 27.3 on an iPhone 18 Pro simulator.

| Acceptance item (spec section 14) | Status |
|---|---|
| No compiler warnings in app code | Passed in Xcode 27.3 |
| Unit tests | All pass, including the reference-image test |
| Core ML path, under 1 second | Passed in the Simulator with the real model. Not yet timed on an iPhone |
| History persists, delete and clear all work | Passed in tests |
| All 38 classes in English and Urdu | Passed in tests |
| Urdu right-to-left, live switching | Checked on screen, except the tab bar |
| Light and dark mode | Checked on screen |
| Largest text size | Checked with simulated fonts. Confirm on a device |
| No force-unwraps, `try!`, networking or dependencies | Passed |
| Low confidence never claims a disease | Passed in tests |
| UI smoke test | Passed in the Simulator |
| Camera capture, flash, permission prompt | Not run. Needs an iPhone |
| VoiceOver through the main flow | Labels added, not run. Needs an iPhone |
| Airplane mode | Not run on a device. The app has no networking code |
| Real predictions match the Python project (M8) | Passed on 10 reference photos |
