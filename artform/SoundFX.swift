import AudioToolbox
import AVFoundation
import UIKit

enum SoundFX {
    private static var bgmPlayer: AVAudioPlayer?
    private static var interruptionObserver: NSObjectProtocol?
    private static var shouldResumeAfterInterruption = false
    private static var pauseWorkItem: DispatchWorkItem?

    static var isEnabled: Bool = true

    static func playTap() {
        Haptics.selection()
        guard isEnabled else { return }
        AudioServicesPlaySystemSound(1104)
    }

    static func playSave() {
        Haptics.notification(.success)
        guard isEnabled else { return }
        AudioServicesPlaySystemSound(1001)
    }

    static func playComplete() {
        Haptics.notification(.success)
        guard isEnabled else { return }
        AudioServicesPlaySystemSound(1025)
    }

    static func startBackgroundMusic(named name: String = "bgm", ext: String = "wav") {
        pauseWorkItem?.cancel()
        pauseWorkItem = nil
        guard isEnabled else { return }
        registerInterruptionObserver()

        if let player = bgmPlayer {
            if !player.isPlaying {
                player.play()
                player.setVolume(0.22, fadeDuration: 0.6)
            }
            return
        }

        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return }
        DispatchQueue.global(qos: .utility).async {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, options: .mixWithOthers)
            try? session.setActive(true)
            guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
            player.numberOfLoops = -1
            player.volume = 0.0
            player.prepareToPlay()
            player.play()
            player.setVolume(0.22, fadeDuration: 0.8)
            DispatchQueue.main.async {
                if isEnabled {
                    bgmPlayer = player
                } else {
                    player.stop()
                }
            }
        }
    }

    static func pauseBackgroundMusic() {
        pauseWorkItem?.cancel()
        guard let player = bgmPlayer, player.isPlaying else { return }
        player.setVolume(0.0, fadeDuration: 0.25)
        let work = DispatchWorkItem {
            bgmPlayer?.pause()
            pauseWorkItem = nil
        }
        pauseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: work)
    }

    static func stopBackgroundMusic() {
        pauseWorkItem?.cancel()
        pauseWorkItem = nil
        bgmPlayer?.stop()
        bgmPlayer = nil
        shouldResumeAfterInterruption = false
    }

    private static func registerInterruptionObserver() {
        guard interruptionObserver == nil else { return }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            switch type {
            case .began:
                shouldResumeAfterInterruption = (bgmPlayer?.isPlaying == true)
                bgmPlayer?.pause()
            case .ended:
                guard shouldResumeAfterInterruption, isEnabled else { return }
                let optionsRaw = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsRaw)
                if options.contains(.shouldResume) {
                    try? AVAudioSession.sharedInstance().setActive(true)
                    bgmPlayer?.play()
                }
            @unknown default:
                break
            }
        }
    }
}

enum Haptics {
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private static let selectionGen = UISelectionFeedbackGenerator()
    private static let notificationGen = UINotificationFeedbackGenerator()

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        switch style {
        case .soft:
            softImpact.impactOccurred()
        default:
            lightImpact.impactOccurred()
        }
    }

    static func selection() {
        selectionGen.selectionChanged()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        notificationGen.notificationOccurred(type)
    }
}
