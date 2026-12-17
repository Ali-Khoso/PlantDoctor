# Build phases

The 11 milestones in [SPEC.md](SPEC.md) (M0 to M10) are grouped into 5 phases, with one commit per phase.

| Phase | What it adds | Milestones | Status |
|---|---|---|---|
| 1. Foundation | Xcode project, app icon, artwork, data models, content for 38 classes in English and Urdu | M0, M1 | Done |
| 2. Scan | Classifier (Core ML and mock), photo picker, camera, result screen, low-confidence rule | M2, M3, M4, code for M8 | Done |
| 3. History and Library | Saved scans, search, delete, disease details | M5, M6 | Done |
| 4. Experience | Splash screen, onboarding, settings, live English/Urdu switching | M7 | Done |
| 5. Release quality | Large-text layouts, privacy manifest, full tests, documentation | M9, M10 | Code done, device checks left |

## How it was checked

Xcode was not installed on the build machine. The app code was compiled against the Mac Catalyst SDK with strict concurrency checks, and run on the Mac. SwiftData's `@Model`, `@Query` and `#Predicate` macros ship only with Xcode, so hand-written equivalents were used for that check.

| Acceptance item (spec section 14) | Status |
|---|---|
| No compiler warnings in app code | Passed on Catalyst. Not yet built in Xcode |
| Unit tests | 25 passed. The reference-image test waits for the model |
| Core ML path, under 1 second | Passed on a Mac with a small throwaway model. Not yet timed on an iPhone |
| History persists, delete and clear all work | Passed in tests |
| All 38 classes in English and Urdu | Passed in tests |
| Urdu right-to-left, live switching | Checked on screen, except the tab bar |
| Light and dark mode | Checked on screen |
| Largest text size | Checked with simulated fonts. Confirm on a device |
| No force-unwraps, `try!`, networking or dependencies | Passed |
| Low confidence never claims a disease | Passed in tests |
| UI smoke test | Written, not run. Needs Xcode |
| Camera capture, flash, permission prompt | Not run. Needs an iPhone |
| VoiceOver through the main flow | Labels added, not run. Needs an iPhone |
| Airplane mode | Not run on a device. The app has no networking code |
| Real predictions match the Python project (M8) | Waiting for the trained model |
