import SwiftUI
import Lottie

private struct LottieView: UIViewRepresentable {
    var loopMode: LottieLoopMode = .loop
    var animationSpeed: CGFloat = 1.0

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> LottieAnimationView {
        let view = LottieAnimationView()
        view.loopMode = loopMode
        view.animationSpeed = animationSpeed
        view.contentMode = .scaleAspectFit
        view.backgroundBehavior = .pauseAndRestore

        let task = Task {
            do {
                let file = try await DotLottieFile.named("loader", bundle: .main)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    view.loadAnimation(from: file)
                    view.loopMode = loopMode
                    view.animationSpeed = animationSpeed
                    view.play()
                }
            } catch {
                guard !Task.isCancelled else { return }
                if let animation = LottieAnimation.named("loader") {
                    await MainActor.run {
                        view.animation = animation
                        view.loopMode = loopMode
                        view.animationSpeed = animationSpeed
                        view.play()
                    }
                }
            }
        }
        context.coordinator.loadTask = task
        return view
    }

    func updateUIView(_ uiView: LottieAnimationView, context: Context) {}

    static func dismantleUIView(_ uiView: LottieAnimationView, coordinator: Coordinator) {
        coordinator.loadTask?.cancel()
        uiView.stop()
    }

    final class Coordinator {
        var loadTask: Task<Void, Never>?
    }
}

struct LoaderOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ParchmentBackground()
            if reduceMotion {
                Image("logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 140, height: 140)
            } else {
                LottieView(loopMode: .loop, animationSpeed: 1.0)
                    .frame(width: 200, height: 200)
            }
        }
        .accessibilityLabel("Loading Madhubani")
    }
}
