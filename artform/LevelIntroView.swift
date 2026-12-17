import SwiftUI

struct LevelIntroView: View {
    let level: LevelData.Level
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Image("backg")
                .resizable()
                .ignoresSafeArea()

            VStack(spacing: 16) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(MTheme.ink)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color(hex: "#FFF7E7"))
                                    .overlay(Circle().strokeBorder(MTheme.border, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(level.title)
                        .font(.custom("Fraunces", size: 16))
                        .fontWeight(.semibold)
                        .foregroundColor(Color(hex: "#72200A"))
                        .frame(width: 106, height: 44)
                        .background(
                            Capsule()
                                .fill(Color(hex: "#FFF7E7"))
                                .overlay(Capsule().strokeBorder(MTheme.border, lineWidth: 1))
                        )

                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Image(level.templateImageName)
                    .resizable()
                    .scaledToFit()
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(Color(hex: "#FBFCF8"))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 8)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    .padding(.horizontal, 20)

                VStack(spacing: 8) {
                    Text(level.motifTitle)
                        .font(.custom("Fraunces", size: 24))
                        .fontWeight(.semibold)
                        .foregroundColor(Color(hex: "#262626"))
                    Text(level.description)
                        .font(.custom("Fraunces", size: 16))
                        .italic()
                        .foregroundColor(Color(hex: "#72200A"))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 20)

                HStack(spacing: 12) {
                    VStack(spacing: 6) {
                        Text("DIFFICULTY")
                            .font(.custom("Fraunces", size: 10))
                            .foregroundColor(Color(hex: "#665C4B"))
                        HStack(spacing: 4) {
                            ForEach(1...5, id: \.self) { dot in
                                Circle()
                                    .fill(dot <= level.difficulty ? Color(hex: "#F6BE3B") : Color.black.opacity(0.12))
                                    .frame(width: 10, height: 10)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(MTheme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1))

                    VStack(spacing: 6) {
                        Text("TIME")
                            .font(.custom("Fraunces", size: 10))
                            .foregroundColor(Color(hex: "#665C4B"))
                        Text(level.estimatedTime)
                            .font(.custom("Fraunces", size: 14))
                            .fontWeight(.semibold)
                            .foregroundColor(Color(hex: "#72200A"))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(MTheme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1))

                    VStack(spacing: 6) {
                        Text("MOTIF TYPE")
                            .font(.custom("Fraunces", size: 10))
                            .foregroundColor(Color(hex: "#665C4B"))
                        Text(level.motifType)
                            .font(.custom("Fraunces", size: 14))
                            .fontWeight(.semibold)
                            .foregroundColor(Color(hex: "#72200A"))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(MTheme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1))
                }
                .padding(.horizontal, 20)

                NavigationLink {
                    DrawScreen(templateImageName: level.templateImageName, levelId: level.id)
                        .environmentObject(app)
                } label: {
                    Text("START LEVEL")
                        .font(.custom("Fraunces", size: 14))
                        .fontWeight(.bold)
                        .tracking(1)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(MTheme.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(Color.black.opacity(0.3), lineWidth: 2)
                        )
                }
                .padding(.horizontal, 20)

                Spacer(minLength: 84)
            }
        }
        .navigationBarHidden(true)
    }
}
