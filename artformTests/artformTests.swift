import Testing
import UIKit
@testable import artform

struct artformTests {

    @Test func levelDataCountAndMetadata() {
        let levels = LevelData.allLevels
        #expect(levels.count == 15)
        let level5 = LevelData.level(5)
        #expect(level5.title == "Level 5")
        #expect(level5.motifTitle == "The Sturdy Elephant")
        #expect(level5.difficulty == 3)
    }

    @Test @MainActor func canvasEngineBrushAndEraser() {
        var engine = CanvasEngine()
        let size = CGSize(width: 200, height: 200)
        engine.config.activeTool = .brush
        engine.applyStroke(points: [CGPoint(x: 20, y: 20), CGPoint(x: 100, y: 100)], canvasSize: size)
        #expect(engine.inkLayer != nil)
        #expect(engine.canUndo)

        engine.config.activeTool = .eraser
        engine.config.eraserWidth = 20
        engine.applyStroke(points: [CGPoint(x: 20, y: 20), CGPoint(x: 100, y: 100)], canvasSize: size)
        #expect(engine.canUndo)
    }
}
