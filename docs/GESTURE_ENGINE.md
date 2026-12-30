# Gesture Interaction Engine

Implemented in `artform/CanvasView.swift` & `artform/CanvasTransform.swift`:

- **Drawing & live preview:** Single-finger / Apple Pencil drag renders a live `CAShapeLayer` preview using `coalescedTouches`.
- **Apple Pencil:** Supports pressure-modulated stroke width (`0.75×`–`1.8×` base width) and `UIPencilInteraction` double-tap to toggle eraser.
- **Zoom:** Two-finger pinch zooms smoothly between `0.75×` and `5.0×` anchored to the gesture centroid.
- **Pan:** Two-finger drag pans when zoomed in, clamped to container bounds.
- **Undo / Redo:** Two-finger tap undoes; three-finger tap redoes.
- **Fill tap:** Single tap invokes flood fill when Bucket or Pattern tool is active.
