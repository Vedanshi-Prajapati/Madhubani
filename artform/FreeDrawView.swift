import SwiftUI
import UIKit

struct FreeDrawView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.selectAppTab) private var selectAppTab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var store     = CanvasStore()
    @StateObject private var transform = CanvasTransform()
    @State private var tool: Tool = .brush
    @State private var previousDrawTool: Tool = .brush
    @State private var brushStroke: BrushStroke = .single
    @State private var assistOn = false
    @State private var symmetryOn = false
    @State private var symmetryMode: SymmetryMode = .vertical
    @State private var selectedColor: Color = MTheme.ink
    @State private var fillPattern: FillPattern = .dots
    @State private var startTime = Date()
    @State private var selectedTab: DrawTab = .draw
    @State private var zoomScale: CGFloat = 1.0
    @State private var toastText: String?
    @State private var toastShowGalleryAction = false
    @State private var toastWorkItem: DispatchWorkItem?
    @State private var showClearConfirm = false
    @State private var toolbarMenuOpen = false
    @State private var isSaving = false

    private var activeToolBinding: Binding<DrawTool> {
        Binding(
            get: {
                switch tool {
                case .brush:   return .brush
                case .eraser:  return .eraser
                case .bucket:  return .bucket
                case .pattern: return .pattern
                }
            },
            set: { dt in
                let mapped: Tool
                switch dt {
                case .brush:   mapped = .brush
                case .bucket:  mapped = .bucket
                case .pattern: mapped = .pattern
                case .eraser:  mapped = .eraser
                }
                if mapped != .eraser { previousDrawTool = mapped }
                tool = mapped
            }
        )
    }

    private var fillPatternBinding: Binding<FillPattern> {
        Binding(
            get: { fillPattern },
            set: { newValue in
                fillPattern = newValue
                store.config.pattern = CanvasEngine.PatternKind(rawValue: newValue.rawValue) ?? .dots
            }
        )
    }

    var body: some View {
        ZStack {
            ParchmentBackground()

            VStack(spacing: 10) {
                headerBar
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                GeometryReader { geo in
                    let isWide = geo.size.width > geo.size.height * 1.15 && geo.size.width >= 600
                    if isWide {
                        HStack(spacing: 20) {
                            canvasCard
                                .frame(maxWidth: min(geo.size.height - 88, geo.size.width * 0.56))
                                .aspectRatio(1.0, contentMode: .fit)

                            VStack(spacing: 18) {
                                drawTabBar
                                zoomHUD
                                Spacer()
                                Color.clear.frame(height: 56)
                            }
                            .frame(maxWidth: 400)
                            .padding(.top, 12)
                            .padding(.bottom, MTheme.floatingTabBarClearance)
                        }
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        VStack(spacing: 12) {
                            drawTabBar
                                .padding(.horizontal, 20)

                            zoomHUD

                            Spacer(minLength: 0)

                            canvasCard
                                .aspectRatio(1.0, contentMode: .fit)
                                .padding(.horizontal, 16)

                            Spacer(minLength: 0)

                            Color.clear
                                .frame(height: 56)
                                .padding(.bottom, MTheme.floatingTabBarClearance)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .overlay(alignment: .top) {
                    if let text = toastText {
                        HStack(spacing: 12) {
                            Text(text)
                                .font(MTheme.fraunces(size: 14, weight: .medium, relativeTo: .subheadline))
                                .foregroundColor(MTheme.onAccent)
                            if toastShowGalleryAction {
                                Button("View") {
                                    toastWorkItem?.cancel()
                                    toastText = nil
                                    SoundFX.playTap()
                                    selectAppTab(1)
                                }
                                .font(MTheme.fraunces(size: 13, weight: .semibold, relativeTo: .subheadline))
                                .foregroundColor(MTheme.onAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.white.opacity(0.22)))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(MTheme.accent))
                        .shadow(color: Color.black.opacity(0.16), radius: 6, x: 0, y: 3)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }

            if toolbarMenuOpen {
                Color.clear
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { toolbarMenuOpen = false }
            }

            GeometryReader { geo in
                let isWide = geo.size.width > geo.size.height * 1.15 && geo.size.width >= 600
                VStack {
                    Spacer()
                    HStack {
                        if isWide { Spacer() }
                        toolbarView
                            .frame(maxWidth: isWide ? 400 : .infinity)
                            .padding(.horizontal, isWide ? 20 : 16)
                            .padding(.bottom, MTheme.floatingTabBarClearance)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear { configureEngine() }
        .onReceive(store.fillDidFinish) { didFill in
            if didFill {
                Haptics.impact(.soft)
            } else {
                Haptics.notification(.warning)
                showToast("Tap inside an open area to fill")
            }
        }
        .onChange(of: tool) { _, newTool in
            store.config.activeTool = newTool
            app.lastToolRaw = newTool.rawValue
        }
        .onChange(of: brushStroke) { _, _ in applyBrushStroke() }
        .onChange(of: assistOn) { _, val in store.config.stabilizerOn = val }
        .onChange(of: symmetryOn) { _, val in store.config.symmetryOn = val }
        .onChange(of: symmetryMode) { _, val in store.config.symmetryMode = val }
        .onChange(of: selectedColor) { _, val in
            store.config.strokeColor = UIColor(val)
            app.lastColorHex = "#\(val.rgbHexKey())"
        }
        .confirmationDialog("Clear canvas?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Clear", role: .destructive) {
                Haptics.notification(.warning)
                store.clearAll()
                startTime = Date()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can undo this immediately if you change your mind.")
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            Text("Create")
                .font(MTheme.fraunces(size: 32, weight: .bold, relativeTo: .largeTitle))
                .foregroundColor(MTheme.textPrimary)

            Spacer()

            SoundToggleButton()
                .environmentObject(app)

            Button {
                saveDrawing()
            } label: {
                Text("Save")
                    .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .headline))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .foregroundColor(MTheme.onAccent)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 44)
                    .background(
                        Capsule()
                            .fill(store.hasArtwork ? MTheme.accent : MTheme.accent.opacity(0.45))
                    )
            }
            .buttonStyle(.plain)
            .disabled(!store.hasArtwork || isSaving)
            .accessibilityLabel("Save artwork to Gallery")
            .accessibilityHint(store.hasArtwork ? "" : "Draw on the canvas first to save")
        }
    }

    private var canvasCard: some View {
        GeometryReader { geo in
            let side = max(1.0, min(geo.size.width, geo.size.height))
            ZStack {
                RoundedRectangle(cornerRadius: MTheme.radiusCard)
                    .fill(MTheme.artworkCanvas)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)

                CanvasView(
                    store: store,
                    transform: transform,
                    templateImage: nil,
                    paperPreviewColor: UIColor(hex: 0xFBFCF8),
                    onPencilDoubleTap: togglePencilEraser,
                    onTwoFingerUndo: {
                        guard store.canUndo else { return }
                        Haptics.selection()
                        store.undo()
                        showToast("Undo")
                    },
                    onThreeFingerRedo: {
                        guard store.canRedo else { return }
                        Haptics.selection()
                        store.redo()
                        showToast("Redo")
                    }
                )
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: MTheme.radiusCard))
                .overlay(RoundedRectangle(cornerRadius: MTheme.radiusCard).strokeBorder(MTheme.surfaceFrame.opacity(0.8), lineWidth: 1))

                if store.isFilling {
                    ProgressView()
                        .tint(MTheme.accent)
                        .padding(12)
                        .background(Circle().fill(MTheme.paper.opacity(0.9)))
                        .shadow(color: Color.black.opacity(0.1), radius: 6, x: 0, y: 2)
                }
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2.0, y: geo.size.height / 2.0)
            .onAppear { transform.setContainerSize(CGSize(width: side, height: side)) }
            .onChange(of: geo.size) { _, newSize in
                let nextSide = max(1.0, min(newSize.width, newSize.height))
                transform.setContainerSize(CGSize(width: nextSide, height: nextSide))
            }
        }
    }

    private var toolbarView: some View {
        FloatingToolbar(
            activeTool: activeToolBinding,
            brushStroke: $brushStroke,
            fillPattern: fillPatternBinding,
            canUndo: store.canUndo,
            canRedo: store.canRedo,
            onUndo: {
                store.undo()
            },
            onRedo: {
                store.redo()
            },
            selectedColor: $selectedColor,
            onEraserSizeChange: { store.config.eraserWidth = $0 },
            symmetryOn: symmetryOn,
            symmetryMode: symmetryMode,
            onToggleSymmetry: {
                symmetryOn.toggle()
                Haptics.selection()
                showToast(symmetryOn ? "\(symmetryMode.label) On" : "Symmetry Off")
            },
            onSelectSymmetryMode: { mode in
                symmetryMode = mode
                symmetryOn = true
                showToast("\(mode.label) Symmetry")
            },
            canClear: store.hasArtwork,
            onClear: { showClearConfirm = true },
            isMenuOpen: $toolbarMenuOpen
        )
    }

    private var zoomHUD: some View {
        ZoomHUD(transform: transform, zoomScale: $zoomScale)
    }

    private var drawTabBar: some View {
        HStack(spacing: 0) {
            ForEach(DrawTab.allCases, id: \.self) { tab in
                DrawTabButton(tab: tab, isSelected: selectedTab == tab) {
                    let update = {
                        selectedTab = tab
                        applyTab(tab)
                    }
                    if reduceMotion { update() }
                    else { withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { update() } }
                }
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(MTheme.paper)
                .overlay(Capsule().strokeBorder(MTheme.border.opacity(0.45), lineWidth: 1))
        )
    }

    private func togglePencilEraser() {
        Haptics.impact(.light)
        if tool == .eraser {
            tool = previousDrawTool
        } else {
            previousDrawTool = tool
            tool = .eraser
        }
    }

    private func saveDrawing() {
        guard !isSaving, store.hasArtwork,
              let img = store.renderedComposite(backgroundColor: UIColor(hex: 0xFBFCF8)) else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        let dur = Int(Date().timeIntervalSince(startTime))
        let pngName = "\(UUID().uuidString).png"
        let art = Artwork(
            id: UUID(),
            title: "Free Draw",
            createdAt: .now,
            durationSeconds: max(0, dur),
            source: .freeDraw,
            levelId: nil,
            pngFilename: pngName
        )
        guard app.addArtwork(art, image: img) != nil else {
            Haptics.notification(.error)
            return
        }
        startTime = Date()
        SoundFX.playSave()
        showToast("Saved to Gallery", showGalleryAction: true)
    }

    private func showToast(_ text: String, showGalleryAction: Bool = false) {
        toastWorkItem?.cancel()
        toastShowGalleryAction = showGalleryAction
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            toastText = text
        }
        let item = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.25)) {
                toastText = nil
                toastShowGalleryAction = false
            }
        }
        toastWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + (showGalleryAction ? 2.6 : 1.4), execute: item)
    }

    private func configureEngine() {
        startTime = Date()
        if let savedTool = Tool(rawValue: app.lastToolRaw) {
            tool = savedTool
            if savedTool != .eraser { previousDrawTool = savedTool }
        }
        selectedColor = Color(hex: app.lastColorHex)

        store.config.gapTolerance = 3
        store.config.boundaryIncludesTemplate = false
        store.config.fillBelowInk = true
        store.config.stabilizerOn = assistOn
        store.config.symmetryOn = symmetryOn
        store.config.doubleStrokeOn = false
        store.config.wavyStroke = false
        store.config.activeTool = tool
        store.config.strokeColor = UIColor(selectedColor)
        store.config.pattern = .dots
    }

    private func applyBrushStroke() {
        switch brushStroke {
        case .single:     store.config.doubleStrokeOn = false; store.config.wavyStroke = false
        case .double_:    store.config.doubleStrokeOn = true;  store.config.wavyStroke = false
        case .singleWavy: store.config.doubleStrokeOn = false; store.config.wavyStroke = true
        case .doubleWavy: store.config.doubleStrokeOn = true;  store.config.wavyStroke = true
        }
    }

    private func applyTab(_ tab: DrawTab) {
        switch tab {
        case .draw:
            assistOn = false
            symmetryOn = false
        case .assist:
            assistOn = true
            symmetryOn = true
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

#Preview("Create — Light") {
    NavigationStack {
        FreeDrawView()
            .environmentObject(AppState())
    }
    .preferredColorScheme(.light)
}

#Preview("Create — Dark") {
    NavigationStack {
        FreeDrawView()
            .environmentObject(AppState())
    }
    .preferredColorScheme(.dark)
}
