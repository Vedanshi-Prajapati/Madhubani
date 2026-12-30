import SwiftUI
import UIKit
import Photos

private let artworkDateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "d MMM yyyy · h:mm a"
    return f
}()

struct GalleryView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var gridColumns: [GridItem] {
        if sizeClass == .regular {
            return [GridItem(.adaptive(minimum: 260, maximum: 340), spacing: 16)]
        }
        return [GridItem(.flexible())]
    }

    var body: some View {
        ZStack {
            ParchmentBackground()

            VStack(spacing: 0) {
                headerBar

                if app.artworks.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: gridColumns, spacing: 12) {
                            ForEach(app.artworks) { art in
                                NavigationLink {
                                    ArtworkDetailView(art: art)
                                        .environmentObject(app)
                                } label: {
                                    GalleryRowCard(art: art, store: app.store, isGrid: sizeClass == .regular)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(galleryCardLabel(for: art))
                                .accessibilityHint("Opens artwork details")
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 108)
                    }
                }
            }
        }
        .navigationBarHidden(true)
    }

    private func galleryCardLabel(for art: Artwork) -> String {
        let base = "\(art.title), saved \(artworkDateFormatter.string(from: art.createdAt))"
        if let note = art.reflectionNote, !note.isEmpty {
            return "\(base). Reflection: \(note)"
        }
        return base
    }

    private var headerBar: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Gallery")
                .font(MTheme.fraunces(size: 32, weight: .bold, relativeTo: .largeTitle))
                .foregroundColor(MTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if !app.artworks.isEmpty {
                Text("\(app.artworks.count) \(app.artworks.count == 1 ? "piece" : "pieces")")
                    .font(MTheme.fraunces(size: 13, weight: .medium, relativeTo: .subheadline))
                    .foregroundColor(MTheme.textMuted)
                    .padding(.trailing, 8)
            }
            SoundToggleButton()
                .environmentObject(app)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var emptyState: some View {
        ScrollView {
            VStack(spacing: 28) {
                Spacer(minLength: 36)
                Image("emptyGallery")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 240, maxHeight: 230)
                    .accessibilityHidden(true)

                VStack(spacing: 12) {
                    Text("Your Canvas is Waiting")
                        .font(MTheme.fraunces(size: 24, weight: .semibold, relativeTo: .title2))
                        .tracking(-0.4)
                        .foregroundColor(MTheme.textPrimary)
                        .multilineTextAlignment(.center)
                    Text("Complete a level or save a Free Draw to hang your first artwork here. Every master began with a single line.")
                        .font(MTheme.fraunces(size: 16, relativeTo: .body))
                        .foregroundColor(MTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .padding(.horizontal, 24)
                Spacer(minLength: 100)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

private struct GalleryRowCard: View {
    let art: Artwork
    let store: ArtworkStore
    let isGrid: Bool

    var body: some View {
        let image = try? store.loadArtworkPNG(filename: art.pngFilename)
        if isGrid {
            VStack(alignment: .leading, spacing: 10) {
                thumbnail(image: image)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                textStack
            }
            .padding(12)
            .background(MTheme.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(MTheme.border.opacity(0.45), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
        } else {
            HStack(spacing: 14) {
                thumbnail(image: image)
                    .frame(width: 72, height: 72)
                textStack
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(MTheme.textMuted)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .background(MTheme.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(MTheme.border.opacity(0.35), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
        }
    }

    @ViewBuilder
    private func thumbnail(image: UIImage?) -> some View {
        if let img = image {
            Image(uiImage: img)
                .resizable()
                .scaledToFit()
                .padding(4)
                .background(MTheme.artworkCanvas)
                .clipShape(RoundedRectangle(cornerRadius: MTheme.radiusControl))
                .overlay(RoundedRectangle(cornerRadius: MTheme.radiusControl).strokeBorder(MTheme.border.opacity(0.65), lineWidth: 1))
        } else {
            RoundedRectangle(cornerRadius: MTheme.radiusControl)
                .fill(MTheme.paper)
                .overlay(
                    Image(systemName: "photo")
                        .foregroundColor(MTheme.textMuted.opacity(0.6))
                )
        }
    }

    private var textStack: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(art.title)
                .font(MTheme.fraunces(size: 19, weight: .semibold, relativeTo: .headline))
                .foregroundColor(MTheme.textPrimary)
                .lineLimit(2)

            Text(artworkDateFormatter.string(from: art.createdAt))
                .font(MTheme.fraunces(size: 13, relativeTo: .footnote))
                .foregroundColor(MTheme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            if let note = art.reflectionNote, !note.isEmpty {
                Text("“\(note)”")
                    .font(MTheme.fraunces(size: 12, italic: true, relativeTo: .caption1))
                    .foregroundColor(MTheme.textMuted)
                    .lineLimit(1)
            }
        }
    }
}

struct ArtworkDetailView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    let art: Artwork

    @State private var showDeleteConfirm = false
    @State private var showPhotosDeniedAlert = false
    @State private var toastMessage: String?
    @State private var toastError = false
    @State private var toastWorkItem: DispatchWorkItem?

    private var artworkImage: UIImage? {
        try? app.store.loadArtworkPNG(filename: art.pngFilename)
    }

    var body: some View {
        ZStack {
            ParchmentBackground()

            VStack(spacing: 0) {
                topBar

                ScrollView {
                    VStack(spacing: 18) {
                        if let img = artworkImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .padding(12)
                                .frame(maxWidth: 520)
                                .aspectRatio(1, contentMode: .fit)
                                .background(MTheme.artworkCanvas)
                                .clipShape(RoundedRectangle(cornerRadius: MTheme.radiusCard))
                                .overlay(
                                    RoundedRectangle(cornerRadius: MTheme.radiusCard)
                                        .strokeBorder(MTheme.surfaceFrame, lineWidth: 6)
                                )
                                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
                                .accessibilityLabel("\(art.title) artwork")

                            // Action bar sits cleanly below the artwork so nothing covers the painting.
                            actionBar(image: img)
                        }

                        VStack(spacing: 6) {
                            Text(art.title)
                                .font(MTheme.fraunces(size: 26, weight: .bold, relativeTo: .title2))
                                .foregroundColor(MTheme.textPrimary)
                                .multilineTextAlignment(.center)

                            Text(artworkDateFormatter.string(from: art.createdAt))
                                .font(MTheme.fraunces(size: 14, relativeTo: .subheadline))
                                .foregroundColor(MTheme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)

                            if art.durationSeconds >= 5 {
                                Text("Time spent: \(formattedDuration(art.durationSeconds))")
                                    .font(MTheme.fraunces(size: 13, relativeTo: .caption1))
                                    .foregroundColor(MTheme.textMuted)
                            }
                        }
                        .frame(maxWidth: 520)
                        .padding(16)
                        .background(MTheme.surfaceCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(MTheme.border.opacity(0.35), lineWidth: 1))

                        if let note = art.reflectionNote, !note.isEmpty {
                            Text("“\(note)”")
                                .font(MTheme.fraunces(size: 16, italic: true, relativeTo: .body))
                                .foregroundColor(MTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                                .frame(maxWidth: 520)
                                .padding(16)
                                .background(MTheme.surfaceCard)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(MTheme.border.opacity(0.35), lineWidth: 1))
                        }

                        if art.source == .level, let levelId = art.levelId {
                            let level = LevelData.level(levelId)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Image(systemName: "leaf.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(MTheme.accent)
                                        .accessibilityHidden(true)
                                    Text("MITHILA HERITAGE  ·  \(level.motifType.uppercased())")
                                        .font(MTheme.fraunces(size: 10, weight: .semibold, relativeTo: .caption2))
                                        .tracking(0.8)
                                        .foregroundColor(MTheme.textMuted)
                                }
                                Text(level.heritageNote)
                                    .font(MTheme.fraunces(size: 13, italic: true, relativeTo: .footnote))
                                    .foregroundColor(MTheme.textSubtle)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: 520, alignment: .leading)
                            .padding(14)
                            .background(MTheme.paper)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(MTheme.surfaceFrame, lineWidth: 1))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity)
                }
                .overlay(alignment: .top) {
                    if let message = toastMessage {
                        Text(message)
                            .font(MTheme.fraunces(size: 14, weight: .medium, relativeTo: .subheadline))
                            .foregroundColor(MTheme.onAccent)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(toastError ? MTheme.rose : MTheme.accent))
                            .shadow(color: Color.black.opacity(0.18), radius: 6, x: 0, y: 3)
                            .padding(.top, 8)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .hidesFloatingTabBar(true)
        .enablesInteractivePopGesture()
        .alert("Photos Access Needed", isPresented: $showPhotosDeniedAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Allow Madhubani to add photos in Settings so you can save your artworks.")
        }
        .confirmationDialog(
            "Delete this artwork?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Haptics.notification(.warning)
                app.deleteArtwork(art)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes “\(art.title)” from your Gallery permanently.")
        }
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
            .accessibilityLabel("Back to Gallery")

            Spacer()

            Text(art.source == .level ? "Journey Piece" : "Free Draw")
                .font(MTheme.fraunces(size: 14, weight: .medium, relativeTo: .subheadline))
                .lineLimit(1)
                .foregroundColor(MTheme.textMuted)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(MTheme.surfacePill)
                        .overlay(Capsule().strokeBorder(MTheme.border.opacity(0.6), lineWidth: 1))
                )

            Spacer()

            Button {
                showDeleteConfirm = true
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(MTheme.textMuted)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(MTheme.surfacePill)
                            .overlay(Circle().strokeBorder(MTheme.border.opacity(0.6), lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete artwork")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func actionBar(image: UIImage) -> some View {
        HStack(spacing: 12) {
            ShareLink(
                item: Image(uiImage: image),
                preview: SharePreview(art.title, image: Image(uiImage: image))
            ) {
                actionPillLabel(icon: "square.and.arrow.up", title: "Share", color: MTheme.textSecondary)
            }
            .accessibilityLabel("Share artwork")

            Button {
                saveToPhotos(image)
            } label: {
                actionPillLabel(icon: "arrow.down.to.line", title: "Save", color: MTheme.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Save artwork to Photos")
        }
        .frame(maxWidth: 520)
    }

    private func actionPillLabel(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
            Text(title)
                .font(MTheme.fraunces(size: 13, weight: .medium, relativeTo: .footnote))
        }
        .foregroundColor(color)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(MTheme.surfacePill)
                .overlay(Capsule().strokeBorder(MTheme.border.opacity(0.7), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
        )
    }

    private func saveToPhotos(_ image: UIImage) {
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                Haptics.notification(.warning)
                showPhotosDeniedAlert = true
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }
                SoundFX.playSave()
                showToast("Saved to Photos", isError: false)
            } catch {
                Haptics.notification(.error)
                showToast("Couldn’t save: \(error.localizedDescription)", isError: true)
            }
        }
    }

    private func showToast(_ text: String, isError: Bool) {
        toastWorkItem?.cancel()
        toastError = isError
        AccessibilityNotification.Announcement(text).post()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            toastMessage = text
        }
        let item = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.25)) {
                toastMessage = nil
            }
        }
        toastWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: item)
    }

    private func formattedDuration(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        if mins == 0 { return "\(secs)s" }
        return "\(mins)m \(secs)s"
    }
}

#Preview("Gallery — Light") {
    NavigationStack {
        GalleryView()
            .environmentObject(AppState())
    }
    .preferredColorScheme(.light)
}

#Preview("Gallery — Dark") {
    NavigationStack {
        GalleryView()
            .environmentObject(AppState())
    }
    .preferredColorScheme(.dark)
}
