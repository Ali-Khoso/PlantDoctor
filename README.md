# Plant Doctor

An offline iPhone app that looks at a photo of a plant leaf, names the plant and any disease on it, and explains what to do next. It works in English and Urdu, and photos never leave the phone.

<p>
<img src="docs/screenshots/splash.jpg" width="190" alt="Splash screen">
<img src="docs/screenshots/scan.jpg" width="190" alt="Scan screen">
<img src="docs/screenshots/result.jpg" width="190" alt="Result screen">
<img src="docs/screenshots/details.jpg" width="190" alt="Disease details">
</p>
<p>
<img src="docs/screenshots/history.jpg" width="190" alt="History">
<img src="docs/screenshots/library.jpg" width="190" alt="Library">
<img src="docs/screenshots/not-sure.jpg" width="190" alt="Low-confidence result in dark mode">
<img src="docs/screenshots/scan-urdu.jpg" width="190" alt="Scan screen in Urdu">
</p>

These screenshots were rendered on a Mac at iPhone size, so the tab bar is not shown.

> **The app currently uses a demo model.** Its results are made up, and the app labels them as such. Real results need the trained Core ML model (see [Add the trained model](#add-the-trained-model)).

## Run it

You need a Mac with Xcode 16 or newer. Use Xcode 26 or newer to get Liquid Glass; older versions fall back to standard blur materials.

1. Open `PlantDoctor.xcodeproj`.
2. Choose an iPhone simulator and press **Cmd-R**.
3. The Simulator has no camera, so use **Choose from Library** or **Try a sample leaf**.

To run on your own iPhone, select the PlantDoctor target, open **Signing & Capabilities**, choose your team, and change the bundle ID from `com.example.PlantDoctor`.

Run the tests with **Cmd-U**, or with the command below, using any simulator you have installed:

```sh
xcodebuild test -project PlantDoctor.xcodeproj -scheme PlantDoctor -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Add the trained model

1. Name the file `PlantDiseaseClassifier.mlpackage` (or `.mlmodel`) and put it anywhere inside the `PlantDoctor/` folder. Xcode picks it up by itself.
2. Replace `PlantDoctor/Resources/labels.json` with the one from the training project.
3. Build and run. The demo badge disappears, and Settings > About shows the model's name and version.
4. Put 10 reference photos in `PlantDoctor/Resources/SampleImages/`, plus an `expected.json` like `{ "reference_01.jpg": "Tomato___Early_blight" }`. `ReferenceImageTests` then starts running and compares the app with the Python project.

The model must be an image classifier with class labels as its output. If known photos give wrong answers, check the input scaling and normalization used in training first.

## Known limitations

- **Real-world accuracy will be lower than test accuracy.** PlantVillage photos show single leaves on plain backgrounds. Below 60% confidence the app says "Not sure" and does not name a disease as the answer.
- **The model only knows 38 classes.** It will still guess when shown another plant, or something that is not a leaf.
- **Urdu text needs native-speaker review.** This covers both `disease_info.json` and `Localizable.xcstrings`.
- **Disease advice is general guidance.** It should be checked by an agronomist before public release.
- The sample leaves are drawings, not photos, and are only useful with the demo model.

## More

- [Architecture](docs/ARCHITECTURE.md): how the code is organized and why
- [Build phases](docs/PHASES.md): what was built when, and what is left to check
- [Specification](docs/SPEC.md): the original requirements
- `swift Tools/GenerateArt.swift` redraws the app icon, the plant and the sample leaves
