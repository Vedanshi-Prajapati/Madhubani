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
            #expect(level.artisanSteps.count == 3)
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

    @Test @MainActor func canvasEngineSymmetryModes() {
        var engine = CanvasEngine()
        let size = CGSize(width: 200, height: 200)
        engine.config.symmetryOn = true
        engine.config.stabilizerOn = false

        engine.config.symmetryMode = .vertical
        let vert = engine.strokePolylines(from: [CGPoint(x: 40, y: 50), CGPoint(x: 60, y: 80)], canvasSize: size)
        #expect(vert.count == 2)
        #expect(vert[1][0].x == 160)
        #expect(vert[1][1].x == 140)

        engine.config.symmetryMode = .horizontal
        let horiz = engine.strokePolylines(from: [CGPoint(x: 40, y: 50), CGPoint(x: 60, y: 80)], canvasSize: size)
        #expect(horiz.count == 2)
        #expect(horiz[1][0].y == 150)

        engine.config.symmetryMode = .quad
        let quad = engine.strokePolylines(from: [CGPoint(x: 40, y: 50), CGPoint(x: 60, y: 80)], canvasSize: size)
        #expect(quad.count == 4)

        engine.config.symmetryMode = .radial8
        let radial = engine.strokePolylines(from: [CGPoint(x: 40, y: 50), CGPoint(x: 60, y: 80)], canvasSize: size)
        #expect(radial.count == 8)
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

    @Test func floodFillClosedSquareStaysInsideBoundary() {
        let size = CGSize(width: 100, height: 100)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false

        // Draw a closed black square from (25, 25) to (75, 75) on transparent canvas.
        let boundary = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            ctx.cgContext.setStrokeColor(UIColor.black.cgColor)
            ctx.cgContext.setLineWidth(4)
            ctx.cgContext.stroke(CGRect(x: 25, y: 25, width: 50, height: 50))
        }

        let mask = FloodFill.mask(
            boundary: boundary,
            templateBoundary: nil,
            tapPoint: CGPoint(x: 50, y: 50),
            canvasSize: size,
            dilationRadius: 2,
            scale: 1
        )
        #expect(mask != nil)

        guard let filled = mask.map({
            FloodFill.applyFill(mask: $0, fill: .solid, color: .red, size: size, scale: 1)
        }), let cg = filled.cgImage else {
            Issue.record("Expected valid filled image")
            return
        }

        var pixels = [UInt8](repeating: 0, count: 100 * 100 * 4)
        let ctx = CGContext(
            data: &pixels,
            width: 100,
            height: 100,
            bitsPerComponent: 8,
            bytesPerRow: 100 * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        ctx?.draw(cg, in: CGRect(x: 0, y: 0, width: 100, height: 100))

        let centerAlpha = pixels[(50 * 100 + 50) * 4 + 3]
        let outsideAlpha = pixels[(5 * 100 + 5) * 4 + 3]
        #expect(centerAlpha > 100)
        #expect(outsideAlpha == 0)
    }

    @Test func artworkStoreSaveLoadAndDelete() throws {
        let store = ArtworkStore()
        let filename = "unit-test-\(UUID().uuidString).png"
        defer { store.deleteArtworkPNG(filename: filename) }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let sample = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24), format: format).image { ctx in
            UIColor.systemRed.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
        }

        try store.saveArtworkPNG(filename: filename, image: sample)
        let loaded = try store.loadArtworkPNG(filename: filename)
        #expect(loaded.size.width == 24)
        #expect(loaded.size.height == 24)

        store.deleteArtworkPNG(filename: filename)
        #expect(throws: Error.self) {
            _ = try store.loadArtworkPNG(filename: filename)
        }
    }

    @Test @MainActor func progressStoreUnlockAndCompletion() {
        let progress = ProgressStore()
        let db = PersistenceController.shared

        // Snapshot prior state of level 1 & 2 so tests stay clean.
        let prev1 = db.fetchProgress(levelId: 1)
        let prev1Completed = prev1?.isCompleted ?? false
        let prev2 = db.fetchProgress(levelId: 2)
        let prev2Unlocked = prev2?.isUnlocked ?? false
        let prev2Completed = prev2?.isCompleted ?? false

        progress.markUnlocked(levelId: 1)
        #expect(progress.maxUnlockedLevelId() >= 1)

        progress.markCompleted(levelId: 1)
        #expect(progress.allCompletedIds().contains(1))
        #expect(db.fetchProgress(levelId: 2)?.isUnlocked == true)

        // Clamping beyond 15 does not crash or exceed level count.
        progress.markUnlocked(levelId: 99)
        #expect(db.fetchProgress(levelId: 15)?.isUnlocked == true)

        // Restore previous state for levels 1 and 2.
        db.upsertProgress(levelId: 1) { $0.isCompleted = prev1Completed }
        db.upsertProgress(levelId: 2) {
            $0.isUnlocked = prev2Unlocked
            $0.isCompleted = prev2Completed
        }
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
