import SwiftUI

struct GalleryView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            Image("backg")
                .resizable()
                .ignoresSafeArea()

            if app.artworks.isEmpty {
                VStack(spacing: 32) {
                    Spacer()
                    Image("emptyGallery")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 263, height: 250)
                    VStack(spacing: 12) {
                        Text("Your Canvas is Waiting")
                            .font(MTheme.fraunces(size: 24, weight: .bold))
                            .tracking(-0.44)
                            .foregroundColor(Color(hex: "#121212"))
                        Text("Complete a level to hang your first artwork here. Every master began with a single line.")
                            .font(.custom("Fraunces", size: 16))
                            .italic()
                            .tracking(0.48)
                            .foregroundColor(Color(hex: "#72200A"))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 20)
                    Spacer()
                }
            } else {
                ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(app.artworks) { art in
                        NavigationLink {
                            ArtworkDetailView(art: art)
                        } label: {
                            HStack(spacing: 12) {
                                if let img = try? app.store.loadArtworkPNG(filename: art.pngFilename) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 72, height: 72)
                                        .clipped()
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                } else {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(MTheme.paper)
                                        .frame(width: 72, height: 72)
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    Text(art.title)
                                        .font(MTheme.fraunces(size: 20, weight: .semibold))
                                        .foregroundColor(Color(hex: "#171717"))

                                    Text(art.createdAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.custom("Fraunces", size: 13))
                                        .foregroundColor(Color(hex: "#72200A"))
                                }
                                Spacer()
                                
                                Button {
                                    withAnimation {
                                        UserDefaults.standard.removeObject(forKey: "reflection_\(art.id.uuidString)")
                                        app.deleteArtwork(art)
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 18))
                                        .foregroundColor(MTheme.accent.opacity(0.85))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 12)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(10)
                            .background(Color(hex: "#FBFCF8"))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.horizontal, 20)
                        }
                    }
                }
                .padding(.top, 10)
                .padding(.bottom, 96)
                }
            }
        }
        .background(Image("backg").resizable().ignoresSafeArea())
        .navigationTitle("Gallery")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Gallery")
                    .font(MTheme.fraunces(size: 32, weight: .bold))
            }
        }
    }
}

struct ArtworkDetailView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    let art: Artwork

    var body: some View {
        ZStack {
            Image("backg")
                .resizable()
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    if let img = try? app.store.loadArtworkPNG(filename: art.pngFilename) {
                        ZStack(alignment: .bottomTrailing) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .padding(16)
                                .frame(maxWidth: .infinity)
                                .aspectRatio(1, contentMode: .fit)
                                .background(Color(hex: "#FBFCF8"))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1)
                                )

                            HStack(spacing: 16) {
                                ShareLink(item: Image(uiImage: img), preview: SharePreview(art.title, image: Image(uiImage: img))) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 18))
                                        .foregroundColor(Color(hex: "#72200A"))
                                }
                                Button {
                                    UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                                } label: {
                                    Image(systemName: "arrow.down.to.line")
                                        .font(.system(size: 18))
                                        .foregroundColor(Color(hex: "#72200A"))
                                }
                                Button {
                                    UserDefaults.standard.removeObject(forKey: "reflection_\(art.id.uuidString)")
                                    app.deleteArtwork(art)
                                    dismiss()
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 18))
                                        .foregroundColor(MTheme.accent)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                Capsule()
                                    .fill(Color(hex: "#FFF7E7"))
                                    .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
                                    .overlay(Capsule().strokeBorder(Color(hex: "#E3D2AC"), lineWidth: 1))
                            )
                            .padding(14)
                        }
                    }

                    VStack(spacing: 6) {
                        Text(art.title)
                            .font(MTheme.fraunces(size: 24, weight: .bold))
                            .foregroundColor(MTheme.ink)

                        Text(art.createdAt.formatted(date: .long, time: .shortened))
                            .font(.custom("Fraunces", size: 14))
                            .foregroundColor(Color(hex: "#665C4B"))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(Color(hex: "#FBFCF8"))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    if let note = UserDefaults.standard.string(forKey: "reflection_\(art.id.uuidString)"),
                       !note.isEmpty {
                        Text("“\(note)”")
                            .font(MTheme.fraunces(size: 16, italic: true))
                            .tracking(0.32)
                            .foregroundColor(Color(hex: "#72200A"))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(Color(hex: "#FBFCF8"))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
        }
    }
}
