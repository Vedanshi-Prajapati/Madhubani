# Memory Optimization Notes

Implemented:
- Undo stack capped at `CanvasEngine.maxUndoDepth = 25` snapshots to bound `UIImage` memory usage.
- Visibility checks (`hasVisiblePixels`) downsample to a `64×64` alpha buffer instead of scanning full-resolution bitmaps.

*Planned:* Pixel-buffer pooling and delta-encoded undo snapshots.
