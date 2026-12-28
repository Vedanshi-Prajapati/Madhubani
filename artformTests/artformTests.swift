import Testing
import UIKit
import SwiftUI
@testable import artform

struct artformTests {

    @Test func levelDataCountAndMetadata() {
        let levels = LevelData.allLevels
        #expect(levels.count == 15)
        for level in levels {
            #expect(!level.motifTitle.isEmpty)
            #expect(!level.description.isEmpty)
            #expect(!level.heritageNote.isEmpty)
            #expect(level.templateImageName == "l\(level.id)")
            #expect((1...5).contains(level.difficulty))
        }
        #expect(LevelData.level(1).motifTitle == "The Sacred Fish")
        #expect(LevelData.level(4).motifTitle == "The Twin Parrots")
        #expect(LevelData.level(8).motifTitle == "The Sacred Cow")
        #expect(LevelData.level(11).motifTitle == "The Wedding Doli")
    }

    @Test @MainActor func canvasEngineBrushAndEraser() {
        var engine = CanvasEngine()
        let size = CGSize(width: 200, height: 200)
        engine.config.activeTool = .brush
        #expect(!engine.hasArtwork)

        engine.applyStroke(points: [CGPoint(x: 20, y: 20), CGPoint(x: 100, y: 100)], canvasSize: size)
        #expect(engine.inkLayer != nil)
        #expect(engine.canUndo)
        #expect(engine.hasArtwork)

        engine.config.activeTool = .eraser
        engine.config.eraserWidth = 20
        engine.applyStroke(points: [CGPoint(x: 20, y: 20), CGPoint(x: 100, y: 100)], canvasSize: size)
        #expect(engine.canUndo)

        engine.clearAll(canvasSize: size)
        #expect(!engine.hasArtwork)
        engine.undo()
        #expect(engine.hasArtwork)
    }

    @Test @MainActor func canvasEngineSymmetryMirrorsStrokes() {
        var engine = CanvasEngine()
        let size = CGSize(width: 200, height: 200)
        engine.config.symmetryOn = true
        engine.config.stabilizerOn = false

        let polylines = engine.strokePolylines(
            from: [CGPoint(x: 40, y: 50), CGPoint(x: 60, y: 80)],
            canvasSize: size
        )
        #expect(polylines.count == 2)
        #expect(polylines[1][0].x == 160)
        #expect(polylines[1][1].x == 140)
    }

    @Test @MainActor func canvasEngineCapsUndoStack() {
        var engine = CanvasEngine()
        let size = CGSize(width: 120, height: 120)
        for i in 0..<(CanvasEngine.maxUndoDepth + 10) {
            let x = CGFloat(10 + i % 80)
            engine.applyStroke(points: [CGPoint(x: x, y: 20), CGPoint(x: x + 10, y: 50)], canvasSize: size)
        }
        #expect(engine.undoStack.count == CanvasEngine.maxUndoDepth)
    }

    @Test func floodFillTilesAreDistinct() {
        let waves = FloodFill.tileImage(for: .waves, color: .black, scale: 1).pngData()
        let stripes = FloodFill.tileImage(for: .stripes, color: .black, scale: 1).pngData()
        let checks = FloodFill.tileImage(for: .checks, color: .black, scale: 1).pngData()
        let crosshatch = FloodFill.tileImage(for: .crosshatch, color: .black, scale: 1).pngData()
        #expect(waves != nil && stripes != nil && checks != nil && crosshatch != nil)
        #expect(waves != stripes)
        #expect(checks != crosshatch)
    }

    @Test @MainActor func canvasTransformPinchAndReset() {
        let transform = CanvasTransform()
        transform.setContainerSize(CGSize(width: 300, height: 300))
        transform.applyPinch(delta: 2.0, anchor: CGPoint(x: 250, y: 150))
        #expect(transform.scale == 2.0)
        #expect(transform.offset.width <= 0)
        transform.resetToIdentity(animated: false)
        #expect(transform.scale == 1.0)
        #expect(transform.offset == .zero)
    }

    @Test @MainActor func canvasEngineEraseAllResetsHasArtwork() {
        var engine = CanvasEngine()
        let size = CGSize(width: 120, height: 120)
        engine.config.activeTool = .brush
        engine.config.strokeWidth = 6
        engine.applyStroke(points: [CGPoint(x: 60, y: 60), CGPoint(x: 64, y: 60)], canvasSize: size)
        #expect(engine.hasArtwork)

        engine.config.activeTool = .eraser
        engine.config.eraserWidth = 140
        engine.applyStroke(points: [CGPoint(x: 0, y: 60), CGPoint(x: 120, y: 60)], canvasSize: size)
        #expect(!engine.hasArtwork)

        engine.undo()
        #expect(engine.hasArtwork)
    }

    @Test func madhubaniPigmentNamesResolve() {
        #expect(MadhubaniPalettes.name(for: Color(hex: "#C0392B")) == "Sindoor Red")
        #expect(MadhubaniPalettes.name(for: Color(hex: "#1A1009")) == "Kohl Ink")
    }
}
