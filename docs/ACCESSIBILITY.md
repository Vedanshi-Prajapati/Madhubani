# Accessibility & Inclusivity

Implemented in the current codebase:

- **VoiceOver labels, values, traits, and hints:**
  - Floating tab bar (`RootFlow.swift`): labeled items with `.isSelected` trait and Large Content Viewer support.
  - Journey roadmap (`RoadmapView.swift`): `"Journey"` heading trait, progress bar accessibility value, level nodes announcing level number, motif title, and locked/unlocked/completed status, sorted in progression order (`accessibilitySortPriority`).
  - Level intro (`LevelIntroView.swift`): back button label, motif title + description on reference painting, combined artisan build step cards, combined stats, and `"Difficulty X out of 5"` summary.
  - Drawing canvas (`CanvasView.swift`): labeled as `"Drawing canvas"` with gesture hints.
  - Drawing toolbar (`ToolBar.swift`): labels, active variant values, hints, `.isSelected` traits, and Large Content Viewer support on Brush, Bucket, Pattern fill, Eraser, Symmetry (4 modes), Color palette (named traditional pigments), Undo, Redo, and Clear canvas; brush, pattern, eraser, and symmetry menus include option subtitles in labels.
  - Shared controls (`DrawShared.swift`): labeled Draw/Assist mode tabs with `.isSelected`, Mute/Unmute audio toggle, and Zoom out/reset/in buttons plus adjustable Zoom slider.
  - Gallery (`GalleryViews.swift`): `"Gallery"` heading trait, cards announcing title, date, and reflection note when present, detail action labels (Back, Share, Save to Photos, Delete), and `AccessibilityNotification.Announcement` for save/error toasts.
- **Dynamic Type:** `MTheme.fraunces` and `MTheme.luminari` scale using `UIFontMetrics` with explicit `relativeTo:` text styles (capped for compact capsule chrome).
- **Reduce Motion:** Checked via `@Environment(\.accessibilityReduceMotion)` across onboarding, tab switching, roadmap node pulsing, toolbar transitions, Draw/Assist buttons, zoom animations, template overlay, completion reveal, and loader overlay.
- **Color-independent information:** Active states combine background fill, borders, and checkmarks/icon weight; all 42 pigment swatches include traditional pigment names and natural origins.
- **Touch targets:** Primary header actions, sound toggle, zoom controls, color swatches, and gallery actions use minimum 44pt hit targets.
