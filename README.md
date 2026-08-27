# PlateTagger

A SwiftUI app for browsing and tagging U.S. license plates. It loads a dataset of plate records, shows each plate's image, and lets you assign category tags (Standard, College, Veteran, Military, Specialty, etc.), tracking your review progress as you go.

Plate images come from the [jonkeegan/us-license-plates](https://github.com/jonkeegan/us-license-plates) dataset, loaded either from bundled assets or fetched remotely via jsDelivr / raw.githubusercontent.com.

## Project layout

| Path | Purpose |
| --- | --- |
| `PlateTaggerApp.swift` | The SwiftUI app: tagging UI, tag store, persistence of tag assignments |
| `Sources/PlateTagCore/` | `PlateTagCore` library — `PlateRecord` model, flexible JSON decoding, state-name normalization, remote image URL resolution |
| `Tests/PlateTaggerTests/` | Tests, including remote image pull checks |
| `plate_real.json` | Full plate dataset (state, title, image filename) |
| `plates.sample.json` | Minimal sample dataset showing the expected JSON shape |
| `tools/` | Helper scripts: dataset generation (`generate_plate_real_json.py`), image pull probes and test scripts |

## Requirements

- Swift 5.9+
- macOS 13+ or iOS 16+
- Xcode 15+ (for running the app)

## Getting started

### Build and test the core library

```bash
swift build
swift test
```

### Run the app in Xcode

1. Create an iOS or macOS app target in Xcode.
2. Add this folder as a local Swift package and link the `PlateTagCore` product to the app target.
3. Add `PlateTaggerApp.swift` to the app target as the app entry point.
4. Add `plate_real.json` to the target's **Copy Bundle Resources** build phase.
5. Build and run. Tag assignments are saved automatically to the app's Application Support directory.

## Data format

Plate records are JSON objects with flexible key names (`state`/`stateName`, `plate_img`/`imageName`, `plate_title`/`plateTitle`):

```json
[
  {
    "state": "California",
    "plate_title": "Apportioned",
    "plate_img": "APPORTIONED.gif"
  }
]
```

`tools/generate_plate_real_json.py` regenerates `plate_real.json` from the upstream dataset's CSV.
