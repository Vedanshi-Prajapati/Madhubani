import SwiftUI
import UIKit

struct CanvasView: UIViewRepresentable {
    @ObservedObject var store: CanvasStore
    @ObservedObject var transform: CanvasTransform
    var templateImage: UIImage?
    var paperPreviewColor: UIColor = UIColor(hex: 0xFBFCF8)
    var onPencilDoubleTap: (() -> Void)? = nil
    var onTwoFingerUndo: (() -> Void)? = nil
    var onThreeFingerRedo: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(
            store: store,
            transform: transform,
            onPencilDoubleTap: onPencilDoubleTap,
            onTwoFingerUndo: onTwoFingerUndo,
            onThreeFingerRedo: onThreeFingerRedo
        )
    }

    func makeUIView(context: Context) -> CanvasUIView {
        let v = CanvasUIView()
        v.delegate = context.coordinator
        v.paperPreviewColor = paperPreviewColor
        v.isAccessibilityElement = true
        v.accessibilityLabel = "Drawing canvas"
        v.accessibilityHint = "Drag to draw with the selected tool, pinch to zoom, two-finger tap to undo."
        context.coordinator.canvasView = v
        return v
    }

    func updateUIView(_ uiView: CanvasUIView, context: Context) {
        let scale = max(1, uiView.traitCollection.displayScale)
        store.displayScale = scale

        uiView.setLayers(fill: store.fillLayer, ink: store.inkLayer)
        uiView.activeTool = store.config.activeTool
        uiView.strokeColor = store.config.strokeColor
        uiView.strokeWidth = store.config.strokeWidth
        uiView.eraserWidth = store.config.eraserWidth
        uiView.doubleStrokeOn = store.config.doubleStrokeOn
        uiView.doubleStrokeOffset = store.config.doubleStrokeOffset
        uiView.wavyStroke = store.config.wavyStroke
        uiView.stabilizerOn = store.config.stabilizerOn
        uiView.symmetryOn = store.config.symmetryOn
        uiView.symmetryMode = store.config.symmetryMode
        uiView.paperPreviewColor = paperPreviewColor
        uiView.setCanvasTransform(scale: transform.scale, offset: transform.offset)

        context.coordinator.onPencilDoubleTap = onPencilDoubleTap
        context.coordinator.onTwoFingerUndo = onTwoFingerUndo
        context.coordinator.onThreeFingerRedo = onThreeFingerRedo

        let size = uiView.bounds.size
        if size.width > 0 && size.height > 0 && store.inkLayer == nil {
            let img = templateImage
            DispatchQueue.main.async {
                if self.store.inkLayer == nil {
                    self.store.displayScale = scale
                    if let img { self.store.setTemplateBoundary(from: img, canvasSize: size, scale: scale) }
                    self.store.setCanvasSize(size, scale: scale)
                }
            }
        }
    }

    @MainActor
    final class Coordinator: NSObject, CanvasUIViewDelegate {
        let store: CanvasStore
        let transform: CanvasTransform
        weak var canvasView: CanvasUIView?
        var onPencilDoubleTap: (() -> Void)?
        var onTwoFingerUndo: (() -> Void)?
        var onThreeFingerRedo: (() -> Void)?

        init(
            store: CanvasStore,
            transform: CanvasTransform,
            onPencilDoubleTap: (() -> Void)?,
            onTwoFingerUndo: (() -> Void)?,
            onThreeFingerRedo: (() -> Void)?
        ) {
            self.store = store
            self.transform = transform
            self.onPencilDoubleTap = onPencilDoubleTap
            self.onTwoFingerUndo = onTwoFingerUndo
            self.onThreeFingerRedo = onThreeFingerRedo
        }

        func canvasDidStroke(points: [CGPoint], size: CGSize, pressureWidth: CGFloat?) {
            store.applyStroke(points: points, canvasSize: size, pressureWidth: pressureWidth)
        }

        func canvasDidFill(at point: CGPoint, size: CGSize) {
            store.applyFill(at: point, canvasSize: size)
        }

        func canvasDidPinch(scale: CGFloat, anchor: CGPoint) {
            transform.applyPinch(delta: scale, anchor: anchor)
            canvasView?.setCanvasTransform(scale: transform.scale, offset: transform.offset)
        }

        func canvasDidPan(translation: CGSize) {
            transform.applyDrag(translation)
            canvasView?.setCanvasTransform(scale: transform.scale, offset: transform.offset)
        }

        func canvasDidPencilDoubleTap() {
            onPencilDoubleTap?()
        }

        func canvasDidTwoFingerUndo() {
            if let onTwoFingerUndo {
                onTwoFingerUndo()
            } else {
                store.undo()
            }
        }

        func canvasDidThreeFingerRedo() {
            if let onThreeFingerRedo {
                onThreeFingerRedo()
            } else {
                store.redo()
            }
        }
    }
}

