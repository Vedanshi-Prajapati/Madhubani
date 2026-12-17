import SwiftUI
import UIKit

struct DrawScreen: View {
    let templateImageName: String
    let levelId: Int

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @StateObject private var store     = CanvasStore()
    @StateObject private var transform = CanvasTransform()
    @State private var tool: Tool = .brush
    @State private var selectedColor: Color = MTheme.ink
    @State private var brushStroke: BrushStroke = .single
    @State private var fillPattern: FillPattern = .dots
    @State private var assistOn = true
    @State private var symmetryOn = true
    @State private var selectedTab: DrawTab = .draw
    @State private var templateExpanded = false
    @State private var completePressed = false
    @State private var backPressed = false
    @State private var showCompletionSheet = false
    @State private var startTime = Date()
    @State private var isLevelLoading = true
    @State private var zoomScale: CGFloat = 1.0

    private var canUndo: Bool { store.canUndo }
    private var canRedo: Bool { store.canRedo }

    var body: some View {
        ZStack {
            Image("backg").resizable().ignoresSafeArea()
            VStack(spacing: 12) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                drawTabBar

                HStack {
                    Spacer()
                    zoomHUD
                    Spacer()
                }
                .padding(.horizontal, 24)

                canvasArea
                    .aspectRatio(1.0, contentMode: .fit)

                Spacer(minLength: 0)

                bottomArea
                    .padding(.bottom, 100)
            }
            if templateExpanded {
                templateExpandedOverlay
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            startTime = Date()
            configureEngine()
        }
        .fullScreenCover(isPresented: $isLevelLoading) {
            LevelLoadingView {
                isLevelLoading = false
            }
        }
        .onChange(of: tool) { store.config.activeTool = tool }
        .onChange(of: brushStroke) { applyBrushStroke() }
        .onChange(of: fillPattern) {
            switch fillPattern {
            case .dots: store.config.pattern = .dots
            case .stripes: store.config.pattern = .stripes
            case .crosshatch: store.config.pattern = .crosshatch
            case .waves, .checks: store.config.pattern = .dots
            }
        }
        .onChange(of: assistOn) { store.config.stabilizerOn = assistOn }
        .onChange(of: symmetryOn) { store.config.symmetryOn = symmetryOn }
        .onChange(of: selectedColor) { store.config.strokeColor = UIColor(selectedColor) }
        .fullScreenCover(isPresented: $showCompletionSheet) {
            LevelCompleteSheet(levelId: levelId) {
                dismiss()
            }
            .environmentObject(app)
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            PressableButton(isPressed: $backPressed, action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color(hex: "#FFF7E7"))
                            .shadow(color: MTheme.ink.opacity(0.08), radius: 4, x: 0, y: 2)
                            .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
                    )
                    .scaleEffect(backPressed ? 0.94 : 1.0)
            }
            Spacer()
            templateThumbnail
            Spacer()
            PressableButton(isPressed: $completePressed, action: { handleComplete() }) {
                Text("Complete")
                    .font(.custom("Fraunces", size: 16))
                    .fontWeight(.semibold)
                    .foregroundColor(Color(hex: "#F9F6F0"))
                    .frame(width: 106, height: 44)
                    .background(
                        Capsule()
                            .fill(MTheme.accent)
                            .shadow(color: MTheme.accent.opacity(0.3), radius: 6, x: 0, y: 3)
                    )
                    .scaleEffect(completePressed ? 0.94 : 1.0)
            }
        }
    }

    private var templateThumbnail: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                templateExpanded = true
            }
        } label: {
            ZStack {
                Circle()
                    .fill(Color(hex: "#FFF7E7"))
                    .frame(width: 44, height: 44)
                    .shadow(color: MTheme.ink.opacity(0.08), radius: 4, x: 0, y: 2)
                    .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
                Image(templateImageName)
                    .resizable()
                    .scaledToFit()
                    .padding(6)
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("View template")
    }

    private var templateExpandedOverlay: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        templateExpanded = false
                    }
                }
            VStack(spacing: 16) {
                Image(templateImageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 300, maxHeight: 300)
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 22)
                            .fill(MTheme.paper)
                            .shadow(color: MTheme.ink.opacity(0.25), radius: 24, x: 0, y: 8)
                            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(MTheme.border, lineWidth: 1))
                    )
                Text("Level \(levelId)")
                    .font(.custom("Fraunces", size: 16))
                    .foregroundColor(MTheme.paper.opacity(0.8))
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        templateExpanded = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(MTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(MTheme.paper))
                }
            }
            .transition(.scale(scale: 0.88).combined(with: .opacity))
        }
    }

    private var canvasArea: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(hex: "#FBFCF8"))
                .padding(.horizontal, 20)
                .shadow(color: MTheme.ink.opacity(0.08), radius: 8, x: 0, y: 2)
            GeometryReader { geo in
                let rawW = geo.size.width
                let rawH = geo.size.height
                let w = (rawW.isNaN || rawW.isInfinite) ? 400.0 : rawW
                let h = (rawH.isNaN || rawH.isInfinite) ? 400.0 : rawH
                let side = max(1.0, min(w - 32.0, h))
                
                ZStack {
                    Image(templateImageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: side, height: side)
                        .opacity(0.20)
                        .scaleEffect(transform.scale)
                        .offset(x: transform.offset.width, y: transform.offset.height)
                    
                    CanvasView(store: store, transform: transform, templateImage: UIImage(named: templateImageName))
                        .frame(width: side, height: side)
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .position(x: w / 2.0, y: h / 2.0)
                .onAppear { transform.setContainerSize(CGSize(width: side, height: side)) }
                .onChange(of: geo.size) { oldSize, newSize in transform.setContainerSize(CGSize(width: side, height: side)) }
            }
            .padding(.horizontal, 16)
        }
    }

    private var zoomHUD: some View {
        HStack(spacing: 12) {
            Button {
                let next = max(transform.scale - 0.25, 0.75)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { transform.setScale(next) }
                zoomScale = transform.scale
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Text(String(format: "%.1f", transform.scale))
                .font(.custom("Fraunces", size: 20))
                .foregroundColor(Color(hex: "#1A1009"))
                .frame(minWidth: 36)
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { transform.resetToIdentity() }
                    zoomScale = 1.0
                }

            Button {
                let next = min(transform.scale + 0.25, 5.0)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { transform.setScale(next) }
                zoomScale = transform.scale
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Slider(value: Binding(
                get: { transform.scale },
                set: { newVal in
                    transform.setScale(newVal)
                    zoomScale = newVal
                }
            ), in: 0.75...3.0)
            .tint(MTheme.accent)
            .frame(width: 140)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Color(hex: "#FFF7E7"))
                .overlay(Capsule().strokeBorder(Color(hex: "#E4D4BA"), lineWidth: 1))
                .shadow(color: MTheme.ink.opacity(0.06), radius: 4, x: 0, y: 2)
        )
    }

    private var bottomArea: some View {
        VStack(spacing: 0) {
            FloatingToolbar(
                activeTool: Binding(
                    get: {
                        switch tool {
                        case .brush:   return DrawTool.brush
                        case .eraser:  return DrawTool.eraser
                        case .bucket:  return DrawTool.bucket
                        case .pattern: return DrawTool.pattern
                        }
                    },
                    set: { dt in
                        switch dt {
                        case .brush:   tool = .brush
                        case .bucket:  tool = .bucket
                        case .pattern: tool = .pattern
                        case .eraser:  tool = .eraser
                        }
                    }
                ),
                brushStroke: $brushStroke,
                fillPattern: $fillPattern,
                canUndo: Binding(get: { canUndo }, set: { _ in }),
                canRedo: Binding(get: { canRedo }, set: { _ in }),
                onUndo: { store.undo() },
                onRedo: { store.redo() },
                selectedColor: $selectedColor,
                onEraserSizeChange: { store.config.eraserWidth = $0 }
            )
            .padding(.top, 12)
            .padding(.horizontal, 16)
        }
    }

    private var drawTabBar: some View {
        HStack(spacing: 0) {
            ForEach(DrawTab.allCases, id: \.self) { tab in
                DrawTabButton(tab: tab, isSelected: selectedTab == tab) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        selectedTab = tab
                        applyTab(tab)
                    }
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(MTheme.paper)
                .overlay(Capsule().strokeBorder(MTheme.border.opacity(0.4), lineWidth: 1))
                .padding(.horizontal, 20)
        )
    }

    private func handleComplete() {
        let dur = Int(Date().timeIntervalSince(startTime))
        guard let img = store.renderedComposite() else { return }
        let pngName = "\(UUID().uuidString).png"
        let art = Artwork(
            id: UUID(),
            title: "Level \(levelId)",
            createdAt: .now,
            durationSeconds: dur,
            source: .level,
            levelId: levelId,
            pngFilename: pngName
        )
        app.addArtwork(art, image: img)
        app.completedLevels.insert(levelId)
        if levelId >= app.unlockedLevel {
            app.unlockedLevel = levelId + 1
        }
        showCompletionSheet = true
    }

    private func applyTab(_ tab: DrawTab) {
        switch tab {
        case .draw:
            assistOn = false
            symmetryOn = false
        case .assist:
            assistOn = true
            symmetryOn = false
        }
    }

    private func applyBrushStroke() {
        switch brushStroke {
        case .single:
            store.config.doubleStrokeOn = false
            store.config.wavyStroke = false
        case .double_:
            store.config.doubleStrokeOn = true
            store.config.wavyStroke = false
        case .singleWavy:
            store.config.doubleStrokeOn = false
            store.config.wavyStroke = true
        case .doubleWavy:
            store.config.doubleStrokeOn = true
            store.config.wavyStroke = true
        }
    }

    private func configureEngine() {
        store.config.gapTolerance = 3
        store.config.boundaryIncludesTemplate = true
        store.config.fillBelowInk = true
        store.config.stabilizerOn = assistOn
        store.config.symmetryOn = symmetryOn
        store.config.doubleStrokeOn = false
        store.config.wavyStroke = false
        store.config.activeTool = tool
        store.config.strokeColor = UIColor(selectedColor)
        store.config.pattern = .dots
    }
}

