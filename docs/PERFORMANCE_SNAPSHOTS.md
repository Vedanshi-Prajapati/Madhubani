# Canvas Snapshot Rendering

Implemented:
- `CanvasEngine.renderedComposite(scale:backgroundColor:)` composites `fillLayer` and `inkLayer` off-screen via `UIGraphicsImageRenderer`.
- `ArtworkStore.saveArtworkPNG` writes lossless PNG files atomically to `Documents/artworks/`.

*Planned:* Cached thumbnail generation for large galleries.
