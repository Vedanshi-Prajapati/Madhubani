# Design System Specification

Implemented in `artform/MTheme.swift`:

## Adaptive Palette (Light / Dark)
- **Canvas:** `#EDE3C3` (light) / `#1D1610` (dark)
- **Paper:** `#F5EDD6` (light) / `#2A2018` (dark)
- **Surface Card:** `#FBFCF8` (light) / `#33281E` (dark)
- **Surface Pill:** `#FFF7E7` (light) / `#35291F` (dark)
- **Accent:** `#C15023` (light) / `#D96A3B` (dark)
- **Artwork Canvas (fixed):** `#FBFCF8` in both Light and Dark modes so pigments look identical.

## Typography
- Display headings: `Luminari` (`MTheme.luminari(size:relativeTo:maxScale:)`)
- Body / UI / metadata: `Fraunces` variable font (`SOFT=0, WONK=1`, `MTheme.fraunces(size:weight:italic:relativeTo:maxScale:)`) with Dynamic Type scaling via `UIFontMetrics`.
