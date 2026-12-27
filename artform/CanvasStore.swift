import SwiftUI
import Combine
import UIKit

@MainActor
final class CanvasStore: ObservableObject {
    @Published private(set) var engine = CanvasEngine()
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false
    @Published private(set) var hasArtwork = false

    let strokeDidFinish = PassthroughSubject<UIImage?, Never>()
    let fillDidFinish   = PassthroughSubject<Bool, Never>()

    var displayScale: CGFloat = 2.0
    private(set) var lastCanvasSize: CGSize = .zero
    private var fillInProgress = false

    init() {
        $engine
            .map { $0.canUndo }
            .removeDuplicates()
            .assign(to: &$canUndo)

        $engine
            .map { $0.canRedo }
            .removeDuplicates()
            .assign(to: &$canRedo)

        $engine
            .map { $0.hasArtwork }
            .removeDuplicates()
            .assign(to: &$hasArtwork)
    }

    var config: CanvasEngine.Config {
        get { engine.config }
        set {
            engine.config = newValue
            objectWillChange.send()
        }
    }

    func setCanvasSize(_ size: CGSize, scale: CGFloat? = nil) {
        if let scale, scale > 0 { displayScale = scale }
        lastCanvasSize = size
        engine.setCanvasSize(size, scale: displayScale)
        objectWillChange.send()
    }

    func setTemplateBoundary(from image: UIImage?, canvasSize: CGSize, scale: CGFloat? = nil) {
        if let scale, scale > 0 { displayScale = scale }
        lastCanvasSize = canvasSize
        engine.setTemplateBoundary(from: image, canvasSize: canvasSize, scale: displayScale)
        objectWillChange.send()
    }

    func applyStroke(points: [CGPoint], canvasSize: CGSize, pressureWidth: CGFloat? = nil) {
        lastCanvasSize = canvasSize
        engine.applyStroke(points: points, canvasSize: canvasSize, scale: displayScale, pressureWidth: pressureWidth)
        objectWillChange.send()
        strokeDidFinish.send(engine.renderedComposite(scale: displayScale))
    }

    func applyFill(at point: CGPoint, canvasSize: CGSize) {
        guard !fillInProgress, canvasSize.width > 0, canvasSize.height > 0 else { return }
        guard let data = engine.prepareFillData(canvasSize: canvasSize, scale: displayScale) else { return }
        fillInProgress = true

        let (inkBoundary, templateBoundary, fill, color, dilRadius, currentFill, preSnapshot) = data
        let scale = displayScale

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let mask = FloodFill.mask(
                boundary: inkBoundary,
                templateBoundary: templateBoundary,
                tapPoint: point,
                canvasSize: canvasSize,
                dilationRadius: dilRadius,
                scale: scale
            ) else {
                DispatchQueue.main.async {
                    self?.fillInProgress = false
                    self?.fillDidFinish.send(false)
                }
                return
            }
            let filled = FloodFill.applyFill(mask: mask, fill: fill, color: color, size: canvasSize, scale: scale)
            let merged = FloodFill.merge(currentFill, with: filled, size: canvasSize, scale: scale)
            DispatchQueue.main.async {
                self?.engine.setFillLayer(merged, commitSnapshot: preSnapshot)
                self?.fillInProgress = false
                self?.objectWillChange.send()
                self?.fillDidFinish.send(true)
            }
        }
    }

    func undo() {
        engine.undo()
        objectWillChange.send()
    }

    func redo() {
        engine.redo()
        objectWillChange.send()
    }

    func clearAll(canvasSize: CGSize? = nil) {
        let size = canvasSize ?? lastCanvasSize
        guard size.width > 0, size.height > 0 else { return }
        engine.clearAll(canvasSize: size, scale: displayScale)
        objectWillChange.send()
    }

    var fillLayer: UIImage? { engine.fillLayer }
    var inkLayer:  UIImage? { engine.inkLayer  }

    func renderedComposite(backgroundColor: UIColor? = nil) -> UIImage? {
        engine.renderedComposite(scale: displayScale, backgroundColor: backgroundColor)
    }
}
