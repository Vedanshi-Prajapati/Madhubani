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
            // Replace navigation stack cleanly so Back from the next level returns to Journey, not the finished canvas.
            navPath = NavigationPath()
            if nextLevelId <= LevelData.allLevels.count {
                navPath.append(nextLevelId)
            }
        })
    }

    private var totalLevels: Int { LevelData.allLevels.count }

    private var headerBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text("Journey")
                    .font(MTheme.luminari(size: 32, relativeTo: .largeTitle))
                    .foregroundColor(MTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                SoundToggleButton()
                    .environmentObject(app)
            }

            HStack {
                Text("PROGRESS")
                    .font(MTheme.fraunces(size: 12, weight: .semibold, relativeTo: .caption1))
                    .tracking(1.12)
                    .foregroundColor(MTheme.textSubtle)
                Spacer()
                let pct = Int((Double(app.completedLevels.count) / Double(max(1, totalLevels))) * 100)
                Text("\(app.completedLevels.count)/\(totalLevels)  ·  \(pct)%")
                    .font(MTheme.fraunces(size: 12, weight: .medium, relativeTo: .caption1))
                    .monospacedDigit()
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

    private var canvasHeight: CGFloat { CGFloat(totalLevels) * vSpacing + 120 }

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
                ctx.stroke(path, with: .color(MTheme.roadBase), style: StrokeStyle(lineWidth: 32, lineCap: .round))
                ctx.stroke(path, with: .color(MTheme.roadThread.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [6, 10]))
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
                    onOpen: {
                        navPath.append(lvl)
                    }
                )
                .environmentObject(app)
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
    let onOpen: () -> Void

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
        Button {
            guard isUnlocked else {
                Haptics.notification(.warning)
                return
            }
            SoundFX.playTap()
            onOpen()
        } label: {
            ZStack {
                if isCurrent {
                    Circle()
                        .strokeBorder(MTheme.accent.opacity(pulse ? 0.85 : 0.45), lineWidth: 2)
                        .frame(width: nodeSize + 44, height: nodeSize + 44)
                        .scaleEffect(pulse ? 1.04 : 0.98)
                    Circle()
                        .strokeBorder(MTheme.accent.opacity(pulse ? 0.4 : 0.2), lineWidth: 1)
                        .frame(width: nodeSize + 56, height: nodeSize + 56)
                        .scaleEffect(pulse ? 1.06 : 0.98)
                }

                // Opaque stone backing on locked nodes prevents the road path from bleeding through.
                if !isUnlocked {
                    Circle()
                        .fill(MTheme.lockedStone)
                        .frame(width: nodeSize + 2, height: nodeSize + 2)
                }

                Image("levelCircle\(((level.id - 1) % 6) + 1)")
                    .resizable()
                    .scaledToFit()
                    .frame(width: nodeSize + 45, height: nodeSize + 45)
                    .saturation(isUnlocked ? 1.0 : 0.0)
                    .opacity(isUnlocked ? 1.0 : 0.72)

                if isUnlocked {
                    Text("\(level.id)")
                        .font(MTheme.fraunces(size: 26, weight: .semibold, relativeTo: .title2, maxScale: 1.35))
                        .monospacedDigit()
                        .foregroundColor(Color(hex: "#1A1009"))
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(MTheme.lockedInk)
                        .accessibilityHidden(true)
                }

                if isUnlocked && isCompleted {
                    Circle()
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
                        .foregroundColor(Color(hex: "#1A1009").opacity(0.35))
                        .frame(width: nodeSize - 10, height: nodeSize - 10)
                    badge(icon: "checkmark", bg: MTheme.leaf)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(isUnlocked ? "Opens level introduction" : "Complete earlier levels to unlock")
        .onAppear {
            if isCurrent && !reduceMotion {
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
        }
    }

    private func badge(icon: String, bg: Color) -> some View {
        VStack {
            HStack {
                Spacer()
                ZStack {
                    Circle().fill(bg).frame(width: 24, height: 24)
                    Image(systemName: icon)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            Spacer()
        }
        .frame(width: nodeSize, height: nodeSize)
        .offset(x: 6, y: -6)
        .accessibilityHidden(true)
    }
}
