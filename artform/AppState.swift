import SwiftUI
import Combine
import UIKit

@MainActor
final class AppState: ObservableObject {
    @Published var didFinishOnboarding: Bool = UserDefaults.standard.bool(forKey: "didFinishOnboarding") {
        didSet {
            UserDefaults.standard.set(didFinishOnboarding, forKey: "didFinishOnboarding")
        }
    }

    @Published var unlockedLevel: Int {
        didSet {
            prog.markUnlocked(levelId: unlockedLevel)
        }
    }

    @Published var completedLevels: Set<Int>
    @Published var artworks: [Artwork] = []
    @Published var lastErrorMessage: String?
    @Published private(set) var isUsingInMemoryFallback: Bool = false

    @Published var lastToolRaw: String = UserDefaults.standard.string(forKey: "lastToolRaw") ?? Tool.brush.rawValue {
        didSet { UserDefaults.standard.set(lastToolRaw, forKey: "lastToolRaw") }
    }

    @Published var lastColorHex: String = UserDefaults.standard.string(forKey: "lastColorHex") ?? "#1A1009" {
        didSet { UserDefaults.standard.set(lastColorHex, forKey: "lastColorHex") }
    }

    @Published var bgmTrack: BGMTrack = {
        let raw = UserDefaults.standard.string(forKey: "bgmTrack") ?? BGMTrack.bansuri.rawValue
        return BGMTrack(rawValue: raw) ?? .bansuri
    }() {
        didSet {
            UserDefaults.standard.set(bgmTrack.rawValue, forKey: "bgmTrack")
            SoundFX.switchTrack(to: bgmTrack)
        }
    }

    @Published var soundEnabled: Bool = {
        if UserDefaults.standard.object(forKey: "soundEnabled") == nil { return true }
        return UserDefaults.standard.bool(forKey: "soundEnabled")
    }() {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled")
            SoundFX.isEnabled = soundEnabled
            if soundEnabled {
                SoundFX.startBackgroundMusic()
            } else {
                SoundFX.stopBackgroundMusic()
            }
        }
    }

    let store        = ArtworkStore()
    private let db   = PersistenceController.shared
    private let prog = ProgressStore()

    init() {
        // Core Data is the single source of truth; migrate any legacy UserDefaults progress once.
        let cdCompleted = db.allCompletedLevelIds()
        let legacyCompleted = Set(UserDefaults.standard.array(forKey: "completedLevels") as? [Int] ?? [])
        let mergedCompleted = cdCompleted.union(legacyCompleted)
        for lvl in legacyCompleted.subtracting(cdCompleted) {
            prog.markCompleted(levelId: lvl)
        }
        if !legacyCompleted.isEmpty {
            UserDefaults.standard.removeObject(forKey: "completedLevels")
        }

        let cdUnlocked = db.maxUnlockedLevelId()
        let legacyUnlocked = UserDefaults.standard.integer(forKey: "unlockedLevel")
        let resolvedUnlocked = max(1, min(max(cdUnlocked, legacyUnlocked), LevelData.allLevels.count))
        if legacyUnlocked > 0 {
            prog.markUnlocked(levelId: resolvedUnlocked)
            UserDefaults.standard.removeObject(forKey: "unlockedLevel")
        }

        self.unlockedLevel = resolvedUnlocked
        self.completedLevels = mergedCompleted
        self.isUsingInMemoryFallback = db.isUsingInMemoryFallback
        self.lastErrorMessage = db.loadErrorMessage
        SoundFX.currentTrack = self.bgmTrack
        SoundFX.isEnabled = self.soundEnabled
    }

    func loadArtworks() {
        let cdArtworks = db.fetchArtworks()
        if !cdArtworks.isEmpty {
            artworks = cdArtworks
        } else {
            let legacy = store.loadLegacyIndex()
            for item in legacy {
                db.saveArtwork(item, pngFilename: item.pngFilename)
            }
            artworks = legacy.isEmpty ? [] : db.fetchArtworks()
        }
    }

    @discardableResult
    func addArtwork(_ art: Artwork, image: UIImage) -> Artwork? {
        do {
            try store.saveArtworkPNG(filename: art.pngFilename, image: image)
        } catch {
            lastErrorMessage = "Failed to save artwork image: \(error.localizedDescription)"
            return nil
        }
        guard db.saveArtwork(art, pngFilename: art.pngFilename) else {
            store.deleteArtworkPNG(filename: art.pngFilename)
            lastErrorMessage = "Could not save your artwork to the gallery database. Please try again."
            return nil
        }
        artworks = db.fetchArtworks()
        return art
    }

    /// Saves a completed level artwork ONCE (preserving duration and metadata) and advances progress.
    @discardableResult
    func completeLevel(_ levelId: Int, image: UIImage, durationSeconds: Int) -> Artwork? {
        let pngName = "\(UUID().uuidString).png"
        let art = Artwork(
            id: UUID(),
            title: LevelData.level(levelId).motifTitle,
            createdAt: .now,
            durationSeconds: max(0, durationSeconds),
            source: .level,
            levelId: levelId,
            pngFilename: pngName
        )
        guard let saved = addArtwork(art, image: image) else {
            return nil
        }
        completedLevels.insert(levelId)
        let maxLevel = LevelData.allLevels.count
        if levelId >= unlockedLevel && levelId < maxLevel {
            unlockedLevel = levelId + 1
        }
        prog.markCompleted(levelId: levelId)
        return saved
    }

    func saveReflectionNote(_ note: String, for artworkId: UUID) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = trimmed.isEmpty ? nil : trimmed
        db.updateReflectionNote(for: artworkId, note: value)
        if let idx = artworks.firstIndex(where: { $0.id == artworkId }) {
            artworks[idx].reflectionNote = value
        }
    }

    func isLevelUnlocked(_ id: Int) -> Bool { id <= unlockedLevel }
    func isLevelCompleted(_ id: Int) -> Bool { completedLevels.contains(id) }

    func deleteArtwork(_ art: Artwork) {
        store.deleteArtworkPNG(filename: art.pngFilename)
        UserDefaults.standard.removeObject(forKey: "reflection_\(art.id.uuidString)")
        db.deleteArtwork(id: art.id)
        if let idx = artworks.firstIndex(where: { $0.id == art.id }) {
            artworks.remove(at: idx)
        }
    }
}