@MainActor
protocol CanvasUIViewDelegate: AnyObject {
    func canvasDidStroke(points: [CGPoint], size: CGSize, pressureWidth: CGFloat?)
    func canvasDidFill(at point: CGPoint, size: CGSize)
    func canvasDidPinch(scale: CGFloat, anchor: CGPoint)
    func canvasDidPan(translation: CGSize)
    func canvasDidPencilDoubleTap()
    func canvasDidTwoFingerUndo()
    func canvasDidThreeFingerRedo()
}

final class CanvasUIView: UIView {
    weak var delegate: CanvasUIViewDelegate?
    var activeTool: Tool = .brush
    var strokeColor: UIColor = .black
    var strokeWidth: CGFloat = 3.2
    var eraserWidth: CGFloat = 16.0
    var doubleStrokeOn: Bool = false
    var doubleStrokeOffset: CGFloat = 4.0
    var wavyStroke: Bool = false
    var stabilizerOn: Bool = false
    var paperPreviewColor: UIColor = UIColor(hex: 0xFBFCF8)
    var symmetryOn: Bool = false {
        didSet {
            symmetryGuideLayer.isHidden = !symmetryOn
            updateSymmetryGuidePath()
        }
    }
    var symmetryMode: SymmetryMode = .vertical {
        didSet {
            if symmetryMode != oldValue { updateSymmetryGuidePath() }
        }
    }

    private var strokePoints: [CGPoint] = []
    private var maxPressureWidth: CGFloat? = nil

    private let drawContainer = UIView()
    private let fillLayerView = UIImageView()
    private let inkLayerView  = UIImageView()
    private let liveStrokeLayer = CAShapeLayer()
    private let symmetryGuideLayer = CAShapeLayer()

    private var pinchGesture: UIPinchGestureRecognizer!
    private var panGesture: UIPanGestureRecognizer!
    private var undoTapGesture: UITapGestureRecognizer!
    private var redoTapGesture: UITapGestureRecognizer!
    private var fillTapGesture: UITapGestureRecognizer!

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true

        fillLayerView.contentMode = .scaleToFill
        inkLayerView.contentMode  = .scaleToFill

        addSubview(drawContainer)
        drawContainer.addSubview(fillLayerView)
        drawContainer.addSubview(inkLayerView)

        liveStrokeLayer.fillColor = UIColor.clear.cgColor
        liveStrokeLayer.lineCap = .round
        liveStrokeLayer.lineJoin = .round
        liveStrokeLayer.actions = ["path": NSNull(), "strokeColor": NSNull(), "lineWidth": NSNull()]
        drawContainer.layer.addSublayer(liveStrokeLayer)

        symmetryGuideLayer.strokeColor = UIColor(hex: 0xC15023).withAlphaComponent(0.32).cgColor
        symmetryGuideLayer.lineWidth = 1.0
        symmetryGuideLayer.lineDashPattern = [5, 5]
        symmetryGuideLayer.isHidden = true
        drawContainer.layer.addSublayer(symmetryGuideLayer)

        pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        pinchGesture.delegate = self
        addGestureRecognizer(pinchGesture)

        panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        panGesture.minimumNumberOfTouches = 2
        panGesture.delegate = self
        addGestureRecognizer(panGesture)

        undoTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleUndoTap(_:)))
        undoTapGesture.numberOfTouchesRequired = 2
        undoTapGesture.numberOfTapsRequired = 1
        undoTapGesture.delegate = self
        addGestureRecognizer(undoTapGesture)

        redoTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleRedoTap(_:)))
        redoTapGesture.numberOfTouchesRequired = 3
        redoTapGesture.numberOfTapsRequired = 1
        redoTapGesture.delegate = self
        addGestureRecognizer(redoTapGesture)

        undoTapGesture.require(toFail: pinchGesture)
        undoTapGesture.require(toFail: panGesture)
        redoTapGesture.require(toFail: pinchGesture)
        redoTapGesture.require(toFail: panGesture)

        fillTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleFillTap(_:)))
        fillTapGesture.numberOfTouchesRequired = 1
        fillTapGesture.numberOfTapsRequired = 1
        fillTapGesture.delegate = self
        fillTapGesture.require(toFail: undoTapGesture)
        fillTapGesture.require(toFail: redoTapGesture)
        fillTapGesture.require(toFail: pinchGesture)
        fillTapGesture.require(toFail: panGesture)
        addGestureRecognizer(fillTapGesture)

        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = self
        addInteraction(pencilInteraction)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        drawContainer.bounds = CGRect(origin: .zero, size: bounds.size)
        drawContainer.center = CGPoint(x: bounds.midX, y: bounds.midY)
        fillLayerView.frame = drawContainer.bounds
        inkLayerView.frame  = drawContainer.bounds
        liveStrokeLayer.frame = drawContainer.bounds
        symmetryGuideLayer.frame = drawContainer.bounds
        updateSymmetryGuidePath()
    }

    private func updateSymmetryGuidePath() {
        let guide = UIBezierPath()
        let w = drawContainer.bounds.width
        let h = drawContainer.bounds.height
        guard w > 0, h > 0 else { return }
        let cx = w / 2
        let cy = h / 2
        switch symmetryMode {
        case .vertical:
            guide.move(to: CGPoint(x: cx, y: 0))
            guide.addLine(to: CGPoint(x: cx, y: h))
        case .horizontal:
            guide.move(to: CGPoint(x: 0, y: cy))
            guide.addLine(to: CGPoint(x: w, y: cy))
        case .quad:
            guide.move(to: CGPoint(x: cx, y: 0))
            guide.addLine(to: CGPoint(x: cx, y: h))
            guide.move(to: CGPoint(x: 0, y: cy))
            guide.addLine(to: CGPoint(x: w, y: cy))
        case .radial8:
            let radius = max(w, h) * 0.72
            for i in 0..<4 {
                let angle = CGFloat(i) * (.pi / 4.0)
                guide.move(to: CGPoint(x: cx - cos(angle) * radius, y: cy - sin(angle) * radius))
                guide.addLine(to: CGPoint(x: cx + cos(angle) * radius, y: cy + sin(angle) * radius))
            }
        }
        symmetryGuideLayer.path = guide.cgPath
    }

    func setCanvasTransform(scale: CGFloat, offset: CGSize) {
        drawContainer.transform = CGAffineTransform(translationX: offset.width, y: offset.height)
            .scaledBy(x: scale, y: scale)
    }

    func setLayers(fill: UIImage?, ink: UIImage?) {
        fillLayerView.image = fill
        inkLayerView.image  = ink
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Multi-touch cancels any in-progress single-finger preview so pinch/pan never leaves stray dots.
        if (event?.allTouches?.count ?? touches.count) > 1 {
            strokePoints.removeAll()
            maxPressureWidth = nil
            clearLivePreview()
            return
        }
        guard activeTool == .brush || activeTool == .eraser, let t = touches.first else {
            return
        }
        let p = t.location(in: drawContainer)
        strokePoints = [p]
        maxPressureWidth = pressureAdjustedWidth(for: t)
        updateLivePreview()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if (event?.allTouches?.count ?? touches.count) > 1 {
            strokePoints.removeAll()
            maxPressureWidth = nil
            clearLivePreview()
            return
        }
        guard activeTool == .brush || activeTool == .eraser,
              touches.count == 1,
              let t = touches.first else { return }

        let coalesced = event?.coalescedTouches(for: t) ?? [t]
        for ct in coalesced {
            strokePoints.append(ct.location(in: drawContainer))
            if let pw = pressureAdjustedWidth(for: ct) {
                maxPressureWidth = max(maxPressureWidth ?? pw, pw)
            }
        }
        updateLivePreview()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTool == .brush || activeTool == .eraser, !strokePoints.isEmpty else {
            clearLivePreview()
            strokePoints.removeAll()
            return
        }
        let pts = strokePoints
        let pw = maxPressureWidth
        strokePoints.removeAll()
        maxPressureWidth = nil
        clearLivePreview()
        Haptics.impact(.soft)
        delegate?.canvasDidStroke(points: pts, size: drawContainer.bounds.size, pressureWidth: pw)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        strokePoints.removeAll()
        maxPressureWidth = nil
        clearLivePreview()
    }

    private func pressureAdjustedWidth(for touch: UITouch) -> CGFloat? {
        guard activeTool == .brush, touch.type == .pencil, touch.maximumPossibleForce > 0 else {
            return nil
        }
        let normalized = min(max(touch.force / touch.maximumPossibleForce, 0.1), 1.0)
        // Subtle traditional reed-pen nib range (0.75x to 1.8x base strokeWidth)
        return strokeWidth * (0.75 + normalized * 1.05)
    }

    private func updateLivePreview() {
        guard !strokePoints.isEmpty else {
            clearLivePreview()
            return
        }
        let size = drawContainer.bounds.size
        let midX = size.width / 2
        let path = UIBezierPath()

        var primary = strokePoints
        if symmetryOn {
            let midY = size.height / 2
            switch symmetryMode {
            case .vertical:
                primary = primary.map { abs($0.x - midX) < 6 ? CGPoint(x: midX, y: $0.y) : $0 }
            case .horizontal:
                primary = primary.map { abs($0.y - midY) < 6 ? CGPoint(x: $0.x, y: midY) : $0 }
            case .quad:
                primary = primary.map {
                    CGPoint(
                        x: abs($0.x - midX) < 6 ? midX : $0.x,
                        y: abs($0.y - midY) < 6 ? midY : $0.y
                    )
                }
            case .radial8:
                break
            }
        }
        if stabilizerOn && primary.count > 2 {
            primary = smoothPolyline(primary, alpha: 0.28)
            primary = refineFolkShapePreview(primary)
        }

        let bases: [[CGPoint]] = symmetryOn
            ? symmetryMode.transform(polyline: primary, in: size)
            : [primary]

        var renderSets: [[CGPoint]] = []
        if activeTool == .eraser {
            renderSets = bases
            liveStrokeLayer.strokeColor = UIColor(hex: 0x765331).withAlphaComponent(0.38).cgColor
            liveStrokeLayer.lineWidth = eraserWidth
            liveStrokeLayer.lineDashPattern = [4, 4]
        } else {
            for base in bases {
                if doubleStrokeOn && base.count >= 2 {
                    let (l, r) = offsetPolylines(points: base, offset: doubleStrokeOffset)
                    renderSets.append(wavyStroke ? wavePolyline(l) : l)
                    renderSets.append(wavyStroke ? wavePolyline(r, phaseShift: .pi) : r)
                } else {
                    renderSets.append(wavyStroke ? wavePolyline(base) : base)
                }
            }
            liveStrokeLayer.strokeColor = strokeColor.cgColor
            liveStrokeLayer.lineWidth = maxPressureWidth ?? strokeWidth
            liveStrokeLayer.lineDashPattern = nil
        }

        for pts in renderSets {
            guard let first = pts.first else { continue }
            path.move(to: first)
            if pts.count == 1 {
                path.addLine(to: first)
            } else {
                for p in pts.dropFirst() {
                    path.addLine(to: p)
                }
            }
        }
        liveStrokeLayer.path = path.cgPath
    }

    private func clearLivePreview() {
        liveStrokeLayer.path = nil
    }

    private func smoothPolyline(_ points: [CGPoint], alpha: CGFloat) -> [CGPoint] {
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

    /// Mirrors CanvasEngine's folk-shape refinement so Assist mode snaps straight lines & closed loops live.
    private func refineFolkShapePreview(_ points: [CGPoint]) -> [CGPoint] {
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

    private func wavePolyline(_ pts: [CGPoint], amplitude: CGFloat = 3.2, frequency: CGFloat = 0.24, phaseShift: CGFloat = 0) -> [CGPoint] {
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

    @objc private func handlePinch(_ gr: UIPinchGestureRecognizer) {
        if gr.state == .began {
            strokePoints.removeAll()
            maxPressureWidth = nil
            clearLivePreview()
        }
        if gr.state == .changed || gr.state == .ended {
            let anchor = gr.location(in: self)
            delegate?.canvasDidPinch(scale: gr.scale, anchor: anchor)
            gr.scale = 1.0
        }
    }

    @objc private func handlePan(_ gr: UIPanGestureRecognizer) {
        if gr.state == .began {
            strokePoints.removeAll()
            maxPressureWidth = nil
            clearLivePreview()
        }
        guard gr.numberOfTouches == 2 else { return }
        if gr.state == .changed {
            let t = gr.translation(in: self)
            delegate?.canvasDidPan(translation: CGSize(width: t.x, height: t.y))
            gr.setTranslation(.zero, in: self)
        }
    }

    @objc private func handleFillTap(_ gr: UITapGestureRecognizer) {
        guard gr.state == .ended, activeTool == .bucket || activeTool == .pattern else { return }
        let p = gr.location(in: drawContainer)
        delegate?.canvasDidFill(at: p, size: drawContainer.bounds.size)
    }

    @objc private func handleUndoTap(_ gr: UITapGestureRecognizer) {
        if gr.state == .ended {
            clearLivePreview()
            strokePoints.removeAll()
            delegate?.canvasDidTwoFingerUndo()
        }
    }

    @objc private func handleRedoTap(_ gr: UITapGestureRecognizer) {
        if gr.state == .ended {
            clearLivePreview()
            strokePoints.removeAll()
            delegate?.canvasDidThreeFingerRedo()
        }
    }
}

extension CanvasUIView: UIGestureRecognizerDelegate {
    override func gestureRecognizerShouldBegin(_ gr: UIGestureRecognizer) -> Bool {
        if gr == panGesture {
            return (gr as? UIPanGestureRecognizer)?.numberOfTouches ?? 0 >= 2
        }
        if gr == fillTapGesture {
            return activeTool == .bucket || activeTool == .pattern
        }
        return true
    }

    func gestureRecognizer(
        _ gr: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        return (gr == pinchGesture && other == panGesture) ||
               (gr == panGesture  && other == pinchGesture)
    }
}

extension CanvasUIView: UIPencilInteractionDelegate {
    func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
        switch UIPencilInteraction.preferredTapAction {
        case .switchEraser, .switchPrevious:
            delegate?.canvasDidPencilDoubleTap()
        case .ignore:
            break
        default:
            delegate?.canvasDidPencilDoubleTap()
        }
    }
}

private extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
