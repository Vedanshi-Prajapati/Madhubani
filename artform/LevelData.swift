import Foundation

struct LevelData {

    struct Level: Identifiable, Equatable {
        let id: Int
        let title: String
        let templateImageName: String
        let motifTitle: String
        let description: String
        let difficulty: Int
        let estimatedTime: String
        let motifType: String
    }

    static func level(_ index: Int) -> Level {
        let meta: [(String, String, Int, String, String)] = [
            ("The Mystic Flower", "Begin with sacred petals and rhythmic dots.", 1, "10 min", "Floral"),
            ("The Sacred Lotus", "Balance symmetry and concentric lotus rings.", 1, "12 min", "Floral"),
            ("The Sunburst", "Radiating lines symbolizing energy and warmth.", 2, "15 min", "Geometric"),
            ("The Twin Fish", "A traditional symbol of prosperity and harmony.", 2, "18 min", "Aquatic"),
            ("The Sturdy Elephant", "A sacred guardian. Study the bold outline and the repeating lotus saddle before you draw.", 3, "25 min", "Animal"),
            ("The Dancing Peacock", "Intricate tail feathers filled with fine hatching.", 3, "25 min", "Bird"),
            ("The Tree of Life", "Intertwining branches rooted in earth and sky.", 3, "28 min", "Nature"),
            ("The Royal Swan", "Graceful curves paired with delicate border patterns.", 3, "25 min", "Bird"),
            ("The Sacred Turtle", "Geometric shell motifs with steady linework.", 4, "30 min", "Aquatic"),
            ("The Sun & Moon", "Celestial duality framed by folk borders.", 4, "30 min", "Celestial"),
            ("The Forest Deer", "Leaping form surrounded by dense foliage.", 4, "32 min", "Animal"),
            ("The Wedding Doli", "Storytelling scene with rhythmic repeating figures.", 4, "35 min", "Heritage"),
            ("The Cosmic Mandala", "Layered symmetry and fine kachni linework.", 5, "40 min", "Geometric"),
            ("The Banyan Shrine", "Dense canopy and sacred motifs in harmony.", 5, "42 min", "Nature"),
            ("The Grand Mithila", "Masterpiece combining flora, fauna, and borders.", 5, "45 min", "Master")
        ]
        let m = meta[max(0, min(index - 1, meta.count - 1))]
        return Level(
            id: index,
            title: "Level \(index)",
            templateImageName: "l\(index)",
            motifTitle: m.0,
            description: m.1,
            difficulty: m.2,
            estimatedTime: m.3,
            motifType: m.4
        )
    }

    static var allLevels: [Level] {
        (1...15).map { level($0) }
    }
}
