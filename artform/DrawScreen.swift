import SwiftUI
import UIKit

struct DrawScreen: View {
    let templateImageName: String
    let levelId: Int

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openNextLevel) private var openNextLevel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var store     = CanvasStore()
    @StateObject private var transform = CanvasTransform()
    @State private var tool: Tool = .brush
    @State private var previousDrawTool: Tool = .brush
    @State private var selectedColor: Color = MTheme.ink
    @State private var brushStroke: BrushStroke = .single
    @State private var fillPattern: FillPattern = .dots
    @State private var assistOn = false
    @State private var symmetryOn = false
    @State private var symmetryMode: SymmetryMode = .vertical
    @State private var selectedTab: DrawTab = .draw
    @State private var templateExpanded = false
    @State private var completePressed = false
    @State private var backPressed = false
    @State private var savedArtwork: Artwork?
    @State private var showCompletionSheet = false
    @State private var navigateToNextLevel = false
    @State private var startTime = Date()
    @State private var zoomScale: CGFloat = 1.0
    @State private var toolbarMenuOpen = false
    @State private var showLeaveConfirm = false
    @State private var showClearConfirm = false
    @State private var isSaving = false
    @State private var toastText: String?
    @State private var toastWorkItem: DispatchWorkItem?

    var body: some View {
        ZStack {
            ParchmentBackground()

            VStack(spacing: 10) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                GeometryReader { geo in
                    let isWide = geo.size.width > geo.size.height * 1.15 && geo.size.width >= 600
                    if isWide {
                        HStack(spacing: 20) {
                            canvasCard
                                .frame(maxWidth: min(geo.size.height - 16, geo.size.width * 0.56))
                                .aspectRatio(1.0, contentMode: .fit)

                            VStack(spacing: 18) {
                                drawTabBar
                                zoomHUD
                                Spacer()
                                Color.clear.frame(height: 56)
                            }
                            .frame(maxWidth: 400)
                            .padding(.vertical, 12)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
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
                                .padding(.bottom, 16)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .overlay(alignment: .top) {
                    if let text = toastText {
                        Text(text)
                            .font(MTheme.fraunces(size: 13, weight: .medium, relativeTo: .footnote))
                            .foregroundColor(MTheme.onAccent)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(MTheme.accent))
                            .shadow(color: Color.black.opacity(0.14), radius: 6, x: 0, y: 3)
                            .padding(.top, 6)
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .allowsHitTesting(false)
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
                            .padding(.bottom, isWide ? 28 : 16)
                    }
                }
            }

            if templateExpanded {
                templateExpandedOverlay
            }
        }
        .navigationBarHidden(true)
        .hidesFloatingTabBar(true)
        .onAppear {
            startTime = Date()
            configureEngine()
        }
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
        .onChange(of: fillPattern) { _, newPattern in
            store.config.pattern = CanvasEngine.PatternKind(rawValue: newPattern.rawValue) ?? .dots
        }
        .onChange(of: assistOn) { _, val in store.config.stabilizerOn = val }
        .onChange(of: symmetryOn) { _, val in store.config.symmetryOn = val }
        .onChange(of: symmetryMode) { _, val in store.config.symmetryMode = val }
        .onChange(of: selectedColor) { _, val in
            store.config.strokeColor = UIColor(val)
            app.lastColorHex = "#\(val.rgbHexKey())"
        }
        .confirmationDialog("Leave this level?", isPresented: $showLeaveConfirm, titleVisibility: .visible) {
            Button("Discard & Leave", role: .destructive) {
                dismiss()
            }
            Button("Keep Drawing", role: .cancel) {}
        } message: {
            Text("Your current drawing for this level hasn’t been completed yet.")
        }
        .confirmationDialog("Clear canvas?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Clear", role: .destructive) {
                Haptics.notification(.warning)
                store.clearAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can undo this immediately if you change your mind.")
        }
        .fullScreenCover(isPresented: $showCompletionSheet) {
            LevelCompleteSheet(levelId: levelId, savedArtwork: savedArtwork) {
                showCompletionSheet = false
                if levelId < LevelData.allLevels.count {
                    if let openNextLevel {
                        openNextLevel(levelId + 1)
                    } else {
                        navigateToNextLevel = true
                    }
                } else {
                    dismiss()
                }
            }
            .environmentObject(app)
        }
        .navigationDestination(isPresented: $navigateToNextLevel) {
            LevelIntroView(level: LevelData.level(levelId + 1))
                .environmentObject(app)
        }
    }

    private var topBar: some View {
        ZStack {
            templateThumbnail

            HStack(spacing: 12) {
                PressableButton(isPressed: $backPressed, action: {
                    SoundFX.playTap()
                    if store.hasArtwork {
                        showLeaveConfirm = true
                    } else {
                        dismiss()
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(MTheme.ink)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(MTheme.surfacePill)
                                .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
                                .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
                        )
                }
                .accessibilityLabel("Back to Level Intro")

                Spacer()

                PressableButton(isPressed: $completePressed, action: { handleComplete() }) {
                    Text("Complete")
                        .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .headline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundColor(MTheme.onAccent)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 44)
                        .background(
                            Capsule()
                                .fill(store.hasArtwork ? MTheme.accent : MTheme.accent.opacity(0.42))
                                .shadow(color: store.hasArtwork ? MTheme.accent.opacity(0.28) : .clear, radius: 6, x: 0, y: 3)
                        )
                }
                .disabled(!store.hasArtwork || isSaving)
                .accessibilityLabel("Complete level")
                .accessibilityHint(store.hasArtwork ? "Saves your drawing and unlocks the next level" : "Draw on the canvas before completing this level")
            }
        }
    }

    private var templateThumbnail: some View {
        Button {
            SoundFX.playTap()
            if reduceMotion {
                templateExpanded = true
            } else {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                    templateExpanded = true
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(MTheme.surfacePill)
                    .frame(width: 44, height: 44)
                    .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: 2)
                Image(templateImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 42, height: 42)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("View reference template")
    }

    private var templateExpandedOverlay: some View {
        ZStack {
            Color.black.opacity(0.62)
                .ignoresSafeArea()
                .onTapGesture { dismissTemplateOverlay() }
            VStack(spacing: 16) {
                Image(templateImageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 320, maxHeight: 320)
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(MTheme.artworkCanvas)
                            .shadow(color: Color.black.opacity(0.25), radius: 24, x: 0, y: 8)
                            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(MTheme.surfaceFrame, lineWidth: 6))
                    )
                Text(LevelData.level(levelId).motifTitle)
                    .font(MTheme.fraunces(size: 22, weight: .bold, relativeTo: .title3))
                    .foregroundColor(Color(hex: "#F0D9A8"))
                Button { dismissTemplateOverlay() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(MTheme.ink)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(MTheme.surfacePill))
                }
                .accessibilityLabel("Close reference template")
            }
            .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
        }
    }

    private func dismissTemplateOverlay() {
        if reduceMotion {
            templateExpanded = false
        } else {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                templateExpanded = false
            }
        }
    }

    private var canvasCard: some View {
        GeometryReader { geo in
            let side = max(1.0, min(geo.size.width, geo.size.height))
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(MTheme.artworkCanvas)
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)

                ZStack {
                    Image(templateImageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: side, height: side)
                        .opacity(0.22)
                        .scaleEffect(transform.scale)
                        .offset(x: transform.offset.width, y: transform.offset.height)
                        .accessibilityHidden(true)

                    CanvasView(
                        store: store,
                        transform: transform,
                        templateImage: UIImage(named: templateImageName),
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

                    if store.isFilling {
                        ProgressView()
                            .tint(MTheme.accent)
                            .padding(12)
                            .background(Circle().fill(MTheme.paper.opacity(0.9)))
                            .shadow(color: Color.black.opacity(0.1), radius: 6, x: 0, y: 2)
                    }
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(MTheme.surfaceFrame.opacity(0.8), lineWidth: 1))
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

    private var zoomHUD: some View {
        ZoomHUD(transform: transform, zoomScale: $zoomScale)
    }

    private var toolbarView: some View {
        FloatingToolbar(
            activeTool: Binding(
                get: { mapToDrawTool(tool) },
                set: { dt in
                    let mapped = mapFromDrawTool(dt)
                    if mapped != .eraser { previousDrawTool = mapped }
                    tool = mapped
                }
            ),
            brushStroke: $brushStroke,
            fillPattern: $fillPattern,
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

    private func handleComplete() {
        guard !isSaving, store.hasArtwork,
              let img = store.renderedComposite(backgroundColor: UIColor(hex: 0xFBFCF8)) else { return }
        isSaving = true
        defer { isSaving = false }
        let dur = Int(Date().timeIntervalSince(startTime))
        // Save exactly ONCE, preserving duration and advancing only if persistence succeeds.
        guard let saved = app.completeLevel(levelId, image: img, durationSeconds: dur) else {
            Haptics.notification(.error)
            return
        }
        SoundFX.playComplete()
        savedArtwork = saved
        showCompletionSheet = true
    }

    private func showToast(_ text: String) {
        toastWorkItem?.cancel()
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            toastText = text
        }
        let item = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.2)) {
                toastText = nil
            }
        }
        toastWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3, execute: item)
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

    private func mapToDrawTool(_ t: Tool) -> DrawTool {
        switch t {
        case .brush:   return .brush
        case .eraser:  return .eraser
        case .bucket:  return .bucket
        case .pattern: return .pattern
        }
    }

    private func mapFromDrawTool(_ dt: DrawTool) -> Tool {
        switch dt {
        case .brush:   return .brush
        case .eraser:  return .eraser
        case .bucket:  return .bucket
        case .pattern: return .pattern
        }
    }
}

