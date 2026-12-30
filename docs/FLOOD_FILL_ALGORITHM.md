# Flood Fill Engine Architecture

Implemented in `artform/FloodFill.swift`:

- **Algorithm:** Queue-based 4-connected BFS flood fill operating on an alpha-channel boundary extracted from the user's drawn `inkLayer`.
- **Dilation & expansion:** Fast separable horizontal/vertical passes close hairline gaps and tuck fills slightly beneath ink strokes.
- **Boundaries:** `boundaryIncludesTemplate` defaults to `false`, so fills stop strictly at user-drawn shapes rather than the ghost template image.
- **Patterns:** Generates 24×24 tiled patterns for `dots`, `stripes`, `crosshatch`, `waves`, and `checks`.
- **Symmetry:** `CanvasStore.applyFill` applies `SymmetryMode` transforms with duplicate-seed deduplication (4pt threshold).
- **Concurrency:** Runs off the main thread on `DispatchQueue.global(qos: .userInitiated)`.
