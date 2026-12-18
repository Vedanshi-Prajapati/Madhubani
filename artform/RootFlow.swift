import SwiftUI

struct RootFlow: View {
    @StateObject private var app = AppState()
    @State private var isAppLoading = true

    var body: some View {
        ZStack {
            if isAppLoading {
                LoaderOverlay()
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            withAnimation(.easeOut(duration: 0.4)) {
                                isAppLoading = false
                            }
                        }
                    }
            } else if app.didFinishOnboarding {
                RootTabs()
                    .environmentObject(app)
                    .onAppear {
                        app.loadArtworks()
                        SoundFX.startBackgroundMusic()
                    }
            } else {
                OnboardingView {
                    withAnimation(.easeOut(duration: 0.35)) {
                        app.didFinishOnboarding = true
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: isAppLoading)
        .animation(.easeInOut(duration: 0.35), value: app.didFinishOnboarding)
    }
}

struct RootTabs: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedTab: Int = 0
    @Namespace private var tabNamespace

    private let tabs: [(title: String, icon: String)] = [
        ("Journey", "map"),
        ("Gallery", "photo.on.rectangle"),
        ("Create", "pencil.tip")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case 0:
                    NavigationStack {
                        RoadmapView()
                            .environmentObject(app)
                    }
                case 1:
                    NavigationStack {
                        GalleryView()
                            .environmentObject(app)
                    }
                default:
                    NavigationStack {
                        FreeDrawView()
                            .environmentObject(app)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 4) {
                ForEach(0..<tabs.count, id: \.self) { index in
                    let isSelected = selectedTab == index
                    Button {
                        SoundFX.playTap()
                        if reduceMotion {
                            selectedTab = index
                        } else {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = index
                            }
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tabs[index].icon)
                                .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                            Text(tabs[index].title)
                                .font(.custom("Fraunces", size: 10))
                                .fontWeight(isSelected ? .semibold : .regular)
                        }
                        .foregroundColor(Color(hex: "#72200A"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Color(hex: "#EEE4D1"))
                                    .matchedGeometryEffect(id: "activeTab", in: tabNamespace)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .frame(width: 296, height: 64)
            .background(
                Capsule()
                    .fill(Color(hex: "#FFF7E7"))
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
            )
            .padding(.bottom, 12)
        }
    }
}

struct OnboardingView: View {
    let onDone: () -> Void

    @State private var logoScale: CGFloat = 0.7
    @State private var logoOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var buttonOpacity: Double = 0

    var body: some View {
        ZStack {
            Image("backg")
                .resizable()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(Color(hex: "#FEF1E1"))
                        .frame(width: 213, height: 213)
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 180, height: 180)
                }
                .clipShape(Circle())
                .frame(width: 213, height: 213)
                .overlay(Circle().strokeBorder(Color(hex: "#BB623F"), lineWidth: 3))
                .scaleEffect(logoScale)
                .opacity(logoOpacity)

                Spacer().frame(height: 52)

                VStack(spacing: 5) {
                    Text("Welcome to")
                        .font(MTheme.fraunces(size: 34, weight: .bold))
                        .foregroundColor(Color(hex: "#171717"))
                    Text("Madhubani")
                        .font(MTheme.fraunces(size: 36, weight: .bold))
                        .tracking(-0.53)
                        .foregroundColor(Color(hex: "#C15023"))
                }
                .opacity(textOpacity)

                Spacer().frame(height: 18)

                Text("Enter a world where every line is a\nritual and every color is nature.")
                    .font(.custom("Fraunces", size: 20))
                    .italic()
                    .foregroundColor(Color(hex: "#525252"))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .opacity(textOpacity)

                Spacer().frame(height: 32)

                HStack(spacing: 24) {
                    Rectangle().fill(Color(hex: "#525252").opacity(0.5)).frame(width: 64, height: 1)
                    OnboardingFolkFlower().fill(Color(hex: "#C15023")).frame(width: 24, height: 24)
                    Rectangle().fill(Color(hex: "#525252").opacity(0.5)).frame(width: 64, height: 1)
                }
                .opacity(textOpacity)

                Spacer()

                Button(action: onDone) {
                    Text("STEP INSIDE")
                        .font(MTheme.fraunces(size: 14, weight: .semibold))
                        .tracking(1)
                        .foregroundColor(.white)
                        .frame(width: 312, height: 56)
                        .background(Color(hex: "#C15023"))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(Color.black.opacity(0.3), lineWidth: 2)
                        )
                }
                .opacity(buttonOpacity)
                .padding(.bottom, 44)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.72).delay(0.2)) {
                logoScale = 1.0; logoOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.6).delay(0.75)) { textOpacity = 1.0 }
            withAnimation(.easeOut(duration: 0.5).delay(1.15)) { buttonOpacity = 1.0 }
        }
    }
}

private struct OnboardingFolkFlower: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX, cy = rect.midY
        let r = min(rect.width, rect.height) / 2
        for i in 0..<6 {
            let angle = Double(i) * .pi / 3
            let x = cx + CGFloat(cos(angle)) * r * 0.5
            let y = cy + CGFloat(sin(angle)) * r * 0.5
            path.addEllipse(in: CGRect(x: x - r * 0.32, y: y - r * 0.32, width: r * 0.64, height: r * 0.64))
        }
        return path
    }
}
