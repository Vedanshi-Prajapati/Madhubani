# Responsive Screen Adaptation

Implemented:
- `ParchmentBackground` uses `.scaledToFill()` + clipping so the floral paper texture never distorts on iPad or Landscape.
- `LevelIntroView`, `DrawScreen`, and `FreeDrawView` switch from stacked portrait layouts to side-by-side layouts when wide/landscape (`width > height * 1.15 && width >= 600`).
- `GalleryView` adapts to a multi-column grid on regular width (`horizontalSizeClass == .regular`).
- `RoadmapView` scales road amplitude proportionally to container width.
- Safe-area aware floating tab bar hides via reference-counted tokens (`tabBarHideTokens`) on pushed screens.
