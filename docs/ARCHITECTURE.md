# Architecture

Plant Doctor uses **MVVM with services behind protocols**, and only Apple frameworks.

```
View (SwiftUI)  ->  ViewModel (@Observable, main thread)  ->  Service (protocol)  ->  Apple framework
ScanHomeView        ScanViewModel                             PlantClassifier         Core ML + Vision
CameraView          CameraViewModel                           CameraService           AVFoundation
HistoryView         HistoryViewModel                          ScanStore               SwiftData
LibraryView         LibraryViewModel                          DiseaseRepository       bundled JSON
```

`AppDependencies` creates the services once and passes them down through the SwiftUI environment. Because view models depend on protocols, the tests can swap in fakes, such as a camera with permission denied.

## Frameworks

| Need | Framework |
|---|---|
| Interface | SwiftUI, with Liquid Glass on iOS 26 and system materials on iOS 17 to 18 |
| Machine learning | Core ML and Vision (`VNCoreMLRequest`) |
| Camera and photos | AVFoundation and PhotosUI |
| Saved scans | SwiftData |
| Image resizing | ImageIO |
| Tests | Swift Testing and XCUITest |

## Folders

| Folder | Contents |
|---|---|
| `App/` | Start-up, tabs, splash screen, routes, language, settings keys |
| `Design/` | Colors, glass styles, shared small views |
| `Features/` | One folder per screen area: Scan, History, Library, Settings, Onboarding |
| `Core/ML/` | Classifiers, label parser, prediction types |
| `Core/Data/` | Disease content and saved scans |
| `Core/Chat/` | The hook for a future chatbot |
| `Resources/` | Disease content, translations, images |

## The model

`ClassifierFactory` is the only place that picks a classifier:

- **Model file present:** `CoreMLPlantClassifier`. It is an actor, so it runs off the main thread and loads the model only once. Vision reads the input size from the model itself.
- **No model file:** `MockPlantClassifier`. It returns made-up results that are always the same for the same photo.

`ScanStatus` applies the 60% rule in one place, so the result screen and history always agree.

## Main data types

| Type | Kind | Purpose |
|---|---|---|
| `Prediction` | struct | One label and its confidence |
| `ScanResult` | struct | A finished scan, as shown on screen |
| `ScanRecord` | SwiftData model | A saved scan. It stores the raw label, so names follow the chosen language |
| `DiseaseInfo` | struct | One entry of `disease_info.json` |
| `Localized<Value>` | struct | A value in both English and Urdu |
| `AppRoute` | enum | Every screen that can be pushed |

## What keeps it fast

- Photos are reduced to 1024 px with ImageIO, which avoids decoding the full-size photo into memory.
- Resizing, JPEG encoding, inference and camera setup all run off the main thread.
- SwiftData keeps photos in separate files, and history thumbnails are decoded once and cached.
- The background uses plain gradients instead of live blur.

## Design choices

- Controls use Liquid Glass. Text cards use a thicker material, which follows Apple's guidance and keeps long text readable.
- Status is always shown with an icon and words, never with color alone.
- The splash screen starts as a copy of the system launch screen, so the change between them is not visible.

## Adding the chatbot later

Write a type that conforms to `PlantAssistant`, use it in `AssistantView`, and set `FeatureFlags.assistantEnabled` to `true`.
