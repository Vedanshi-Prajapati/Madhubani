import Foundation

@MainActor
final class ProgressStore {
    private let db = PersistenceController.shared

    func markCompleted(levelId: Int) {
        db.upsertProgress(levelId: levelId) { entity in
            entity.isCompleted = true
            entity.isUnlocked  = true
        }
        let maxLevel = LevelData.allLevels.count
        if levelId < maxLevel {
            db.upsertProgress(levelId: levelId + 1) { entity in
                entity.isUnlocked = true
            }
        }
    }

    func markUnlocked(levelId: Int) {
        let clamped = max(1, min(levelId, LevelData.allLevels.count))
        db.upsertProgress(levelId: clamped) { entity in
            entity.isUnlocked = true
        }
    }

    func maxUnlockedLevelId() -> Int {
        db.maxUnlockedLevelId()
    }

    func allCompletedIds() -> Set<Int> {
        db.allCompletedLevelIds()
    }
}
