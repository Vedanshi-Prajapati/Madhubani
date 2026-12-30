import SwiftUI

struct LevelIntroView: View {
    let level: LevelData.Level
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            ParchmentBackground()

            VStack(spacing: 0) {
                topBar

                GeometryReader { geo in
                    let isWide = geo.size.width > geo.size.height * 1.15 && geo.size.width >= 600
                    ScrollView {
                        if isWide {
                            HStack(alignment: .top, spacing: 28) {
                                artworkCard
                                    .frame(maxWidth: min(geo.size.height - 60, geo.size.width * 0.46))

                                VStack(spacing: 16) {
                                    titleSection
                                    heritageCard
                                    artisanStepsCard
                                    statsRow
                                    startButton
                                }
                                .frame(maxWidth: 420)
                            }
                            .padding(.horizontal, 28)
                            .padding(.vertical, 20)
                            .frame(maxWidth: .infinity)
                        } else {
                            VStack(spacing: 16) {
                                artworkCard
                                    .frame(maxWidth: 460)
                                titleSection
                                heritageCard
                                artisanStepsCard
                                statsRow
                                startButton
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 12)
                            .padding(.bottom, 36)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .hidesFloatingTabBar(true)
        .enablesInteractivePopGesture()
    }

    private var topBar: some View {
        HStack {
            Button {
                SoundFX.playTap()
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(MTheme.surfacePill)
                            .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to Journey")

            Spacer()

            Text(level.title)
                .font(MTheme.fraunces(size: 16, weight: .semibold, relativeTo: .headline))
                .monospacedDigit()
                .foregroundColor(MTheme.textSecondary)
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(
                    Capsule()
                        .fill(MTheme.surfacePill)
                        .overlay(Capsule().strokeBorder(MTheme.border, lineWidth: 1))
                )

            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var artworkCard: some View {
        Image(level.templateImageName)
            .resizable()
            .scaledToFit()
            .padding(14)
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(MTheme.artworkCanvas)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(MTheme.surfaceFrame, lineWidth: 8)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
            .accessibilityLabel("\(level.motifTitle). \(level.description)")
    }

    private var titleSection: some View {
        VStack(spacing: 8) {
            Text(level.motifTitle)
                .font(MTheme.fraunces(size: 24, weight: .bold, relativeTo: .title2))
                .foregroundColor(MTheme.textPrimary)
                .multilineTextAlignment(.center)
            Text(level.description)
                .font(MTheme.fraunces(size: 16, relativeTo: .body))
                .foregroundColor(MTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
    }

    private var heritageCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle()
                .fill(MTheme.accent)
                .frame(width: 2)
                .accessibilityHidden(true)
            Text(level.heritageNote)
                .font(MTheme.fraunces(size: 14, italic: true, relativeTo: .footnote))
                .foregroundColor(MTheme.textSubtle)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
    }

    private var artisanStepsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HOW ARTISANS BUILD THIS")
                .font(MTheme.fraunces(size: 10, weight: .semibold, relativeTo: .caption2))
                .tracking(0.8)
                .foregroundColor(MTheme.textMuted)

            HStack(alignment: .top, spacing: 8) {
                ForEach(Array(level.artisanSteps.enumerated()), id: \.offset) { idx, step in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(idx + 1)")
                            .font(MTheme.fraunces(size: 13, weight: .semibold, relativeTo: .caption1))
                            .foregroundColor(MTheme.accent)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(MTheme.selectedFill))
                        Text(step)
                            .font(MTheme.fraunces(size: 11, relativeTo: .caption2))
                            .foregroundColor(MTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(MTheme.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(MTheme.surfaceFrame, lineWidth: 1))
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("DIFFICULTY")
                    .font(MTheme.fraunces(size: 10, weight: .semibold, relativeTo: .caption2))
                    .foregroundColor(MTheme.textMuted)
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { dot in
                        Circle()
                            .fill(dot <= level.difficulty ? MTheme.mustard : MTheme.ink.opacity(0.14))
                            .frame(width: 9, height: 9)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Difficulty \(level.difficulty) out of 5")

            Rectangle()
                .fill(MTheme.surfaceFrame)
                .frame(width: 1, height: 34)
                .accessibilityHidden(true)

            statSegment(title: "TIME", value: level.estimatedTime)

            Rectangle()
                .fill(MTheme.surfaceFrame)
                .frame(width: 1, height: 34)
                .accessibilityHidden(true)

            statSegment(title: "MOTIF", value: level.motifType)
        }
        .background(MTheme.paper)
        .clipShape(RoundedRectangle(cornerRadius: MTheme.radiusCard))
        .overlay(RoundedRectangle(cornerRadius: MTheme.radiusCard).strokeBorder(MTheme.surfaceFrame, lineWidth: 1))
    }

    private func statSegment(title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(MTheme.fraunces(size: 10, weight: .semibold, relativeTo: .caption2))
                .foregroundColor(MTheme.textMuted)
            Text(value)
                .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .subheadline))
                .monospacedDigit()
                .foregroundColor(MTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 6)
        .accessibilityElement(children: .combine)
    }

    private var startButton: some View {
        NavigationLink {
            DrawScreen(templateImageName: level.templateImageName, levelId: level.id)
                .environmentObject(app)
        } label: {
            PrimaryCTALabel {
                Text("START LEVEL")
            }
        }
        .accessibilityLabel("Start Level \(level.id), \(level.motifTitle)")
    }
}
