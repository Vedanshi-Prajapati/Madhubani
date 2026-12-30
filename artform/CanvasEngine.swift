import SwiftUI
import UIKit

enum SymmetryMode: String, CaseIterable, Identifiable {
    case vertical
    case horizontal
    case quad
    case radial8

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vertical:   return "Vertical"
        case .horizontal: return "Horizontal"
        case .quad:       return "Four-Way"
        case .radial8:    return "Mandala (8-Way)"
        }
    }

    var subtitle: String {
        switch self {
        case .vertical:   return "Left & right mirror"
        case .horizontal: return "Top & bottom mirror"
        case .quad:       return "4-quadrant lotus mirror"
        case .radial8:    return "8-point radial symmetry"
        }
    }

    var icon: String {
        switch self {
        case .vertical:   return "arrow.left.and.right.righttriangle.left.righttriangle.right"
        case .horizontal: return "arrow.up.and.down.righttriangle.up.righttriangle.down"
        case .quad:       return "square.grid.2x2"
        case .radial8:    return "sun.max"
        }
    }

    func transform(point: CGPoint, in size: CGSize) -> [CGPoint] {
        let cx = size.width / 2
        let cy = size.height / 2
        switch self {
        case .vertical:
            return [point, CGPoint(x: 2 * cx - point.x, y: point.y)]
        case .horizontal:
            return [point, CGPoint(x: point.x, y: 2 * cy - point.y)]
        case .quad:
            return [
                point,
                CGPoint(x: 2 * cx - point.x, y: point.y),
                CGPoint(x: point.x, y: 2 * cy - point.y),
                CGPoint(x: 2 * cx - point.x, y: 2 * cy - point.y)
            ]
        case .radial8:
            let dx = point.x - cx
            let dy = point.y - cy
            return (0..<8).map { i in
                let angle = CGFloat(i) * (.pi / 4.0)
                let rx = dx * cos(angle) - dy * sin(angle)
                let ry = dx * sin(angle) + dy * cos(angle)
                return CGPoint(x: cx + rx, y: cy + ry)
            }
        }
    }

    func transform(polyline: [CGPoint], in size: CGSize) -> [[CGPoint]] {
        let cx = size.width / 2
        let cy = size.height / 2
        switch self {
        case .vertical:
            return [polyline, polyline.map { CGPoint(x: 2 * cx - $0.x, y: $0.y) }]
        case .horizontal:
            return [polyline, polyline.map { CGPoint(x: $0.x, y: 2 * cy - $0.y) }]
        case .quad:
            return [
                polyline,
                polyline.map { CGPoint(x: 2 * cx - $0.x, y: $0.y) },
                polyline.map { CGPoint(x: $0.x, y: 2 * cy - $0.y) },
                polyline.map { CGPoint(x: 2 * cx - $0.x, y: 2 * cy - $0.y) }
            ]
        case .radial8:
            return (0..<8).map { i in
                let angle = CGFloat(i) * (.pi / 4.0)
                let c = cos(angle), s = sin(angle)
                return polyline.map { p in
                    let dx = p.x - cx
                    let dy = p.y - cy
                    return CGPoint(x: cx + dx * c - dy * s, y: cy + dx * s + dy * c)
                }
            }
        }
    }
}

@MainActor
struct CanvasEngine {
    enum PatternKind: String, CaseIterable {
        case dots, stripes, crosshatch, waves, checks
    }

    struct Config {
        var activeTool: Tool = .brush
        var doubleStrokeOn: Bool = false
        var wavyStroke: Bool = false
        var strokeColor: UIColor = .black
        var strokeWidth: CGFloat = 3.2
        var eraserWidth: CGFloat = 16.0
        var doubleStrokeOffset: CGFloat = 4.0
        var stabilizerOn: Bool = false
        var symmetryOn: Bool = false
        var symmetryMode: SymmetryMode = .vertical
        var gapTolerance: Int = 3
        var dilationRadius: Int = 5
        var boundaryIncludesTemplate: Bool = false
        var fillBelowInk: Bool = true
        var pattern: PatternKind = .dots
        var assistStrength: Double = 0.5
        var snapRadius: CGFloat = 12.0
    }

    struct LayerSnapshot {
        let fill: UIImage?
        let ink: UIImage?
        let hasArtwork: Bool
    }

    static let maxUndoDepth = 25

    var config = Config()

    private(set) var fillLayer: UIImage? = nil
    private(set) var inkLayer: UIImage? = nil
    private(set) var templateBoundaryLayer: UIImage? = nil
    private(set) var hasArtwork: Bool = false

