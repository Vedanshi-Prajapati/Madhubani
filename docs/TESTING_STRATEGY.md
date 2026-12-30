# Testing Strategy & QA Plan

Implemented:
- **Unit tests (`artformTests/artformTests.swift`):** Cover `LevelData` integrity (15 levels, 3 artisan steps each), `CanvasEngine` brush/eraser/`hasArtwork`/clear/undo, all 4 `SymmetryMode` transforms, 25-step undo cap, distinct `FloodFill` pattern tiles, closed-square flood fill containment, `ArtworkStore` save/load/delete round-trip, `ProgressStore` unlock/completion clamping, `CanvasTransform` pinch/reset, and pigment naming.
- **UI tests (`artformUITests/artformUITests.swift`):** Cover launching the app, dismissing onboarding if present, opening Create, drawing a stroke, saving to Gallery, and confirming the saved artwork appears in Gallery.
- **Launch tests (`artformUITests/artformUITestsLaunchTests.swift`):** Capture launch screen attachments.
