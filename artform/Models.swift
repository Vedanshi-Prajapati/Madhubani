import SwiftUI

enum ArtworkSource: String, Codable, Hashable {
    case level
    case freeDraw
}

struct Artwork: Identifiable, Codable, Hashable {
    let id: UUID
    let title: String
    let createdAt: Date
    let durationSeconds: Int
    let source: ArtworkSource
    let levelId: Int?
    let pngFilename: String
    var reflectionNote: String? = nil
}
