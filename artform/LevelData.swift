import Foundation

struct LevelData {

    struct Level: Identifiable, Equatable {
        let id: Int
        let title: String
        let templateImageName: String
        let motifTitle: String
        let description: String
        let heritageNote: String
        let artisanSteps: [String]
        let difficulty: Int
        let estimatedTime: String
        let motifType: String
    }

    static func level(_ index: Int) -> Level {
        let meta: [(title: String, desc: String, heritage: String, steps: [String], diff: Int, time: String, type: String)] = [
            (
                "The Sacred Fish",
                "Begin with bold contours and rhythmic kachni hatching.",
                "In Mithila painting, fish symbolize fertility, abundance, and auspicious beginnings.",
                ["Frame the double border", "Trace the fish outline", "Fill scales with hatching"],
                1, "10 min", "Aquatic"
            ),
            (
                "The Sacred Lotus",
                "Balance symmetry and concentric lotus rings with gentle dots.",
                "The lotus represents purity and spiritual growth, blooming untouched above still waters.",
                ["Draw concentric rings", "Shape symmetrical petals", "Add kachni lines & dots"],
                1, "12 min", "Floral"
            ),
            (
                "The Sunburst",
                "Radiating rays framing Surya in warm ochre and terracotta.",
                "Traditionally painted for blessings of health, vitality, and bright harvest mornings.",
                ["Trace the sun circle", "Draw alternating rays", "Fill with ochre & sindoor"],
                2, "15 min", "Celestial"
            ),
            (
                "The Twin Parrots",
                "A mirrored pair sharing a single branch of fresh leaves.",
                "Paired parrots appear across wedding murals as emblems of devotion and joyful speech.",
                ["Sketch the shared branch", "Mirror both bird contours", "Layer wing scales & leaves"],
                2, "16 min", "Bird"
            ),
            (
                "The Sacred Elephant",
                "A bold guardian adorned with a repeating lotus saddle cloth.",
                "Elephants honor wisdom, dignity, and protection over the household threshold.",
                ["Outline body & trunk", "Draw the saddle cloth", "Fill bands with fine lines"],
                2, "18 min", "Animal"
            ),
            (
                "The Twin Peacocks",
                "Graceful arching necks and layered tail plumes in curling vines.",
                "Peacocks celebrate the arrival of the monsoon and the exuberant rhythm of nature.",
                ["Mirror the arched necks", "Fan out tail feathers", "Weave vines into gaps"],
                3, "22 min", "Bird"
            ),
            (
                "The Tree of Life",
                "Intertwining branches sheltering patterned leaves and songbirds.",
                "Every corner is filled with living detail—expressing the Madhubani belief in interconnected life.",
                ["Rise from the trunk", "Branch out patterned leaves", "Seat birds inside canopy"],
                3, "25 min", "Nature"
            ),
            (
                "The Sacred Cow",
                "Delicate ornamental bands surrounded by dense floral motifs.",
                "A symbol of gentleness, nourishment, and rural prosperity in Bihar's village traditions.",
                ["Draw the calm profile", "Add neck & back garlands", "Fill background blossoms"],
                3, "26 min", "Animal"
            ),
            (
                "The Village Maiden",
                "Strong side profile paired with jewelry linework and a painted pot.",
                "Everyday grace and women's artistry lie at the heart of Mithila's centuries-old storytelling.",
                ["Trace profile & matka", "Detail sari & bangles", "Pattern floral backdrop"],
                3, "28 min", "Heritage"
            ),
            (
                "The Fish Mandala",
                "Concentric lotus petals framing orbiting blue and saffron fish.",
                "Circular compositions draw the eye inward, uniting motion, water, and blooming flora.",
                ["Set the central bloom", "Ring with orbiting fish", "Alternate outer petals"],
                4, "30 min", "Geometric"
            ),
            (
                "The Wedding Doli",
                "A joyful narrative procession lined with bearers and dancers.",
                "Painted inside Kohbar chambers, bridal processions bless newlyweds with lifelong harmony.",
                ["Frame the triangle border", "Place the central doli", "Add dancers & bearers"],
                4, "35 min", "Heritage"
            ),
            (
                "Krishna & the Gopis",
                "Devotional figures gathered beneath a flowering canopy.",
                "Mythic episodes bring music, natural pigments, and sacred drama into domestic walls.",
                ["Outline tree & center figure", "Balance flanking gopis", "Dot foliage & garments"],
                4, "36 min", "Mythology"
            ),
            (
                "The Harvest Courtyard",
                "Thatched homes, cattle, and villagers gathering golden grain.",
                "Community scenes preserve seasonal festivals, shared labor, and village memory.",
                ["Anchor thatched huts", "Arrange farmers & cattle", "Fill earth with dots"],
                5, "40 min", "Heritage"
            ),
            (
                "The Forest Guardians",
                "Mirroring tigers, spotted deer, and serpents among red blossoms.",
                "Wild creatures balance protective strength with reverence for untamed forests.",
                ["Mirror the central stem", "Place tigers & deer", "Fill vines & red blooms"],
                5, "42 min", "Nature"
            ),
            (
                "The Grand Mithila",
                "A ceremonial masterpiece uniting deity, animals, and fine borders.",
                "Combines Bharni color fills and intricate Kachni linework in classic Mithila harmony.",
                ["Draw outer corner florals", "Layer concentric rings", "Detail center & animals"],
                5, "45 min", "Master"
            )
        ]
        let clampedIndex = max(1, min(index, meta.count))
        let m = meta[clampedIndex - 1]
        return Level(
            id: clampedIndex,
            title: "Level \(clampedIndex)",
            templateImageName: "l\(clampedIndex)",
            motifTitle: m.title,
            description: m.desc,
            heritageNote: m.heritage,
            artisanSteps: m.steps,
            difficulty: m.diff,
            estimatedTime: m.time,
            motifType: m.type
        )
    }

    static var allLevels: [Level] {
        (1...15).map { level($0) }
    }
}