    private(set) var undoStack: [LayerSnapshot] = []
    private(set) var redoStack: [LayerSnapshot] = []

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    mutating func setCanvasSize(_ size: CGSize, scale: CGFloat = 2.0) {
        guard size.width > 0, size.height > 0 else { return }
        if inkLayer == nil {
            inkLayer  = blankImage(size: size, scale: scale)
            fillLayer = blankImage(size: size, scale: scale)
            hasArtwork = false
        }
    }

    /// Sets the template boundary aligned 1:1 with the visible ghost template (no hidden inset).
    mutating func setTemplateBoundary(from template: UIImage?, canvasSize: CGSize, scale: CGFloat = 2.0) {
        guard config.boundaryIncludesTemplate, let template,
              canvasSize.width > 0, canvasSize.height > 0 else {
            templateBoundaryLayer = nil
            return
        }
        let rect = aspectFitRect(imageSize: template.size,
                                 in: CGRect(origin: .zero, size: canvasSize))
        templateBoundaryLayer = render(size: canvasSize, scale: scale) { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))
            template.draw(in: rect, blendMode: .normal, alpha: 1.0)
        }
    }

    func makeSnapshot() -> LayerSnapshot {
        LayerSnapshot(fill: fillLayer, ink: inkLayer, hasArtwork: hasArtwork)
    }

    mutating func pushUndoSnapshot(_ snapshot: LayerSnapshot? = nil) {
        undoStack.append(snapshot ?? makeSnapshot())
        if undoStack.count > Self.maxUndoDepth {
            undoStack.removeFirst(undoStack.count - Self.maxUndoDepth)
        }
        redoStack.removeAll()
    }

    mutating func undo() {
        guard let last = undoStack.popLast() else { return }
        redoStack.append(makeSnapshot())
        fillLayer  = last.fill
        inkLayer   = last.ink
        hasArtwork = last.hasArtwork
    }

    mutating func redo() {
        guard let last = redoStack.popLast() else { return }
        undoStack.append(makeSnapshot())
        fillLayer  = last.fill
        inkLayer   = last.ink
        hasArtwork = last.hasArtwork
    }

    mutating func clearAll(canvasSize: CGSize, scale: CGFloat = 2.0) {
        guard hasArtwork else { return }
        pushUndoSnapshot()
        inkLayer   = blankImage(size: canvasSize, scale: scale)
        fillLayer  = blankImage(size: canvasSize, scale: scale)
        hasArtwork = false
    }

    mutating func setFillLayer(_ image: UIImage?, commitSnapshot: LayerSnapshot? = nil) {
        if let snap = commitSnapshot {
            pushUndoSnapshot(snap)
        }
        fillLayer = image
        if image != nil { hasArtwork = true }
    }

    func renderedComposite(scale: CGFloat = 2.0, backgroundColor: UIColor? = nil) -> UIImage? {
        guard let ink = inkLayer else { return nil }
        let size = ink.size
        guard size.width > 0, size.height > 0 else { return nil }
        return render(size: size, scale: scale) { ctx in
            if let bg = backgroundColor {
                bg.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
            } else {
                UIColor.clear.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
            }
            fillLayer?.draw(in: CGRect(origin: .zero, size: size))
            ink.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    func renderedCompositeUIImage() -> UIImage? { renderedComposite() }

    func prepareFillData(canvasSize: CGSize, scale: CGFloat = 2.0) -> (UIImage, UIImage?, FillStyle, UIColor, Int, UIImage?, LayerSnapshot, Bool, SymmetryMode)? {
        guard let ink = inkLayer else { return nil }

        let fill: FillStyle
        switch (config.activeTool, config.pattern) {
        case (.bucket, _):            fill = .solid
        case (.pattern, .dots):       fill = .dots
        case (.pattern, .stripes):    fill = .stripes
        case (.pattern, .crosshatch): fill = .crosshatch
        case (.pattern, .waves):      fill = .waves
        case (.pattern, .checks):     fill = .checks
        default:                      fill = .solid
        }

        let templateBound = config.boundaryIncludesTemplate ? templateBoundaryLayer : nil
        return (ink, templateBound, fill, config.strokeColor, config.dilationRadius, fillLayer, makeSnapshot(), config.symmetryOn, config.symmetryMode)
    }

    /// Generates stroke paths (including symmetry copies according to the active SymmetryMode).
    func strokePolylines(from points: [CGPoint], canvasSize: CGSize) -> [[CGPoint]] {
        guard !points.isEmpty else { return [] }
        let primary = processed(points: points, canvasSize: canvasSize)
        if config.symmetryOn {
            return config.symmetryMode.transform(polyline: primary, in: canvasSize)
        }
        return [primary]
    }

    /// Computes final rendered sub-paths (handles double-stroke and wavy offsets).
    func renderPaths(from points: [CGPoint], canvasSize: CGSize) -> [[CGPoint]] {
        let bases = strokePolylines(from: points, canvasSize: canvasSize)
        if config.activeTool == .eraser {
            return bases
        }
        var out: [[CGPoint]] = []
        for base in bases {
            switch (config.doubleStrokeOn, config.wavyStroke) {
            case (false, false):
                out.append(base)
            case (false, true):
                out.append(applyWave(to: base))
            case (true, false):
                let (l, r) = offsetPolylines(points: base, offset: config.doubleStrokeOffset)
                out.append(l)
                out.append(r)
            case (true, true):
                let (l, r) = offsetPolylines(points: base, offset: config.doubleStrokeOffset)
                out.append(applyWave(to: l))
                out.append(applyWave(to: r, phaseShift: .pi))
            }
        }
        return out
    }

    mutating func applyStroke(
        points: [CGPoint],
        canvasSize: CGSize,
        scale: CGFloat = 2.0,
        pressureWidth: CGFloat? = nil
    ) {
        guard !points.isEmpty, canvasSize.width > 0, canvasSize.height > 0 else { return }
        if inkLayer == nil {
            setCanvasSize(canvasSize, scale: scale)
        }
        pushUndoSnapshot()

        let normalized = points.count == 1 ? [points[0], points[0]] : points
        let paths = renderPaths(from: normalized, canvasSize: canvasSize)
        let activeWidth = pressureWidth ?? config.strokeWidth

        if config.activeTool == .eraser {
            inkLayer = erasePaths(on: inkLayer, paths: paths, size: canvasSize, scale: scale)
            fillLayer = erasePaths(on: fillLayer, paths: paths, size: canvasSize, scale: scale)
            hasArtwork = Self.hasVisiblePixels(inkLayer) || Self.hasVisiblePixels(fillLayer)
            return
        }

        inkLayer = drawPaths(on: inkLayer, paths: paths, size: canvasSize, scale: scale, width: activeWidth)
        hasArtwork = true
    }

    static func hasVisiblePixels(_ image: UIImage?) -> Bool {
        guard let cg = image?.cgImage else { return false }
        let sampleW = 64
        let sampleH = 64
        var alpha = [UInt8](repeating: 0, count: sampleW * sampleH)
        guard let ctx = CGContext(
            data: &alpha,
            width: sampleW,
            height: sampleH,
            bitsPerComponent: 8,
            bytesPerRow: sampleW,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ) else {
            return true
        }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: sampleW, height: sampleH))
        return alpha.contains { $0 > 10 }
    }

    private func processed(points: [CGPoint], canvasSize: CGSize) -> [CGPoint] {
        var pts = points
        if config.symmetryOn {
            let midX = canvasSize.width / 2
            let midY = canvasSize.height / 2
            switch config.symmetryMode {
            case .vertical:
                pts = pts.map { abs($0.x - midX) < 6 ? CGPoint(x: midX, y: $0.y) : $0 }
            case .horizontal:
                pts = pts.map { abs($0.y - midY) < 6 ? CGPoint(x: $0.x, y: midY) : $0 }
            case .quad:
                pts = pts.map {
                    CGPoint(
                        x: abs($0.x - midX) < 6 ? midX : $0.x,
                        y: abs($0.y - midY) < 6 ? midY : $0.y
                    )
                }
            case .radial8:
                break
            }
        }
        if config.stabilizerOn && pts.count > 2 {
            pts = lowPassSmooth(pts, alpha: 0.28)
            pts = refineFolkShape(pts)
        }
        return pts
    }

    private func erasePaths(on base: UIImage?, paths: [[CGPoint]], size: CGSize, scale: CGFloat) -> UIImage? {
        guard let base else { return nil }
        return render(size: size, scale: scale) { ctx in
            base.draw(in: CGRect(origin: .zero, size: size))
            ctx.setBlendMode(.clear)
            ctx.setLineWidth(config.eraserWidth)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            for pts in paths {
                poly(ctx, pts)
            }
        }
    }

    private func drawPaths(on base: UIImage?, paths: [[CGPoint]], size: CGSize, scale: CGFloat, width: CGFloat) -> UIImage? {
        render(size: size, scale: scale) { ctx in
            base?.draw(in: CGRect(origin: .zero, size: size))
            styleCtx(ctx, width: width)
            for pts in paths {
                poly(ctx, pts)
            }
        }
    }

    private func styleCtx(_ ctx: CGContext, width: CGFloat) {
        ctx.setStrokeColor(config.strokeColor.cgColor)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
    }

    private func poly(_ ctx: CGContext, _ pts: [CGPoint]) {
        guard let first = pts.first else { return }
        ctx.beginPath()
        ctx.move(to: first)
        if pts.count == 1 {
            ctx.addLine(to: first)
        } else {
            pts.dropFirst().forEach { ctx.addLine(to: $0) }
        }
        ctx.strokePath()
    }

    func applyWave(
        to pts: [CGPoint],
        amplitude: CGFloat = 3.2,
        frequency: CGFloat = 0.24,
        phaseShift: CGFloat = 0
    ) -> [CGPoint] {
        guard pts.count >= 2 else { return pts }
        return pts.enumerated().map { (i, p) in
            let t    = CGFloat(i) / CGFloat(max(pts.count - 1, 1))
            let prev = pts[max(i - 1, 0)]
            let next = pts[min(i + 1, pts.count - 1)]
            let dx = next.x - prev.x
            let dy = next.y - prev.y
            let len = max(sqrt(dx * dx + dy * dy), 0.001)
            let wave = amplitude * sin(t * .pi * 2 * frequency * CGFloat(pts.count) + phaseShift)
            return CGPoint(x: p.x + (-dy / len) * wave, y: p.y + (dx / len) * wave)
        }
    }

    private func blankImage(size: CGSize, scale: CGFloat) -> UIImage {
        render(size: size, scale: scale) { ctx in
            UIColor.clear.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }

    private func render(size: CGSize, scale: CGFloat, _ draw: (CGContext) -> Void) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = max(1, scale)
        fmt.opaque = false
        return UIGraphicsImageRenderer(size: size, format: fmt).image { draw($0.cgContext) }
    }

    private func aspectFitRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        let ar = imageSize.width / max(imageSize.height, 1)
        let br = bounds.width   / max(bounds.height, 1)
        if ar > br {
            let w = bounds.width, h = w / ar
            return CGRect(x: bounds.minX, y: bounds.midY - h / 2, width: w, height: h)
        } else {
            let h = bounds.height, w = h * ar
            return CGRect(x: bounds.midX - w / 2, y: bounds.minY, width: w, height: h)
        }
    }

    private func lowPassSmooth(_ points: [CGPoint], alpha: CGFloat) -> [CGPoint] {
        guard points.count > 2 else { return points }
        var out = [points[0]]
        var prev = points[0]
        for p in points.dropFirst() {
            let np = CGPoint(x: prev.x + alpha * (p.x - prev.x),
                             y: prev.y + alpha * (p.y - prev.y))
            out.append(np)
            prev = np
        }
        return out
    }

    /// Refines rough closed loops into smooth ellipses/circles and near-straight strokes into crisp lines.
    private func refineFolkShape(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count >= 4, let first = points.first, let last = points.last else { return points }

        let xs = points.map(\.x), ys = points.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return points }
        let width = maxX - minX, height = maxY - minY
        let diag = hypot(width, height)
        let closeDist = hypot(last.x - first.x, last.y - first.y)

        if points.count >= 12, diag > 20, closeDist < max(24, diag * 0.22) {
            let cx = (minX + maxX) / 2, cy = (minY + maxY) / 2
            let rx = width / 2, ry = height / 2
            let steps = 48
            return (0...steps).map { i in
                let angle = CGFloat(i) / CGFloat(steps) * .pi * 2
                return CGPoint(x: cx + cos(angle) * rx, y: cy + sin(angle) * ry)
            }
        }

        let lineLen = hypot(last.x - first.x, last.y - first.y)
        if lineLen > 24 {
            let maxDev = points.map { p -> CGFloat in
                let num = abs((last.y - first.y) * p.x - (last.x - first.x) * p.y + last.x * first.y - last.y * first.x)
                return num / lineLen
            }.max() ?? 0
            if maxDev < 8 {
                return [first, last]
            }
        }

        return points
    }

    private func offsetPolylines(points: [CGPoint], offset: CGFloat) -> ([CGPoint], [CGPoint]) {
        guard points.count >= 2 else { return (points, points) }
        var left: [CGPoint] = [], right: [CGPoint] = []
        for i in 0..<points.count {
            let prev = points[max(i - 1, 0)]
            let next = points[min(i + 1, points.count - 1)]
            let dx = next.x - prev.x
            let dy = next.y - prev.y
            let len = max(sqrt(dx * dx + dy * dy), 0.001)
            let nx = -dy / len, ny = dx / len
            left.append(CGPoint(x:  points[i].x + nx * offset, y: points[i].y + ny * offset))
            right.append(CGPoint(x: points[i].x - nx * offset, y: points[i].y - ny * offset))
        }
        return (left, right)
    }
}
