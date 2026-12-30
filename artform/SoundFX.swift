import AudioToolbox
import AVFoundation
import UIKit

enum BGMTrack: String, CaseIterable, Identifiable {
    case bansuri
    case tanpura
    case singingBowl
    case windChimes

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bansuri:     return "Bansuri"
        case .tanpura:     return "Tanpura"
        case .singingBowl: return "Singing Bowl"
        case .windChimes:  return "Wind Chimes"
        }
    }

    var icon: String {
        switch self {
        case .bansuri:     return "wind"
        case .tanpura:     return "waveform"
        case .singingBowl: return "circle.circle"
        case .windChimes:  return "sparkles"
        }
    }

    var resourceName: String {
        switch self {
        case .bansuri:     return "bgm_bansuri"
        case .tanpura:     return "bgm_tanpura"
        case .singingBowl: return "bgm_bowl"
        case .windChimes:  return "bgm_chimes"
        }
    }
}

enum SoundFX {
    private static let sessionQueue = DispatchQueue(label: "com.vedanshi.madhubani.audioSession", qos: .userInitiated)
    private static var bgmPlayer: AVAudioPlayer?
    private static var activeTrack: BGMTrack?
    private static var interruptionObserver: NSObjectProtocol?
    private static var shouldResumeAfterInterruption = false
    private static var targetVolume: Float = 0.85

    static var isEnabled: Bool = true
    static var currentTrack: BGMTrack = .bansuri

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

    static func startBackgroundMusic(track: BGMTrack? = nil) {
        if let track { currentTrack = track }
        guard isEnabled else { return }
        registerInterruptionObserver()

        if let player = bgmPlayer, activeTrack == currentTrack {
            player.volume = targetVolume
            if !player.isPlaying {
                sessionQueue.async {
                    Self.activateSessionSync()
                    _ = player.play()
                }
            }
            return
        }

        // Stop any previous player cleanly before starting the selected track.
        bgmPlayer?.stop()
        bgmPlayer = nil
        activeTrack = nil

        let target = currentTrack
        guard let url = Bundle.main.url(forResource: target.resourceName, withExtension: "wav") else {
            print("SoundFX: Missing audio resource \(target.resourceName).wav in bundle")
            return
        }

        let volume = targetVolume
        sessionQueue.async {
            guard isEnabled, currentTrack == target else { return }
            Self.activateSessionSync()
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1
                player.volume = volume
                player.prepareToPlay()
                let started = player.play()
                print("SoundFX: playing \(target.resourceName).wav (started=\(started), vol=\(volume), dur=\(player.duration))")
                DispatchQueue.main.async {
                    if isEnabled && currentTrack == target {
                        bgmPlayer = player
                        activeTrack = target
                    } else {
                        player.stop()
                    }
                }
            } catch {
                print("SoundFX: Failed to load \(target.resourceName).wav:", error)
            }
        }
    }

    static func switchTrack(to track: BGMTrack) {
        currentTrack = track
        guard isEnabled else { return }
        startBackgroundMusic(track: track)
    }

    static func pauseBackgroundMusic() {
        bgmPlayer?.pause()
    }

    static func stopBackgroundMusic() {
        bgmPlayer?.stop()
        bgmPlayer = nil
        activeTrack = nil
        shouldResumeAfterInterruption = false
    }

    private static func activateSessionSync() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            print("SoundFX: AVAudioSession error:", error)
        }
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
                if options.contains(.shouldResume), let player = bgmPlayer {
                    sessionQueue.async {
                        Self.activateSessionSync()
                        if isEnabled { _ = player.play() }
                    }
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
