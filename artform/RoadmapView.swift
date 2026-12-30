import SwiftUI

private let levelColors: [Color] = [
    Color(hex: "#C8392B"), Color(hex: "#E8A020"), Color(hex: "#8A6340"),
    Color(hex: "#2A7A3B"), Color(hex: "#C8392B"), Color(hex: "#7B3FA0"),
    Color(hex: "#E8A020"), Color(hex: "#8A6340"), Color(hex: "#2A7A3B"),
    Color(hex: "#C8392B"), Color(hex: "#E8A020"), Color(hex: "#7B3FA0"),
    Color(hex: "#2A7A3B"), Color(hex: "#8A6340"), Color(hex: "#C8392B"),
]

struct RoadmapView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var navPath = NavigationPath()

    private let nodeSize: CGFloat = 72
    private let vSpacing: CGFloat = 128

    var body: some View {
        NavigationStack(path: $navPath) {
            ZStack(alignment: .bottom) {
                ParchmentBackground()

                VStack(spacing: 0) {
                    headerBar

                    ScrollView(.vertical, showsIndicators: false) {
                        ScrollViewReader { proxy in
                            GeometryReader { geo in
                                let w = max(geo.size.width, 320)
                                let amp = min(132, w * 0.27)
                                ZStack(alignment: .top) {
                                    pathCanvas(width: w, amplitude: amp)
                                    nodesStack(width: w, amplitude: amp)
                                }
                            }
                            .frame(height: canvasHeight)
                            .padding(.top, 16)
                            .padding(.bottom, 120)
                            .onAppear {
                                let target = min(app.unlockedLevel, LevelData.allLevels.count)
                                proxy.scrollTo("node-\(target)", anchor: .center)
                            }
                            .onChange(of: app.unlockedLevel) { _, newLevel in
                                let target = min(newLevel, LevelData.allLevels.count)
                                if reduceMotion {
                                    proxy.scrollTo("node-\(target)", anchor: .center)
                                } else {
                                    withAnimation(.easeInOut(duration: 0.35)) {
                                        proxy.scrollTo("node-\(target)", anchor: .center)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .navigationDestination(for: Int.self) { levelId in
                LevelIntroView(level: LevelData.level(levelId))
                    .environmentObject(app)
            }
        }
        .environment(\.openNextLevel, { nextLevelId in
            navPath = NavigationPath()
            if nextLevelId <= LevelData.allLevels.count {
                DispatchQueue.main.async {
                    navPath.append(nextLevelId)
                }
            }
        })
    }

    private var totalLevels: Int { LevelData.allLevels.count }

    private var headerBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text("Journey")
                    .font(MTheme.fraunces(size: 32, weight: .bold, relativeTo: .largeTitle))
                    .foregroundColor(MTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                SoundToggleButton()
                    .environmentObject(app)
            }

            HStack {
                Text("PROGRESS")
                    .font(MTheme.fraunces(size: 14, weight: .semibold, relativeTo: .caption1))
                    .tracking(1.12)
                    .foregroundColor(MTheme.textSubtle)
                Spacer()
                let progressRatio = Double(app.completedLevels.count) / Double(max(1, totalLevels))
                Text(progressRatio, format: .percent.precision(.fractionLength(0)))
                    .font(MTheme.fraunces(size: 16, weight: .semibold, relativeTo: .caption1))
                    .tracking(1.28)
                    .foregroundColor(MTheme.textSubtle)
            }

            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(MTheme.trackBg).frame(height: 8)
                    Capsule().fill(MTheme.accent)
                        .frame(width: g.size.width * CGFloat(app.completedLevels.count) / CGFloat(max(1, totalLevels)), height: 8)
                }
            }
            .frame(height: 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Journey progress")
            .accessibilityValue("\(app.completedLevels.count) of \(totalLevels) levels completed")
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 14)
    }

    private func xOffset(levelIndex: Int, width: CGFloat, amplitude: CGFloat) -> CGFloat {
        let center = width / 2
        switch levelIndex % 4 {
        case 0: return center
        case 1: return center - amplitude
        case 2: return center - amplitude * 0.3
        case 3: return center + amplitude * 0.55
        default: return center
        }
    }

    private var canvasHeight: CGFloat { CGFloat(totalLevels) * vSpacing + 160 }

    /// 4-layer warm ribbon road matching the original Journey design.
    private func pathCanvas(width w: CGFloat, amplitude: CGFloat) -> some View {
        Canvas { ctx, _ in
            let reversed = (1...totalLevels).reversed().map { $0 }
            for i in 0..<reversed.count - 1 {
                let fromLvl = reversed[i], toLvl = reversed[i + 1]
                let fromX = xOffset(levelIndex: totalLevels - fromLvl, width: w, amplitude: amplitude)
                let toX   = xOffset(levelIndex: totalLevels - toLvl,   width: w, amplitude: amplitude)
                let fromY = CGFloat(i) * vSpacing + nodeSize / 2 + 16
                let toY   = CGFloat(i + 1) * vSpacing + nodeSize / 2 + 16

                var path = Path()
                path.move(to: CGPoint(x: fromX, y: fromY))
                path.addCurve(
                    to: CGPoint(x: toX, y: toY),
                    control1: CGPoint(x: fromX, y: fromY + vSpacing * 0.42),
                    control2: CGPoint(x: toX,   y: toY   - vSpacing * 0.42)
                )
                ctx.stroke(path, with: .color(Color(hex: "#7A4E2A").opacity(0.30)), style: StrokeStyle(lineWidth: 42, lineCap: .round))
                ctx.stroke(path, with: .color(Color(hex: "#A0714F")),               style: StrokeStyle(lineWidth: 34, lineCap: .round))
                ctx.stroke(path, with: .color(Color(hex: "#C49A6C").opacity(0.55)), style: StrokeStyle(lineWidth: 22, lineCap: .round))
                ctx.stroke(path, with: .color(Color(hex: "#7A4E2A").opacity(0.18)), style: StrokeStyle(lineWidth: 2,  lineCap: .round, dash: [5, 10]))
            }
        }
        .frame(width: w, height: canvasHeight)
        .accessibilityHidden(true)
    }

    private func nodesStack(width w: CGFloat, amplitude: CGFloat) -> some View {
        let reversed = (1...totalLevels).reversed().map { $0 }
        return ZStack {
            ForEach(0..<reversed.count, id: \.self) { i in
                let lvl = reversed[i]
                let x   = xOffset(levelIndex: totalLevels - lvl, width: w, amplitude: amplitude)
                let y   = CGFloat(i) * vSpacing + 16

                JourneyNode(
                    level: LevelData.level(lvl),
                    isUnlocked: app.isLevelUnlocked(lvl),
                    isCompleted: app.isLevelCompleted(lvl),
                    isCurrent: lvl == app.unlockedLevel,
                    color: (lvl == app.unlockedLevel) ? Color(hex: "#7A2E24") : levelColors[lvl - 1],
                    nodeSize: nodeSize,
                    onStart: {
                        navPath.append(lvl)
                    }
                )
                .id("node-\(lvl)")
                .position(x: x, y: y + nodeSize / 2)
                .accessibilitySortPriority(Double(totalLevels - lvl))
            }
        }
        .frame(width: w, height: canvasHeight)
    }
}

struct JourneyNode: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let level: LevelData.Level
    let isUnlocked: Bool
    let isCompleted: Bool
    let isCurrent: Bool
    let color: Color
    let nodeSize: CGFloat
    let onStart: () -> Void

    @State private var showPlay = false
    @State private var pulse = false

    private var accessibilitySummary: String {
        let status: String
        if isCompleted {
            status = "completed"
        } else if isCurrent {
            status = "current level, unlocked"
        } else if isUnlocked {
            status = "unlocked"
        } else {
            status = "locked"
        }
        return "Level \(level.id), \(level.motifTitle), \(status)"
    }

    var body: some View {
        VStack(spacing: 2) {
            Button {
                guard isUnlocked else {
                    Haptics.notification(.warning)
                    return
                }
                SoundFX.playTap()
                if reduceMotion {
                    showPlay.toggle()
                } else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.68)) {
                        showPlay.toggle()
                    }
                }
            } label: {
                ZStack {
                    if isCurrent {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [color.opacity(pulse ? 0.55 : 0.35), color.opacity(0.0)],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: nodeSize * 0.85
                                )
                            )
                            .frame(width: nodeSize + 40, height: nodeSize + 40)
                            .scaleEffect(pulse ? 1.06 : 0.96)
                            .blur(radius: 8)
                    }

                    // Soft opaque stone circle under locked nodes keeps the ribbon road from bleeding through the number.
                    if !isUnlocked {
                        Circle()
                            .fill(Color(hex: "#D5CEC3"))
                            .frame(width: nodeSize + 2, height: nodeSize + 2)
                    }

                    Image("levelCircle\(((level.id - 1) % 6) + 1)")
                        .resizable()
                        .scaledToFit()
                        .frame(width: nodeSize + 45, height: nodeSize + 45)
                        .saturation(isUnlocked ? 1.0 : 0.0)
                        .opacity(isUnlocked ? 1.0 : 0.72)

                    Text("\(level.id)")
                        .font(MTheme.fraunces(size: 32, weight: .semibold, relativeTo: .title1))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .foregroundColor(isUnlocked ? Color.black : Color(hex: "#5F5A52"))

                    if isUnlocked && isCompleted {
                        Circle()
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
                            .foregroundColor(Color(hex: "#1A1A1A").opacity(0.35))
                            .frame(width: nodeSize - 10, height: nodeSize - 10)
                    }

                    if !isUnlocked {
                        badge(icon: "lock.fill", bg: Color(hex: "#8A8480"))
                    } else if isCompleted {
                        badge(icon: "checkmark", bg: Color(hex: "#2A7A3B"))
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilitySummary)
            .accessibilityHint(isUnlocked ? "Double tap to show Start button" : "Complete earlier levels to unlock")
            .onAppear {
                if isCurrent && !reduceMotion {
                    withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                        pulse = true
                    }
                }
            }

            if showPlay && isUnlocked {
                Button {
                    SoundFX.playTap()
                    onStart()
                } label: {
                    Text("Start")
                        .font(MTheme.fraunces(size: 16, relativeTo: .subheadline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .tracking(0.5)
                        .foregroundColor(Color(hex: "#F9F6F0"))
                        .frame(width: 84, height: 38)
                        .background(Capsule().fill(MTheme.accent))
                        .shadow(color: MTheme.accent.opacity(0.35), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start Level \(level.id): \(level.motifTitle)")
                .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            }
        }
    }

    private func badge(icon: String, bg: Color) -> some View {
        VStack {
            HStack {
                Spacer()
                ZStack {
                    Circle().fill(bg).frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            Spacer()
        }
        .frame(width: nodeSize, height: nodeSize)
        .offset(x: 5, y: -5)
        .accessibilityHidden(true)
    }
}

#Preview("Journey — Light") {
    RoadmapView()
        .environmentObject(AppState())
        .preferredColorScheme(.light)
}

#Preview("Journey — Dark") {
    RoadmapView()
        .environmentObject(AppState())
        .preferredColorScheme(.dark)
}
