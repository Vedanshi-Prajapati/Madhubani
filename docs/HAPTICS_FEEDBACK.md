# Haptic Feedback System

Implemented via `enum Haptics` in `artform/SoundFX.swift` using UIKit feedback generators (which automatically respect the user's system **System Haptics** setting):

- **Tool selection & mode switches:** `UISelectionFeedbackGenerator().selectionChanged()` on tool taps, tab switches, color swatch selection, symmetry toggle/mode selection, brush/pattern/eraser variant selection, zoom step taps, and audio mute toggle.
- **Stroke completion:** `UIImpactFeedbackGenerator(style: .soft)` when finishing a brush or eraser stroke in `CanvasUIView.touchesEnded`.
- **Flood-fill completion:** `UIImpactFeedbackGenerator(style: .soft)` when a fill succeeds; `UINotificationFeedbackGenerator().notificationOccurred(.warning)` when tapping a blocked area.
- **Undo / Redo:** `UISelectionFeedbackGenerator().selectionChanged()` on toolbar Undo/Redo and 2-/3-finger tap gestures.
- **Submenu long-press & Apple Pencil double-tap:** `UIImpactFeedbackGenerator(style: .light)`.
- **Level completion & Artwork save:** `UINotificationFeedbackGenerator().notificationOccurred(.success)` via `SoundFX.playComplete()` and `SoundFX.playSave()`.
- **Destructive / locked feedback:** `.warning` on locked roadmap node tap, clear canvas confirm, and artwork delete confirm; `.error` if saving fails.
