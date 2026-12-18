# Madhubani (`artform`)

An iOS SwiftUI drawing and learning app celebrating traditional **Madhubani** folk art.

## Features
- **Guided Journey**: 15 progressive levels (`RoadmapView` → `LevelIntroView` → `DrawScreen`) with motif descriptions, difficulty ratings, and Core Data progress tracking.
- **Free Draw (`Create`)**: Open canvas with **Brush** (single, double, single wavy, double wavy), **Bucket** flood-fill, **Pattern** fills (dots, stripes, crosshatch, waves, checks), **Eraser** (Small / Medium / Large), and color palettes.
- **Assist Mode**: Stroke stabilization, symmetry mirroring, and Smart Folk-Shape Refinement (auto-smoothing closed loops and straight lines).
- **Gallery**: View saved artworks, add reflection notes on level completion, share, download to Photos, or delete.
- **Audio & Accessibility**: Ambient tanpura background music (`bgm.wav`), tap/save/completion sound effects (`SoundFX`), `Fraunces` variable typography with Dynamic Type scaling, and Reduce Motion support.

## Screenshots

| Live App | Create | Gallery | Floating Toolbar |
| :---: | :---: | :---: | :---: |
| ![Live App](docs/screenshots/app_live.png) | ![Create](docs/screenshots/create.jpg) | ![Gallery](docs/screenshots/gallery.jpg) | ![Toolbar](docs/screenshots/toolbar.jpg) |

## Requirements
- Xcode 16+ / iOS
- Open `artform.xcodeproj` and run (`Cmd+R`).