struct LevelCompleteSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let levelId: Int
    let savedArtwork: Artwork?
    let onDismiss: () -> Void

    @State private var reflectionNote: String = ""
    @State private var cardScale: CGFloat = 0.88
    @State private var cardOpacity: Double = 0

    private var isLastLevel: Bool { levelId >= LevelData.allLevels.count }

    var body: some View {
        ZStack {
            ParchmentBackground()

            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 16)

                    Text("Completed")
                        .font(MTheme.fraunces(size: 36, weight: .bold, relativeTo: .largeTitle))
                        .foregroundColor(MTheme.accent)
                        .accessibilityAddTraits(.isHeader)

                    VStack(spacing: 6) {
                        Text("Level \(levelId)")
                            .font(MTheme.fraunces(size: 22, weight: .semibold, relativeTo: .title2))
                            .foregroundColor(MTheme.textSecondary)
                        Text(LevelData.level(levelId).motifTitle)
                            .font(MTheme.fraunces(size: 20, relativeTo: .title3))
                            .foregroundColor(MTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }

                    if let art = savedArtwork,
                       let img = try? app.store.loadArtworkPNG(filename: art.pngFilename) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .padding(10)
                            .frame(maxWidth: 280, maxHeight: 280)
                            .background(MTheme.artworkCanvas)
                            .clipShape(RoundedRectangle(cornerRadius: MTheme.radiusCard))
                            .overlay(
                                RoundedRectangle(cornerRadius: MTheme.radiusCard)
                                    .strokeBorder(MTheme.surfaceFrame, lineWidth: 8)
                            )
                            .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 4)
                            .scaleEffect(cardScale)
                            .opacity(cardOpacity)
                            .accessibilityLabel("Your completed \(art.title) artwork")
                    }

                    HStack(alignment: .top, spacing: 10) {
                        TextField("Write a thought about your artwork…", text: $reflectionNote, axis: .vertical)
                            .lineLimit(2...4)
                            .font(MTheme.fraunces(size: 14, italic: true, relativeTo: .subheadline))
                            .foregroundColor(MTheme.textSecondary)
                        Image(systemName: "pencil")
                            .font(.system(size: 15))
                            .foregroundColor(MTheme.textMuted)
                            .padding(.top, 2)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(MTheme.surfaceCard)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(MTheme.surfaceFrame, lineWidth: 1)
                    )
                    .frame(maxWidth: 420)

                    Button(isLastLevel ? "BACK TO JOURNEY" : "NEXT LEVEL") {
                        if let art = savedArtwork {
                            app.saveReflectionNote(reflectionNote, for: art.id)
                        }
                        SoundFX.playTap()
                        onDismiss()
                    }
                    .buttonStyle(PrimaryCTAButtonStyle(maxWidth: 420))

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
            }
        }
        .onAppear {
            if reduceMotion {
                cardScale = 1.0
                cardOpacity = 1.0
            } else {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.72).delay(0.08)) {
                    cardScale = 1.0
                    cardOpacity = 1.0
                }
            }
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

#Preview("Draw — Light") {
    NavigationStack {
        DrawScreen(templateImageName: "l1", levelId: 1)
            .environmentObject(AppState())
    }
    .preferredColorScheme(.light)
}

#Preview("Draw — Dark") {
    NavigationStack {
        DrawScreen(templateImageName: "l1", levelId: 1)
            .environmentObject(AppState())
    }
    .preferredColorScheme(.dark)
}