struct LevelCompleteSheet: View {
    @EnvironmentObject private var app: AppState
    let levelId: Int
    let onDismiss: () -> Void
    @State private var reflectionNote: String = ""

    var body: some View {
        ZStack {
            Image("backg")
                .resizable()
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Completed")
                    .font(.custom("Fraunces", size: 37))
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "#C15023"))

                VStack(spacing: 8) {
                    Text("Level \(levelId)")
                        .font(.custom("Fraunces", size: 24))
                        .fontWeight(.bold)
                        .foregroundColor(Color(hex: "#72200A"))
                    Text(LevelData.level(levelId).motifTitle)
                        .font(.custom("Fraunces", size: 22))
                        .foregroundColor(Color(hex: "#72200A"))
                }

                if let latest = app.artworks.first,
                   let img = try? app.store.loadArtworkPNG(filename: latest.pngFilename) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 260, maxHeight: 260)
                        .background(Color(hex: "#FBFCF8"))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 8)
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                }

                HStack {
                    TextField("Write your thoughts about your artwork…", text: $reflectionNote)
                        .font(.custom("Fraunces", size: 13))
                        .foregroundColor(Color(hex: "#665C4B"))
                    Image(systemName: "pencil")
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: "#665C4B"))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 16)
                .background(Color(hex: "#FBFCF8"))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1)
                )

                Button(action: onDismiss) {
                    Text("NEXT LEVEL")
                        .font(.custom("Fraunces", size: 14))
                        .fontWeight(.bold)
                        .tracking(1)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color(hex: "#C15023"))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(Color.black.opacity(0.3), lineWidth: 2)
                        )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
        }
    }
}
