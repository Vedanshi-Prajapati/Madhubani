# Undo & Redo History Management

Implemented in `artform/CanvasEngine.swift`:

- `undoStack` and `redoStack` store `LayerSnapshot` values (`fill`, `ink`, `hasArtwork`).
- Stack depth is capped at `CanvasEngine.maxUndoDepth = 25` snapshots.
- Flood-fill operations only commit an undo snapshot if the fill succeeds.

*Planned:* Delta/tile-based undo compression.
