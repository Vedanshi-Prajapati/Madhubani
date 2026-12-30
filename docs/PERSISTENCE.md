# Local State Persistence

Implemented in `artform/PersistenceController.swift`, `artform/AppState.swift`, and `artform/ProgressStore.swift`:

- **Core Data (`ArtworkEntity`, `LevelProgressEntity`)** is the single source of truth for artworks (including `reflectionNote`) and level unlock/completion state, with automatic lightweight migration and an in-memory fallback if the on-disk store ever fails to open.
- **`UserDefaults` (reason `CA92.1`):** Stores app-only UI preferences (`didFinishOnboarding`, `lastToolRaw`, `lastColorHex`, `soundEnabled`) and performs one-time migration cleanup of legacy keys (`unlockedLevel`, `completedLevels`, `reflection_<uuid>`).
