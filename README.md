[![Documentation](https://github.com/botforge-pro/MediaComposer-swift/actions/workflows/documentation.yml/badge.svg)](https://botforge-pro.github.io/MediaComposer-swift/documentation/mediacomposer/)

# MediaComposer

A flexible Telegram-style media picker for iOS. Combines camera capture and photo gallery selection in a single sheet interface.

## Features

- Live camera preview cell with instant capture
- Photo gallery grid with smooth scrolling
- Single or multiple photo selection
- Optional caption input
- Localized in 29 languages
- iOS 17+, Swift 6.0+

## Installation

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/botforge-pro/MediaComposer-swift.git", from: "2.0.0")
]
```

Or in Xcode: File → Add Package Dependencies → paste the repository URL.

## Usage

### Basic Usage

The composer asks for nothing. The app asks for the photos when the person starts adding them,
opens the composer with the answers, and asks for the camera when the person taps its tile. A
refusal is the app's to explain: it passes its own banner, shown above the grid. A refused
camera has no tile; refused photos leave only the camera.

```swift
import MediaComposer

struct ContentView: View {
    @State private var showComposer = false
    @State private var photos = MediaComposerAccess.refused
    @State private var camera = MediaComposerAccess.notAsked

    var body: some View {
        Button("Select Photo") {
            Task {
                photos = await askForPhotos()   // the app's own request, e.g. through Access
                camera = await readCamera()
                showComposer = true
            }
        }
        .sheet(isPresented: $showComposer) {
            MediaComposerView(photos: photos, camera: camera) {
                camera = await askForCamera()
                return camera
            } banner: {
                if photos == .refused { Text("Allow photo access in Settings to pick photos") }
            } onSend: { result in
                // result.images, result.caption, result.coordinates
                if result.source == .camera {
                    // Taken just now: not in the photo library yet
                }
                showComposer = false
            } onError: { error in
                // e.g. MediaComposerError.noImageInClipboard
            } onCancel: {
                showComposer = false
            }
        }
    }
}
```

`result.source` says where the images came from: `.camera` for a photo taken in the composer,
`.library` for photos picked from the library, `.clipboard` for a pasted one. Only camera photos
are new to the device, so it is the one to check before saving a copy to the library.

### Configuration

MediaComposer is highly configurable to fit different use cases:

```swift
let config = MediaComposerConfiguration(
    showCamera: true,      // Show/hide camera cell
    maxSelection: 5,       // Maximum photos to select (1-10)
    captionMode: .optional // .none, .optional, or .required
)

MediaComposerView(configuration: config, photos: photos, camera: camera) {
    await askForCamera()
} banner: {
    EmptyView()
} onSend: { result in
    // ...
} onError: { error in
    // ...
} onCancel: {
    // ...
}
```

### Configuration Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `showCamera` | `Bool` | `true` | Show live camera preview cell |
| `maxSelection` | `Int` | `1` | Maximum number of photos (1+) |
| `captionMode` | `CaptionMode` | `.optional` | Caption input behavior |

### Caption Modes

- `.none` — No caption input shown
- `.optional` — Caption input shown, send enabled without caption
- `.required` — Caption input shown, send disabled until caption entered

### Presets

```swift
// Default: single photo, optional caption, camera enabled
MediaComposerView(configuration: .default, photos: photos, camera: camera, ...)

// Photo only: single photo, no caption
MediaComposerView(configuration: .photoOnly, photos: photos, camera: camera, ...)

// Gallery only: no camera cell
MediaComposerView(configuration: .galleryOnly, photos: photos, camera: camera, ...)

// Multiple photos
MediaComposerView(configuration: .multiplePhotos(max: 10), photos: photos, camera: camera, ...)
```

## Localization

Supports 29 languages out of the box:
- English, Russian, German, French, Spanish, Italian, Portuguese
- Chinese (Simplified, Traditional, Hong Kong), Japanese, Korean
- Arabic, Turkish, Polish, Dutch, Swedish, Norwegian, Danish, Finnish
- Greek, Thai, Vietnamese, Indonesian, Ukrainian, Serbian (Cyrillic & Latin)

## Requirements

- iOS 17.0+
- Swift 6.0+
- Xcode 16.0+

## Privacy

Add to your `Info.plist`:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Select photos to share</string>
<key>NSCameraUsageDescription</key>
<string>Take photos to share</string>
<key>PHPhotoLibraryPreventAutomaticLimitedAccessAlert</key>
<true/>
```

With limited photo access iOS otherwise offers to pick more photos on its own the first time the
composer reads the library. The last key stops that; the app offers the choice instead, for
example with a "Change selection" button in `banner`.

## Development

| Command | What it does |
|---------|--------------|
| `make lint` | commentcensor, swift-format and SwiftLint |
| `make format` | formats the sources with swift-format |
| `make test-build` | builds the tests for the iOS simulator |
| `make device-test` | runs the tests in one iOS simulator |
| `make release` | lint, `device-test` and build, then tags the newest `CHANGELOG.md` version |

The package uses UIKit, so every test needs the simulator: `make test` runs nothing and says so,
and the tests run only through `make device-test`, locally, never in CI. `make release` depends on
it, so no version is tagged without a passing run.

## Documentation

The [Swift-DocC API reference](https://botforge-pro.github.io/MediaComposer-swift/documentation/mediacomposer/)
is generated from the public API on every push to `main`.

## Lines of Code

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/botforge-pro/MediaComposer-swift/main/.github/loc-history-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/botforge-pro/MediaComposer-swift/main/.github/loc-history-light.svg">
  <img src="https://raw.githubusercontent.com/botforge-pro/MediaComposer-swift/main/.github/loc-history.svg" alt="Lines of code over time">
</picture>
