import SwiftUI

struct RootFlow: View {
    @StateObject private var app = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            if app.didFinishOnboarding {
                RootTabs()
                    .environmentObject(app)
                    .onAppear {
                        app.loadArtworks()
                        if app.soundEnabled {
                            SoundFX.startBackgroundMusic()
                        }
                    }
            } else {
                OnboardingView {
                    SoundFX.playTap()
                    withAnimation(.easeOut(duration: 0.35)) {
                        app.didFinishOnboarding = true
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: app.didFinishOnboarding)
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                if app.didFinishOnboarding && app.soundEnabled {
                    SoundFX.startBackgroundMusic()
                }
            case .inactive, .background:
                SoundFX.pauseBackgroundMusic()
            @unknown default:
                break
            }
        }
        .alert(
            "Notice",
            isPresented: Binding(
                get: { app.lastErrorMessage != nil },
                set: { if !$0 { app.lastErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { app.lastErrorMessage = nil }
        } message: {
            Text(app.lastErrorMessage ?? "")
        }
    }
}

struct RootTabs: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedTab: Int = 0
    @State private var tabBarHideTokens: Set<UUID> = []
    @Namespace private var tabNamespace

    private var hideTabBar: Bool { !tabBarHideTokens.isEmpty }

    private let tabs: [(title: String, icon: String, selectedIcon: String)] = [
        ("Journey", "map", "map.fill"),
        ("Gallery", "photo.on.rectangle", "photo.on.rectangle.fill"),
        ("Create", "pencil.tip", "pencil.tip")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            // Keep all three tab roots mounted so switching tabs preserves canvas drawings and navigation state.
            ZStack {
                RoadmapView()
                    .environmentObject(app)
                    .opacity(selectedTab == 0 ? 1 : 0)
                    .allowsHitTesting(selectedTab == 0)
                    .accessibilityHidden(selectedTab != 0)

                NavigationStack {
                    GalleryView()
                        .environmentObject(app)
                }
                .opacity(selectedTab == 1 ? 1 : 0)
                .allowsHitTesting(selectedTab == 1)
                .accessibilityHidden(selectedTab != 1)

                NavigationStack {
                    FreeDrawView()
                        .environmentObject(app)
                }
                .opacity(selectedTab == 2 ? 1 : 0)
                .allowsHitTesting(selectedTab == 2)
                .accessibilityHidden(selectedTab != 2)
            }
            .environment(\.tabBarHideTokens, $tabBarHideTokens)
            .environment(\.selectAppTab, { newTab in
                if reduceMotion {
                    selectedTab = newTab
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        selectedTab = newTab
                    }
                }
            })
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if app.isUsingInMemoryFallback && !hideTabBar {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                        Text("Temporary session — changes won’t persist across launches.")
                            .font(MTheme.fraunces(size: 12, weight: .medium, relativeTo: .caption1))
                    }
                    .foregroundColor(MTheme.onAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(MTheme.rose))
                    .padding(.top, 4)
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            if !hideTabBar {
                HStack(spacing: 4) {
                    ForEach(0..<tabs.count, id: \.self) { index in
                        let isSelected = selectedTab == index
                        Button {
                            guard selectedTab != index else { return }
                            SoundFX.playTap()
                            if reduceMotion {
                                selectedTab = index
                            } else {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                    selectedTab = index
                                }
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: isSelected ? tabs[index].selectedIcon : tabs[index].icon)
                                    .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                                Text(tabs[index].title)
                                    .font(MTheme.fraunces(size: 11, weight: isSelected ? .semibold : .regular, relativeTo: .caption2))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            .foregroundColor(isSelected ? MTheme.accent : MTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(MTheme.tabHighlight)
                                        .matchedGeometryEffect(id: "activeTab", in: tabNamespace)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tabs[index].title)
                        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                        .accessibilityShowsLargeContentViewer {
                            Label(tabs[index].title, systemImage: tabs[index].icon)
                        }
                    }
                }
                .padding(4)
                .frame(maxWidth: 320)
                .frame(minHeight: 64)
                .background(
                    Capsule()
                        .fill(MTheme.surfacePill)
                        .overlay(Capsule().strokeBorder(MTheme.border.opacity(0.45), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
                )
                .padding(.horizontal, 24)
                .padding(.bottom, 10)
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .none : .easeInOut(duration: 0.2), value: hideTabBar)
    }
}

struct OnboardingView: View {
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var logoScale: CGFloat = 0.82
    @State private var logoOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var buttonOpacity: Double = 0

    var body: some View {
        ZStack {
            ParchmentBackground()

            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 0) {
                        Spacer(minLength: 40)

                        ZStack {
                            Circle()
                                .fill(MTheme.onboardingLogoBg)
                                .frame(width: 213, height: 213)
                            Image("logo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 180, height: 180)
                        }
                        .clipShape(Circle())
                        .frame(width: 213, height: 213)
                        .overlay(Circle().strokeBorder(MTheme.onboardingLogoRing, lineWidth: 3))
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                        .accessibilityHidden(true)

                        Spacer(minLength: 36)

                        VStack(spacing: 6) {
                            Text("Welcome to")
                                .font(MTheme.fraunces(size: 34, weight: .bold, relativeTo: .largeTitle))
                                .foregroundColor(MTheme.textPrimary)
                            Text("Madhubani")
                                .font(MTheme.fraunces(size: 36, weight: .bold, relativeTo: .largeTitle))
                                .tracking(-0.5)
                                .foregroundColor(MTheme.accent)
                        }
                        .multilineTextAlignment(.center)
                        .opacity(textOpacity)

                        Spacer(minLength: 18)

                        Text("Enter a world where every line is a ritual and every color is nature.")
                            .font(MTheme.fraunces(size: 20, relativeTo: .title3))
                            .foregroundColor(MTheme.textSubtle)
                            .multilineTextAlignment(.center)
                            .lineSpacing(6)
                            .padding(.horizontal, 28)
                            .opacity(textOpacity)

                        Spacer(minLength: 28)

                        HStack(spacing: 20) {
                            Rectangle().fill(MTheme.textSubtle.opacity(0.4)).frame(width: 56, height: 1)
                            OnboardingFolkFlower()
                                .stroke(MTheme.accent, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                                .frame(width: 26, height: 26)
                            Rectangle().fill(MTheme.textSubtle.opacity(0.4)).frame(width: 56, height: 1)
                        }
                        .opacity(textOpacity)
                        .accessibilityHidden(true)

                        Spacer(minLength: 40)

                        Button("STEP INSIDE", action: onDone)
                            .buttonStyle(PrimaryCTAButtonStyle(maxWidth: 340))
                            .padding(.horizontal, 28)
                            .opacity(buttonOpacity)
                            .padding(.bottom, 36)
                    }
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
                }
            }
        }
        .onAppear {
            if reduceMotion {
                logoScale = 1.0
                logoOpacity = 1.0
                textOpacity = 1.0
                buttonOpacity = 1.0
            } else {
                withAnimation(.spring(response: 0.65, dampingFraction: 0.78)) {
                    logoScale = 1.0
                    logoOpacity = 1.0
                }
                withAnimation(.easeOut(duration: 0.4).delay(0.2)) { textOpacity = 1.0 }
                withAnimation(.easeOut(duration: 0.35).delay(0.35)) { buttonOpacity = 1.0 }
            }
        }
    }
}

private struct OnboardingFolkFlower: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX, cy = rect.midY
        let r = min(rect.width, rect.height) * 0.48
        let petalCount = 5
        for i in 0..<petalCount {
            let angle = (Double(i) * (2.0 * .pi / Double(petalCount))) - (.pi / 2.0)
            let tipX = cx + CGFloat(cos(angle)) * r
            let tipY = cy + CGFloat(sin(angle)) * r
            let ctrlOffset: Double = 0.42
            let c1X = cx + CGFloat(cos(angle - ctrlOffset)) * r * 0.68
            let c1Y = cy + CGFloat(sin(angle - ctrlOffset)) * r * 0.68
            let c2X = cx + CGFloat(cos(angle + ctrlOffset)) * r * 0.68
            let c2Y = cy + CGFloat(sin(angle + ctrlOffset)) * r * 0.68
            path.move(to: CGPoint(x: cx, y: cy))
            path.addQuadCurve(to: CGPoint(x: tipX, y: tipY), control: CGPoint(x: c1X, y: c1Y))
            path.addQuadCurve(to: CGPoint(x: cx, y: cy), control: CGPoint(x: c2X, y: c2Y))
        }
        return path
    }
}
